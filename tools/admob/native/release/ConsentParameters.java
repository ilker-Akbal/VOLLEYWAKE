package com.gerigonder.privacy;

import android.app.Activity;
import com.google.android.ump.ConsentInformation;
import com.google.android.ump.ConsentRequestParameters;

final class ConsentParameters {
    static ConsentRequestParameters make(Activity activity, ConsentInformation info) {
        return new ConsentRequestParameters.Builder().build();
    }
    static void report(ConsentInformation info, int code) {}
}
