package com.gerigonder.credentialtest;

import android.app.Activity;
import android.app.Instrumentation;
import android.content.Context;
import android.content.SharedPreferences;
import android.os.Bundle;
import java.lang.reflect.Method;
import java.util.UUID;

/** Runs only as a separate, debug-signed instrumentation APK on a fresh project emulator. */
public final class StoreKeyProbe extends Instrumentation {
    @Override public void onCreate(Bundle arguments) {
        super.onCreate(arguments);
        start();
    }

    @Override public void onStart() {
        Context context = getTargetContext();
        Bundle result = new Bundle();
        int code = Activity.RESULT_CANCELED;
        try {
            Class<?> store = context.getClassLoader().loadClass("com.gerigonder.billing.SecureSessionStore");
            Method save = store.getDeclaredMethod("save", Context.class, String.class);
            Method read = store.getDeclaredMethod("read", Context.class);
            save.setAccessible(true);
            read.setAccessible(true);
            String sample = UUID.randomUUID().toString();
            if (!"".equals(read.invoke(null, context))) throw new AssertionError("Fresh profile");
            if (!Boolean.TRUE.equals(save.invoke(null, context, sample)) || !sample.equals(read.invoke(null, context)))
                throw new AssertionError("Round trip");
            SharedPreferences prefs = context.getSharedPreferences("volley_credential", Context.MODE_PRIVATE);
            String previous = prefs.getString("v1", "");
            if (previous.isEmpty() || previous.contains(sample)) throw new AssertionError("Ciphertext");
            if (!Boolean.TRUE.equals(save.invoke(null, context, sample))) throw new AssertionError("Overwrite");
            String next = prefs.getString("v1", "");
            if (next.equals(previous) || next.contains(sample)) throw new AssertionError("Unique encryption");
            String[] fields = next.split("\\.", -1);
            char first = fields[1].charAt(0);
            char changed = first == 'A' ? 'B' : 'A';
            if (!prefs.edit().putString("v1", fields[0] + "." + changed + fields[1].substring(1)).commit()
                    || !"".equals(read.invoke(null, context))) throw new AssertionError("GCM integrity");
            if (!Boolean.TRUE.equals(save.invoke(null, context, "")) || !prefs.getAll().isEmpty())
                throw new AssertionError("Clear");
            StoreBillingProbe.measure(context, result);
            Method pub = store.getDeclaredMethod("publicProofKey");
            Method sign = store.getDeclaredMethod("sign", String.class);
            Method wallet = store.getDeclaredMethod("saveWallet", Context.class, String.class, long.class);
            Method readWallet = store.getDeclaredMethod("readWallet", Context.class);
            for (Method method : new Method[]{pub, sign, wallet, readWallet}) method.setAccessible(true);
            byte[] der = android.util.Base64.decode((String)pub.invoke(null), android.util.Base64.NO_WRAP);
            java.security.PublicKey pk = java.security.KeyFactory.getInstance("EC").generatePublic(
                    new java.security.spec.X509EncodedKeySpec(der));
            String challenge = "VOLLEYWAKE/1\nmock\nwallet\n" + sample;
            java.security.Signature verifier = java.security.Signature.getInstance("SHA256withECDSA");
            verifier.initVerify(pk);
            verifier.update(challenge.getBytes(java.nio.charset.StandardCharsets.UTF_8));
            if (!verifier.verify(android.util.Base64.decode((String)sign.invoke(null,challenge),android.util.Base64.NO_WRAP)))
                throw new AssertionError("Device proof");
            if (!Boolean.TRUE.equals(wallet.invoke(null,context,"first",3600L))) throw new AssertionError("Save wallet");
            SharedPreferences cache = context.getSharedPreferences("volley_wallet", Context.MODE_PRIVATE);
            java.util.Map<String,?> firstCheckpoint = cache.getAll();
            if (!Boolean.TRUE.equals(wallet.invoke(null,context,"second",3600L)) || !"second".equals(readWallet.invoke(null,context)))
                throw new AssertionError("Current checkpoint");
            SharedPreferences.Editor older = cache.edit().clear();
            for (java.util.Map.Entry<String,?> field : firstCheckpoint.entrySet()) older.putString(field.getKey(), (String)field.getValue());
            if (!older.commit() || !"".equals(readWallet.invoke(null,context))) throw new AssertionError("Superseded checkpoint");
            wallet.invoke(null,context,"",0L);
            result.putString("device_binding","P256 and retired wallet checkpoint verified");
            result.putString("credential_checks", "passed");
            code = Activity.RESULT_OK;
        } catch (java.security.GeneralSecurityException | ReflectiveOperationException | InterruptedException | RuntimeException | AssertionError error) {
            result.putString("credential_checks", "failed_" + error.getClass().getSimpleName());
        }
        finish(code, result);
    }
}
