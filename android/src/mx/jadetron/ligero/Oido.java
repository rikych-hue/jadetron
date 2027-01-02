package mx.jadetron.ligero;

import android.content.Context;
import android.content.Intent;
import android.os.Bundle;
import android.speech.RecognitionListener;
import android.speech.RecognizerIntent;
import android.speech.SpeechRecognizer;
import android.util.Log;
import java.util.ArrayList;

/** Convierte la voz en texto con el reconocimiento del celular. Solo escucha cuando se lo pides. Todo en el hilo principal. */
class Oido implements RecognitionListener {
    interface Aviso { void nivel(float n); void parcial(String t); void listo(String t); void falla(String t); }

    final Context ctx; final Aviso aviso;
    SpeechRecognizer r; boolean oye, sinRed = true; String anotado = "", fijo = "", tramo = "";
    /** El dictado del celular no se detiene solo: termina cuando tu lo mandas; si se te olvida, a los 25 segundos sin texto nuevo cierra el microfono y conserva lo anotado. */
    final android.os.Handler h = new android.os.Handler(android.os.Looper.getMainLooper());
    final Runnable callado = this::acaba, yaNo = () -> { if (oye) entrega(""); };
    void espera(long ms) { h.removeCallbacks(callado); h.postDelayed(callado, ms); }

    Oido(Context c, Aviso a) { ctx = c; aviso = a; }

    void escucha() { escucha(""); }
    /** previo: lo que ya estaba anotado, para seguir agregando. */
    void escucha(String previo) {
        if (!SpeechRecognizer.isRecognitionAvailable(ctx)) { aviso.falla("Este celular no tiene reconocimiento de voz"); return; }
        suelta(); r = SpeechRecognizer.createSpeechRecognizer(ctx); r.setRecognitionListener(this);
        Intent i = new Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE, sinRed ? "es-US" : "es-MX").putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true).putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, sinRed)
            .putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, 1500).putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_POSSIBLY_COMPLETE_SILENCE_LENGTH_MILLIS, 1500);
        oye = true; anotado = fijo = previo; tramo = ""; r.startListening(i); espera(12000);
    }
    void acaba() { h.removeCallbacks(callado); if (r == null || !oye) return; r.stopListening(); h.removeCallbacks(yaNo); h.postDelayed(yaNo, 700); }      // ya termino de hablar: dame lo que oiste
    void suelta() { oye = false; h.removeCallbacks(callado); h.removeCallbacks(yaNo); if (r != null) { r.destroy(); r = null; } }

    static String texto(Bundle b) { ArrayList<String> l = b == null ? null : b.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION); return l == null || l.isEmpty() ? "" : l.get(0).trim(); }

    @Override public void onRmsChanged(float db) { if (oye) aviso.nivel(Math.max(0, Math.min(1, (db + 2) / 12))); }
    @Override public void onPartialResults(Bundle b) { String t = texto(b); if (oye && !t.isEmpty()) anota(t); }
    /** Despues de una pausa el dictado puede empezar de cero: lo anterior se conserva. */
    void anota(String t) {
        if (t.equals(tramo)) return;
        if (!tramo.isEmpty() && t.length() < tramo.length() * 0.6f && !tramo.toLowerCase().startsWith(t.toLowerCase().substring(0, Math.min(4, t.length())))) { fijo = anotado; Log.i("Jadetron", "voz: otro tramo despues de " + fijo.length() + " letras"); }
        tramo = t; anotado = (fijo + " " + t).trim(); aviso.parcial(anotado); espera(25000);
    }
    @Override public void onResults(Bundle b) { if (!oye) return; entrega(texto(b)); }
    /** El reconocimiento sin internet a veces muestra el texto y al final entrega vacio: vale lo que ya se anoto. */
    void entrega(String t) { suelta(); Log.i("Jadetron", "voz: final de " + t.length() + " letras, anotado de " + anotado.length()); if (t.length() < anotado.length()) t = anotado; if (t.isEmpty()) aviso.falla("No te escuché"); else aviso.listo(t); }
    @Override public void onError(int e) {
        if (!oye) return;
        if (!anotado.isEmpty()) { Log.i("Jadetron", "voz: error " + e + " con texto ya anotado"); entrega(""); return; }
        Log.i("Jadetron", "voz: error " + e + (sinRed ? " sin internet" : " con internet")); suelta();
        boolean silencio = e == SpeechRecognizer.ERROR_NO_MATCH || e == SpeechRecognizer.ERROR_SPEECH_TIMEOUT;
        if (!silencio && sinRed && e != SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS) { sinRed = false; escucha(fijo); return; }      // falta el idioma en el celular: usa el servicio en linea
        aviso.falla(silencio ? "No te escuché" : e == SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS ? "Falta el permiso de micrófono" : "No pude reconocer la voz (" + e + ")");
    }
    @Override public void onReadyForSpeech(Bundle b) { }
    @Override public void onBeginningOfSpeech() { }
    @Override public void onBufferReceived(byte[] b) { }
    @Override public void onEndOfSpeech() { }
    @Override public void onEvent(int t, Bundle b) { }
}
