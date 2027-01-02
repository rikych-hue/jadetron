package mx.jadetron.ligero;

import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.SharedPreferences;
import android.content.pm.PackageInstaller;
import android.os.BatteryManager;
import android.os.Build;
import android.os.PowerManager;
import android.util.Base64;
import android.util.Log;
import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.util.List;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

/** Ordenes que llegan del servidor por la misma conexion SSH, sin cable ni depuracion. A proposito no hay orden para el microfono; la foto solo sale con la app al frente, avisa y se muestra en la pantalla. */
class Mando {
    static void haz(Nucleo k, JSONObject j) {
        String o = j.optString("orden"), v = j.optString("valor").trim(), id = j.optString("id"); SharedPreferences p = k.getSharedPreferences("jadetron", Context.MODE_PRIVATE); JSONObject r = new JSONObject();
        Log.i("Jadetron", "orden del servidor: " + o);
        try {
            switch (o) {
                case "estado":
                    Intent b = k.registerReceiver(null, new IntentFilter(Intent.ACTION_BATTERY_CHANGED));
                    r.put("version", k.getPackageManager().getPackageInfo(k.getPackageName(), 0).versionName).put("pantalla", Nucleo.alFrente ? "abierto" : "detrás de otra app").put("camino", k.enlace.camino)
                        .put("bateria", b.getIntExtra(BatteryManager.EXTRA_LEVEL, 0) + " %" + (b.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0) != 0 ? ", cargando" : "")).put("temperatura", b.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, 0) / 10f + " °C")
                        .put("calor", k.getSystemService(PowerManager.class).getCurrentThermalStatus() == 0 ? "normal" : "nivel " + k.getSystemService(PowerManager.class).getCurrentThermalStatus())
                        .put("voz", k.voz.nombre).put("tono", p.getFloat("tono", 0.9f)).put("color", p.getInt("skin", 0)).put("haciendo", k.oido.oye ? "escuchando" : k.voz.sonando ? "hablando" : k.espera ? "pensando" : "en espera").put("bluetooth", k.bluetooth() ? "sí" : "no"); break;
                case "di": if (v.isEmpty()) throw new JSONException("falta el texto"); if (k.oido.oye) throw new JSONException("te está escuchando ahora"); k.voz.calla(); k.voz.di(v); k.voz.fin(); r.put("listo", "lo está diciendo"); break;
                case "calla": k.callate(); k.suelta(); r.put("listo", "callado"); break;
                case "color": int c = Math.max(0, Math.min(4, Integer.parseInt(v))); p.edit().putInt("skin", c).apply(); if (Nucleo.cara != null) Nucleo.cara.color(c); r.put("color", c); break;
                case "tono": float t = Math.max(0.6f, Math.min(1.5f, Float.parseFloat(v))); p.edit().putFloat("tono", t).apply(); k.muestra(); r.put("tono", t); break;
                case "voces": case "voz":
                    Voz.opciones(k, l -> voces(k, p, l, o.equals("voz") ? v : null, id)); return;
                case "sensores": Sentidos.mide(k, x -> responde(k, id, x)); return;
                case "gps": Runnable ve = () -> { if (k.checkSelfPermission(android.Manifest.permission.ACCESS_COARSE_LOCATION) != 0) responde(k, id, error("no dio permiso de ubicación")); else Sentidos.gps(k, x -> responde(k, id, x)); };
                    if (k.checkSelfPermission(android.Manifest.permission.ACCESS_COARSE_LOCATION) == 0) ve.run(); else if (Nucleo.cara == null || !Nucleo.cara.ubica(ve)) throw new JSONException("la app debe estar abierta al frente"); return;
                case "foto": if (Nucleo.cara == null || !Nucleo.cara.foto(v.startsWith("f"), (d, e) -> { JSONObject x = new JSONObject(); try { if (d == null) x = error(e); else x.put("foto", Base64.encodeToString(d, Base64.NO_WRAP)); } catch (JSONException y) { } responde(k, id, x); })) throw new JSONException("la app debe estar abierta al frente y con permiso de cámara"); return;
                case "muestra": String im = j.optString("imagen"); new Thread(() -> {
                    byte[] d = Base64.decode(im, Base64.DEFAULT); android.graphics.Bitmap f = android.graphics.BitmapFactory.decodeByteArray(d, 0, d.length);
                    k.h.post(() -> { JSONObject x = new JSONObject(); try { if (f == null) x = error("no es una imagen"); else if (Nucleo.cara == null || !Nucleo.cara.imagen(f)) x = error("la app no está al frente"); else x.put("listo", "se ve en la pantalla"); } catch (JSONException e) { } responde(k, id, x); });
                }).start(); return;
                case "registro": new Thread(() -> responde(k, id, registro())).start(); return;
                case "actualiza": String apk = j.optString("apk"); new Thread(() -> responde(k, id, instala(k, apk))).start(); return;
                default: if (Control.es(o)) { Control.orden(k, o, v, y -> responde(k, id, y)); return; } if (Avisos.es(o)) r = Avisos.orden(o, v); else if (Acciones.es(o)) r.put("listo", Acciones.haz(k, o, v)); else r.put("error", "orden desconocida");
            }
        } catch (NumberFormatException e) { r = error("falta un número válido"); } catch (Exception e) { r = error(e.getMessage()); }
        responde(k, id, r);
    }
    static JSONObject error(String t) { try { return new JSONObject().put("error", "No se pudo: " + t); } catch (JSONException e) { return new JSONObject(); } }
    static void responde(Nucleo k, String id, JSONObject r) { try { k.enlace.manda("respuesta", r.put("id", id)); } catch (JSONException e) { } }

    static void voces(Nucleo k, SharedPreferences p, List<Voz.Opcion> l, String cual, String id) {
        JSONObject r = new JSONObject(); String[] n = Voz.nombres(l, p);
        try {
            if (cual == null) { JSONArray a = new JSONArray(); for (int i = 0; i < n.length; i++) a.put((l.get(i).voz.equals(k.voz.nombre) ? "* " : "  ") + (i + 1) + ". " + n[i] + "  (" + l.get(i).voz + ")"); r.put("voces", a); }
            else { int i = Integer.parseInt(cual) - 1; p.edit().putString("motor", l.get(i).motor).putString("voz", l.get(i).voz).apply(); k.muestra(); r.put("voz", n[i]); }
        } catch (JSONException | RuntimeException e) { r = error("elige un número del 1 al " + n.length); }
        responde(k, id, r);
    }
    static JSONObject registro() {
        try (BufferedReader r = new BufferedReader(new InputStreamReader(Runtime.getRuntime().exec(new String[]{"logcat", "-d", "-v", "time", "-t", "300", "-s", "Jadetron:I", "AndroidRuntime:E"}).getInputStream()))) {
            JSONArray a = new JSONArray(); for (String l; (l = r.readLine()) != null; ) if (!l.contains("llave publica") && !l.contains("skin ") && !l.contains("orbe")) a.put(l); return new JSONObject().put("registro", a);
        } catch (IOException | JSONException e) { return error(e.toString()); }
    }
    /** Android solo acepta una version firmada con la misma clave, y pide confirmacion en la pantalla. */
    static JSONObject instala(Nucleo k, String apk) {
        try {
            if (!k.getPackageManager().canRequestPackageInstalls()) {
                k.h.post(() -> { if (Nucleo.alFrente) k.startActivity(new Intent(android.provider.Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, android.net.Uri.parse("package:" + k.getPackageName())).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); });
                return error("falta permitir en el celular que Jadetron instale sus actualizaciones; abrí ese ajuste, actívalo y repite");
            }
            byte[] b = Base64.decode(apk, Base64.DEFAULT); PackageInstaller i = k.getPackageManager().getPackageInstaller(); PackageInstaller.SessionParams q = new PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL); q.setAppPackageName(k.getPackageName());
            if (Build.VERSION.SDK_INT >= 31) q.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED);
            int n = i.createSession(q);
            try (PackageInstaller.Session s = i.openSession(n)) {
                try (OutputStream o = s.openWrite("base", 0, b.length)) { o.write(b); s.fsync(o); }
                int f = PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= 31 ? PendingIntent.FLAG_MUTABLE : 0);
                s.commit(PendingIntent.getService(k, 2, new Intent(k, Nucleo.class).setAction("instalacion"), f).getIntentSender());
            }
            return new JSONObject().put("listo", "recibida (" + b.length / 1024 + " KB); si el celular lo pide, toca Actualizar");
        } catch (IOException | JSONException | RuntimeException e) { return error(e.toString()); }
    }
    static void resultado(Nucleo k, Intent i) {
        int e = i.getIntExtra(PackageInstaller.EXTRA_STATUS, -99); Log.i("Jadetron", "instalacion: " + e + " " + i.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE));
        if (e == PackageInstaller.STATUS_PENDING_USER_ACTION) { Intent x = i.getParcelableExtra(Intent.EXTRA_INTENT); if (x != null) k.startActivity(x.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); }
    }
}