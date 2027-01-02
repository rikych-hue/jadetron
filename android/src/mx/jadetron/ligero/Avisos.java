package mx.jadetron.ligero;

import android.app.Notification;
import android.app.PendingIntent;
import android.app.RemoteInput;
import android.content.Intent;
import android.os.Bundle;
import android.os.Parcelable;
import android.service.notification.NotificationListenerService;
import android.service.notification.StatusBarNotification;
import android.util.Log;
import java.util.ArrayList;
import java.util.List;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

/** Lee los mensajes que estan en las notificaciones y los responde sin abrir la app. Solo cuando Claude lo consulta; no guarda nada ni mira avisos que no sean mensajes. */
public class Avisos extends NotificationListenerService {
    static Avisos yo; final List<StatusBarNotification> lista = new ArrayList<>();
    static boolean es(String o) { return o.equals("mensajes") || o.equals("responde"); }
    @Override public void onListenerConnected() { yo = this; Log.i("Jadetron", "mensajes: disponible"); }
    @Override public void onListenerDisconnected() { yo = null; }

    static JSONObject orden(String o, String v) throws JSONException {
        Avisos a = yo; if (a == null) return Mando.error("falta permitir que Jadetron lea tus mensajes: en su menú, con el dedo presionado, Permisos, Leer y responder mensajes");
        return o.equals("mensajes") ? a.lee() : a.responde(v);
    }
    static Notification.Action contesta(Notification n) { if (n.actions != null) for (Notification.Action x : n.actions) if (x.getRemoteInputs() != null) for (RemoteInput r : x.getRemoteInputs()) if (r.getAllowFreeFormInput()) return x; return null; }
    /** Codigos de verificacion y claves nunca salen del celular. */
    static String tapa(String t) { return t.matches("(?is).*(c[oó]digo|code|clave|token|nip|pin\\b|otp|verifica|contrase|password).*") ? "(mensaje con código o clave: no se lee)" : t.length() > 500 ? t.substring(0, 500) + "…" : t; }

    JSONObject lee() throws JSONException {
        lista.clear(); JSONArray r = new JSONArray(); StatusBarNotification[] todas = getActiveNotifications();
        if (todas != null) for (StatusBarNotification s : todas) {
            Notification n = s.getNotification(); Bundle e = n.extras; if ((n.flags & Notification.FLAG_GROUP_SUMMARY) != 0 || s.getPackageName().equals(getPackageName()) || s.getPackageName().matches(Control.VEDADAS)) continue;
            Notification.Action x = contesta(n); Parcelable[] m = e.getParcelableArray(Notification.EXTRA_MESSAGES); if (x == null && m == null && !Notification.CATEGORY_MESSAGE.equals(n.category)) continue;
            StringBuilder t = new StringBuilder(); if (m != null) { List<Notification.MessagingStyle.Message> l = Notification.MessagingStyle.Message.getMessagesFromBundleArray(m); for (Notification.MessagingStyle.Message q : l.subList(Math.max(0, l.size() - 6), l.size())) { CharSequence de = q.getSenderPerson() == null ? "tú" : q.getSenderPerson().getName(); t.append(t.length() > 0 ? " | " : "").append(de).append(": ").append(tapa(String.valueOf(q.getText()))); } }
            if (t.length() == 0) t.append(tapa(String.valueOf(e.getCharSequence(Notification.EXTRA_BIG_TEXT, e.getCharSequence(Notification.EXTRA_TEXT, "")))));
            lista.add(s); String app; try { app = getPackageManager().getApplicationLabel(getPackageManager().getApplicationInfo(s.getPackageName(), 0)).toString(); } catch (android.content.pm.PackageManager.NameNotFoundException y) { app = s.getPackageName(); }
            r.put(lista.size() + ". " + app + ", " + e.getCharSequence(Notification.EXTRA_CONVERSATION_TITLE, e.getCharSequence(Notification.EXTRA_TITLE, "")) + ", hace " + Math.max(0, (System.currentTimeMillis() - s.getPostTime()) / 60000) + " min" + (x == null ? " [no se puede responder]" : "") + ": " + t);
        }
        return new JSONObject().put("mensajes", r.length() == 0 ? "no hay mensajes sin leer en las notificaciones" : r);
    }
    /** "N texto": N es el numero de la ultima lista. */
    JSONObject responde(String v) throws JSONException {
        java.util.regex.Matcher q = java.util.regex.Pattern.compile("(?s)(\\d{1,2})\\s+(.+)").matcher(v); if (!q.matches()) return Mando.error("usa el número del mensaje y el texto"); int i = Integer.parseInt(q.group(1)) - 1; if (i < 0 || i >= lista.size()) return Mando.error("ese número no está en la última lista; consulta mensajes otra vez");
        StatusBarNotification s = lista.get(i); Notification.Action x = contesta(s.getNotification()); if (x == null) return Mando.error("esa notificación no permite responder"); Intent t = new Intent(); Bundle b = new Bundle(); for (RemoteInput r : x.getRemoteInputs()) b.putCharSequence(r.getResultKey(), q.group(2)); RemoteInput.addResultsToIntent(x.getRemoteInputs(), t, b);
        try { x.actionIntent.send(this, 0, t); } catch (PendingIntent.CanceledException e) { return Mando.error("esa notificación ya no está activa"); }
        Log.i("Jadetron", "mensajes: respondido"); return new JSONObject().put("listo", "respuesta entregada a la app para " + s.getNotification().extras.getCharSequence(Notification.EXTRA_TITLE, "ese chat"));
    }
}
