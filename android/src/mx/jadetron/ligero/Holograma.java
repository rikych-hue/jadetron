package mx.jadetron.ligero;

import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.BitmapShader;
import android.graphics.BlendMode;
import android.graphics.Canvas;
import android.graphics.ColorMatrix;
import android.graphics.ColorMatrixColorFilter;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RectF;
import android.graphics.Shader;
import android.os.SystemClock;
import android.view.GestureDetector;
import android.view.MotionEvent;
import android.view.ScaleGestureDetector;
import android.view.View;

/** Imagen a pantalla completa, proyectada desde la gema. Dos dedos acercan, un dedo la mueve, un toque la cierra. */
class Holograma extends View {
    static final int LUZ = 0xFF48E0FF;
    Bitmap imagen; final Paint foto = new Paint(Paint.FILTER_BITMAP_FLAG), luz = new Paint(Paint.ANTI_ALIAS_FLAG), rejilla = new Paint(); final Path haz = new Path(); final RectF r = new RectF(); final ColorMatrix k = new ColorMatrix(), azul = new ColorMatrix();
    float a, zoom = 1, dx, dy, gx, gy; boolean cierra; long antes; final GestureDetector dedo; final ScaleGestureDetector dos;
    final Runnable late = new Runnable() { @Override public void run() { if (imagen == null) return; invalidate(); postDelayed(this, a < 1 || cierra ? 16 : 66); } };

    Holograma(Context c) {
        super(c); setVisibility(GONE); luz.setBlendMode(BlendMode.PLUS);
        Bitmap b = Bitmap.createBitmap(1, 4, Bitmap.Config.ARGB_8888); b.setPixel(0, 0, 0x30000000); b.setPixel(0, 1, 0x18000000); rejilla.setShader(new BitmapShader(b, Shader.TileMode.REPEAT, Shader.TileMode.REPEAT));
        dos = new ScaleGestureDetector(c, new ScaleGestureDetector.SimpleOnScaleGestureListener() {
            @Override public boolean onScale(ScaleGestureDetector d) { float z = Math.max(1, Math.min(8, zoom * d.getScaleFactor())), q = z / zoom, fx = d.getFocusX() - getWidth() / 2f, fy = d.getFocusY() - getHeight() / 2f; dx = fx - (fx - dx) * q; dy = fy - (fy - dy) * q; zoom = z; limita(); return true; }
        });
        dedo = new GestureDetector(c, new GestureDetector.SimpleOnGestureListener() {
            @Override public boolean onDown(MotionEvent e) { return true; }
            @Override public boolean onSingleTapConfirmed(MotionEvent e) { quita(); return true; }
            @Override public boolean onDoubleTap(MotionEvent e) { if (Nucleo.vivo != null && Nucleo.vivo.doble()) return true; zoom = zoom > 1.2f ? 1 : 2.5f; if (zoom > 1) { dx = (getWidth() / 2f - e.getX()) * 1.5f; dy = (getHeight() / 2f - e.getY()) * 1.5f; } limita(); return true; }
            @Override public boolean onScroll(MotionEvent x, MotionEvent y, float sx, float sy) { dx -= sx; dy -= sy; limita(); return true; }
        });
    }
    boolean abierto() { return imagen != null; }
    /** Ya tapa todo: atras no hace falta dibujar. */
    boolean tapa() { return imagen != null && a >= 1 && !cierra; }
    /** x, y: donde esta la gema en la pantalla; de ahi sale el rayo. */
    void pon(Bitmap b, float x, float y) { imagen = b; gx = x; gy = y; a = 0; zoom = 1; dx = dy = 0; cierra = false; antes = 0; setVisibility(VISIBLE); removeCallbacks(late); post(late); }
    void quita() { if (imagen == null) return; cierra = true; a = Math.min(a, 1); antes = 0; removeCallbacks(late); post(late); }
    void fuera() { imagen = null; removeCallbacks(late); setVisibility(GONE); }
    float escala() { return Math.min((float) getWidth() / imagen.getWidth(), (float) getHeight() / imagen.getHeight()); }
    void limita() { if (imagen == null) return; float e = escala() * zoom, mx = Math.max(0, (imagen.getWidth() * e - getWidth()) / 2), my = Math.max(0, (imagen.getHeight() * e - getHeight()) / 2); dx = Math.max(-mx, Math.min(mx, dx)); dy = Math.max(-my, Math.min(my, dy)); invalidate(); }
    @Override public boolean onTouchEvent(MotionEvent e) { if (imagen == null) return false; dos.onTouchEvent(e); if (!dos.isInProgress()) dedo.onTouchEvent(e); return true; }

    @Override protected void onDraw(Canvas c) {
        if (imagen == null) return;
        long ya = SystemClock.elapsedRealtime(); float dt = antes == 0 ? 0 : Math.min(0.05f, (ya - antes) / 1000f); antes = ya; int w = getWidth(), h = getHeight(); float px = h / 720f; if (w < h) px = w / 720f;
        a += cierra ? -dt / 0.35f : dt / 1.3f; if (cierra && a <= 0) { fuera(); return; } float q = Math.min(1, a), suave = q * q * (3 - 2 * q), tiem = ya % 100000 / 1000f;
        c.drawColor(((int) (255 * Math.min(1, cierra ? q : q * 1.6f)) << 24));
        float e = escala() * zoom, iw = imagen.getWidth() * e / 2, ih = imagen.getHeight() * e / 2 * (cierra ? suave : 1), cx = w / 2f + dx, cy = h / 2f + dy; r.set(cx - iw, cy - ih, cx + iw, cy + ih); float y = cierra ? r.bottom : r.top + (r.bottom - r.top) * suave;

        float tinte = cierra ? 1 - q : Math.max(0, 1 - Math.max(0, a - 0.75f) / 0.55f);      // recien proyectada es azul; luego toma sus colores
        if (tinte > 0) { k.setSaturation(1 - 0.85f * tinte); azul.setScale(1 - 0.65f * tinte, 1 - 0.1f * tinte, 1, 1); k.postConcat(azul); foto.setColorFilter(new ColorMatrixColorFilter(k)); } else foto.setColorFilter(null);
        c.save(); c.clipRect(0, 0, w, y); c.drawBitmap(imagen, null, r, foto); c.drawRect(r, rejilla); c.restore();

        if (!cierra && a < 1) {      // el rayo de la gema va dibujando renglon por renglon
            float p = 0.75f + 0.25f * (float) Math.sin(tiem * 70); haz.rewind(); haz.moveTo(gx, gy); haz.lineTo(r.left, y); haz.lineTo(r.right, y); haz.close(); luz.setStyle(Paint.Style.FILL); luz.setColor(LUZ); luz.setAlpha((int) (46 * p)); c.drawPath(haz, luz);
            luz.setStyle(Paint.Style.STROKE); for (int i = 0; i < 9; i++) { float f = i / 8f; luz.setAlpha((int) (70 * p)); luz.setStrokeWidth(1.5f * px); c.drawLine(gx, gy, r.left + (r.right - r.left) * f, y, luz); }
            luz.setAlpha(90); luz.setStrokeWidth(14 * px); c.drawLine(r.left, y, r.right, y, luz); luz.setColor(0xFFE8FCFF); luz.setStrokeWidth(3 * px); c.drawLine(r.left, y, r.right, y, luz); luz.setStyle(Paint.Style.FILL); luz.setColor(LUZ); luz.setAlpha(160); c.drawCircle(gx, gy, 12 * px * p, luz);
        } else if (!cierra && zoom < 1.05f) {      // ya completa: una banda de luz la recorre despacio
            float b = r.top + (r.bottom - r.top) * (tiem % 5 / 5); luz.setStyle(Paint.Style.FILL); luz.setColor(LUZ); for (int i = 0; i < 4; i++) { luz.setAlpha(7); c.drawRect(r.left, Math.max(r.top, b - (10 + i * 12) * px), r.right, b, luz); }
        }
        float l = 34 * px, m = 3 * px; luz.setStyle(Paint.Style.STROKE); luz.setColor(LUZ);      // esquinas de luz
        if (zoom < 1.05f) for (int v = 0; v < 2; v++) { luz.setStrokeWidth(v == 0 ? 9 * px : 2.5f * px); luz.setAlpha((int) ((v == 0 ? 50 : 210) * q)); for (int i = 0; i < 4; i++) { float sx = i % 2 == 0 ? 1 : -1, sy = i < 2 ? 1 : -1, ex = i % 2 == 0 ? r.left + m : r.right - m, ey = i < 2 ? r.top + m : r.bottom - m; if (ey > y + m) continue; c.drawLine(ex, ey, ex + sx * l, ey, luz); c.drawLine(ex, ey, ex, ey + sy * l, luz); } }
    }
}
