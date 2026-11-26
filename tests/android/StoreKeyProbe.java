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
            result.putString("credential_checks", "passed");
            code = Activity.RESULT_OK;
        } catch (ReflectiveOperationException | InterruptedException | RuntimeException | AssertionError error) {
            result.putString("credential_checks", "failed_" + error.getClass().getSimpleName());
        }
        finish(code, result);
    }
}
