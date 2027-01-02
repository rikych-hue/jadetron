package mx.jadetron.ligero;

import android.content.Context;
import android.graphics.ImageFormat;
import android.graphics.Rect;
import android.hardware.camera2.*;
import android.hardware.camera2.params.Face;
import android.media.Image;
import android.media.ImageReader;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.SystemClock;
import android.util.Log;
import android.util.Range;
import java.util.Collections;

/** Sigue a la persona con el detector de caras de la propia camara. Las imagenes se desechan sin leerse: nada se guarda ni sale del celular. */
class Ojos {
    interface Aviso { void cara(float x, float y); }      // de -1 a 1 en la pantalla

    final Context ctx; final Aviso aviso;
    volatile int rotacion;
    volatile long vista;      // ultima vez que vio a alguien
    HandlerThread hilo; Handler h; CameraDevice camara; ImageReader lector; boolean activo;

    Ojos(Context c, Aviso a) { ctx = c; aviso = a; }

    void abre() {
        if (hilo != null) return;
        hilo = new HandlerThread("ojos"); hilo.start(); h = new Handler(hilo.getLooper()); activo = true; vista = SystemClock.elapsedRealtime();
        h.post(this::busca);
    }
    void cierra() {
        if (hilo == null) return;
        h.post(() -> { activo = false; if (camara != null) camara.close(); camara = null; if (lector != null) lector.close(); lector = null; });
        hilo.quitSafely(); hilo = null;
    }

    void busca() {
        try {
            CameraManager m = ctx.getSystemService(CameraManager.class);
            for (String id : m.getCameraIdList()) {
                CameraCharacteristics c = m.getCameraCharacteristics(id);
                if (c.get(CameraCharacteristics.LENS_FACING) != CameraMetadata.LENS_FACING_FRONT) continue;
                Rect area = c.get(CameraCharacteristics.SENSOR_INFO_ACTIVE_ARRAY_SIZE);
                Range<Integer> lento = null;
                for (Range<Integer> r : c.get(CameraCharacteristics.CONTROL_AE_AVAILABLE_TARGET_FPS_RANGES)) if (lento == null || r.getUpper() < lento.getUpper()) lento = r;
                Range<Integer> ritmo = lento;
                m.openCamera(id, new CameraDevice.StateCallback() {
                    @Override public void onOpened(CameraDevice d) { if (!activo) { d.close(); return; } camara = d; mira(d, area, ritmo); }
                    @Override public void onDisconnected(CameraDevice d) { d.close(); camara = null; }
                    @Override public void onError(CameraDevice d, int e) { d.close(); camara = null; Log.i("Jadetron", "camara: error " + e); }
                }, h);
                return;
            }
        } catch (CameraAccessException | SecurityException | IllegalArgumentException e) { Log.i("Jadetron", "camara: " + e); }
    }

    void mira(CameraDevice d, Rect area, Range<Integer> ritmo) {
        try {
            lector = ImageReader.newInstance(320, 240, ImageFormat.YUV_420_888, 2);
            lector.setOnImageAvailableListener(r -> { Image i = r.acquireLatestImage(); if (i != null) i.close(); }, h);
            CaptureRequest.Builder b = d.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW);
            b.addTarget(lector.getSurface());
            b.set(CaptureRequest.CONTROL_AE_TARGET_FPS_RANGE, ritmo);
            b.set(CaptureRequest.STATISTICS_FACE_DETECT_MODE, CameraMetadata.STATISTICS_FACE_DETECT_MODE_SIMPLE);
            d.createCaptureSession(Collections.singletonList(lector.getSurface()), new CameraCaptureSession.StateCallback() {
                @Override public void onConfigured(CameraCaptureSession s) {
                    if (camara == null) return;
                    try { s.setRepeatingRequest(b.build(), new CameraCaptureSession.CaptureCallback() {
                        boolean habia;
                        @Override public void onCaptureCompleted(CameraCaptureSession x, CaptureRequest q, TotalCaptureResult r) {
                            Face[] f = r.get(CaptureResult.STATISTICS_FACES); boolean hay = f != null && f.length > 0;
                            if (hay != habia) { habia = hay; Log.i("Jadetron", hay ? "te ve" : "no ve a nadie"); }
                            if (!hay) return;
                            Rect g = f[0].getBounds(); for (Face k : f) if (k.getBounds().width() > g.width()) g = k.getBounds();      // la persona mas cercana
                            // sensor a 270 grados y en espejo: asi la mirada va hacia donde estas de verdad
                            float a = 1 - 2f * (g.exactCenterY() - area.top) / area.height(), e = 1 - 2f * (g.exactCenterX() - area.left) / area.width();
                            vista = SystemClock.elapsedRealtime();
                            switch (rotacion) { case 1: aviso.cara(e, -a); break; case 2: aviso.cara(-a, -e); break; case 3: aviso.cara(-e, a); break; default: aviso.cara(a, e); }
                        }
                    }, h); } catch (CameraAccessException | IllegalStateException e) { Log.i("Jadetron", "camara: " + e); }
                }
                @Override public void onConfigureFailed(CameraCaptureSession s) { Log.i("Jadetron", "la camara rechazo la configuracion"); }
            }, h);
        } catch (CameraAccessException | IllegalStateException | IllegalArgumentException e) { Log.i("Jadetron", "camara: " + e); }
    }
}
