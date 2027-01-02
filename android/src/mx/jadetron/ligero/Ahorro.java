package mx.jadetron.ligero;

import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.BlendMode;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.ColorMatrix;
import android.graphics.ColorMatrixColorFilter;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RadialGradient;
import android.graphics.RectF;
import android.graphics.Shader;
import android.os.SystemClock;
import android.util.Log;
import android.view.View;

/** Traje de ahorro: un orbe de energia sobre negro. Respira, se agita con tu voz, gira al pensar y late al hablar. Sin 3D ni camara; la mitad de cuadros en reposo. */
class Ahorro extends View {
    static final int JADE = 0xFF12D98A, TURQUESA = 0xFF18C8E8, AZUL = 0xFF2F5BFF, ORO = 0xFFFFB52E, CORAL = 0xFFFF5A6E, PUNTOS = 60, CHISPAS = 26;
    static final int[] COLORES = {AZUL, JADE, TURQUESA, ORO, CORAL, TURQUESA}, ANILLOS = {JADE, TURQUESA, ORO};
    final Principal.Motor m; final Paint[] luz = new Paint[COLORES.length]; final Paint halo, mascara = new Paint(Paint.FILTER_BITMAP_FLAG), brillo = new Paint(Paint.FILTER_BITMAP_FLAG), linea = new Paint(Paint.ANTI_ALIAS_FLAG), capa = new Paint();
    final Bitmap suave, disco, borde; final RectF r = new RectF(); final Path camino = new Path(); final float[] ondas = {9, 9, 9}; int iOnda;
    boolean activo, alto; float fase, fuerza, giro, oye; long antes; int cuadros; long tCuenta, tPinta;
    final Runnable late = new Runnable() { @Override public void run() { if (!activo) return; if (!tapado()) invalidate(); postDelayed(this, m.suena || m.oye || piensa() ? 33 : 66); } };

    Ahorro(Context c, Principal.Motor motor) {
        super(c); m = motor; setBackgroundColor(0xFF000000);
        suave = mancha(new int[]{0xFFFFFFFF, 0xB0FFFFFF, 0x38FFFFFF, 0x00FFFFFF}, new float[]{0, 0.35f, 0.7f, 1});
        disco = mancha(new int[]{0xFFFFFFFF, 0xFFFFFFFF, 0x00FFFFFF}, new float[]{0, 0.95f, 1});
        borde = mancha(new int[]{0x00FFFFFF, 0x00FFFFFF, 0x66FFFFFF, 0x00FFFFFF}, new float[]{0, 0.74f, 0.955f, 1});
        for (int i = 0; i < luz.length; i++) { luz[i] = tinta(COLORES[i]); luz[i].setBlendMode(BlendMode.PLUS); }
        halo = tinta(TURQUESA); mascara.setBlendMode(BlendMode.DST_IN); brillo.setBlendMode(BlendMode.PLUS); linea.setBlendMode(BlendMode.PLUS); linea.setStyle(Paint.Style.STROKE); linea.setStrokeCap(Paint.Cap.ROUND); linea.setStrokeJoin(Paint.Join.ROUND);
    }
    static Bitmap mancha(int[] c, float[] p) { Bitmap b = Bitmap.createBitmap(256, 256, Bitmap.Config.ARGB_8888); Paint q = new Paint(Paint.ANTI_ALIAS_FLAG); q.setShader(new RadialGradient(128, 128, 127, c, p, Shader.TileMode.CLAMP)); new Canvas(b).drawCircle(128, 128, 127, q); return b; }
    static Paint tinta(int c) { Paint p = new Paint(Paint.FILTER_BITMAP_FLAG); ColorMatrix k = new ColorMatrix(); k.setScale(Color.red(c) / 255f, Color.green(c) / 255f, Color.blue(c) / 255f, 1); p.setColorFilter(new ColorMatrixColorFilter(k)); return p; }

    void pon(boolean si) { activo = si; antes = tCuenta = 0; removeCallbacks(late); setVisibility(si ? VISIBLE : GONE); if (si) post(late); }
    /** Empezo a hablar o a escuchar: no esperar al siguiente cuadro. */
    void ya() { if (activo) { onda(); removeCallbacks(late); post(late); } }
    boolean tapado() { Holograma o = ((Principal) getContext()).holo; return o != null && o.tapa(); }
    void onda() { ondas[iOnda] = 0; iOnda = (iOnda + 1) % ondas.length; }
    static boolean piensa() { return Nucleo.vivo != null && Nucleo.vivo.espera; }
    float u() { return Math.min(getWidth(), getHeight()) / 100f; }
    float cx() { return getWidth() / 2f; }
    float cy() { return getHeight() * (getWidth() > getHeight() ? 0.43f : 0.42f); }
    /** 1 la gema (el punto dorado de arriba), 0 lo demas: de aqui solo se sale con el boton de trajes. */
    int zona(float x, float y) { return Math.hypot(x - cx(), y - (cy() - 35 * u())) < 7 * u() ? 1 : 0; }

    static float s(double a) { return (float) Math.sin(a); }
    void pinta(Canvas c, Bitmap b, float x, float y, float rx, float ry, Paint p) { r.set(x - rx, y - ry, x + rx, y + ry); c.drawBitmap(b, null, r, p); }
    /** Trazo de energia: resplandor ancho y tenue, y encima el hilo claro. */
    void hilo(Canvas c, int color, float ancho, float alfa) {
        linea.setColor(color); linea.setAlpha((int) (70 * alfa)); linea.setStrokeWidth(ancho * 4.5f); c.drawPath(camino, linea);
        linea.setColor(mezcla(color)); linea.setAlpha((int) (255 * alfa)); linea.setStrokeWidth(ancho); c.drawPath(camino, linea);
    }
    static int mezcla(int c) { return Color.rgb((Color.red(c) + 255) / 2, (Color.green(c) + 255) / 2, (Color.blue(c) + 255) / 2); }

    @Override protected void onDraw(Canvas c) {
        long t0 = System.nanoTime(), ahora = SystemClock.elapsedRealtime(); float dt = antes == 0 ? 0.03f : Math.min(0.1f, (ahora - antes) / 1000f); antes = ahora;
        boolean piensa = piensa(); float nivel = Math.max(0, Math.min(1, m.suena ? m.abierta() : m.oye ? m.nivel : 0));
        if (nivel > 0.55f && !alto) { alto = true; onda(); } else if (nivel < 0.3f) alto = false;
        fuerza += (nivel - fuerza) * Math.min(1, dt * (nivel > fuerza ? 18 : 7)); oye += ((m.oye ? 1 : 0) - oye) * Math.min(1, dt * 5);
        fase += dt * (0.55f + 2.2f * fuerza + (piensa ? 0.9f : 0)); giro += dt * (piensa ? 2.6f : 0.25f + fuerza);
        long min = ahora / 60000; float u = u(), x = cx() + ((min % 5) - 2) * u * 0.6f, y = cy() + ((min / 5 % 5) - 2) * u * 0.6f;      // se recorre un poco cada minuto para no marcar la pantalla
        float respira = s(fase * 1.3f), R = u * (19 + respira * 0.6f + fuerza * 3.5f);

        halo.setAlpha((int) (46 + 14 * respira + 90 * fuerza)); pinta(c, suave, x, y, R * 1.9f, R * 1.9f, halo);
        linea.setStyle(Paint.Style.STROKE);
        for (int i = 0; i < ondas.length; i++) if (ondas[i] < 1) { float o = ondas[i] += dt * 1.1f; if (o >= 1) continue; linea.setColor(oye > 0.5f ? JADE : ORO); linea.setAlpha((int) (150 * (1 - o) * (1 - o))); linea.setStrokeWidth(u * (1.4f - o)); c.drawCircle(x, y, R * (1 + 0.95f * o), linea); }      // onda expansiva

        int k = c.saveLayer(x - R, y - R, x + R, y + R, capa);
        for (int i = 0; i < luz.length; i++) {      // plasma: manchas de color que se cruzan y se funden
            float a = giro * (i % 2 == 0 ? 1 : -0.7f) + i * 1.047f, d = R * (0.52f + 0.16f * s(fase * (0.9f + i * 0.17f) + i * 2.1f) + 0.12f * fuerza), t = R * (0.66f + 0.14f * s(fase * (0.7f + i * 0.13f) + i) + 0.18f * fuerza);
            luz[i].setAlpha((int) (150 - 110 * oye * (COLORES[i] == ORO || COLORES[i] == CORAL ? 1 : 0))); pinta(c, suave, x + d * (float) Math.cos(a), y + d * s(a), t * 1.15f, t * 0.95f, luz[i]);
        }
        for (int i = 0; i < 7; i++) {      // filamentos que salen del nucleo y buscan la orilla
            float a = i * 0.8976f + giro * 0.8f + 0.5f * s(fase * 0.7f + i * 1.9f), viva = 0.35f + 0.65f * (0.5f + 0.5f * s(fase * 2.3f + i * 2.4f)); camino.rewind(); camino.moveTo(x, y);
            for (int j = 1; j <= 12; j++) { float q = j / 12f, b = a + q * 0.55f * s(fase * 1.3f + i) + (0.09f + 0.16f * fuerza) * s(j * 1.9f + fase * 7 + i * 3) * q; camino.lineTo(x + R * q * (float) Math.cos(b), y + R * q * s(b)); }
            hilo(c, COLORES[i % COLORES.length], u * 0.28f, viva * (0.45f + 0.5f * fuerza));
        }
        float n = R * (0.26f + 0.04f * respira + 0.20f * fuerza); brillo.setAlpha(255); luz[2].setAlpha(200); pinta(c, suave, x, y, n * 2, n * 2, luz[2]); pinta(c, suave, x, y, n, n, brillo);      // nucleo
        pinta(c, disco, x, y, R, R, mascara); c.restoreToCount(k);
        brillo.setAlpha((int) (120 + 100 * fuerza)); pinta(c, borde, x, y, R, R, brillo);

        for (int i = 0; i < ANILLOS.length; i++) {      // anillos de energia alrededor: vibran con la voz
            camino.rewind(); float am = R * (0.022f + 0.15f * fuerza); int lob = 3 + i * 2;
            for (int j = 0; j < PUNTOS; j++) { float a = j * 6.2831853f / PUNTOS, q = R * (1.10f + 0.05f * i) + am * (s(a * lob + fase * (2.1f + i) + i) * 0.6f + s(a * (lob + 4) - fase * (3.3f - i * 0.6f)) * 0.4f); if (j == 0) camino.moveTo(x + q, y); else camino.lineTo(x + q * (float) Math.cos(a), y + q * s(a)); }
            camino.close(); hilo(c, oye > 0.5f && i == 2 ? JADE : ANILLOS[i], u * 0.22f, 0.45f + 0.5f * fuerza);
        }
        for (int i = 0; i < CHISPAS; i++) {      // chispas en orbitas inclinadas; las de atras, mas tenues
            float a = giro * (1.2f + (i % 5) * 0.35f) + fase * 0.35f + i * 2.399f, in = i * 0.7f, e = R * (1.32f + 0.05f * (i % 6) + 0.2f * fuerza), px = e * (float) Math.cos(a), py = e * 0.34f * s(a), co = (float) Math.cos(in), se = s(in), z = 0.55f + 0.45f * s(a), tam = u * (0.5f + 0.8f * z);
            Paint p = luz[i % luz.length]; p.setAlpha((int) (235 * z * (0.55f + 0.45f * s(fase * 3 + i * 1.7f)))); pinta(c, suave, x + px * co - py * se, y + px * se + py * co, tam, tam, p);
        }
        float g = 0.5f + 0.5f * (float) Math.pow(0.5 + 0.5 * Math.sin(fase * 1.7f), 6), gy = y - 35 * u; luz[3].setAlpha((int) (255 * g)); pinta(c, suave, x, gy, 2.6f * u, 3.4f * u, luz[3]); brillo.setAlpha((int) (200 * g)); pinta(c, suave, x, gy, 1.1f * u, 1.5f * u, brillo);      // su gema parpadea

        cuadros++; tPinta += System.nanoTime() - t0; if (tCuenta == 0) { tCuenta = ahora; cuadros = 0; tPinta = 0; } else if (ahora - tCuenta > 5000) { Log.i("Jadetron", String.format("orbe: %.1f fps, trazo %.2f ms por cuadro", cuadros * 1000f / (ahora - tCuenta), tPinta / 1e6 / Math.max(1, cuadros))); tCuenta = ahora; cuadros = 0; tPinta = 0; }
    }
}
