package com.gerigonder.privacy;

import android.app.Activity;
import android.content.pm.PackageManager;
import androidx.annotation.NonNull;
import com.google.android.ump.ConsentInformation;
import com.google.android.ump.ConsentRequestParameters;
import com.google.android.ump.UserMessagingPlatform;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;
import java.util.Arrays;
import java.util.HashSet;
import java.util.Set;

/** Supplies the authoritative UMP permission before any ad request. */
public final class ConsentGate extends GodotPlugin {
    private final BannerSlot banner = new BannerSlot(new BannerSlot.Listener() {
        public boolean allowed() { return ConsentGate.this.allowed(); }
        public void space(int token, int pixels) { emitSignal("banner_space", token, pixels); }
    });
    public ConsentGate(Godot godot) { super(godot); }
    @NonNull @Override public String getPluginName() { return "GeriConsent"; }
    @NonNull @Override public Set<SignalInfo> getPluginSignals() {
        return new HashSet<>(Arrays.asList(
                new SignalInfo("consent_updated", Boolean.class, Boolean.class, Integer.class),
                new SignalInfo("banner_space", Integer.class, Integer.class)));
    }
    private void result(Activity activity, int error) {
        ConsentInformation info = UserMessagingPlatform.getConsentInformation(activity);
        boolean options = info.getPrivacyOptionsRequirementStatus()
                == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED;
        ConsentParameters.report(info, error);
        emitSignal("consent_updated", info.canRequestAds(), options, error);
    }
    @UsedByGodot public String rewardedUnit() {
        return unit("com.gerigonder.REWARDED_UNIT");
    }
    @UsedByGodot public String interstitialUnit() { return unit("com.gerigonder.INTERSTITIAL_UNIT"); }
    @UsedByGodot public String bannerUnit() { return unit("com.gerigonder.BANNER_UNIT"); }
    private String unit(String key) {
        Activity activity = getActivity();
        if (activity == null) return "";
        try {
            return activity.getPackageManager().getApplicationInfo(activity.getPackageName(),
                    PackageManager.GET_META_DATA).metaData.getString(key, "");
        } catch (PackageManager.NameNotFoundException error) { return ""; }
    }
    @UsedByGodot public void loadBanner(int token) {
        Activity activity = getActivity();
        if (activity == null) { emitSignal("banner_space", token, 0); return; }
        activity.runOnUiThread(() -> banner.load(activity,
                getGodot().getRenderView() == null ? null : getGodot().getRenderView().getView(), bannerUnit(), token));
    }
    @UsedByGodot public void confirmBanner(int token, int pixels) {
        Activity activity = getActivity();
        if (activity != null) activity.runOnUiThread(() -> banner.confirm(token, pixels));
    }
    @UsedByGodot public void clearBanner() {
        Activity activity = getActivity();
        if (activity != null) activity.runOnUiThread(banner::clear);
    }
    @Override public void onMainPause() { banner.invalidate(); }
    @Override public void onMainDestroy() { banner.clear(); }
    @UsedByGodot public boolean allowed() {
        Activity activity = getActivity();
        return activity != null && UserMessagingPlatform.getConsentInformation(activity).canRequestAds();
    }
    @UsedByGodot public void refreshConsent() {
        Activity activity = getActivity();
        if (activity == null) { emitSignal("consent_updated", false, false, -1); return; }
        activity.runOnUiThread(() -> {
            ConsentInformation info = UserMessagingPlatform.getConsentInformation(activity);
            info.requestConsentInfoUpdate(activity, ConsentParameters.make(activity, info),
                () -> UserMessagingPlatform.loadAndShowConsentFormIfRequired(activity,
                    error -> result(activity, error == null ? 0 : error.getErrorCode() + 1)),
                error -> result(activity, error.getErrorCode() + 1));
        });
    }
    @UsedByGodot public void privacyOptions() {
        Activity activity = getActivity();
        if (activity == null) { emitSignal("consent_updated", false, false, -1); return; }
        activity.runOnUiThread(() -> UserMessagingPlatform.showPrivacyOptionsForm(activity,
            error -> result(activity, error == null ? 0 : error.getErrorCode() + 1)));
    }
}
