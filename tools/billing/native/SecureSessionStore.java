package com.gerigonder.billing;

import android.content.Context;
import android.content.SharedPreferences;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import android.util.Base64;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.KeyStore;
import javax.crypto.Cipher;
import javax.crypto.KeyGenerator;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;

/** Holds only the device's commerce session. AndroidKeyStore keys never leave this installation. */
final class SecureSessionStore {
    private static final String NAME = "volley_credential";
    private static final String KEY = "volley_device_session_v1";

    private static SecretKey key(boolean create) throws GeneralSecurityException, IOException {
        KeyStore store = KeyStore.getInstance("AndroidKeyStore");
        store.load(null);
        if (store.containsAlias(KEY)) return (SecretKey) store.getKey(KEY, null);
        if (!create) return null;
        KeyGenerator generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore");
        generator.init(new KeyGenParameterSpec.Builder(KEY, KeyProperties.PURPOSE_ENCRYPT | KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256).build());
        return generator.generateKey();
    }

    static synchronized boolean save(Context context, String value) {
        if (context == null || value == null || value.length() > 4096) return false;
        try {
            SharedPreferences prefs = context.getSharedPreferences(NAME, Context.MODE_PRIVATE);
            if (value.isEmpty()) return prefs.edit().clear().commit();
            Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(Cipher.ENCRYPT_MODE, key(true));
            cipher.updateAAD(context.getPackageName().getBytes(StandardCharsets.UTF_8));
            String nonce = Base64.encodeToString(cipher.getIV(), Base64.NO_WRAP);
            String ciphertext = Base64.encodeToString(cipher.doFinal(value.getBytes(StandardCharsets.UTF_8)), Base64.NO_WRAP);
            return prefs.edit().putString("v1", nonce + "." + ciphertext).commit();
        } catch (GeneralSecurityException | IOException | RuntimeException failure) {
            return false;
        }
    }

    static synchronized String read(Context context) {
        if (context == null) return "";
        try {
            String record = context.getSharedPreferences(NAME, Context.MODE_PRIVATE).getString("v1", "");
            if (record == null || record.isEmpty()) return "";
            String[] fields = record.split("\\.", -1);
            if (fields.length != 2) return "";
            SecretKey secret = key(false);
            if (secret == null) return "";
            Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(Cipher.DECRYPT_MODE, secret, new GCMParameterSpec(128, Base64.decode(fields[0], Base64.NO_WRAP)));
            cipher.updateAAD(context.getPackageName().getBytes(StandardCharsets.UTF_8));
            return new String(cipher.doFinal(Base64.decode(fields[1], Base64.NO_WRAP)), StandardCharsets.UTF_8);
        } catch (GeneralSecurityException | IOException | RuntimeException failure) {
            return "";
        }
    }

    private SecureSessionStore() { }
}
