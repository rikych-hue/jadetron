package mx.jadetron.ligero;

import android.accessibilityservice.AccessibilityService;
import android.accessibilityservice.GestureDescription;
import android.app.KeyguardManager;
import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.Path;
import android.graphics.PixelFormat;
import android.graphics.Rect;
import android.graphics.drawable.GradientDrawable;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.util.Base64;
import android.util.Log;
import android.view.Gravity;
import android.view.WindowManager;
import android.view.accessibility.AccessibilityEvent;
import android.view.accessibility.AccessibilityNodeInfo;
import android.widget.LinearLayout;
import android.widget.TextView;
import java.io.ByteArrayOutputStream;
import java.util.ArrayList;
import java.util.List;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

/** Claude ve y maneja la pantalla, solo despues de que la persona toca Permitir. Siempre se ve el boton Detener; se apaga a los 10 minutos sin uso o a los 30 en total. */
public class Control extends AccessibilityService {
    static final String LISTA = " pantalla captura toca escribe desliza atras inicio suelta ";
    /** Aqui no entra nunca: dinero, contrasenas, ajustes, permisos e instaladores. */
    static final String VEDADAS = ".*(settings|packageinstaller|permissioncontroller|vending|banc|bank|bbva|banorte|santander|hsbc|citi|azteca|nubank|com\\.nu\\.|mercadopago|paypal|wallet|walletnfcrel|spay|samsungpass|authenticator|password|bitwarden|lastpass|keepass|1password|okta|binance|bitso|coinbase|knox).*";
    static Control yo; final Handler h = new Handler(Looper.getMainLooper()); final List<AccessibilityNodeInfo> cosas = new ArrayList<>(); LinearLayout barra, pregunta; TextView mic; long inicio, uso; boolean permitido; Runnable alPermitir, alNegar;
    final Runnable vigila = new Runnable() { @Override public void run() { if (!permitido) return; long t = SystemClock.elapsedRealtime(); if (t - uso > 600000 || t - inicio > 1800000) { suelta(); return; } if (mic != null) mic.setText(Nucleo.vivo == null ? "—" : Nucleo.vivo.oido.oye || Nucleo.vivo.porMandar != null ? "Mandar" : "Hablar"); h.postDelayed(this, 700); } };

    static boolean es(String o) { return LISTA.contains(" " + o + " "); }
    @Override protected void onServiceConnected() { yo = this; Log.i("Jadetron", "control: disponible"); }
    @Override public boolean onUnbind(android.content.Intent i) { suelta(); yo = null; return false; }
    @Override public void onAccessibilityEvent(AccessibilityEvent e) { }
    @Override public void onInterrupt() { }

    interface Fin { void va(JSONObject r); }
    static void orden(Nucleo k, String o, String v, Fin f) {
        Control c = yo; if (c == null) { f.va(Mando.error("falta activar Jadetron en Ajustes, Accesibilidad; se abre desde su menú con el dedo presionado, opción Ver y manejar la pantalla")); return; }
        if (o.equals("suelta")) { c.suelta(); f.va(c.bien("solté el control")); return; }
        if (c.getSystemService(KeyguardManager.class).isKeyguardLocked()) { f.va(Mando.error("el celular está bloqueado")); return; }
        Nucleo.hasta = SystemClock.elapsedRealtime() + 600000; k.h.removeCallbacks(k.cierra); k.h.postDelayed(k.cierra, 601000);
        Runnable ya = () -> { c.uso = SystemClock.elapsedRealtime(); try { c.haz(o, v, f); } catch (JSONException | RuntimeException e) { f.va(Mando.error(e.getMessage())); } };
        if (c.permitido) ya.run(); else if (c.pregunta != null) f.va(Mando.error("sigue esperando que toque Permitir en la pantalla")); else { c.alPermitir = ya; c.alNegar = () -> f.va(Mando.error("la persona no dio permiso de manejar la pantalla")); c.pide(); }
    }
    JSONObject bien(String t) { try { return new JSONObject().put("listo", t); } catch (JSONException e) { return new JSONObject(); } }

    TextView boton(String t, int color, Runnable r) { TextView b = new TextView(this); b.setText(t); b.setTextColor(0xFFFFFFFF); b.setTextSize(15); int p = (int) (10 * getResources().getDisplayMetrics().density); b.setPadding(2 * p, p, 2 * p, p); GradientDrawable f = new GradientDrawable(); f.setColor(color); f.setCornerRadius(3 * p); b.setBackground(f); LinearLayout.LayoutParams l = new LinearLayout.LayoutParams(-2, -2); l.setMargins(p / 2, p / 2, p / 2, p / 2); b.setLayoutParams(l); b.setOnClickListener(v -> r.run()); return b; }
    WindowManager.LayoutParams lugar(int donde) { WindowManager.LayoutParams l = new WindowManager.LayoutParams(-2, -2, WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY, WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE | WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL, PixelFormat.TRANSLUCENT); l.gravity = donde; return l; }
    void pide() {
        pregunta = new LinearLayout(this); pregunta.setOrientation(LinearLayout.VERTICAL); pregunta.setGravity(Gravity.CENTER); int p = (int) (16 * getResources().getDisplayMetrics().density); pregunta.setPadding(p, p, p, p); GradientDrawable f = new GradientDrawable(); f.setColor(0xF2182028); f.setCornerRadius(p); f.setStroke(p / 8, 0xFF12D98A); pregunta.setBackground(f);
        TextView t = new TextView(this); t.setText("Jadetron quiere ver y manejar tu pantalla.\nLo que se vea llega a tu Claude. Puedes detenerlo cuando quieras."); t.setTextColor(0xFFFFFFFF); t.setTextSize(16); t.setGravity(Gravity.CENTER); pregunta.addView(t); LinearLayout b = new LinearLayout(this); pregunta.addView(b);
        b.addView(boton("No", 0xFF5A3038, () -> responde(false))); b.addView(boton("Permitir", 0xFF0E8F5C, () -> responde(true))); getSystemService(WindowManager.class).addView(pregunta, lugar(Gravity.CENTER)); h.postDelayed(caduca, 40000);
    }
    final Runnable caduca = () -> responde(false);
    void responde(boolean si) {
        h.removeCallbacks(caduca); if (pregunta != null) { getSystemService(WindowManager.class).removeView(pregunta); pregunta = null; } Runnable s = alPermitir, n = alNegar; alPermitir = alNegar = null; if (!si) { if (n != null) n.run(); return; }
        permitido = true; inicio = uso = SystemClock.elapsedRealtime(); Log.i("Jadetron", "control: permitido"); barra = new LinearLayout(this); mic = boton("Hablar", 0xE60E8F5C, () -> { Nucleo k = Nucleo.vivo; if (k == null) return; uso = SystemClock.elapsedRealtime(); if (!k.doble()) k.toque(); }); barra.addView(mic); barra.addView(boton("Detener", 0xE6A02838, this::suelta));
        getSystemService(WindowManager.class).addView(barra, lugar(Gravity.TOP | Gravity.CENTER_HORIZONTAL)); h.post(vigila); if (s != null) h.postDelayed(s, 500);
    }
    void suelta() { h.removeCallbacks(vigila); if (permitido) Log.i("Jadetron", "control: terminado"); permitido = false; cosas.clear(); if (barra != null) { getSystemService(WindowManager.class).removeView(barra); barra = null; mic = null; } if (pregunta != null) responde(false); }

    void haz(String o, String v, Fin f) throws JSONException {
        if (o.equals("atras") || o.equals("inicio")) { performGlobalAction(o.equals("atras") ? GLOBAL_ACTION_BACK : GLOBAL_ACTION_HOME); luego(f); return; }
        AccessibilityNodeInfo r = getRootInActiveWindow(); if (r == null) { f.va(Mando.error("no alcanzo a leer esta pantalla; prueba captura")); return; } String app = String.valueOf(r.getPackageName());
        if (app.toLowerCase().matches(VEDADAS)) { f.va(Mando.error("esa app está vedada por seguridad: " + app)); return; }
        switch (o) {
            case "pantalla": f.va(lee(r)); return;
            case "captura": {
                if (Build.VERSION.SDK_INT < 30) { f.va(Mando.error("necesita Android 11")); return; }
                takeScreenshot(0, getMainExecutor(), new TakeScreenshotCallback() {
                    @Override public void onSuccess(ScreenshotResult s) { Bitmap d = Bitmap.wrapHardwareBuffer(s.getHardwareBuffer(), s.getColorSpace()), b = d.copy(Bitmap.Config.ARGB_8888, false); s.getHardwareBuffer().close(); new Thread(() -> { ByteArrayOutputStream x = new ByteArrayOutputStream(); b.compress(Bitmap.CompressFormat.JPEG, 80, x); JSONObject j; try { j = new JSONObject().put("foto", Base64.encodeToString(x.toByteArray(), Base64.NO_WRAP)); } catch (JSONException e) { j = Mando.error("captura"); } f.va(j); }).start(); }
                    @Override public void onFailure(int e) { f.va(Mando.error("no se pudo capturar, código " + e)); }
                }); return;
            }
            case "toca": {
                AccessibilityNodeInfo n = halla(v, r); if (n == null) { f.va(Mando.error("no encuentro eso; pide pantalla otra vez")); return; }
                AccessibilityNodeInfo c = n; while (c != null && !c.isClickable()) c = c.getParent(); if (c == null || !c.performAction(AccessibilityNodeInfo.ACTION_CLICK)) { Rect q = new Rect(); n.getBoundsInScreen(q); gesto(q.centerX(), q.centerY(), q.centerX(), q.centerY(), 60); } luego(f); return;
            }
            case "escribe": {
                AccessibilityNodeInfo n = r.findFocus(AccessibilityNodeInfo.FOCUS_INPUT); if (n == null || !n.isEditable()) n = editable(r); if (n == null) { f.va(Mando.error("no hay dónde escribir; toca primero el campo")); return; } if (n.isPassword()) { f.va(Mando.error("no escribo contraseñas")); return; }
                Bundle b = new Bundle(); b.putCharSequence(AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE, v); if (!n.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, b)) { f.va(Mando.error("el campo no aceptó el texto")); return; } luego(f); return;
            }
            case "desliza": { Rect q = new Rect(); r.getBoundsInScreen(q); int x = q.centerX(), a = q.top + q.height() * 3 / 4, z = q.top + q.height() / 4; if (Acciones.llano(v).startsWith("arr")) gesto(x, z, x, a, 300); else gesto(x, a, x, z, 300); luego(f); return; }      // abajo: enseña lo que sigue
        }
    }
    /** Tras tocar algo, espera a que la pantalla cambie y devuelve lo que quedo a la vista. */
    void luego(Fin f) { h.postDelayed(() -> { AccessibilityNodeInfo r = getRootInActiveWindow(); try { f.va(r == null ? bien("hecho") : String.valueOf(r.getPackageName()).toLowerCase().matches(VEDADAS) ? bien("hecho; ahora hay una app vedada en pantalla") : lee(r)); } catch (JSONException e) { f.va(bien("hecho")); } }, 1100); }
    void gesto(int x, int y, int x2, int y2, int ms) { Path p = new Path(); p.moveTo(Math.max(0, x), Math.max(0, y)); if (x != x2 || y != y2) p.lineTo(x2, y2); dispatchGesture(new GestureDescription.Builder().addStroke(new GestureDescription.StrokeDescription(p, 0, ms)).build(), null, null); }
    AccessibilityNodeInfo editable(AccessibilityNodeInfo n) { if (n == null) return null; if (n.isEditable() && n.isVisibleToUser()) return n; for (int i = 0; i < n.getChildCount(); i++) { AccessibilityNodeInfo x = editable(n.getChild(i)); if (x != null) return x; } return null; }
    static String nombre(AccessibilityNodeInfo n) { CharSequence t = n.isPassword() ? "(contraseña)" : n.getText(); if (t == null || t.length() == 0) t = n.getContentDescription(); if ((t == null || t.length() == 0) && n.isEditable()) t = n.getHintText(); return t == null ? "" : t.toString().replaceAll("\\s+", " ").trim(); }
    AccessibilityNodeInfo halla(String v, AccessibilityNodeInfo r) throws JSONException {
        if (v.matches("\\d{1,3}")) { int i = Integer.parseInt(v) - 1; return i >= 0 && i < cosas.size() && cosas.get(i).refresh() ? cosas.get(i) : null; }
        lee(r); String q = Acciones.llano(v); AccessibilityNodeInfo parte = null; if (q.isEmpty()) return null; for (AccessibilityNodeInfo n : cosas) { String t = Acciones.llano(nombre(n)); if (t.equals(q)) return n; if (parte == null && t.contains(q)) parte = n; } return parte;
    }
    JSONObject lee(AccessibilityNodeInfo r) throws JSONException { cosas.clear(); JSONArray a = new JSONArray(); junta(r, a, false); return new JSONObject().put("app", r.getPackageName()).put("en pantalla", a); }
    void junta(AccessibilityNodeInfo n, JSONArray a, boolean dentro) {
        if (n == null || !n.isVisibleToUser() || cosas.size() >= 150) return; String t = nombre(n); boolean toca = n.isClickable();
        if (!t.isEmpty() || n.isEditable()) { cosas.add(n); String l = cosas.size() + ". " + (t.length() > 400 ? t.substring(0, 400) + "…" : t); if (n.isEditable()) l += " [se escribe]"; else if (toca || dentro) l += " [se toca]"; if (n.isChecked() || n.isSelected()) l += " [marcado]"; a.put(l); }
        for (int i = 0; i < n.getChildCount(); i++) junta(n.getChild(i), a, dentro || toca);
    }
}
