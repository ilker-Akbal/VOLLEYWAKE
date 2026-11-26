import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.CodeSigner;
import java.security.MessageDigest;
import java.util.Arrays;
import java.util.HashSet;
import java.util.Set;
import java.util.jar.*;

class VerifyBundle {
    static boolean metadata(String name) {
        return name.toUpperCase(java.util.Locale.ROOT).matches("META-INF/(MANIFEST\\.MF|[^/]+\\.(SF|RSA|EC|DSA))");
    }
    static byte[] digest(InputStream stream) throws Exception {
        MessageDigest md = MessageDigest.getInstance("SHA-256");
        byte[] buffer = new byte[65536];
        int count;
        while ((count = stream.read(buffer)) != -1) md.update(buffer, 0, count);
        return md.digest();
    }
    public static void main(String[] args) throws Exception {
        Set<String> checked = new HashSet<>();
        try (JarFile original = new JarFile(args[0], true);
             JarInputStream stream = new JarInputStream(Files.newInputStream(Path.of(args[1])), true)) {
            if (stream.getManifest() == null) throw new SecurityException("manifest missing at stream start");
            for (JarEntry next; (next = stream.getNextJarEntry()) != null;) {
                if (next.isDirectory() || metadata(next.getName())) continue;
                JarEntry old = original.getJarEntry(next.getName());
                try (InputStream before = original.getInputStream(old)) {
                    if (!Arrays.equals(digest(before), digest(stream))) throw new SecurityException("payload changed");
                }
                CodeSigner[] signers = next.getCodeSigners();
                if (signers == null || signers.length == 0 || !Arrays.equals(old.getCodeSigners(), signers))
                    throw new SecurityException("signer mismatch");
                if (!checked.add(next.getName())) throw new SecurityException("duplicate payload");
            }
            long expected = original.stream().filter(e -> !e.isDirectory() && !metadata(e.getName())).count();
            if (checked.size() != expected || expected == 0) throw new SecurityException("payload inventory mismatch");
        }
        System.out.println("JarFile and JarInputStream agree on " + checked.size() + " signed payload entries.");
    }
}
