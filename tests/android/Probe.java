package com.gerigonder.billingtest;

import android.app.Activity;
import android.app.Instrumentation;
import android.os.Bundle;

public final class Probe extends Instrumentation {
    @Override public void onCreate(Bundle args) { super.onCreate(args); start(); }
    @Override public void onStart() {
        Bundle result = new Bundle();
        try {
            StoreBillingProbe.measure(getTargetContext(), result);
            finish(Activity.RESULT_OK, result);
        } catch (Exception | AssertionError failure) {
            result.putString("failure", failure.getClass().getSimpleName());
            finish(Activity.RESULT_CANCELED, result);
        }
    }
}
