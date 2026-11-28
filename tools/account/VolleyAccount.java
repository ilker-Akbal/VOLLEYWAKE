package com.gerigonder.account;

import android.app.Activity;
import android.os.CancellationSignal;
import androidx.annotation.NonNull;
import androidx.credentials.*;
import androidx.credentials.exceptions.GetCredentialException;
import androidx.core.content.ContextCompat;
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential;
import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption;
import com.google.android.gms.tasks.Task;
import com.google.firebase.*;
import com.google.firebase.auth.*;
import java.io.InputStream;
import java.util.Arrays;
import java.util.HashSet;
import java.util.Set;
import java.util.Scanner;
import org.json.JSONObject;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.*;

public final class VolleyAccount extends GodotPlugin {
    private FirebaseAuth auth;
    private boolean cloudTransactions;
    private String deletingUid = "";
    private String webClient = "", project = "";
    private final Activity activity;
    public VolleyAccount(Godot godot) {
        super(godot);
        activity = godot.getActivity();
        try (InputStream stream = activity.getAssets().open("volley-account.json");
             Scanner scanner = new Scanner(stream,"UTF-8").useDelimiter("\\A")) {
            JSONObject config = new JSONObject(scanner.next());
            webClient = config.getString("web");
            project = config.getString("project");
            cloudTransactions = config.optBoolean("cloud_transactions", false);
            FirebaseOptions options = new FirebaseOptions.Builder().setProjectId(project)
                .setApiKey(config.getString("key")).setApplicationId(config.getString("app")).build();
            FirebaseApp app;
            try { app = FirebaseApp.getInstance(); }
            catch (IllegalStateException absent) { app = FirebaseApp.initializeApp(activity,options); }
            if (project.equals(app.getOptions().getProjectId())) auth = FirebaseAuth.getInstance(app);
        } catch (Exception unavailable) { auth = null; }
    }
    @NonNull public String getPluginName() { return "VolleyAccount"; }
    @NonNull public Set<SignalInfo> getPluginSignals() {
        return new HashSet<>(Arrays.asList(new SignalInfo("account_event",String.class,String.class)));
    }
    private void event(String kind,String data) { emitSignal("account_event",kind,data); }
    @UsedByGodot public double textScale() { return activity.getResources().getConfiguration().fontScale; }
    @UsedByGodot public boolean configured() { return auth != null; }
    @UsedByGodot public boolean cloudEnabled() { return cloudTransactions; }
    @UsedByGodot public String projectId() { return project; }
    @UsedByGodot public String userId() { FirebaseUser u=auth==null?null:auth.getCurrentUser(); return u==null?"":u.getUid(); }
    @UsedByGodot public boolean anonymous() { return auth!=null && auth.getCurrentUser()!=null && auth.getCurrentUser().isAnonymous(); }
    private void failure(Exception error) {
        event("error",error instanceof FirebaseAuthUserCollisionException ? "account_conflict" : "account_unavailable");
    }
    private void finishDeletion() {
        FirebaseUser current=auth.getCurrentUser();
        if (current==null) { event("error","account_unavailable"); return; }
        deletingUid = current.getUid();
        event("delete_ready",deletingUid);
    }
    private void complete(Task<AuthResult> task,boolean deleting) {
        task.addOnSuccessListener(result -> {
            if (deleting && result.getCredential() instanceof OAuthCredential && "apple.com".equals(result.getCredential().getProvider())) {
                String token=((OAuthCredential)result.getCredential()).getAccessToken();
                if (token==null) { event("error","account_unavailable"); return; }
                auth.revokeAccessToken(token).addOnSuccessListener(unused -> finishDeletion()).addOnFailureListener(this::failure);
            } else if (deleting) finishDeletion();
            else event("signed_in",userId());
        }).addOnFailureListener(this::failure);
    }
    private void google(FirebaseUser current,boolean deleting) {
        GetSignInWithGoogleOption option=new GetSignInWithGoogleOption.Builder(webClient).build();
        GetCredentialRequest req=new GetCredentialRequest.Builder().addCredentialOption(option).build();
        CredentialManager.create(activity).getCredentialAsync(activity,req,new CancellationSignal(),
            ContextCompat.getMainExecutor(activity),new CredentialManagerCallback<GetCredentialResponse,GetCredentialException>() {
                public void onError(@NonNull GetCredentialException err) { event("error","account_cancelled"); }
                public void onResult(GetCredentialResponse reply) {
                    try {
                        Credential data=reply.getCredential();
                        if (!(data instanceof CustomCredential) || !GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL.equals(data.getType())) {
                            event("error","account_unavailable"); return;
                        }
                        AuthCredential cred=GoogleAuthProvider.getCredential(GoogleIdTokenCredential.createFrom(data.getData()).getIdToken(),null);
                        complete(deleting ? current.reauthenticateAndRetrieveData(cred) :
                            (current==null ? auth.signInWithCredential(cred) : current.linkWithCredential(cred)),deleting);
                    } catch(Exception invalid) { failure(invalid); }
                }
            });
    }
    @UsedByGodot public void command(String action) {
        if (auth==null) { event("error","account_unavailable"); return; }
        activity.runOnUiThread(() -> {
            FirebaseUser current=auth.getCurrentUser();
            if ("ticket".equals(action)) {
                if(current==null) { event("error","account_unavailable"); return; }
                current.getIdToken(false).addOnSuccessListener(t -> event("ticket",t.getToken())).addOnFailureListener(this::failure);
            } else if ("delete_auth".equals(action)) {
                if (cloudTransactions || current==null || !current.getUid().equals(deletingUid)) { event("error","account_unavailable"); return; }
                deletingUid = "";
                current.delete().addOnSuccessListener(unused -> event("deleted","")).addOnFailureListener(this::failure);
            } else if ("sign_out".equals(action)) { deletingUid=""; auth.signOut(); event("signed_out",""); }
            else if ("guest".equals(action)) {
                if(current!=null) event("signed_in",current.getUid()); else complete(auth.signInAnonymously(),false);
            } else {
                boolean deleting="delete".equals(action);
                if (deleting && current==null) { event("error","account_unavailable"); return; }
                if (deleting && current.isAnonymous()) {
                    current.getIdToken(true).addOnSuccessListener(t -> finishDeletion()).addOnFailureListener(this::failure);
                    return;
                }
                boolean apple="apple".equals(action) || (deleting && current.getProviderData().stream().anyMatch(p -> "apple.com".equals(p.getProviderId())));
                if (!apple) { google(current,deleting); return; }
                OAuthProvider provider=OAuthProvider.newBuilder("apple.com").build();
                Task<AuthResult> pending=auth.getPendingAuthResult();
                if(pending!=null && !deleting) { complete(pending,false); return; }
                complete(deleting?current.startActivityForReauthenticateWithProvider(activity,provider):
                    (current==null?auth.startActivityForSignInWithProvider(activity,provider):current.startActivityForLinkWithProvider(activity,provider)),deleting);
            }
        });
    }
}
