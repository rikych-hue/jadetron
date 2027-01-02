package mx.jadetron.ligero;

import android.app.ActivityManager;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.graphics.ImageFormat;
import android.hardware.Sensor;
import android.hardware.SensorEvent;
import android.hardware.SensorEventListener;
import android.hardware.SensorManager;
import android.hardware.camera2.*;
import android.media.AudioManager;
import android.media.Image;
import android.media.ImageReader;
import android.net.ConnectivityManager;
import android.net.NetworkCapabilities;
import android.os.*;
import android.util.Log;
import android.util.Size;
import java.nio.ByteBuffer;
import java.util.*;
import org.json.JSONException;
import org.json.JSONObject;

/** Lo que el celular siente y como esta, para que Claude lo consulte. Los sensores se prenden menos de un segundo por consulta. */
class Sentidos {
    interface Listo { void va(JSONObject r); }
    interface Foto { void va(byte[] jpg, String error); }

    static void mide(Nucleo k, Listo fin) {
        SensorManager s = k.getSystemService(SensorManager.class); Map<Integer, float[]> v = new HashMap<>(); float[] mueve = {0};
        SensorEventListener o = new SensorEventListener() {
            @Override public void onSensorChanged(SensorEvent e) { v.put(e.sensor.getType(), e.values.clone()); if (e.sensor.getType() == Sensor.TYPE_LINEAR_ACCELERATION) mueve[0] = Math.max(mueve[0], largo(e.values)); }
            @Override public void onAccuracyChanged(Sensor x, int n) { }
        };
        for (int t : new int[]{Sensor.TYPE_GRAVITY, Sensor.TYPE_LINEAR_ACCELERATION, Sensor.TYPE_GYROSCOPE, Sensor.TYPE_MAGNETIC_FIELD, Sensor.TYPE_ROTATION_VECTOR, Sensor.TYPE_LIGHT, Sensor.TYPE_PRESSURE}) { Sensor x = s.getDefaultSensor(t); if (x != null) s.registerListener(o, x, SensorManager.SENSOR_DELAY_UI, k.h); }
        k.h.postDelayed(() -> { s.unregisterListener(o); JSONObject r = new JSONObject(); try { equipo(k, r); sensores(r, v, mueve[0]); } catch (JSONException | RuntimeException e) { r = Mando.error(e.toString()); } fin.va(r); }, 900);
    }
    static float largo(float[] v) { return (float) Math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]); }
    static String gb(long b) { return String.format(Locale.US, "%.1f GB", b / 1073741824.0); }

    static void equipo(Nucleo k, JSONObject r) throws JSONException {
        r.put("equipo", Build.MANUFACTURER + " " + Build.MODEL + ", Android " + Build.VERSION.RELEASE).put("encendido hace", SystemClock.elapsedRealtime() / 3600000 + " h " + SystemClock.elapsedRealtime() / 60000 % 60 + " min");
        ActivityManager a = k.getSystemService(ActivityManager.class); ActivityManager.MemoryInfo m = new ActivityManager.MemoryInfo(); a.getMemoryInfo(m); r.put("RAM", gb(m.availMem) + " libres de " + gb(m.totalMem) + (m.lowMemory ? ", MUY BAJA" : "") + "; Jadetron usa " + Debug.getPss() / 1024 + " MB");
        StatFs d = new StatFs(Environment.getDataDirectory().getPath()); r.put("almacenamiento", gb(d.getAvailableBytes()) + " libres de " + gb(d.getTotalBytes()));
        Intent b = k.registerReceiver(null, new IntentFilter(Intent.ACTION_BATTERY_CHANGED)); BatteryManager q = k.getSystemService(BatteryManager.class); int c = b.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0); long ma = q.getLongProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_NOW); if (Math.abs(ma) > 20000) ma /= 1000;
        r.put("batería", b.getIntExtra(BatteryManager.EXTRA_LEVEL, 0) + " %, " + (c == 0 ? "sin cargar" : c == BatteryManager.BATTERY_PLUGGED_USB ? "conectada por USB" : c == BatteryManager.BATTERY_PLUGGED_WIRELESS ? "carga inalámbrica" : "conectada al cargador") + ", " + b.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, 0) / 10f + " °C, " + b.getIntExtra(BatteryManager.EXTRA_VOLTAGE, 0) + " mV, " + ma + " mA, salud " + (b.getIntExtra(BatteryManager.EXTRA_HEALTH, 0) == BatteryManager.BATTERY_HEALTH_GOOD ? "buena" : "código " + b.getIntExtra(BatteryManager.EXTRA_HEALTH, 0)));
        PowerManager p = k.getSystemService(PowerManager.class); String[] n = {"normal", "leve", "moderado", "severo", "crítico", "emergencia", "apagado"}; String calor = n[Math.min(6, p.getCurrentThermalStatus())]; if (Build.VERSION.SDK_INT >= 30) { float f = p.getThermalHeadroom(0); if (!Float.isNaN(f)) calor += String.format(Locale.US, ", al %.0f %% del límite en que Android lo frena", f * 100); } r.put("calor", calor).put("ahorro de energía", p.isPowerSaveMode() ? "sí" : "no");
        ConnectivityManager z = k.getSystemService(ConnectivityManager.class); String red = "sin internet"; boolean vpn = false;
        for (android.net.Network w : z.getAllNetworks()) { NetworkCapabilities e = z.getNetworkCapabilities(w); if (e == null) continue; if (e.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) { vpn = true; continue; } if (!e.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)) continue; boolean wifi = e.hasTransport(NetworkCapabilities.TRANSPORT_WIFI); if (!wifi && red.startsWith("Wi-Fi")) continue; int f = e.getSignalStrength(); red = (wifi ? "Wi-Fi" : e.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) ? "datos móviles" : "otra") + (f > -200 && f < 0 ? ", señal " + f + " dBm" : "") + ", bajada estimada " + e.getLinkDownstreamBandwidthKbps() / 1000 + " Mbps"; }
        android.telephony.SignalStrength ss = k.getSystemService(android.telephony.TelephonyManager.class).getSignalStrength(); StringBuilder cel = new StringBuilder();
        if (ss != null) for (android.telephony.CellSignalStrength y : ss.getCellSignalStrengths()) if (y.getDbm() != Integer.MAX_VALUE) { String w = y.getClass().getSimpleName().replace("CellSignalStrength", ""); cel.append(cel.length() > 0 ? "; " : "").append(w.equals("Lte") ? "4G" : w.equals("Nr") ? "5G" : w.equals("Wcdma") ? "3G" : w).append(" ").append(y.getLevel()).append(" de 4 rayas (").append(y.getDbm()).append(" dBm)"); }
        String op = k.getSystemService(android.telephony.TelephonyManager.class).getNetworkOperatorName(); r.put("señal celular", cel.length() == 0 ? "sin señal o sin SIM" : (op.isEmpty() ? "" : op + ", ") + cel);
        r.put("red", red + (vpn ? ", con VPN" : "")).put("bluetooth", k.bluetooth() ? "audio conectado" : "sin audio conectado");
        AudioManager u = k.getSystemService(AudioManager.class); r.put("volumen", u.getStreamVolume(AudioManager.STREAM_MUSIC) + " de " + u.getStreamMaxVolume(AudioManager.STREAM_MUSIC));
        r.put("hora", new java.text.SimpleDateFormat("yyyy-MM-dd HH:mm", Locale.US).format(new Date()) + " " + TimeZone.getDefault().getID());
    }
    static void sensores(JSONObject r, Map<Integer, float[]> v, float mueve) throws JSONException {
        float[] g = v.get(Sensor.TYPE_GRAVITY), x;
        if (g != null) r.put("posición", g[2] > 8.5 ? "acostado boca arriba" : g[2] < -8.5 ? "boca abajo" : (Math.abs(g[0]) > Math.abs(g[1]) ? "horizontal" : g[1] > 0 ? "vertical" : "de cabeza") + ", inclinado " + Math.round(Math.toDegrees(Math.acos(Math.max(-1, Math.min(1, g[2] / 9.81))))) + "° respecto a estar acostado");
        if (v.containsKey(Sensor.TYPE_LINEAR_ACCELERATION)) r.put("movimiento", (mueve < 0.25 ? "quieto" : mueve < 1.5 ? "se mueve un poco" : "se mueve mucho") + String.format(Locale.US, " (%.1f m/s²)", mueve));
        if ((x = v.get(Sensor.TYPE_ROTATION_VECTOR)) != null) { float[] m = new float[9], o = new float[3]; SensorManager.getRotationMatrixFromVector(m, x); SensorManager.getOrientation(m, o); int a = (int) Math.round(Math.toDegrees(o[0]) + 360) % 360; r.put("brújula", a + "°, " + new String[]{"norte", "noreste", "este", "sureste", "sur", "suroeste", "oeste", "noroeste"}[Math.round(a / 45f) % 8] + " (borde de arriba del celular)"); }
        if ((x = v.get(Sensor.TYPE_MAGNETIC_FIELD)) != null) r.put("campo magnético", Math.round(largo(x)) + " µT (lo normal es 25 a 65; más, hay metal o imán cerca)");
        if ((x = v.get(Sensor.TYPE_LIGHT)) != null) r.put("luz", Math.round(x[0]) + " lux, " + (x[0] < 10 ? "oscuro" : x[0] < 100 ? "poca luz" : x[0] < 1000 ? "interior iluminado" : "mucha luz"));
        if ((x = v.get(Sensor.TYPE_PRESSURE)) != null) r.put("presión", String.format(Locale.US, "%.1f hPa, altitud aproximada %d m", x[0], Math.round(SensorManager.getAltitude(SensorManager.PRESSURE_STANDARD_ATMOSPHERE, x[0]))));
    }

    /** Donde esta. Enciende el GPS hasta 12 segundos y lo apaga; sin cielo a la vista usa la red. */
    @SuppressWarnings("MissingPermission") static void gps(Nucleo k, Listo fin) {
        android.location.LocationManager m = k.getSystemService(android.location.LocationManager.class); android.location.Location[] mejor = {null}; boolean[] ya = {false}; List<android.location.LocationListener> l = new ArrayList<>();
        if (!m.isLocationEnabled()) { fin.va(Mando.error("la ubicación del celular está apagada")); return; }
        Runnable da = () -> {
            if (ya[0]) return; ya[0] = true; for (android.location.LocationListener x : l) m.removeUpdates(x); android.location.Location p = mejor[0]; boolean vieja = p == null; if (vieja) for (String q : m.getAllProviders()) { android.location.Location x = m.getLastKnownLocation(q); if (x != null && (p == null || x.getTime() > p.getTime())) p = x; }
            if (p == null) { fin.va(Mando.error("no hubo señal de ubicación")); return; } android.location.Location f = p;
            new Thread(() -> {
                JSONObject r = new JSONObject();
                try {
                    r.put("latitud", f.getLatitude()).put("longitud", f.getLongitude()).put("precisión", Math.round(f.getAccuracy()) + " m, por " + f.getProvider() + (vieja ? ", DATO VIEJO de hace " + (System.currentTimeMillis() - f.getTime()) / 60000 + " min" : "")); if (f.hasAltitude()) r.put("altitud", Math.round(f.getAltitude()) + " m"); if (f.hasSpeed()) r.put("velocidad", Math.round(f.getSpeed() * 3.6f) + " km/h" + (f.hasBearing() && f.getSpeed() > 1 ? ", rumbo " + Math.round(f.getBearing()) + "°" : ""));
                    try { List<android.location.Address> a = new android.location.Geocoder(k, new Locale("es", "MX")).getFromLocation(f.getLatitude(), f.getLongitude(), 1); if (a != null && !a.isEmpty()) r.put("dirección", a.get(0).getAddressLine(0)); } catch (java.io.IOException x) { }
                } catch (JSONException x) { }
                fin.va(r);
            }).start();
        };
        for (String q : new String[]{"gps", "network", "fused"}) if (m.getAllProviders().contains(q)) { android.location.LocationListener x = new android.location.LocationListener() {
            @Override public void onLocationChanged(android.location.Location p) { if (mejor[0] == null || p.getAccuracy() < mejor[0].getAccuracy()) mejor[0] = p; if (p.getAccuracy() <= 20) da.run(); }
            @Override public void onProviderDisabled(String n) { } @Override public void onProviderEnabled(String n) { } @Override public void onStatusChanged(String n, int i, Bundle b) { }
        }; l.add(x); m.requestLocationUpdates(q, 500, 0, x, Looper.getMainLooper()); }
        k.h.postDelayed(da, 12000);
    }
    /** Una foto. Espera a que la camara ajuste luz y enfoque, y la cierra. giro: rotacion de la pantalla. */
    static void foto(Context c, boolean frontal, int giro, Foto fin) {
        HandlerThread t = new HandlerThread("foto"); t.start(); Handler h = new Handler(t.getLooper()); boolean[] ya = {false}; CameraDevice[] cam = {null}; ImageReader[] l = {null};
        Foto una = (b, e) -> { if (ya[0]) return; ya[0] = true; if (cam[0] != null) cam[0].close(); if (l[0] != null) l[0].close(); t.quitSafely(); fin.va(b, e); };
        h.postDelayed(() -> una.va(null, "la cámara no contestó"), 9000);
        h.post(() -> {
            try {
                CameraManager m = c.getSystemService(CameraManager.class); String id = null; for (String i : m.getCameraIdList()) if (id == null && m.getCameraCharacteristics(i).get(CameraCharacteristics.LENS_FACING) == (frontal ? CameraMetadata.LENS_FACING_FRONT : CameraMetadata.LENS_FACING_BACK)) id = i;
                if (id == null) { una.va(null, "no hay esa cámara"); return; }
                CameraCharacteristics q = m.getCameraCharacteristics(id); int s = q.get(CameraCharacteristics.SENSOR_ORIENTATION), grados = ((frontal ? s + giro * 90 : s - giro * 90) + 360) % 360; Size z = null;
                for (Size x : q.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP).getOutputSizes(ImageFormat.JPEG)) if (x.getWidth() <= 2400 && (z == null || (long) x.getWidth() * x.getHeight() > (long) z.getWidth() * z.getHeight())) z = x;
                l[0] = ImageReader.newInstance(z.getWidth(), z.getHeight(), ImageFormat.JPEG, 2); ImageReader previa = ImageReader.newInstance(640, 480, ImageFormat.YUV_420_888, 2); previa.setOnImageAvailableListener(r -> { Image i = r.acquireLatestImage(); if (i != null) i.close(); }, h);
                l[0].setOnImageAvailableListener(r -> { Image i = r.acquireLatestImage(); if (i == null) return; ByteBuffer b = i.getPlanes()[0].getBuffer(); byte[] d = new byte[b.remaining()]; b.get(d); i.close(); una.va(d, null); }, h);
                m.openCamera(id, new CameraDevice.StateCallback() {
                    @Override public void onOpened(CameraDevice d) {
                        cam[0] = d; if (ya[0]) { d.close(); return; }
                        try { d.createCaptureSession(Arrays.asList(l[0].getSurface(), previa.getSurface()), new CameraCaptureSession.StateCallback() {
                            @Override public void onConfigured(CameraCaptureSession s) {
                                try {
                                    CaptureRequest.Builder b = d.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW); b.addTarget(previa.getSurface()); b.set(CaptureRequest.CONTROL_AF_MODE, CameraMetadata.CONTROL_AF_MODE_CONTINUOUS_PICTURE); s.setRepeatingRequest(b.build(), null, h);
                                    h.postDelayed(() -> { if (ya[0]) return; try { CaptureRequest.Builder f = d.createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE); f.addTarget(l[0].getSurface()); f.set(CaptureRequest.CONTROL_AF_MODE, CameraMetadata.CONTROL_AF_MODE_CONTINUOUS_PICTURE); f.set(CaptureRequest.JPEG_ORIENTATION, grados); f.set(CaptureRequest.JPEG_QUALITY, (byte) 88); s.capture(f.build(), null, h); } catch (CameraAccessException | RuntimeException e) { una.va(null, e.toString()); } }, 1300);
                                } catch (CameraAccessException | RuntimeException e) { una.va(null, e.toString()); }
                            }
                            @Override public void onConfigureFailed(CameraCaptureSession s) { una.va(null, "la cámara rechazó la configuración"); }
                        }, h); } catch (CameraAccessException | RuntimeException e) { una.va(null, e.toString()); }
                    }
                    @Override public void onDisconnected(CameraDevice d) { d.close(); una.va(null, "otra app tomó la cámara"); }
                    @Override public void onError(CameraDevice d, int e) { d.close(); una.va(null, "error " + e + " de la cámara"); }
                }, h);
            } catch (CameraAccessException | RuntimeException e) { Log.i("Jadetron", "foto: " + e); una.va(null, e.toString()); }
        });
    }
}
