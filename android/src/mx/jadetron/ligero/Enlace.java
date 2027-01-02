package mx.jadetron.ligero;

import android.content.Context;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import android.util.Base64;
import android.util.Log;
import com.jcraft.jsch.ChannelExec;
import com.jcraft.jsch.Identity;
import com.jcraft.jsch.JSch;
import com.jcraft.jsch.JSchException;
import com.jcraft.jsch.Session;
import java.io.*;
import java.math.BigInteger;
import java.net.InetAddress;
import java.net.NetworkInterface;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.KeyPairGenerator;
import java.security.KeyStore;
import java.security.PrivateKey;
import java.security.Signature;
import java.security.interfaces.ECPublicKey;
import java.security.spec.ECGenParameterSpec;
import java.util.Collections;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import org.json.JSONException;
import org.json.JSONObject;

/** Conexion con el cerebro en tu servidor: SSH dentro del tunel WireGuard, o SSH directo si el tunel esta apagado. Un renglon JSON por mensaje. */
class Enlace {
    interface Aviso { void llega(JSONObject j); void cambia(boolean hay); }
    final Context ctx; final Aviso aviso; volatile boolean vivo = true; volatile Session sesion; volatile OutputStream sale; volatile String camino = ""; volatile long llego; volatile boolean duerme; Thread hilo;
    final ExecutorService cartero = Executors.newSingleThreadExecutor();

    Enlace(Context c, Aviso a) { ctx = c; aviso = a; }
    void abre() { hilo = new Thread(this::corre, "enlace"); hilo.start(); }
    void termina() { vivo = false; hilo.interrupt(); cartero.execute(() -> { Session s = sesion; if (s != null) s.disconnect(); }); cartero.shutdown(); }

    /** assets/servidor.txt: direccion del tunel, direccion de internet y llave publica del servidor; un dato por renglon. */
    String[] datos() throws IOException {
        try (BufferedReader r = new BufferedReader(new InputStreamReader(ctx.getAssets().open("servidor.txt"), StandardCharsets.UTF_8))) { return new String[]{r.readLine().trim(), r.readLine().trim(), r.readLine().trim()}; }
    }
    static boolean tunel(String ip) {
        String red = ip.substring(0, ip.lastIndexOf('.') + 1);
        try { for (NetworkInterface n : Collections.list(NetworkInterface.getNetworkInterfaces())) if (n.isUp()) for (InetAddress a : Collections.list(n.getInetAddresses())) if (a.getHostAddress().startsWith(red)) return true; } catch (IOException e) { }
        return false;
    }

    /** Pregunta si sigue ahi; sin respuesta a tiempo, corta para reconectar. Si ya estaba desconectado, lo intenta de inmediato. */
    void revisa(android.os.Handler h, long antes, long plazo) {
        h.postDelayed(() -> { if (!vivo) return; if (sale == null) { if (duerme) hilo.interrupt(); return; } long t = android.os.SystemClock.elapsedRealtime(); manda("ping", 1); h.postDelayed(() -> { if (vivo && sale != null && llego < t) { Log.i("Jadetron", "cambio de red: reconecto"); corta(); } }, plazo); }, antes);
    }
    void corta() { Session s = sesion; sale = null; if (s != null) new Thread(s::disconnect).start(); }
    void corre() {
        int fallas = 0;
        while (vivo) {
            boolean entro = false;
            try {
                String[] d = datos(); Llave llave = new Llave(); boolean t = tunel(d[0]) && fallas % 2 == 0;      // si el tunel no responde, a la siguiente va directo
                String[] h = d[t ? 0 : 1].split(":");
                JSch j = new JSch(); j.addIdentity(llave, null); j.setKnownHosts(new ByteArrayInputStream(("servidor " + d[2] + "\n").getBytes(StandardCharsets.UTF_8)));
                Session s = j.getSession("jadetron", h[0], Integer.parseInt(h[1])); sesion = s; s.setHostKeyAlias("servidor");
                s.setConfig("StrictHostKeyChecking", "yes"); s.setConfig("server_host_key", "ecdsa-sha2-nistp256"); s.setConfig("PreferredAuthentications", "publickey");
                s.setConfig("kex", "ecdh-sha2-nistp256"); s.setConfig("cipher.c2s", "aes128-gcm@openssh.com,aes128-ctr"); s.setConfig("cipher.s2c", "aes128-gcm@openssh.com,aes128-ctr");
                s.setServerAliveInterval(15000); s.setServerAliveCountMax(2); s.setDaemonThread(true); s.connect(t ? 5000 : 10000);
                ChannelExec c = (ChannelExec) s.openChannel("exec"); c.setCommand("jadetron"); InputStream in = c.getInputStream(); OutputStream o = c.getOutputStream(); c.connect(8000);
                BufferedReader r = new BufferedReader(new InputStreamReader(in, StandardCharsets.UTF_8));
                for (String l; vivo && (l = r.readLine()) != null; ) {
                    llego = android.os.SystemClock.elapsedRealtime(); if (!entro) { entro = true; fallas = 0; sale = o; camino = t ? "WireGuard y SSH" : "SSH directo"; Log.i("Jadetron", "Servidor conectado " + (t ? "por WireGuard" : "directo por SSH")); aviso.cambia(true); }
                    try { aviso.llega(new JSONObject(l)); } catch (JSONException e) { Log.i("Jadetron", "mensaje raro"); }
                }
            } catch (JSchException | IOException | GeneralSecurityException | RuntimeException e) { if (vivo) Log.i("Jadetron", "enlace: " + e); }
            sale = null; Session s = sesion; if (s != null) s.disconnect(); if (vivo && (entro || fallas == 1)) aviso.cambia(false);
            fallas = entro ? 0 : fallas + 1;
            duerme = true; try { Thread.sleep(entro ? 300 : Math.min(10000, 800 * fallas)); } catch (InterruptedException e) { fallas = 0; } duerme = false; Thread.interrupted();
        }
    }
    /** Como manda, pero espera a que salga: asi los archivos no estorban a la platica. */
    boolean mandaYa(String clave, Object valor) {
        OutputStream o = sale; if (o == null || !vivo) return false;
        try { return cartero.submit(() -> { try { o.write((new JSONObject().put(clave, valor) + "\n").getBytes(StandardCharsets.UTF_8)); o.flush(); return true; } catch (IOException | JSONException e) { return false; } }).get(); } catch (java.util.concurrent.ExecutionException | InterruptedException | RuntimeException e) { return false; }
    }
    boolean manda(String clave, Object valor) {
        OutputStream o = sale; if (o == null || !vivo) return false;
        cartero.execute(() -> { try { o.write((new JSONObject().put(clave, valor) + "\n").getBytes(StandardCharsets.UTF_8)); o.flush(); } catch (IOException | JSONException e) { Session s = sesion; if (s != null) s.disconnect(); } });
        return true;
    }

    /** Llave creada dentro del almacen seguro de Android: la parte privada no se puede sacar del celular. */
    static class Llave implements Identity {
        final PrivateKey privada; final byte[] publica;
        Llave() throws GeneralSecurityException, IOException {
            KeyStore k = KeyStore.getInstance("AndroidKeyStore"); k.load(null);
            if (!k.containsAlias("servidor")) {
                KeyPairGenerator g = KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_EC, "AndroidKeyStore");
                g.initialize(new KeyGenParameterSpec.Builder("servidor", KeyProperties.PURPOSE_SIGN).setAlgorithmParameterSpec(new ECGenParameterSpec("secp256r1")).setDigests(KeyProperties.DIGEST_SHA256).build()); g.generateKeyPair();
            }
            privada = (PrivateKey) k.getKey("servidor", null); ECPublicKey p = (ECPublicKey) k.getCertificate("servidor").getPublicKey();
            byte[] q = new byte[65]; q[0] = 4; pon(p.getW().getAffineX(), q, 1); pon(p.getW().getAffineY(), q, 33);
            publica = junta(getAlgName().getBytes(), "nistp256".getBytes(), q);
            Log.i("Jadetron", "llave publica: " + getAlgName() + " " + Base64.encodeToString(publica, Base64.NO_WRAP));
        }
        static void pon(BigInteger n, byte[] q, int i) { byte[] b = n.toByteArray(); int l = Math.min(32, b.length); System.arraycopy(b, b.length - l, q, i + 32 - l, l); }
        static byte[] junta(byte[]... p) throws IOException { ByteArrayOutputStream b = new ByteArrayOutputStream(); DataOutputStream d = new DataOutputStream(b); for (byte[] x : p) { d.writeInt(x.length); d.write(x); } return b.toByteArray(); }
        @Override public byte[] getSignature(byte[] d) {
            try {
                Signature f = Signature.getInstance("SHA256withECDSA"); f.initSign(privada); f.update(d); byte[] x = f.sign();      // DER: 30 n 02 a r 02 b s
                int a = x[3]; byte[] r = java.util.Arrays.copyOfRange(x, 4, 4 + a), s = java.util.Arrays.copyOfRange(x, 6 + a, 6 + a + x[5 + a]);
                return junta(getAlgName().getBytes(), junta(r, s));
            } catch (GeneralSecurityException | IOException e) { Log.i("Jadetron", "firma: " + e); return null; }
        }
        @Override public byte[] getSignature(byte[] d, String alg) { return getSignature(d); }
        @Override public byte[] getPublicKeyBlob() { return publica; }
        @Override public String getAlgName() { return "ecdsa-sha2-nistp256"; }
        @Override public String getName() { return "servidor"; }
        @Override public boolean setPassphrase(byte[] p) { return true; }
        @Override public boolean isEncrypted() { return false; }
        @Override public void clear() { }
    }
}
