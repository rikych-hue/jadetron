package mx.jadetron.ligero;

import android.content.res.AssetFileDescriptor;
import android.database.Cursor;
import android.net.Uri;
import android.provider.OpenableColumns;
import android.util.Base64;
import android.util.Log;
import java.io.IOException;
import java.io.InputStream;
import java.util.ArrayDeque;
import java.util.List;
import java.util.UUID;
import org.json.JSONException;
import org.json.JSONObject;

/** Manda fotos, videos y archivos al servidor por la misma conexion. Si se corta, sigue donde se quedo. Todo en el hilo principal, menos la lectura. */
class Envio {
    static final long TOPE = 1L << 30; static final int TROZO = 45000;
    static class Arch { String id, nombre; Uri uri; long total; }
    final Nucleo k; final ArrayDeque<Arch> fila = new ArrayDeque<>(); Arch actual; int mandados; volatile int vuelta;

    Envio(Nucleo n) { k = n; }
    boolean activo() { return actual != null || !fila.isEmpty(); }

    void agrega(List<Uri> l) {
        for (Uri u : l) {
            Arch a = new Arch(); a.uri = u; a.id = UUID.randomUUID().toString().replace("-", ""); a.nombre = "archivo"; a.total = -1;
            try (Cursor c = k.getContentResolver().query(u, new String[]{OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE}, null, null, null)) { if (c != null && c.moveToFirst()) { if (c.getString(0) != null) a.nombre = c.getString(0); if (!c.isNull(1)) a.total = c.getLong(1); } } catch (RuntimeException e) { Log.i("Jadetron", "archivo: " + e); }
            try (AssetFileDescriptor d = k.getContentResolver().openAssetFileDescriptor(u, "r")) { if (d != null && d.getLength() > 0) a.total = d.getLength(); } catch (IOException | RuntimeException e) { Log.i("Jadetron", "archivo: " + e); }
            if (a.total <= 0) k.di("No pude leer " + a.nombre, 5000); else if (a.total > TOPE) k.di(a.nombre + " pasa de 1 GB", 5000); else fila.add(a);
        }
        sigue();
    }
    void sigue() { if (actual == null) actual = fila.poll(); if (actual != null) saluda(); }
    /** Pregunta al servidor cuanto tiene ya; tambien al volver la conexion. */
    void saluda() {
        if (actual == null) return; vuelta++; k.di("Mandando " + actual.nombre + "...", 0);
        try { k.enlace.manda("archivo", new JSONObject().put("id", actual.id).put("nombre", actual.nombre).put("total", actual.total)); } catch (JSONException e) { }
    }
    void desde(JSONObject j) {
        Arch a = actual; if (a == null || !a.id.equals(j.optString("id"))) return;
        if (j.has("error")) { k.di(j.optString("error"), 6000); actual = null; sigue(); return; }
        int v = ++vuelta; long ini = j.optLong("desde"); new Thread(() -> manda(a, ini, v), "envio").start();
    }
    void manda(Arch a, long ini, int v) {
        try (InputStream e = k.getContentResolver().openInputStream(a.uri)) {
            for (long s = ini; s > 0; ) { long n = e.skip(s); if (n <= 0) throw new IOException("no pude avanzar"); s -= n; }
            byte[] b = new byte[TROZO]; long p = ini; int dicho = -1;
            while (v == vuelta && p < a.total) {
                int n = 0; while (n < TROZO) { int x = e.read(b, n, TROZO - n); if (x < 0) break; n += x; } if (n == 0) throw new IOException("termino antes");
                if (!k.enlace.mandaYa("archivo", new JSONObject().put("id", a.id).put("nombre", a.nombre).put("total", a.total).put("desde", p).put("datos", Base64.encodeToString(b, 0, n, Base64.NO_WRAP)))) return;      // sin conexion: al volver se retoma
                p += n; int por = (int) (p * 100 / a.total); if (por / 5 != dicho) { dicho = por / 5; k.h.post(() -> { if (!k.oido.oye && k.porMandar == null) k.di("Mandando " + a.nombre + "  " + por + " %", 0); }); }
            }
        } catch (IOException | JSONException | RuntimeException x) { Log.i("Jadetron", "envio: " + x); k.h.post(() -> { if (actual == a && v == vuelta) { k.di("No pude mandar " + a.nombre, 5000); actual = null; sigue(); } }); }
    }
    void listo(JSONObject j) {
        if (actual == null || !actual.id.equals(j.optString("id"))) return; Log.i("Jadetron", "archivo entregado: " + actual.total / 1024 + " KB"); actual = null; mandados++; vuelta++;
        if (!fila.isEmpty()) { sigue(); return; }
        int n = mandados; mandados = 0; k.h.removeCallbacks(k.cierra); k.h.postDelayed(k.cierra, 2000);
        if (!k.oido.oye && k.porMandar == null) { k.voz.di(n == 1 ? "Ya lo tengo. ¿Qué hago con él?" : "Ya tengo los " + n + ". ¿Qué hago con ellos?"); k.voz.fin(); }
    }
}
