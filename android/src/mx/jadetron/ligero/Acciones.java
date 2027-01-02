package mx.jadetron.ligero;

import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ResolveInfo;
import android.hardware.camera2.CameraAccessException;
import android.hardware.camera2.CameraCharacteristics;
import android.hardware.camera2.CameraManager;
import android.media.AudioManager;
import android.net.Uri;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.provider.AlarmClock;
import android.view.KeyEvent;
import java.text.Normalizer;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

/** Lo que Claude puede hacer en el celular cuando la persona se lo pide. Llamar y mandar mensajes solo se dejan listos: el boton final lo toca la persona. */
class Acciones {
    static final String LISTA = " linterna volumen vibra abre apps web pon busca navega alarma temporizador musica llama mensaje copia ";
    static boolean es(String o) { return LISTA.contains(" " + o + " "); }
    static String llano(String t) { return Normalizer.normalize(t, Normalizer.Form.NFD).replaceAll("\\p{M}", "").toLowerCase(Locale.ROOT).trim(); }
    static boolean si(String v) { return llano(v).matches("si|1|on|prende|enciende|prendida|"); }

    /** Devuelve lo que hizo, o lanza IllegalArgumentException con lo que falto. */
    static String haz(Nucleo k, String o, String v) throws CameraAccessException {
        AudioManager a = k.getSystemService(AudioManager.class);
        switch (o) {
            case "linterna": {
                CameraManager m = k.getSystemService(CameraManager.class);
                for (String id : m.getCameraIdList()) { CameraCharacteristics c = m.getCameraCharacteristics(id); if (Boolean.TRUE.equals(c.get(CameraCharacteristics.FLASH_INFO_AVAILABLE)) && c.get(CameraCharacteristics.LENS_FACING) == CameraCharacteristics.LENS_FACING_BACK) { m.setTorchMode(id, si(v)); return si(v) ? "linterna prendida" : "linterna apagada"; } }
                throw new IllegalArgumentException("no tiene linterna");
            }
            case "volumen": {
                int max = a.getStreamMaxVolume(AudioManager.STREAM_MUSIC), ya = a.getStreamVolume(AudioManager.STREAM_MUSIC), n = llano(v).startsWith("sub") ? ya + 2 : llano(v).startsWith("baj") ? ya - 2 : Math.round(Integer.parseInt(v.replaceAll("\\D", "")) * max / 100f);
                n = Math.max(0, Math.min(max, n)); a.setStreamVolume(AudioManager.STREAM_MUSIC, n, 0); return "volumen al " + n * 100 / max + " %";
            }
            case "vibra": k.getSystemService(Vibrator.class).vibrate(VibrationEffect.createWaveform(new long[]{0, 250, 120, 250}, -1)); return "vibró";
            case "musica": {
                String q = llano(v); int t = q.startsWith("sig") && !q.equals("sigue") ? KeyEvent.KEYCODE_MEDIA_NEXT : q.startsWith("ant") ? KeyEvent.KEYCODE_MEDIA_PREVIOUS : q.startsWith("pau") || q.startsWith("par") ? KeyEvent.KEYCODE_MEDIA_PAUSE : KeyEvent.KEYCODE_MEDIA_PLAY;
                k.botones.setActive(false); a.dispatchMediaKeyEvent(new KeyEvent(KeyEvent.ACTION_DOWN, t)); a.dispatchMediaKeyEvent(new KeyEvent(KeyEvent.ACTION_UP, t)); k.h.postDelayed(() -> k.botones.setActive(true), 1500); return "se lo pedí al reproductor";
            }
            case "copia": falta(v, "el texto"); k.getSystemService(ClipboardManager.class).setPrimaryClip(ClipData.newPlainText("Jadetron", v)); return "copiado al portapapeles";
            case "apps": { StringBuilder s = new StringBuilder(); for (ResolveInfo r : apps(k)) s.append(s.length() > 0 ? ", " : "").append(r.loadLabel(k.getPackageManager())); return s.toString(); }
            case "abre": {
                falta(v, "la app"); String q = llano(v); ResolveInfo mejor = null; int p = 0;
                for (ResolveInfo r : apps(k)) { String n = llano(r.loadLabel(k.getPackageManager()).toString()); int x = n.equals(q) ? 4 : n.startsWith(q) ? 3 : n.contains(q) ? 2 : q.contains(n) && n.length() > 3 ? 1 : 0; if (x > p) { p = x; mejor = r; } }
                if (mejor == null) throw new IllegalArgumentException("no encontré esa app"); va(k, k.getPackageManager().getLaunchIntentForPackage(mejor.activityInfo.packageName)); return "abrí " + mejor.loadLabel(k.getPackageManager());
            }
            case "web": falta(v, "la página"); if (!v.matches("(?i)https?://.*")) v = "https://" + v; va(k, new Intent(Intent.ACTION_VIEW, Uri.parse(v))); return "abrí la página";
            case "pon": {      // YouTube Music; si no esta, el reproductor que haya
                falta(v, "qué poner"); Intent i = new Intent(android.provider.MediaStore.INTENT_ACTION_MEDIA_PLAY_FROM_SEARCH).putExtra(android.app.SearchManager.QUERY, v).putExtra(android.provider.MediaStore.EXTRA_MEDIA_FOCUS, "vnd.android.cursor.item/*"); Intent ytm = new Intent(i).setPackage("com.google.android.apps.youtube.music");
                va(k, ytm.resolveActivity(k.getPackageManager()) != null ? ytm : i); return "pedí esa música";
            }
            case "busca": falta(v, "qué buscar"); va(k, mapa(k, "geo:0,0?q=" + Uri.encode(v))); return "lo busqué en el mapa";
            case "navega": falta(v, "el destino"); va(k, mapa(k, "google.navigation:q=" + Uri.encode(v))); return "abrí la ruta";
            case "alarma": {
                java.util.regex.Matcher m = java.util.regex.Pattern.compile("(\\d{1,2}):(\\d{2})\\s*(.*)").matcher(v); if (!m.matches() || Integer.parseInt(m.group(1)) > 23 || Integer.parseInt(m.group(2)) > 59) throw new IllegalArgumentException("usa hora de 24 horas, como 07:30 y un texto");
                va(k, new Intent(AlarmClock.ACTION_SET_ALARM).putExtra(AlarmClock.EXTRA_HOUR, Integer.parseInt(m.group(1))).putExtra(AlarmClock.EXTRA_MINUTES, Integer.parseInt(m.group(2))).putExtra(AlarmClock.EXTRA_MESSAGE, m.group(3)).putExtra(AlarmClock.EXTRA_SKIP_UI, true)); return "pedí la alarma de las " + m.group(1) + ":" + m.group(2);
            }
            case "temporizador": {
                java.util.regex.Matcher m = java.util.regex.Pattern.compile("(\\d+(?:\\.\\d+)?)\\s*(.*)").matcher(v); if (!m.matches()) throw new IllegalArgumentException("faltan los minutos"); int s = Math.round(Float.parseFloat(m.group(1)) * 60); if (s < 1 || s > 86400) throw new IllegalArgumentException("de 1 segundo a 24 horas");
                va(k, new Intent(AlarmClock.ACTION_SET_TIMER).putExtra(AlarmClock.EXTRA_LENGTH, s).putExtra(AlarmClock.EXTRA_MESSAGE, m.group(2)).putExtra(AlarmClock.EXTRA_SKIP_UI, true)); return "pedí el temporizador de " + m.group(1) + " min";
            }
            case "llama": falta(v, "el número"); va(k, new Intent(Intent.ACTION_DIAL, Uri.fromParts("tel", v, null))); return "número puesto en el teléfono; la persona toca llamar";
            case "mensaje": falta(v, "el texto"); va(k, Intent.createChooser(new Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, v), "Mandar con")); return "mensaje listo; la persona elige app y contacto";
        }
        throw new IllegalArgumentException("no sé hacer eso");
    }
    static Intent mapa(Context k, String u) { Intent i = new Intent(Intent.ACTION_VIEW, Uri.parse(u)), g = new Intent(i).setPackage("com.google.android.apps.maps"); return g.resolveActivity(k.getPackageManager()) != null ? g : i; }
    static void falta(String v, String q) { if (v.isEmpty()) throw new IllegalArgumentException("falta " + q); }
    static List<ResolveInfo> apps(Context k) { List<ResolveInfo> l = new ArrayList<>(k.getPackageManager().queryIntentActivities(new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER), 0)); l.sort((x, y) -> x.loadLabel(k.getPackageManager()).toString().compareToIgnoreCase(y.loadLabel(k.getPackageManager()).toString())); return l; }
    static void va(Nucleo k, Intent i) {
        if (!Nucleo.alFrente && !android.provider.Settings.canDrawOverlays(k)) throw new IllegalArgumentException("Jadetron está detrás de otra app; para hacerlo así, la persona debe activar Aparecer encima en el menú de Jadetron (dedo presionado)"); if (i == null) throw new IllegalArgumentException("no se puede abrir");
        Nucleo.hasta = android.os.SystemClock.elapsedRealtime() + 600000; k.h.removeCallbacks(k.cierra); k.h.postDelayed(k.cierra, 601000);      // sigue vivo 10 minutos detras de lo que abrio
        try { k.startActivity(i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); } catch (android.content.ActivityNotFoundException | SecurityException e) { throw new IllegalArgumentException("el celular no tiene con qué abrirlo"); }
    }
}
