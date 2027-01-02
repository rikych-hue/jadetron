package mx.jadetron.ligero;

import android.Manifest;
import android.app.Activity;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.res.Configuration;
import android.os.Handler;
import android.os.Looper;
import android.os.PowerManager;
import android.os.SystemClock;
import android.view.Choreographer;
import android.view.Gravity;
import android.widget.FrameLayout;
import android.widget.TextView;
import android.content.SharedPreferences;
import android.opengl.GLES30;
import android.opengl.GLSurfaceView;
import android.opengl.Matrix;
import android.os.Bundle;
import android.util.Log;
import android.view.GestureDetector;
import android.view.MotionEvent;
import android.view.View;
import android.view.WindowManager;
import java.io.ByteArrayOutputStream;
import java.io.DataInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.util.Random;
import javax.microedition.khronos.egl.EGLConfig;
import javax.microedition.khronos.opengles.GL10;

/** Jadetron ligero: el personaje, trazado en lineas, vive en el celular y piensa en tu servidor. Toca y háblale; dos toques cambian el color. */
public class Principal extends Activity {
    GLSurfaceView vista;
    Motor motor;

    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        getWindow().getAttributes().layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES;
        SharedPreferences pref = getSharedPreferences("jadetron", MODE_PRIVATE);
        motor = new Motor(); motor.skin = getIntent().getIntExtra("skin", pref.getInt("skin", 0));
        vista = new GLSurfaceView(this); vista.setEGLContextClientVersion(3); vista.setEGLConfigChooser(8, 8, 8, 0, 0, 0);
        vista.setPreserveEGLContextOnPause(true); vista.setRenderer(motor); vista.setRenderMode(GLSurfaceView.RENDERMODE_WHEN_DIRTY); pon();
        GestureDetector gd = new GestureDetector(this, new GestureDetector.SimpleOnGestureListener() {
            @Override public boolean onSingleTapConfirmed(MotionEvent e) {
                boolean libre = Nucleo.vivo == null || !Nucleo.vivo.oido.oye && Nucleo.vivo.porMandar == null; int z = motor.skin == 4 ? ahorro.zona(e.getX(), e.getY()) : motor.zona(e.getX(), e.getY());
                if (libre && z == 1) { motor.pulso = true; manda(); } else if (libre && z == 2) { elige((motor.skin + 1) % 4); } else toque();
                return true; }
            @Override public void onLongPress(MotionEvent e) { motor.toca = false; menu(); }
            @Override public boolean onDoubleTap(MotionEvent e) { if (Nucleo.vivo != null && Nucleo.vivo.doble()) return true; return true; }
        });
        tacto = (v, e) -> {
            gd.onTouchEvent(e);
            motor.dedoX = e.getX() / v.getWidth() * 2 - 1; motor.dedoY = e.getY() / v.getHeight() * 2 - 1;
            int a = e.getActionMasked();
            if (a == MotionEvent.ACTION_DOWN) { motor.toca = true; motor.pulso = true; }
            if (a == MotionEvent.ACTION_UP || a == MotionEvent.ACTION_CANCEL) motor.toca = false;
            return true;
        }; vista.setOnTouchListener(tacto); ahorro.setOnTouchListener(tacto);
    }

    @Override public void onWindowFocusChanged(boolean f) {
        if (f) vista.setSystemUiVisibility(View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
            | View.SYSTEM_UI_FLAG_LAYOUT_STABLE | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION);
    }
    // ---- hablar con Jadetron: el trabajo lo hace Nucleo; aqui solo se ve
    TextView letrero; Ahorro ahorro; Holograma holo; View.OnTouchListener tacto; Ojos ojos; boolean pedido, arriba; Runnable alUbicar;
    final Handler h = new Handler(Looper.getMainLooper());
    final Runnable borra = () -> letrero.setText("");
    final Nucleo.Cara cara = new Nucleo.Cara() {
        @Override public void di(String t, long d) { h.removeCallbacks(borra); letrero.setText(t); if (d > 0) h.postDelayed(borra, d); }
        @Override public void nivel(float n) { motor.nivel = n; }
        @Override public void oye(boolean si) { motor.oye = si; motor.nivel = 0; ahorro.ya(); }
        @Override public void habla(float[] b, float[] g, float espera, boolean pregunta) { motor.habla(b, g, 1, espera, pregunta); ahorro.ya(); }
        @Override public void calla() { motor.calla(); }
        @Override public void color(int c) { traje(c); }
        @Override public boolean ubica(Runnable f) { if (!arriba) return false; if (permiso(Manifest.permission.ACCESS_COARSE_LOCATION)) f.run(); else { alUbicar = f; Nucleo.eligiendo = true; requestPermissions(new String[]{Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION}, 8); } return true; }
        @Override public boolean foto(boolean frontal, Sentidos.Foto f) {
            if (!arriba || !permiso(Manifest.permission.CAMERA)) return false; di(frontal ? "Tomando foto con la cámara de enfrente..." : "Tomando foto con la cámara de atrás...", 6000); ojos.cierra();
            h.postDelayed(() -> Sentidos.foto(Principal.this, frontal, getWindowManager().getDefaultDisplay().getRotation(), (d, e) -> h.post(() -> {
                f.va(d, e); borra.run(); if (!arriba) return; if (motor.skin != 4) ojos.abre(); if (d == null) return;
                try { imagen(android.graphics.ImageDecoder.decodeBitmap(android.graphics.ImageDecoder.createSource(java.nio.ByteBuffer.wrap(d)), (q, i, o) -> q.setTargetSampleSize(2))); } catch (java.io.IOException x) { }
            })), 500); return true;
        }
        @Override public boolean imagen(android.graphics.Bitmap b) {
            if (!arriba) return false; boolean a = motor.skin == 4; float w = vista.getWidth(), t = vista.getHeight();
            holo.pon(b, a ? ahorro.cx() : Math.max(0, Math.min(1, motor.gemaX)) * w, a ? ahorro.cy() - 35 * ahorro.u() : (1 - Math.max(0, Math.min(1, motor.gemaY))) * t); motor.pulso = true; return true;
        }
    };

    void pon() {
        FrameLayout m = new FrameLayout(this); m.addView(vista); ahorro = new Ahorro(this, motor); ahorro.setVisibility(View.GONE); m.addView(ahorro); holo = new Holograma(this); m.addView(holo); int p = (int) (12 * getResources().getDisplayMetrics().density);
        letrero = new TextView(this); letrero.setTextColor(0xFFFFE08A); letrero.setTextSize(16); letrero.setGravity(Gravity.CENTER); letrero.setPadding(2 * p, p, 2 * p, 2 * p); letrero.setMaxLines(4); letrero.setShadowLayer(8, 0, 0, 0xFF000000);
        m.addView(letrero, new FrameLayout.LayoutParams(-1, -2, Gravity.BOTTOM)); TextView boton = new TextView(this); boton.setText("\u25D0"); boton.setTextSize(20); boton.setTextColor(0x66FFFFFF); boton.setGravity(Gravity.CENTER); boton.setContentDescription("Trajes"); boton.setOnClickListener(v -> trajes()); FrameLayout.LayoutParams lb = new FrameLayout.LayoutParams(4 * p, 4 * p, Gravity.TOP | Gravity.START); lb.setMargins(p, p, 0, 0); m.addView(boton, lb); setContentView(m); setVolumeControlStream(android.media.AudioManager.STREAM_MUSIC);
        guardaRescate();
        ojos = new Ojos(this, (x, y) -> { motor.caraX = x; motor.caraY = y; motor.caraT = SystemClock.elapsedRealtime(); });
    }
    @Override public void onRequestPermissionsResult(int q, String[] p, int[] r) { super.onRequestPermissionsResult(q, p, r); if (q != 8) return; Nucleo.eligiendo = false; Runnable f = alUbicar; alUbicar = null; if (f != null) f.run(); }
    @Override public void onBackPressed() { if (holo.abierto()) holo.quita(); else super.onBackPressed(); }
    static final String[] TRAJES = {"Amarillo", "Verde y rojo", "Azteca", "Plateado", "Ahorro de pila"};
    void elige(int n) { motor.pulso = true; traje(n); getSharedPreferences("jadetron", 0).edit().putInt("skin", n).apply(); cara.di(TRAJES[n], 1500); }
    /** El boton de la esquina. El ahorro de pila solo se pone desde aqui. */
    void trajes() { new android.app.AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Dialog_Alert).setTitle("Trajes").setSingleChoiceItems(TRAJES, motor.skin, (d, i) -> { d.dismiss(); elige(i); }).show(); }
    /** La galeria de Samsung si esta; si no, el selector de Android. Las dos dejan elegir varios. */
    Intent galeria() {
        Intent i = new Intent(Intent.ACTION_GET_CONTENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*").putExtra(Intent.EXTRA_MIME_TYPES, new String[]{"image/*", "video/*"}), s = new Intent(i).setPackage("com.sec.android.gallery3d"); return s.resolveActivity(getPackageManager()) != null ? s : i;
    }
    /** La gema: fotos, videos o archivos para Claude. */
    void manda() {
        if (Nucleo.vivo == null) return;
        new android.app.AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Dialog_Alert).setTitle("Mandar a Jadetron").setItems(new String[]{"Fotos y videos", "Archivos"}, (d, i) -> {
            Intent x = i == 0 ? galeria() : new Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*");
            try { Nucleo.eligiendo = true; startActivityForResult(x.putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true), 7); } catch (RuntimeException e) { Nucleo.eligiendo = false; cara.di("No pude abrir tus archivos", 4000); }
        }).show();
    }
    @Override protected void onActivityResult(int q, int r, Intent d) {
        super.onActivityResult(q, r, d); if (q != 7) return; Nucleo.eligiendo = false; if (r != RESULT_OK || d == null || Nucleo.vivo == null) return;
        java.util.List<android.net.Uri> l = new java.util.ArrayList<>(); if (d.getClipData() != null) for (int i = 0; i < d.getClipData().getItemCount(); i++) l.add(d.getClipData().getItemAt(i).getUri()); else if (d.getData() != null) l.add(d.getData());
        Nucleo.vivo.envio.agrega(l);
    }
    /** Dedo presionado: voces o guia de rescate. */
    void menu() {
        if (Nucleo.vivo != null && Nucleo.vivo.oido.oye) return;
        new android.app.AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Dialog_Alert).setTitle("Jadetron").setItems(new String[]{"Elegir voz", "Permisos", "Guía de rescate"}, (d, i) -> { if (i == 0) voces(); else if (i == 1) permisos(); else rescate(); }).show();
    }
    /** Cada permiso se activa en Ajustes de Android; aqui solo se abre la pagina. */
    void permisos() {
        boolean a = android.provider.Settings.canDrawOverlays(this); String[] t = {(Avisos.yo != null ? "✓ " : "") + "Leer y responder mensajes", (Control.yo != null ? "✓ " : "") + "Ver y manejar la pantalla", (a ? "✓ " : "") + "Aparecer encima (para el carro)", "Hacerlo mi asistente del celular"};
        new android.app.AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Dialog_Alert).setTitle("Permisos").setItems(t, (d, i) -> {
            Intent x = i == 0 ? new Intent(android.provider.Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS) : i == 1 ? new Intent(android.provider.Settings.ACTION_ACCESSIBILITY_SETTINGS) : i == 2 ? new Intent(android.provider.Settings.ACTION_MANAGE_OVERLAY_PERMISSION, android.net.Uri.parse("package:" + getPackageName())) : new Intent(android.provider.Settings.ACTION_VOICE_INPUT_SETTINGS);
            try { startActivity(x); } catch (RuntimeException e) { cara.di("No pude abrir ese ajuste", 4000); }
        }).show();
    }
    void rescate() {
        try { new android.app.AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Dialog_Alert).setTitle("Guía de rescate").setMessage(motor.texto("RESCATE.md").replace("**", "").replace("`", "").replaceAll("(?m)^#+ ", "")).setPositiveButton("Listo", null).show(); } catch (IOException e) { cara.di("No pude abrir la guía", 4000); }
    }
    /** Copia de la guia fuera de la app: se puede leer con el cable aunque Jadetron no abra. */
    void guardaRescate() {
        new Thread(() -> { try { java.io.File d = getExternalFilesDir(null); if (d != null) java.nio.file.Files.write(new java.io.File(d, "RESCATE.md").toPath(), motor.bytes("RESCATE.md")); } catch (IOException e) { Log.i("Jadetron", "rescate: " + e); } }).start();
    }
    /** Menu de voces. Cada una suena al tocarla y queda guardada. */
    void voces() {
        if (Nucleo.vivo == null || Nucleo.vivo.oido.oye) return; SharedPreferences pref = getSharedPreferences("jadetron", MODE_PRIVATE); cara.di("Buscando voces...", 4000);
        Voz.opciones(this, l -> {
            if (!arriba || Nucleo.vivo == null) return; cara.di("", 0); if (l.isEmpty()) { cara.di("No hay voces en español instaladas", 4000); return; }
            String[] n = Voz.nombres(l, pref); int ya = -1; for (int i = 0; i < n.length; i++) if (l.get(i).voz.equals(Nucleo.vivo.voz.nombre)) ya = i;
            android.app.AlertDialog d = new android.app.AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Dialog_Alert).setTitle("Voz de Jadetron")
                .setSingleChoiceItems(n, ya, (x, i) -> { pref.edit().putString("motor", l.get(i).motor).putString("voz", l.get(i).voz).apply(); if (Nucleo.vivo != null) Nucleo.vivo.muestra(); })
                .setPositiveButton("Listo", null).setNeutralButton(tono(pref), null).setNegativeButton("Más voces", (x, i) -> { try { startActivity(new Intent("com.android.settings.TTS_SETTINGS")); } catch (RuntimeException e) { cara.di("Búscalas en Ajustes, Texto a voz", 4000); } }).create();
            d.show(); android.widget.Button b = d.getButton(android.app.AlertDialog.BUTTON_NEUTRAL);
            b.setOnClickListener(v -> { float t = pref.getFloat("tono", 0.9f); pref.edit().putFloat("tono", t < 0.85f ? 0.9f : t < 0.95f ? 1f : t < 1.05f ? 1.15f : 0.8f).apply(); b.setText(tono(pref)); if (Nucleo.vivo != null) Nucleo.vivo.muestra(); });
        });
    }
    static String tono(SharedPreferences p) { float t = p.getFloat("tono", 0.9f); return "Tono: " + (t < 0.85f ? "muy grave" : t < 0.95f ? "grave" : t < 1.05f ? "normal" : "agudo"); }
    /** Pone un traje. El 4 es ahorro de pila: sin 3D, sin camara y con poco brillo. */
    void traje(int n) {
        motor.skin = n; boolean a = n == 4; if (!arriba) return; ahorro.pon(a); vista.setVisibility(a ? View.INVISIBLE : View.VISIBLE);
        WindowManager.LayoutParams w = getWindow().getAttributes(); w.screenBrightness = a ? 0.12f : WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE; getWindow().setAttributes(w);
        ojos.cierra(); if (!a && permiso(Manifest.permission.CAMERA)) ojos.abre(); Choreographer.getInstance().removeFrameCallback(paso); if (!a) Choreographer.getInstance().postFrameCallback(paso);
    }
    boolean permiso(String p) { return checkSelfPermission(p) == PackageManager.PERMISSION_GRANTED; }
    @Override protected void onNewIntent(Intent i) { super.onNewIntent(i); traje(i.getIntExtra("skin", motor.skin)); }
    void toque() {
        if (!permiso(Manifest.permission.RECORD_AUDIO)) requestPermissions(new String[]{Manifest.permission.RECORD_AUDIO}, 2);
        else if (Nucleo.vivo != null) Nucleo.vivo.toque(); else Nucleo.frente(this, cara);
    }
    // ---- ritmo: 30 cuadros contigo; 15 si no hay nadie o si el celular se calienta
    long ultimo; PowerManager energia;
    final Choreographer.FrameCallback paso = new Choreographer.FrameCallback() {
        @Override public void doFrame(long ns) {
            if (!arriba || motor.skin == 4) return; if (holo.tapa()) { Choreographer.getInstance().postFrameCallback(this); return; }
            long ya = SystemClock.elapsedRealtime(); boolean solo = !motor.suena && !motor.oye && ya - ojos.vista > 20000; motor.caliente = energia.getCurrentThermalStatus() >= PowerManager.THERMAL_STATUS_MODERATE;
            if (ns - ultimo >= (solo || motor.caliente ? 62_000_000L : 29_000_000L)) { ultimo = ns; vista.requestRender(); }
            Choreographer.getInstance().postFrameCallback(this);
        }
    };
    @Override protected void onResume() {
        super.onResume(); vista.onResume(); energia = getSystemService(PowerManager.class); arriba = true; ojos.rotacion = getWindowManager().getDefaultDisplay().getRotation(); traje(motor.skin);
        if (permiso(Manifest.permission.RECORD_AUDIO)) Nucleo.frente(this, cara);
        if (!pedido && !(permiso(Manifest.permission.CAMERA) && permiso(Manifest.permission.RECORD_AUDIO))) { pedido = true; requestPermissions(new String[]{Manifest.permission.CAMERA, Manifest.permission.RECORD_AUDIO}, 1); }
    }
    @Override protected void onPause() { arriba = false; Nucleo.detras(); motor.oye = false; motor.calla(); ojos.cierra(); ahorro.pon(false); vista.onPause(); super.onPause(); }
    @Override public void onConfigurationChanged(Configuration c) { super.onConfigurationChanged(c); ojos.rotacion = getWindowManager().getDefaultDisplay().getRotation(); }

    class Motor implements GLSurfaceView.Renderer {
        volatile boolean toca, pulso; volatile int skin;      // 0 lineas amarillas, 1 lineas verde y rojo, 2 azteca a todo color, 3 plateado
        volatile float gemaX = -9, gemaY, gemaR, medioAlto = 1, centroY;
        /** Que se toco: 1 la gema, 2 el pecho o los hombros, 0 lo demas. */
        int zona(float x, float y) {
            float fx = x / ancho, fy = 1 - y / alto, asp = (float) ancho / alto; if (Math.hypot((fx - gemaX) * asp, fy - gemaY) < Math.max(0.045f, gemaR)) return 1;
            float my = centroY + (fy - 0.5f) * 2 * medioAlto, mx = Math.abs((fx - 0.5f) * 2 * medioAlto * asp); return mx < 2 && (my < 1.0f || my < 1.35f && mx > 0.6f) ? 2 : 0;
        }
        volatile float dedoX, dedoY, caraX, caraY, nivel;
        volatile long caraT; volatile boolean oye, suena, caliente;
        float oyeS, golpe, golpeS; int iGolpe;
        volatile Frase frase;
        class Frase { float[] pista, golpes; float tono; long ini; }
        void habla(float[] p, float[] g, float tono, float espera, boolean pregunta) { Frase f = new Frase(); f.pista = p; f.golpes = g; f.tono = tono; f.ini = System.nanoTime() + (long) (espera * 1e9); iGolpe = 0; frase = f; suena = true; if (pregunta) tCeja = 0; }
        void calla() { frase = null; suena = false; }
        /** Cuanto abre la boca ahora, para el traje de ahorro: ahi no hay cuadros 3D que lleven la cuenta. */
        float abierta() { Frase f = frase; if (f == null) { suena = false; return 0; } int k = (int) ((System.nanoTime() - f.ini) / 1e9f * f.tono * 60) * 3; if (k < 0) return 0; if (k + 2 >= f.pista.length) { suena = false; return 0; } return Math.min(1, f.pista[k] + f.pista[k + 1] * 0.7f + f.pista[k + 2] * 0.5f); }

        // ---- dibujo
        int cuerpo, hondura, lineas, fbo, texColor, texHondo, ancho, alto, vaoNada;
        int[] vao, pieza, indices; float[] escala;
        static final float CERCA = 2f, LEJOS = 40f;
        final float[] vp = new float[16];
        final int[] mide = new int[1]; boolean pend; double gpu; int nGpu;

        String texto(String n) throws IOException { return new String(bytes(n), "UTF-8"); }
        byte[] bytes(String n) throws IOException {
            try (InputStream i = getAssets().open(n)) { ByteArrayOutputStream o = new ByteArrayOutputStream(); byte[] b = new byte[65536]; int k; while ((k = i.read(b)) > 0) o.write(b, 0, k); return o.toByteArray(); }
        }
        /** El codigo de sombreado de Godot sirve en el celular quitando los valores iniciales. */
        String godot(String n) throws IOException { return texto(n).replaceAll("(uniform\\s+\\w+\\s+\\w+)\\s*=[^;]*;", "$1;").replaceAll("\\bTIME\\b", "tiempo"); }

        int programa(String v, String f) {
            int p = GLES30.glCreateProgram(); int[] r = new int[1];
            for (int k = 0; k < 2; k++) {
                int s = GLES30.glCreateShader(k == 0 ? GLES30.GL_VERTEX_SHADER : GLES30.GL_FRAGMENT_SHADER);
                GLES30.glShaderSource(s, k == 0 ? v : f); GLES30.glCompileShader(s); GLES30.glGetShaderiv(s, GLES30.GL_COMPILE_STATUS, r, 0);
                if (r[0] == 0) throw new IllegalStateException("sombreado " + k + ": " + GLES30.glGetShaderInfoLog(s));
                GLES30.glAttachShader(p, s);
            }
            GLES30.glLinkProgram(p); GLES30.glGetProgramiv(p, GLES30.GL_LINK_STATUS, r, 0);
            if (r[0] == 0) throw new IllegalStateException("enlace: " + GLES30.glGetProgramInfoLog(p));
            return p;
        }

        @Override public void onSurfaceCreated(GL10 g, EGLConfig c) {
            try {
                cuerpo = programa(texto("cuerpo.vert"), "#version 300 es\nprecision highp float;\nprecision highp int;\n#define TAU 6.28318530718\nuniform float tiempo;\n" + godot("marca_roja.gdshaderinc") + "\n" + godot("personaje.gdshaderinc") + "\n" + texto("cuerpo.frag"));
                hondura = programa(texto("cuerpo.vert"), "#version 300 es\nprecision highp float;\nprecision highp int;\nuniform int pieza; in vec3 loc; in vec3 nl; void main() { if (pieza == 0 && loc.y < 1.12 && length(vec2(loc.x / 0.80, (loc.z + 0.57) / 0.75)) > 1.0 && ((loc.z < 0.08 && nl.y > 0.02) || loc.y < 0.62 + 0.25 * (0.12 - loc.z))) { discard; } }");
                lineas = programa("#version 300 es\nout vec2 st; void main() { st = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2)); gl_Position = vec4(st * 2.0 - 1.0, 0.0, 1.0); }", texto("lineas.frag"));
                DataInputStream d = new DataInputStream(new java.io.ByteArrayInputStream(bytes("jadetron.bin")));
                int n = d.readInt(); vao = new int[n]; pieza = new int[n]; indices = new int[n]; escala = new float[n]; GLES30.glGenVertexArrays(n, vao, 0);
                for (int i = 0; i < n; i++) {
                    pieza[i] = d.readInt(); int nv = d.readInt(), paso = d.readInt(); indices[i] = d.readInt(); escala[i] = d.readFloat();
                    int[] b = new int[2]; GLES30.glGenBuffers(2, b, 0); GLES30.glBindVertexArray(vao[i]);
                    sube(d, GLES30.GL_ARRAY_BUFFER, b[0], nv * paso); sube(d, GLES30.GL_ELEMENT_ARRAY_BUFFER, b[1], indices[i] * 4);
                    atributo(0, 3, GLES30.GL_FLOAT, paso, 0); atributo(1, 4, GLES30.GL_BYTE, paso, 12);
                    if (paso == 24) atributo(2, 2, GLES30.GL_FLOAT, paso, 16); else for (int k = 0; k < 7; k++) atributo(3 + k, 4, GLES30.GL_SHORT, paso, 16 + k * 8);
                }
                int[] v = new int[1]; GLES30.glGenVertexArrays(1, v, 0); vaoNada = v[0];
            } catch (IOException e) { throw new IllegalStateException(e); }
            antes = 0; fbo = 0; mide[0] = 0; pend = false;
        }
        void sube(DataInputStream d, int tipo, int id, int n) throws IOException {
            byte[] b = new byte[n]; d.readFully(b); ByteBuffer q = ByteBuffer.allocateDirect(n).order(ByteOrder.nativeOrder()); q.put(b).flip();
            GLES30.glBindBuffer(tipo, id); GLES30.glBufferData(tipo, n, q, GLES30.GL_STATIC_DRAW);
        }
        void atributo(int k, int n, int tipo, int paso, int o) { GLES30.glEnableVertexAttribArray(k); GLES30.glVertexAttribPointer(k, n, tipo, tipo != GLES30.GL_FLOAT, paso, o); }

        int textura(int forma, int f, int tipo, int filtro) {
            int[] t = new int[1]; GLES30.glGenTextures(1, t, 0); GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, t[0]);
            GLES30.glTexImage2D(GLES30.GL_TEXTURE_2D, 0, forma, ancho, alto, 0, f, tipo, null);
            GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_MIN_FILTER, filtro); GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_MAG_FILTER, filtro);
            GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_WRAP_S, GLES30.GL_CLAMP_TO_EDGE); GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_WRAP_T, GLES30.GL_CLAMP_TO_EDGE);
            return t[0];
        }
        @Override public void onSurfaceChanged(GL10 g, int w, int h) {
            ancho = w; alto = h;
            if (fbo != 0) { GLES30.glDeleteTextures(2, new int[]{texColor, texHondo}, 0); GLES30.glDeleteFramebuffers(1, new int[]{fbo}, 0); }
            texColor = textura(GLES30.GL_RGBA8, GLES30.GL_RGBA, GLES30.GL_UNSIGNED_BYTE, GLES30.GL_LINEAR);
            texHondo = textura(GLES30.GL_DEPTH_COMPONENT24, GLES30.GL_DEPTH_COMPONENT, GLES30.GL_UNSIGNED_INT, GLES30.GL_NEAREST);
            int[] f = new int[1]; GLES30.glGenFramebuffers(1, f, 0); fbo = f[0]; GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, fbo);
            GLES30.glFramebufferTexture2D(GLES30.GL_FRAMEBUFFER, GLES30.GL_COLOR_ATTACHMENT0, GLES30.GL_TEXTURE_2D, texColor, 0);
            GLES30.glFramebufferTexture2D(GLES30.GL_FRAMEBUFFER, GLES30.GL_DEPTH_ATTACHMENT, GLES30.GL_TEXTURE_2D, texHondo, 0);
            int e = GLES30.glCheckFramebufferStatus(GLES30.GL_FRAMEBUFFER); if (e != GLES30.GL_FRAMEBUFFER_COMPLETE) throw new IllegalStateException("lienzo " + e);
            Log.i("Jadetron", "pantalla " + w + "x" + h);
        }

        // ---- vida: tiempos y curvas de cara.gd
        final Random az = new Random();
        long antes, tInforme; int cuadros; float peor;
        float t, tParp = 1.5f, parp = 9, tSac, tVista = 3, tGiro = 1, tCeja = 4, tAnimo = 2, tRes, tOla = 2.5f, onda = 9, energia = 0.2f, aire = 0.35f, ladeo, ladeoM, tSi = 9, siF;
        final float[] sac = new float[2], mir = new float[2], lejos = new float[2], desvio = new float[2], cabS = new float[2], giro = new float[3], giroM = new float[3], gesto = new float[3], gestoM = {0.1f, 0.1f, 0.2f}, boca = new float[3];
        final float[][] animos = {{0.25f, 0.95f}, {0.62f, 0.70f}, {0.18f, 0.50f}, {0.32f, 0.78f}, {0.48f, 0.52f}};
        final float[] PIV = {-0.011f, 1.38f, -0.32f};
        final float[][] OJO = {{0.2958039f, 2.3117701f, 0.4955655f}, {-0.3174973f, 2.3112577f, 0.4964682f}}, EJE = {{0.0146473f, -0.0056611f, 0.9998767f}, {-0.0159678f, -0.0059015f, 0.9998551f}};
        final float[] camara = new float[3];

        float entre(float a, float b) { return a + (b - a) * az.nextFloat(); }
        float campana(float m, float s) { return m + (float) az.nextGaussian() * s; }
        float suave(float a, float b, float x) { x = Math.max(0, Math.min(1, (x - a) / (b - a))); return x * x * (3 - 2 * x); }
        float acerca(float a, float b, float d, float k) { return b + (a - b) * (float) Math.exp(-d * k); }
        float ruido(float x) { return (float) (Math.sin(x * 0.9) * 0.5 + Math.sin(x * 2.13 + 1.3) * 0.3 + Math.sin(x * 3.71 + 4.1) * 0.2); }

        void vive(float d) {
            t += d; tParp -= d; parp += d; tSac -= d; tVista -= d; tGiro -= d; tCeja -= d; tAnimo -= d; tOla -= d; onda += d * 1.1f; tSi += d;
            if (tSac <= 0) { tSac = entre(0.5f, 2.4f); sac[0] = campana(0, 0.018f); sac[1] = campana(0, 0.010f); }
            if (tParp <= 0) { tParp = az.nextFloat() < 0.15f ? 0.32f : entre(2.2f, 5.5f); parp = 0; }
            if (tVista <= 0) {      // casi siempre te ve; a veces voltea a otro lado y regresa
                boolean fuera = lejos[0] == 0 && az.nextFloat() < 0.6f; lejos[0] = fuera ? campana(0, 0.6f) : 0; lejos[1] = fuera ? campana(-0.05f, 0.3f) : 0; tVista = fuera ? entre(0.9f, 2.4f) : entre(2.5f, 6.5f);
                if (az.nextFloat() < 0.4f) tParp = Math.min(tParp, 0.05f);
            }
            if (tGiro <= 0) { float f = az.nextFloat() < 0.3f ? 0.35f : 1; tGiro = entre(1.6f, 4.2f); giroM[0] = campana(-0.006f, 0.030f) * f; giroM[1] = Math.max(-0.19f, Math.min(0.19f, giroM[1] * -0.35f + campana(0, 0.095f))) * f; giroM[2] = campana(0, 0.045f) * f; }
            if (tCeja <= 0) { if (ladeoM == 0) { ladeoM = (az.nextFloat() < 0.65f ? 1 : -1) * entre(0.35f, 0.85f); tCeja = entre(0.5f, 1.4f); } else { ladeoM = 0; tCeja = entre(5, 14); } }
            if (tAnimo <= 0) { float[] a = animos[az.nextInt(5)]; float f = entre(0.8f, 1.12f); gestoM[0] = a[0] * f * 0.38f; gestoM[2] = Math.min(0.42f, a[1] * f * 0.34f); tAnimo = entre(4, 9); if (az.nextFloat() < 0.3f) { tSi = 0; siF = entre(0.7f, 1.3f); } }
            if (pulso) { pulso = false; onda = 0; energia = 1; tOla = entre(9, 18); }
            if (tOla <= 0) { onda = 0; energia = Math.max(energia, 0.6f); tOla = entre(9, 18); }
            energia = acerca(energia, 0.18f + 0.10f * (float) Math.sin(t * 1.4f), d, 1.1f);

            Frase fr = frase; float bx = 0, by = 0, bz = 0;      // la boca sigue el sonido que sale del celular
            if (fr != null) {
                float s = (System.nanoTime() - fr.ini) / 1e9f * fr.tono + 0.035f; int k = (int) (s * 60) * 3;
                if (k >= 0 && k + 2 < fr.pista.length) { bx = fr.pista[k]; by = fr.pista[k + 1]; bz = fr.pista[k + 2]; }
                else if (k >= 0) { suena = false; if (k > fr.pista.length + 180) frase = null; }
                while (iGolpe < fr.golpes.length && s >= fr.golpes[iGolpe]) { golpe = entre(0.55f, 1.05f); iGolpe++; }
                energia = Math.max(energia, 0.25f + 0.6f * Math.min(1, bx + by + bz));
            }
            boca[0] = acerca(boca[0], bx, d, 32); boca[1] = acerca(boca[1], by, d, 32); boca[2] = acerca(boca[2], bz, d, 32);
            golpe *= (float) Math.exp(-d * 4.2); golpeS = acerca(golpeS, golpe, d, 15); oyeS = acerca(oyeS, oye ? 1 : 0, d, 7); if (oye) energia = Math.max(energia, 0.25f + nivel);
            boolean teVe = SystemClock.elapsedRealtime() - caraT < 1200;
            float mx = toca ? dedoX : teVe ? caraX * 1.3f + lejos[0] * 0.25f : lejos[0], my = toca ? dedoY : teVe ? caraY * 1.1f + lejos[1] * 0.25f : lejos[1];
            mx = Math.max(-1.2f, Math.min(1.2f, mx)); my = Math.max(-1, Math.min(1, my));
            desvio[0] = acerca(desvio[0], mx * 0.22f, d, 16); desvio[1] = acerca(desvio[1], my * 0.20f, d, 16);      // primero los ojos
            cabS[0] = acerca(cabS[0], mx * (toca || teVe ? 0.34f : 0.22f), d, 3.2f); cabS[1] = acerca(cabS[1], my * 0.16f, d, 3.2f);      // luego la cabeza
            for (int k = 0; k < 2; k++) mir[k] = acerca(mir[k], sac[k] * 0.5f, d, 16);
            for (int k = 0; k < 3; k++) { giro[k] = acerca(giro[k], giroM[k], d, 1.8f); gesto[k] = acerca(gesto[k], gestoM[k], d, 3); }
            ladeo = acerca(ladeo, ladeoM, d, 9);
            tRes += d * 0.25f; float c = tRes % 1f; aire = acerca(aire, 0.16f + 0.42f * suave(0, 0.38f, c) * (1 - suave(0.46f, 0.95f, c)), d, 4);
        }

        float[] por(float[] a, float[] b) { float[] r = new float[9]; for (int i = 0; i < 3; i++) for (int j = 0; j < 3; j++) for (int k = 0; k < 3; k++) r[i * 3 + j] += a[i * 3 + k] * b[k * 3 + j]; return r; }
        float[] por(float[] a, float x, float y, float z) { return new float[]{a[0] * x + a[1] * y + a[2] * z, a[3] * x + a[4] * y + a[5] * z, a[6] * x + a[7] * y + a[8] * z}; }
        float[] normal(float... v) { float l = (float) Math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]); return new float[]{v[0] / l, v[1] / l, v[2] / l}; }
        float[] cabeza(float x, float y, float z) {
            float cx = (float) Math.cos(x), sx = (float) Math.sin(x), cy = (float) Math.cos(y), sy = (float) Math.sin(y), cz = (float) Math.cos(z), sz = (float) Math.sin(z);
            return por(por(new float[]{cy, 0, sy, 0, 1, 0, -sy, 0, cy}, new float[]{1, 0, 0, 0, cx, -sx, 0, sx, cx}), new float[]{cz, -sz, 0, sz, cz, 0, 0, 0, 1});
        }
        float[] gira(float[] b, float[] p) { float[] r = por(b, p[0] - PIV[0], p[1] - PIV[1], p[2] - PIV[2]); for (int k = 0; k < 3; k++) r[k] += PIV[k]; return r; }
        float[] mira(int k, float[] b) {      // giro exacto de cada ojo para que apunte a quien ve la pantalla
            float[] w = gira(b, OJO[k]), e = normal(EJE[k]); float ux = camara[0] - w[0], uy = camara[1] - w[1], uz = camara[2] - w[2], l = (float) Math.sqrt(ux * ux + uy * uy + uz * uz);
            ux += (float) Math.tan(desvio[0] + mir[0]) * l; uy -= (float) Math.tan(desvio[1] + mir[1]) * l;
            float[] q = normal(b[0] * ux + b[3] * uy + b[6] * uz, b[1] * ux + b[4] * uy + b[7] * uz, b[2] * ux + b[5] * uy + b[8] * uz);
            float an = (float) Math.acos(Math.max(-1, Math.min(1, e[0] * q[0] + e[1] * q[1] + e[2] * q[2]))); if (an < 0.0005f) return new float[]{1, 0, 0, 0, 1, 0, 0, 0, 1};
            float[] j = normal(e[1] * q[2] - e[2] * q[1], e[2] * q[0] - e[0] * q[2], e[0] * q[1] - e[1] * q[0]); an = Math.min(an, 0.6f); float c = (float) Math.cos(an), s = (float) Math.sin(an), v = 1 - c;
            return new float[]{c + j[0] * j[0] * v, j[0] * j[1] * v - j[2] * s, j[0] * j[2] * v + j[1] * s, j[1] * j[0] * v + j[2] * s, c + j[1] * j[1] * v, j[1] * j[2] * v - j[0] * s, j[2] * j[0] * v - j[1] * s, j[2] * j[1] * v + j[0] * s, c + j[2] * j[2] * v};
        }
        float[] cae(float[] p) { float[] r = new float[4]; Matrix.multiplyMV(r, 0, vp, 0, new float[]{p[0], p[1], p[2], 1}, 0); return new float[]{r[0] / r[3] * 0.5f + 0.5f, r[1] / r[3] * 0.5f + 0.5f}; }

        int u(int p, String n) { return GLES30.glGetUniformLocation(p, n); }
        void f(int p, String n, float v) { GLES30.glUniform1f(u(p, n), v); }

        @Override public void onDrawFrame(GL10 g) {
            long ya = System.nanoTime(); float real = antes == 0 ? 0.033f : (ya - antes) / 1e9f; antes = ya; float d = Math.min(real, 0.05f); vive(d);
            if (tInforme == 0) tInforme = ya; cuadros++; peor = Math.max(peor, real);
            if (ya - tInforme > 5_000_000_000L) { Log.i("Jadetron", String.format("skin %d: %.1f fps, grafica %.1f ms por cuadro, peor cuadro %.0f ms, error %d", skin, cuadros * 1e9 / (ya - tInforme), gpu / Math.max(1, nGpu), peor * 1000, GLES30.glGetError())); gpu = 0; nGpu = 0; tInforme = ya; cuadros = 0; peor = 0; }

            // camara: de pie enseña el pecho con la Piedra del Sol; acostado, el encuadre original
            float asp = (float) ancho / alto, tan = (float) Math.tan(Math.toRadians(13)); boolean pie = asp < 1; float dist = pie ? 0.98f / (tan * asp) : 8, cy = pie ? 1.90f : 2.15f, gx = 0.05f * (float) Math.sin(t * 0.23f);
            camara[0] = (float) Math.sin(gx) * dist; camara[1] = cy + 0.02f * dist; camara[2] = 0.1f + (float) Math.cos(gx) * dist;
            float[] pr = new float[16], ve = new float[16]; Matrix.perspectiveM(pr, 0, 26, asp, CERCA, LEJOS); Matrix.setLookAtM(ve, 0, camara[0], camara[1], camara[2], 0, cy, 0.1f, 0, 1, 0); Matrix.multiplyMM(vp, 0, pr, 0, ve, 0);

            float si = (float) (Math.sin(tSi * 8.4) * 0.042 * siF * Math.exp(-tSi * 1.3)) * (1 - suave(1.1f, 1.5f, tSi));
            float ax = giro[0] * 0.7f + cabS[1] + golpeS * 0.045f + si + ruido(t * 0.5f) * 0.010f, ay = giro[1] * 0.7f + cabS[0] + ruido(t * 0.5f + 300) * 0.014f, az_ = giro[2] + ruido(t * 0.5f + 700) * 0.010f;
            float[] b = cabeza(ax, ay, az_); float p = suave(0, 0.075f, parp) * (1 - suave(0.11f, 0.27f, parp)); p -= (-0.11f + Math.max(0, Math.min(0.14f, (ax + 0.06f) * 1.1f))) * (1 - p);

            if (mide[0] == 0) GLES30.glGenQueries(1, mide, 0);
            boolean mido = false; int[] qr = new int[1];
            if (pend) { GLES30.glGetQueryObjectuiv(mide[0], GLES30.GL_QUERY_RESULT_AVAILABLE, qr, 0); if (qr[0] != 0) { GLES30.glGetQueryObjectuiv(mide[0], GLES30.GL_QUERY_RESULT, qr, 0); gpu += (qr[0] & 0xffffffffL) / 1e6; nGpu++; pend = false; } }
            if (!pend) { GLES30.glBeginQuery(0x88BF, mide[0]); mido = true; }
            GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, fbo); GLES30.glViewport(0, 0, ancho, alto); GLES30.glEnable(GLES30.GL_DEPTH_TEST); GLES30.glFrontFace(GLES30.GL_CW); GLES30.glClearColor(0, 0, 0, 1); GLES30.glClear(GLES30.GL_COLOR_BUFFER_BIT | GLES30.GL_DEPTH_BUFFER_BIT);
            float lleno = skin >= 2 ? 1 : 0;
            // primero solo la profundidad: asi cada punto se colorea una vez y lo tapado no cuesta
            for (int c : new int[]{hondura, cuerpo}) {
            boolean color = c == cuerpo; GLES30.glColorMask(color, color, color, color); GLES30.glDepthMask(!color); GLES30.glDepthFunc(color ? GLES30.GL_EQUAL : GLES30.GL_LESS);
            GLES30.glUseProgram(c); f(c, "lleno", lleno); f(c, "oyeS", oyeS); GLES30.glUniform3fv(u(c, "ojoCam"), 1, camara, 0); GLES30.glUniformMatrix4fv(u(c, "vp"), 1, false, vp, 0); GLES30.glUniformMatrix3fv(u(c, "cabz"), 1, true, b, 0);
            GLES30.glUniformMatrix3fv(u(c, "g0"), 1, true, mira(0, b), 0); GLES30.glUniformMatrix3fv(u(c, "g1"), 1, true, mira(1, b), 0);
            GLES30.glUniform3fv(u(c, "c0"), 1, OJO[0], 0); GLES30.glUniform3fv(u(c, "c1"), 1, OJO[1], 0); GLES30.glUniform3fv(u(c, "e0"), 1, EJE[0], 0); GLES30.glUniform3fv(u(c, "e1"), 1, EJE[1], 0);
            GLES30.glUniform3fv(u(c, "boca"), 1, boca, 0); GLES30.glUniform3fv(u(c, "gesto"), 1, gesto, 0); f(c, "ladeo", ladeo); f(c, "parpado", p); f(c, "aire", aire); f(c, "tiempo", t); f(c, "energia", energia); f(c, "onda", onda); f(c, "merc", skin == 3 ? 1 : 0); f(c, "muda", 1); f(c, "vis", 1);
            for (int i = 0; i < vao.length; i++) { GLES30.glUniform1i(u(c, "pieza"), pieza[i]); f(c, "esc", escala[i]); GLES30.glBindVertexArray(vao[i]); GLES30.glDrawElements(GLES30.GL_TRIANGLES, indices[i], GLES30.GL_UNSIGNED_INT, 0); } }
            GLES30.glDepthMask(true); GLES30.glDepthFunc(GLES30.GL_LESS);

            GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, 0); GLES30.glViewport(0, 0, ancho, alto); GLES30.glDisable(GLES30.GL_DEPTH_TEST); int l = lineas; GLES30.glUseProgram(l);
            GLES30.glActiveTexture(GLES30.GL_TEXTURE0); GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, texColor); GLES30.glUniform1i(u(l, "foto"), 0); GLES30.glActiveTexture(GLES30.GL_TEXTURE1); GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, texHondo); GLES30.glUniform1i(u(l, "hondo"), 1);
            float[][] ra = {{-0.32f, 2.31f, 0.62f, 0.21f, 0.125f}, {0.29f, 2.31f, 0.62f, 0.21f, 0.125f}, {-0.014f, 2.05f, 0.85f, 0.17f, 0.25f}, {-0.014f, 1.63f, 0.72f, 0.42f, 0.12f}, {-0.014f, 2.79f, 0.72f, 0.10f, 0.125f}, {-0.014f, 2.31f, 0.45f, 0.86f, 0.20f}};
            float[] gm = cae(gira(b, new float[]{-0.014f, 2.79f, 0.72f})), bc = cae(gira(b, new float[]{-0.014f, 1.62f, 0.72f})); float esc = (float) Math.hypot((gm[0] - bc[0]) * asp, gm[1] - bc[1]) / 1.17f; gemaX = gm[0]; gemaY = gm[1]; gemaR = esc * 0.3f; medioAlto = tan * dist; centroY = cy; float[] r = new float[24];
            for (int i = 0; i < 6; i++) { float[] q = cae(gira(b, ra[i])); r[i * 4] = q[0]; r[i * 4 + 1] = q[1]; r[i * 4 + 2] = ra[i][3] * esc; r[i * 4 + 3] = ra[i][4] * esc; }
            GLES30.glUniform4fv(u(l, "rasgo"), 6, r, 0); GLES30.glUniform2f(u(l, "gema"), gm[0], gm[1]); GLES30.glUniform2f(u(l, "tam"), ancho, alto); GLES30.glUniform2f(u(l, "cerca_lejos"), CERCA, LEJOS);
            f(l, "energia", energia); f(l, "onda", onda); f(l, "tiempo", t); f(l, "mexico", skin == 1 ? 1 : 0); f(l, "lleno", lleno); f(l, "oye", oyeS); GLES30.glBindVertexArray(vaoNada); GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 3); if (mido) { GLES30.glEndQuery(0x88BF); pend = true; }
        }
    }
}
