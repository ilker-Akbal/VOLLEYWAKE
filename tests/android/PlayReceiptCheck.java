package com.gerigonder.billing;

import java.nio.charset.StandardCharsets;
import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.security.Signature;

public final class PlayReceiptCheck {
    public static void main(String[] args) throws Exception {
        KeyPairGenerator generator = KeyPairGenerator.getInstance("RSA");
        generator.initialize(2048);
        KeyPair fixture = generator.generateKeyPair();
        Signature signer = Signature.getInstance("SHA1withRSA");
        signer.initSign(fixture.getPrivate());
        String message = "isolated signature unit test";
        signer.update(message.getBytes(StandardCharsets.UTF_8));
        byte[] signature = signer.sign();
        byte[] key = fixture.getPublic().getEncoded();
        if (!PlayReceipt.verifies(key, message, signature)
                || PlayReceipt.verifies(key, message + "!", signature)
                || PlayReceipt.verifies(generator.generateKeyPair().getPublic().getEncoded(), message, signature)
                || PlayReceipt.verifies(key, message, new byte[0])
                || PlayReceipt.verifies(new byte[2], message, signature)
                || !PlayReceipt.digest(message).matches("[0-9a-f]{64}"))
            throw new AssertionError("Signature and token digest contract");
    }
}
