package mx.jadetron.ligero;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.media.AudioDeviceCallback;
import android.media.AudioDeviceInfo;
import android.media.AudioFocusRequest;
import android.media.AudioFormat;
import android.media.AudioManager;
import android.media.AudioPlaybackConfiguration;
import android.media.AudioTrack;
import android.media.session.MediaSession;
import android.media.session.PlaybackState;
import android.os.Handler;
import android.os.IBinder;
import android.os.Looper;
import android.os.SystemClock;
import android.util.Log;
import java.util.List;
import org.json.JSONObject;

/** Oye, manda al servidor y contesta. Vive mientras la app esta abierta; con Bluetooth (el carro) sigue aunque uses Maps. Todo en el hilo principal. */
public class Nucleo extends Service {
    interface Cara { void di(String t, long dura); void nivel(float n); void oye(boolean si); void habla(float[] boca, float[] golpes, float espera, boolean pregunta); void calla(); void color(int c); boolean imagen(android.graphics.Bitmap b); boolean foto(boolean frontal, Sentidos.Foto f); boolean ubica(Runnable listo); }
    static Nucleo vivo; static Cara cara; static boolean alFrente, eligiendo; static long hasta; final Envio envio = new Envio(this);

    final Handler h = new Handler(Looper.getMainLooper()); final Runnable envia = this::manda, cierra = this::cierraSiSobra;
    Oido oido; Enlace enlace; Voz voz; MediaSession botones; AudioManager audio; AudioFocusRequest foco; String porMandar; final java.util.LinkedHashMap<String, String> enVuelo = new java.util.LinkedHashMap<>(); long oido1; android.net.ConnectivityManager.NetworkCallback redes; final java.util.ArrayDeque<String> guardadas = new java.util.ArrayDeque<>(); boolean yaSaludo, rapido, espera; long retomado;

    // ---- con la pantalla
    static void frente(Principal p, Cara c) { cara = c; alFrente = true; if (vivo == null) p.startForegroundService(new Intent(p, Nucleo.class)); else { vivo.h.removeCallbacks(vivo.cierra); vivo.toma(true); } }
    static void detras() { alFrente = false; cara = null; if (vivo != null) vivo.h.postDelayed(vivo.cierra, 2000); }
    void cierraSiSobra() { if (!alFrente && !bluetooth() && !eligiendo && !envio.activo() && android.os.SystemClock.elapsedRealtime() > hasta) stopSelf(); }
    void di(String t, long d) { if (cara != null) cara.di(t, d); }

    @Override public IBinder onBind(Intent i) { return null; }
    @Override public int onStartCommand(Intent i, int f, int id) { if (i != null && "cierra".equals(i.getAction())) stopSelf(); if (i != null && "instalacion".equals(i.getAction())) Mando.resultado(this, i); return START_NOT_STICKY; }
    @Override public void onCreate() {
        super.onCreate(); vivo = this; audio = getSystemService(AudioManager.class);
        getSystemService(NotificationManager.class).createNotificationChannel(new NotificationChannel("activo", "Jadetron activo", NotificationManager.IMPORTANCE_LOW));
        Notification n = new Notification.Builder(this, "activo").setSmallIcon(android.R.drawable.ic_btn_speak_now).setContentTitle("Jadetron está contigo").setContentText("Volante: anterior para hablar, siguiente para mandar")
            .setContentIntent(PendingIntent.getActivity(this, 0, new Intent(this, Principal.class), PendingIntent.FLAG_IMMUTABLE))
            .addAction(new Notification.Action.Builder(null, "Cerrar", PendingIntent.getService(this, 1, new Intent(this, Nucleo.class).setAction("cierra"), PendingIntent.FLAG_IMMUTABLE)).build()).build();
        startForeground(1, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE | (checkSelfPermission(android.Manifest.permission.ACCESS_COARSE_LOCATION) == 0 ? ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION : 0));
        foco = new AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT).setAudioAttributes(Voz.TIPO).setOnAudioFocusChangeListener(c -> { if (c == AudioManager.AUDIOFOCUS_LOSS) callate(); }, h).build();      // otra app toma el sonido, p. ej. una llamada
        oido = new Oido(this, new Oido.Aviso() {
            @Override public void nivel(float x) { if (cara != null) cara.nivel(x); }
            @Override public void parcial(String t) { di(cola(t), 0); }
            @Override public void listo(String t) { oye(false); porMandar = t; if (rapido) manda(); else { suelta(); di(cola(t), 0); } }
            @Override public void falla(String t) { oye(false); suelta(); di(t, 3000); }
        });
        voz = new Voz(this, new Voz.Aviso() {
            @Override public void suena(String t, float[] b, float[] g, float esp, float dura) { h.post(() -> { if (cara != null && !oido.oye && voz.sonando) { cara.habla(b, g, esp, t.contains("?")); di(t, (long) (dura * 1000) + 1500); } }); }
            @Override public void acaba() { h.post(() -> { if (!oido.oye) suelta(); }); }
        });
        enlace = new Enlace(this, new Enlace.Aviso() {
            @Override public void cambia(boolean hay) { h.post(() -> { if (!hay && !oido.oye && !voz.sonando) di("Buscando conexión con tu servidor...\n(deja el dedo presionado para ver la guía de rescate)", 0); }); }
            @Override public void llega(JSONObject j) { h.post(() -> recibe(j)); }
        });
        oido1 = getSharedPreferences("jadetron", MODE_PRIVATE).getLong("oido", 0); enlace.abre(); volante(); di("Conectando...", 0);
        redes = new android.net.ConnectivityManager.NetworkCallback() {      // cambio de Wi-Fi a datos o al reves: revisar el enlace ya, sin esperar a que se note caido
            @Override public void onAvailable(android.net.Network x) { enlace.revisa(h, 800, 3500); }
            @Override public void onLost(android.net.Network x) { enlace.revisa(h, 1500, 3500); }
        };
        getSystemService(android.net.ConnectivityManager.class).registerDefaultNetworkCallback(redes, h);
    }
    @Override public void onDestroy() {
        vivo = null; getSystemService(android.net.ConnectivityManager.class).unregisterNetworkCallback(redes); h.removeCallbacksAndMessages(null); oido.suelta(); oye(false); voz.termina(); enlace.termina(); botones.release(); audio.unregisterAudioDeviceCallback(aparatos); audio.unregisterAudioPlaybackCallback(otros); suelta(); super.onDestroy();
    }

    // ---- platica
    void recibe(JSONObject j) {
        if (j.has("orden")) { Mando.haz(this, j); return; }
        if (j.has("envio_sigue")) { envio.desde(j.optJSONObject("envio_sigue")); return; }
        if (j.has("envio_listo")) { envio.listo(j.optJSONObject("envio_listo")); return; }
        if (j.has("recibido")) { enVuelo.remove(j.optString("recibido")); return; }
        if (j.has("n")) { long x = j.optLong("n"); enlace.manda("oido", x); if (x <= oido1) return; oido1 = x; getSharedPreferences("jadetron", MODE_PRIVATE).edit().putLong("oido", x).apply(); }      // acuse: ni se pierde ni se repite
        if (j.has("hola")) {
            for (java.util.Map.Entry<String, String> x : new java.util.ArrayList<>(enVuelo.entrySet())) lleva(x.getKey(), x.getValue(), true);
            if (envio.actual != null) envio.saluda();
            if (!yaSaludo) { yaSaludo = true; if (!oido.oye && porMandar == null && !espera) { voz.di(j.optBoolean("sigue") ? "Aquí sigo. Continuamos donde nos quedamos." : "Hola, soy Jadetron. Toca y háblame."); voz.fin(); } }
            else if (!oido.oye && !voz.sonando) di(espera ? "Pensando..." : "", 0);
        } else if (j.has("aviso")) { if (!oido.oye && porMandar == null && !voz.sonando) di(j.optString("aviso"), 0); }
        else if (j.has("frase")) { if (!oido.oye && porMandar == null) { espera = false; toma(false); voz.di(j.optString("frase")); } else if (guardadas.size() < 40) guardadas.add(j.optString("frase")); }
        else if (j.has("fin")) { if (!oido.oye && porMandar == null) voz.fin(); }
    }
    void manda() {
        h.removeCallbacks(envia); String t = porMandar; porMandar = null; if (t == null) return; rapido = false; if (propia(t)) return; espera = true;
        String id = java.util.UUID.randomUUID().toString(); enVuelo.put(id, t); boolean fue = lleva(id, t, false); Log.i("Jadetron", "mando " + t.length() + " letras: " + (fue ? "si" : "sin conexion")); if (!guardadas.isEmpty()) { toma(false); while (!guardadas.isEmpty()) voz.di(guardadas.poll()); voz.fin(); } if (fue) di("Pensando...", 0); else { di("Sin internet. Lo mando en cuanto vuelva.", 0); }
    }
    /** Manda lo dicho y espera el acuse; si en 5 s no llega, el enlace esta muerto: lo corta y al reconectar lo manda otra vez. */
    boolean lleva(String id, String t, boolean otra) {
        try { if (!enlace.manda("di", new JSONObject().put("t", t).put("id", id).put("otra", otra))) return false; } catch (org.json.JSONException e) { return false; }
        h.postDelayed(() -> { if (enVuelo.containsKey(id)) { Log.i("Jadetron", "sin acuse: reconecto"); enlace.corta(); } }, 5000); return true;
    }
    void callate() { voz.calla(); espera = false; enlace.manda("calla", 1); if (cara != null) cara.calla(); }
    void oye(boolean si) { if (cara != null) cara.oye(si); }
    static String cola(String t) { return (t.length() > 150 ? "…" + t.substring(t.length() - 150) : t) + "\n(doble toque para mandar)"; }
    void hablar() { callate(); h.removeCallbacks(envia); porMandar = null; rapido = false; audio.requestAudioFocus(foco); oye(true); di("Te escucho...", 0); oido.escucha(); }
    void cancela(String t) { h.removeCallbacks(envia); porMandar = null; oido.suelta(); oye(false); suelta(); di(t, 1500); }
    void suelta() { audio.abandonAudioFocusRequest(foco); }
    /** Ordenes habladas sobre su propia voz; las atiende el celular, sin gastar internet. */
    boolean propia(String t) {
        String p = java.text.Normalizer.normalize(t.toLowerCase(), java.text.Normalizer.Form.NFD).replaceAll("\\p{M}", "").replaceAll("[^a-z0-9 ]", " ").replaceAll("\\s+", " ").trim(); if (p.length() > 60) return false;
        String ini = "(?:(?:oye |hola )?(?:jadetron |ja de tron |jade tron )?)(?:por favor )?"; android.content.SharedPreferences pref = getSharedPreferences("jadetron", MODE_PRIVATE);
        java.util.regex.Matcher m = java.util.regex.Pattern.compile(ini + "(?:habla(?:me)?|pon(?:te|me|er)?|cambia(?:r|me|te)?|haz(?:me)?|quiero|usa)? ?(?:con |la |tu |una |de |a )*(?:voz |tono )?(?:un poco )?mas (grave|ronca|ronco|aguda|agudo)(?: por favor)?").matcher(p);
        if (m.matches()) { float x = pref.getFloat("tono", 0.9f) + (m.group(1).startsWith("agud") ? 0.1f : -0.1f); pref.edit().putFloat("tono", Math.max(0.6f, Math.min(1.5f, x))).apply(); muestra(); return true; }
        m = java.util.regex.Pattern.compile(ini + "(?:(?:puedes |quiero |me )*(?:cambia(?:r|me|te|le)?|pon(?:te|me|er)?|usa(?:r)?|dame|quiero|elige|prueba) )?(?:de |la |tu |una |otra |a |con |por )*(?:siguiente )?voz(?: por favor| diferente| distinta| nueva)?(?: de (hombre|mujer))?(?: por favor)?").matcher(p);
        if (!m.matches() || p.equals("voz")) return false; String g = m.group(1); di("Cambiando de voz...", 0);
        Voz.opciones(this, l -> {
            String[] q = Voz.nombres(l, pref); int ya = -1; for (int i = 0; i < q.length; i++) if (l.get(i).voz.equals(voz.nombre)) ya = i;
            for (int k = 1; k <= q.length; k++) { int i = (ya + k) % q.length; if (g == null || q[i].contains(g)) { pref.edit().putString("motor", l.get(i).motor).putString("voz", l.get(i).voz).apply(); Log.i("Jadetron", "voz pedida: " + l.get(i).voz); muestra(); return; } }
            voz.di("Solo tengo esta voz."); voz.fin();
        });
        return true;
    }    /** Estrena la voz elegida en el menu. */
    void muestra() { callate(); voz.cambia(); voz.di("Hola, soy Jadetron. ¿Así te gusta mi voz?"); voz.fin(); }
    /** Un toque en la pantalla: habla; doble toque, manda. Mientras contesta, un toque lo calla y te escucha. */
    void toque() {
        if (oido.oye) return;      // un toque suelto no corta ni borra lo que vas diciendo
        if (porMandar == null) { hablar(); return; }
        String t = porMandar; porMandar = null; audio.requestAudioFocus(foco); oye(true); oido.escucha(t);      // sigue agregando
    }
    /** Doble toque: manda lo dicho. Devuelve false si no habia nada que mandar. */
    boolean doble() { if (porMandar == null && !oido.oye) return false; mandaYa(); return true; }
    void mandaYa() { if (porMandar != null) manda(); else if (oido.oye) { rapido = true; oido.acaba(); } }

    // ---- botones del volante: anterior = hablar, siguiente = mandar ya, pausa = callar o hablar
    final AudioDeviceCallback aparatos = new AudioDeviceCallback() {
        @Override public void onAudioDevicesRemoved(AudioDeviceInfo[] x) { h.postDelayed(cierra, 15000); }
        @Override public void onAudioDevicesAdded(AudioDeviceInfo[] x) { h.postDelayed(() -> toma(true), 1500); }
    };
    final AudioManager.AudioPlaybackCallback otros = new AudioManager.AudioPlaybackCallback() { @Override public void onPlaybackConfigChanged(List<AudioPlaybackConfiguration> l) { if (bluetooth()) h.postDelayed(() -> toma(false), 700); } };
    boolean bluetooth() { for (AudioDeviceInfo d : audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS)) if (d.getType() == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP || d.getType() == AudioDeviceInfo.TYPE_BLUETOOTH_SCO || d.getType() == AudioDeviceInfo.TYPE_BLE_HEADSET) return true; return false; }
    PlaybackState estado(int e) { return new PlaybackState.Builder().setActions(PlaybackState.ACTION_SKIP_TO_PREVIOUS | PlaybackState.ACTION_SKIP_TO_NEXT | PlaybackState.ACTION_PLAY | PlaybackState.ACTION_PAUSE | PlaybackState.ACTION_PLAY_PAUSE).setState(e, 0, 1f).build(); }
    void volante() {
        botones = new MediaSession(this, "Jadetron");
        botones.setCallback(new MediaSession.Callback() {
            @Override public void onSkipToPrevious() { Log.i("Jadetron", "volante: hablar"); toque(); }
            @Override public void onSkipToNext() { Log.i("Jadetron", "volante: mandar"); mandaYa(); }
            @Override public void onPlay() { onPause(); }
            @Override public void onPause() { Log.i("Jadetron", "volante: pausa"); if (oido.oye) cancela(""); else if (voz.sonando || espera) { callate(); suelta(); di("", 0); } else hablar(); }
        }, h);
        toma(true); audio.registerAudioDeviceCallback(aparatos, h); audio.registerAudioPlaybackCallback(otros, h);
    }
    /** Android da los botones a la ultima app que sono: un instante de silencio y el cambio de estado los dejan con Jadetron. */
    void toma(boolean yaMismo) {
        long ya = SystemClock.elapsedRealtime(); if (!yaMismo && ya - retomado < 2500) return; retomado = ya;
        botones.setPlaybackState(estado(PlaybackState.STATE_PAUSED)); botones.setPlaybackState(estado(PlaybackState.STATE_PLAYING)); botones.setActive(true);
        if (voz.sonando || oido.oye) return;
        try {
            AudioTrack t = new AudioTrack.Builder().setAudioAttributes(Voz.TIPO).setAudioFormat(new AudioFormat.Builder().setEncoding(AudioFormat.ENCODING_PCM_16BIT).setSampleRate(24000).setChannelMask(AudioFormat.CHANNEL_OUT_MONO).build()).setTransferMode(AudioTrack.MODE_STATIC).setBufferSizeInBytes(9600).build();
            t.write(new short[4800], 0, 4800); t.play(); h.postDelayed(t::release, 400);
        } catch (RuntimeException e) { Log.i("Jadetron", "volante: " + e); }
    }
}
