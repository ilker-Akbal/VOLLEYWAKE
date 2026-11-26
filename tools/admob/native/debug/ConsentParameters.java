package com.gerigonder.privacy;

import android.app.Activity;
import android.util.Log;
import com.google.android.ump.*;

final class ConsentParameters {
    static ConsentRequestParameters make(Activity activity, ConsentInformation info) {
        ConsentRequestParameters.Builder request = new ConsentRequestParameters.Builder();
        if (activity.getIntent().getBooleanExtra("geri_ump_eea", false)) {
            if (activity.getIntent().getBooleanExtra("geri_ump_reset", false)) {
                info.reset();
                activity.getIntent().removeExtra("geri_ump_reset");
            }
            request.setConsentDebugSettings(new ConsentDebugSettings.Builder(activity)
                .setDebugGeography(ConsentDebugSettings.DebugGeography.DEBUG_GEOGRAPHY_EEA).build());
        }
        return request.build();
    }
    static void report(ConsentInformation info, int code) {
        Log.i("GeriUMP", "status=" + info.getConsentStatus() + " options="
            + info.getPrivacyOptionsRequirementStatus() + " canRequest=" + info.canRequestAds() + " error=" + code);
    }
}
