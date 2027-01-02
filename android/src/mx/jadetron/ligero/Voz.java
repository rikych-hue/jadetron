package mx.jadetron.ligero;

import android.content.Context;
import android.media.AudioAttributes;
import android.media.AudioFormat;
import android.media.AudioTimestamp;
import android.media.AudioTrack;
import android.os.Bundle;
import android.speech.tts.TextToSpeech;
import android.speech.tts.UtteranceProgressListener;
import android.speech.tts.Voice;
import android.util.Log;
import java.io.File;
import java.io.IOException;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.file.Files;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.concurrent.LinkedBlockingQueue;

/** La voz sale del propio celular, sin internet: cada frase se hace sonido, de ahi se calcula la boca, y suena en orden. */
class Voz {
    interface Aviso { void suena(String texto, float[] boca, float[] golpes, float espera, float dura); void acaba(); }
    static final AudioAttributes TIPO = new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build();
    static class Frase { String texto; int turno; File f; }

    final Context ctx; final Aviso aviso; TextToSpeech tts; final android.content.SharedPreferences pref; volatile float tono = 0.9f; volatile String nombre = ""; final Map<String, Frase> enHorno = new HashMap<>(); final ArrayDeque<Frase> antes = new ArrayDeque<>();
    final LinkedBlockingQueue<Frase> lista = new LinkedBlockingQueue<>(); volatile int turno; volatile boolean vivo = true, sonando; boolean lista_; int n; final Thread hilo;

    Voz(Context c, Aviso a) {
        ctx = c; aviso = a; pref = c.getSharedPreferences("jadetron", Context.MODE_PRIVATE); File[] l = c.getCacheDir().listFiles((d, x) -> x.endsWith(".wav")); if (l != null) for (File f : l) f.delete();
        synchronized (this) { tts = new TextToSpeech(c, this::inicia, pref.getString("motor", MOTORES[0])); } hilo = new Thread(this::toca, "voz"); hilo.start();
    }
    // ---- voces para elegir
    static final String[] MOTORES = {"com.google.android.tts", "com.samsung.SMT"};
    static class Opcion { String motor, voz, pais; String nombre(android.content.SharedPreferences p, int n) { float f = p.getFloat("f0_" + voz, 0); return (pais.equals("ES") ? "España " : pais.equals("MX") ? "México " : "Latina ") + n + (f == 0 ? "" : f < 140 ? " · hombre" : f > 185 ? " · mujer" : "") + (motor.equals(MOTORES[1]) ? " · Samsung" : ""); } }
    static boolean sirve(Voice x) { return (x.getLocale().getLanguage().equals("es") || x.getLocale().getLanguage().equals("spa")) && !x.isNetworkConnectionRequired() && !x.getFeatures().contains(TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED) && !x.getName().endsWith("-language"); }
    /** Junta las voces en español instaladas en el celular. Contesta en el hilo principal. */
    static void opciones(Context c, java.util.function.Consumer<List<Opcion>> listas) {
        List<Opcion> l = new ArrayList<>(); int[] faltan = {MOTORES.length}; android.os.Handler h = new android.os.Handler(android.os.Looper.getMainLooper());
        Runnable fin = () -> { if (faltan[0] < 0) return; faltan[0] = -1; l.sort((a, b) -> a.motor.equals(b.motor) ? a.pais.equals(b.pais) ? a.voz.compareTo(b.voz) : b.pais.compareTo(a.pais) : a.motor.compareTo(b.motor)); listas.accept(l); };
        for (String m : MOTORES) {
            TextToSpeech[] t = new TextToSpeech[1];
            t[0] = new TextToSpeech(c, e -> h.post(() -> {
                if (e == TextToSpeech.SUCCESS) try { for (Voice x : t[0].getVoices()) if (sirve(x)) { Opcion o = new Opcion(); o.motor = m; o.voz = x.getName(); String p = x.getLocale().getCountry(); o.pais = p.startsWith("E") ? "ES" : p.startsWith("M") ? "MX" : "US"; l.add(o); } } catch (RuntimeException x) { Log.i("Jadetron", "voces de " + m + ": " + x); }
                if (t[0] != null) t[0].shutdown(); if (--faltan[0] == 0) fin.run();
            }), m);
        }
        h.postDelayed(fin, 5000);
    }
    static String[] nombres(List<Opcion> l, android.content.SharedPreferences p) { String[] n = new String[l.size()]; int k = 0; String antes = ""; for (int i = 0; i < n.length; i++) { Opcion o = l.get(i); k = antes.equals(o.motor + o.pais) ? k + 1 : 1; antes = o.motor + o.pais; n[i] = o.nombre(p, k); } return n; }
    /** Aplica lo elegido y guardado: voz y tono. */
    synchronized void cambia() { calla(); lista_ = false; tts.shutdown(); tts = new TextToSpeech(ctx, this::inicia, pref.getString("motor", MOTORES[0])); }

    synchronized void inicia(int e) {
        if (e != TextToSpeech.SUCCESS) { Log.i("Jadetron", "sin voz del celular: " + e); return; }
        tts.setLanguage(new Locale("es", "US")); Voice mejor = null; int punto = -1; String quiero = pref.getString("voz", "");      // voz instalada en el celular; de preferencia, de hombre y de Latinoamerica
        try {
            for (Voice v : tts.getVoices()) {
                if (!sirve(v)) continue;
                int p = (v.getLocale().getCountry().equals("US") ? 4 : 0) + (v.getName().contains("-esd-") ? 3 : v.getName().contains("-esf-") ? 2 : 0); if (v.getName().equals(quiero)) p = 99; if (p > punto) { punto = p; mejor = v; }
            }
        } catch (RuntimeException x) { Log.i("Jadetron", "voces: " + x); }
        if (mejor != null) tts.setVoice(mejor); Log.i("Jadetron", "voz: " + (mejor == null ? "la de siempre" : mejor.getName())); nombre = mejor == null ? "" : mejor.getName(); tono = pref.getFloat("tono", 0.9f); tts.setPitch(tono); tts.setSpeechRate(1.05f);
        tts.setOnUtteranceProgressListener(new UtteranceProgressListener() {
            @Override public void onStart(String id) { }
            @Override public void onDone(String id) { sal(id, true); }
            @Override public void onError(String id) { sal(id, false); }
            @Override public void onStop(String id, boolean i) { sal(id, false); }
        });
        lista_ = true; while (!antes.isEmpty()) hornea(antes.poll());
    }
    void sal(String id, boolean bien) { Frase f; synchronized (this) { f = enHorno.remove(id); } if (f == null) return; if (bien) lista.add(f); else if (f.f != null) f.f.delete(); }

    synchronized void di(String t) { Frase f = new Frase(); f.texto = t; f.turno = turno; if (lista_) hornea(f); else antes.add(f); }
    /** Marca el final de la respuesta: avisa cuando haya sonado todo. */
    synchronized void fin() { Frase f = new Frase(); f.turno = turno; if (lista_) hornea(f); else antes.add(f); }
    synchronized void calla() { turno++; antes.clear(); enHorno.clear(); if (lista_) tts.stop(); }
    void hornea(Frase f) {
        String id = "f" + n++; enHorno.put(id, f);
        if (f.texto == null) { tts.playSilentUtterance(1, TextToSpeech.QUEUE_ADD, id); return; }
        f.f = new File(ctx.getCacheDir(), id + ".wav"); if (tts.synthesizeToFile(f.texto, new Bundle(), f.f, id) != TextToSpeech.SUCCESS) enHorno.remove(id);
    }
    void termina() { vivo = false; calla(); hilo.interrupt(); tts.shutdown(); }

    void toca() {
        while (vivo) {
            Frase f; try { f = lista.take(); } catch (InterruptedException e) { continue; }
            if (f.turno != turno) { if (f.f != null) f.f.delete(); continue; }
            if (f.texto == null) { sonando = false; aviso.acaba(); continue; }
            try { suena(f); } catch (IOException | RuntimeException e) { Log.i("Jadetron", "sonido: " + e); } finally { f.f.delete(); }
        }
    }
    void suena(Frase f) throws IOException {
        ByteBuffer b = ByteBuffer.wrap(Files.readAllBytes(f.f.toPath())).order(ByteOrder.LITTLE_ENDIAN); int sr = 24000, can = 1, ini = 44, largo = b.capacity() - 44;
        for (int p = 12; p + 8 <= b.capacity(); ) { int id = b.getInt(p), l = b.getInt(p + 4); if (id == 0x20746d66) { can = b.getShort(p + 10); sr = b.getInt(p + 12); } if (id == 0x61746164) { ini = p + 8; largo = l <= 0 || ini + l > b.capacity() ? b.capacity() - ini : l; break; } p += 8 + l + (l & 1); }
        short[] a = new short[largo / 2 / can + sr / 5]; float pico = 1; int m = largo / 2 / can;
        for (int i = 0; i < m; i++) { a[i] = b.getShort(ini + i * 2 * can); pico = Math.max(pico, Math.abs(a[i])); }
        float g = Math.min(3, 30000 / pico); for (int i = 0; i < m; i++) a[i] = (short) (a[i] * g);
        if (!nombre.isEmpty() && !pref.contains("f0_" + nombre)) { float f0 = altura(a, m, sr) / tono; if (f0 > 0) { pref.edit().putFloat("f0_" + nombre, f0).apply(); Log.i("Jadetron", "altura de " + nombre + ": " + Math.round(f0) + " Hz"); } }
        List<Float> go = new ArrayList<>(); float[] boca = boca(a, m, sr, go), golpes = new float[go.size()]; for (int i = 0; i < golpes.length; i++) golpes[i] = go.get(i);
        AudioTrack t = new AudioTrack.Builder().setAudioAttributes(TIPO).setAudioFormat(new AudioFormat.Builder().setEncoding(AudioFormat.ENCODING_PCM_16BIT).setSampleRate(sr).setChannelMask(AudioFormat.CHANNEL_OUT_MONO).build())
            .setTransferMode(AudioTrack.MODE_STATIC).setBufferSizeInBytes(a.length * 2).build();
        try {
            t.write(a, 0, a.length); if (f.turno != turno) return;
            sonando = true; t.play(); AudioTimestamp q = new AudioTimestamp(); boolean dicho = false; long t0 = System.nanoTime(), fin = t0 + (long) ((a.length / (double) sr + 1) * 1e9);
            while (vivo && f.turno == turno && System.nanoTime() < fin && t.getPlaybackHeadPosition() < a.length - sr / 20) {
                long ya = System.nanoTime(); boolean se = t.getTimestamp(q) && q.framePosition > 0;      // cuando suena de verdad, tambien con Bluetooth
                if (!dicho && (se || ya - t0 > 350_000_000L)) { dicho = true; aviso.suena(f.texto, boca, golpes, se ? (q.nanoTime - q.framePosition * 1e9f / sr - ya) / 1e9f : 0, m / (float) sr); }
                try { Thread.sleep(dicho ? 20 : 6); } catch (InterruptedException e) { }
            }
        } finally { t.pause(); t.release(); sonando = false; }
    }

    /** Del sonido a la boca, 60 veces por segundo: el volumen dice cuanto abre; el timbre, si se parece a A, O o E. */
    static float[] boca(short[] a, int m, int sr, List<Float> golpes) {
        int h = sr / 60, N = m / h + 1, n = 1024; float[][] z = new float[N][4]; float[] rms = new float[N], re = new float[n], im = new float[n];
        for (int i = 0; i < N; i++) {
            double e = 0; for (int k = 0; k < n; k++) { int p = i * h + k - n / 2; float x = p >= 0 && p < m ? a[p] / 32768f : 0; e += k >= 256 && k < 768 ? x * x : 0; re[k] = x * (0.5f - 0.5f * (float) Math.cos(2 * Math.PI * k / n)); im[k] = 0; }
            rms[i] = (float) Math.sqrt(e / 512); fft(re, im);
            z[i][0] = zona(re, im, sr, 250, 550); z[i][1] = zona(re, im, sr, 600, 1100); z[i][2] = zona(re, im, sr, 1700, 2900); z[i][3] = zona(re, im, sr, 4000, 9000);
        }
        float[] o = rms.clone(); java.util.Arrays.sort(o); float ref = Math.max(0.02f, o[(int) (N * 0.92f)]); float[] q = new float[N * 3];
        for (int i = 0; i < N; i++) {
            float ab = limita((float) (20 * Math.log10(rms[i] / ref + 1e-6) + 24) / 22); ab *= 1 - 0.75f * limita((z[i][3] - Math.max(z[i][0], z[i][1]) + 1) / 2);      // con s y f casi se cierra
            float abre = limita((z[i][1] - z[i][0] + 1.6f) / 2.4f), claro = limita((z[i][2] - z[i][1] + 2.6f) / 2.6f);
            q[i * 3] = ab * abre * (1 - 0.45f * claro) * 0.95f; q[i * 3 + 1] = ab * (1 - abre) * (1 - claro) * 0.85f; q[i * 3 + 2] = ab * claro * 0.75f;
        }
        float[] s = new float[q.length]; for (int i = 0; i < q.length; i++) { float x = i >= 3 ? q[i - 3] : q[i], y = i + 3 < q.length ? q[i + 3] : q[i]; s[i] = 0.25f * x + 0.5f * q[i] + 0.25f * y; }
        for (int i = 6; i < N - 6; i++) { boolean alto = rms[i] > ref * 0.72f; for (int k = -6; alto && k <= 6; k++) alto = rms[i + k] <= rms[i]; if (alto && (golpes.isEmpty() || i / 60f - golpes.get(golpes.size() - 1) > 0.5f)) golpes.add(i / 60f); }
        return s;
    }
    /** Altura media de la voz en Hz: menos de 140 es de hombre y mas de 185 de mujer; en medio no se sabe. */
    static float altura(short[] a, int m, int sr) {
        List<Float> l = new ArrayList<>(); int n = sr / 25;
        for (int i = 0; i + 2 * n < m; i += n) {
            double e = 1; for (int k = 0; k < n; k++) e += (double) a[i + k] * a[i + k]; if (Math.sqrt(e / n) < 2500) continue;
            double mejor = 0; int cual = 0; for (int d = sr / 320; d < sr / 65; d++) { double c = 0, g = 1; for (int k = 0; k < n; k += 2) { c += (double) a[i + k] * a[i + k + d]; g += (double) a[i + k + d] * a[i + k + d]; } c = 2 * c / Math.sqrt(e * 2 * g); if (c > mejor * 1.08) { mejor = c; cual = d; } }
            if (mejor > 0.75) l.add((float) sr / cual);
        }
        if (l.size() < 6) return 0; java.util.Collections.sort(l); return l.get(l.size() / 2);
    }
    static float limita(float x) { return Math.max(0, Math.min(1, x)); }
    static float zona(float[] re, float[] im, int sr, int f0, int f1) { int i0 = f0 * 1024 / sr, i1 = Math.min(511, f1 * 1024 / sr); float e = 0; for (int i = i0; i <= i1; i++) e += re[i] * re[i] + im[i] * im[i]; return (float) Math.log(e / (i1 - i0 + 1) + 1e-7); }
    static void fft(float[] re, float[] im) {
        int n = re.length;
        for (int i = 1, j = 0; i < n; i++) { int b = n >> 1; for (; (j & b) != 0; b >>= 1) j ^= b; j ^= b; if (i < j) { float x = re[i]; re[i] = re[j]; re[j] = x; x = im[i]; im[i] = im[j]; im[j] = x; } }
        for (int l = 2; l <= n; l <<= 1) for (int k = 0; k < l / 2; k++) {
            float c = (float) Math.cos(-2 * Math.PI * k / l), s = (float) Math.sin(-2 * Math.PI * k / l);
            for (int i = k; i < n; i += l) { int j = i + l / 2; float x = re[j] * c - im[j] * s, y = re[j] * s + im[j] * c; re[j] = re[i] - x; im[j] = im[i] - y; re[i] += x; im[i] += y; }
        }
    }
}
