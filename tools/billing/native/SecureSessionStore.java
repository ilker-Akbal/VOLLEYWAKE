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
import java.security.KeyPairGenerator;
import java.security.PrivateKey;
import java.security.Signature;
import java.security.spec.ECGenParameterSpec;
import java.util.Collections;
import java.util.UUID;
import android.os.SystemClock;
import android.provider.Settings;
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

    private static volatile long validUntil;
    static boolean walletCurrent() { return SystemClock.elapsedRealtime() < validUntil; }
    private static final String PROOF = "volley_request_proof_v1";
    private static final String PREFIX = "volley_wallet_checkpoint_";

    private static KeyStore keys() throws GeneralSecurityException, IOException {
        KeyStore store = KeyStore.getInstance("AndroidKeyStore");
        store.load(null);
        return store;
    }

    static synchronized String publicProofKey() {
        try {
            KeyStore store = keys();
            if (!store.containsAlias(PROOF)) {
                KeyPairGenerator generator = KeyPairGenerator.getInstance("EC", "AndroidKeyStore");
                generator.initialize(new KeyGenParameterSpec.Builder(PROOF, KeyProperties.PURPOSE_SIGN)
                        .setAlgorithmParameterSpec(new ECGenParameterSpec("secp256r1"))
                        .setDigests(KeyProperties.DIGEST_SHA256).build());
                generator.generateKeyPair();
            }
            return Base64.encodeToString(store.getCertificate(PROOF).getPublicKey().getEncoded(), Base64.NO_WRAP);
        } catch (GeneralSecurityException | IOException | RuntimeException failure) { return ""; }
    }

    static synchronized String sign(String message) {
        if (message == null || message.length() > 512 || !message.startsWith("VOLLEYWAKE/1\n")) return "";
        try {
            Signature signer = Signature.getInstance("SHA256withECDSA");
            signer.initSign((PrivateKey) keys().getKey(PROOF, null));
            signer.update(message.getBytes(StandardCharsets.UTF_8));
            return Base64.encodeToString(signer.sign(), Base64.NO_WRAP);
        } catch (GeneralSecurityException | IOException | RuntimeException failure) { return ""; }
    }

    // Superseded AES keys are destroyed. Restoring an old preference file cannot revive that checkpoint.
    static synchronized boolean saveWallet(Context ctx, String envelope, long seconds) {
        if (ctx == null || envelope == null || envelope.length() > 65536 || seconds < 0 || seconds > 259200) return false;
        String alias = PREFIX + UUID.randomUUID();
        try {
            KeyStore store = keys();
            SharedPreferences prefs = ctx.getSharedPreferences("volley_wallet", Context.MODE_PRIVATE);
            if (envelope.isEmpty()) {
                validUntil = 0;
                for (String old : Collections.list(store.aliases())) if (old.startsWith(PREFIX)) store.deleteEntry(old);
                return prefs.edit().clear().commit();
            }
            KeyGenerator gen = KeyGenerator.getInstance("AES", "AndroidKeyStore");
            gen.init(new KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_ENCRYPT | KeyProperties.PURPOSE_DECRYPT)
                    .setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                    .setKeySize(256).build());
            Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(Cipher.ENCRYPT_MODE, gen.generateKey());
            int boot = Settings.Global.getInt(ctx.getContentResolver(), Settings.Global.BOOT_COUNT, -1);
            if (boot < 0) { store.deleteEntry(alias); return false; }
            long expires = SystemClock.elapsedRealtime() + seconds * 1000L;
            String plain = boot + "\n" + expires + "\n" + envelope;
            String boxed = Base64.encodeToString(cipher.doFinal(plain.getBytes(StandardCharsets.UTF_8)), Base64.NO_WRAP);
            if (!prefs.edit().putString("alias", alias).putString("box", boxed)
                    .putString("iv", Base64.encodeToString(cipher.getIV(), Base64.NO_WRAP)).commit()) {
                store.deleteEntry(alias); return false;
            }
            for (String old : Collections.list(store.aliases()))
                if (old.startsWith(PREFIX) && !old.equals(alias)) store.deleteEntry(old);
            validUntil = expires;
            return true;
        } catch (GeneralSecurityException | IOException | RuntimeException failure) { return false; }
    }

    static synchronized String readWallet(Context ctx) {
        if (ctx == null) return "";
        try {
            SharedPreferences prefs = ctx.getSharedPreferences("volley_wallet", Context.MODE_PRIVATE);
            String alias = prefs.getString("alias", "");
            KeyStore store = keys();
            if (!alias.startsWith(PREFIX) || !store.containsAlias(alias)) return "";
            for (String candidate : Collections.list(store.aliases()))
                if (candidate.startsWith(PREFIX) && !candidate.equals(alias)) return "";
            Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(Cipher.DECRYPT_MODE, store.getKey(alias, null),
                    new GCMParameterSpec(128, Base64.decode(prefs.getString("iv", ""), Base64.NO_WRAP)));
            String[] parts = new String(cipher.doFinal(Base64.decode(prefs.getString("box", ""), Base64.NO_WRAP)),
                    StandardCharsets.UTF_8).split("\n", 3);
            int boot = Settings.Global.getInt(ctx.getContentResolver(), Settings.Global.BOOT_COUNT, -1);
            if (parts.length != 3 || boot < 0 || Integer.parseInt(parts[0]) != boot
                    || Long.parseLong(parts[1]) <= SystemClock.elapsedRealtime()) return "";
            validUntil = Long.parseLong(parts[1]);
            return parts[2];
        } catch (GeneralSecurityException | IOException | RuntimeException failure) { return ""; }
    }

    private SecureSessionStore() { }
}
