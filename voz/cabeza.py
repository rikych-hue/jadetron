"""Sigue la cabeza con la camara y manda su posicion a Godot.

Las imagenes solo viven en memoria: no se guardan ni salen del equipo.

Uso: cabeza.py <puerto>     (lo lanza Godot)
     cabeza.py --prueba     (6 segundos, solo imprime numeros)
"""
import json
import math
import os
import socket
import sys
import time

import cv2
import numpy as np

MODELO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "modelos", "yunet.onnx")
OJOS_CM = 6.3      # separacion media entre ojos: convierte pixeles a centimetros
ANCHO_IA = 320


class Suave:
    """Filtro One Euro: quieto cuando no te mueves, rapido cuando si."""

    def __init__(self, corte=1.0, beta=0.12):
        self.corte, self.beta = corte, beta
        self.x = self.t = None
        self.dx = 0.0

    @staticmethod
    def _a(corte, dt):
        r = 2 * math.pi * corte * dt
        return r / (r + 1)

    def __call__(self, x, t):
        if self.x is None or t - self.t > 0.5:
            self.x, self.t, self.dx = x, t, 0.0
            return x
        dt = max(1e-3, t - self.t)
        self.dx += self._a(1.0, dt) * ((x - self.x) / dt - self.dx)
        self.x += self._a(self.corte + self.beta * abs(self.dx), dt) * (x - self.x)
        self.t = t
        return self.x


def abrir_camara():
    """Primera camara que da imagen a color (salta la infrarroja de Windows Hello)."""
    reserva = None
    for i in range(4):
        for api in (cv2.CAP_DSHOW, cv2.CAP_MSMF):
            cap = cv2.VideoCapture(i, api)
            if not cap.isOpened():
                cap.release()
                continue
            cap.set(cv2.CAP_PROP_FOURCC, cv2.VideoWriter_fourcc(*"MJPG"))
            cap.set(cv2.CAP_PROP_FRAME_WIDTH, 640)
            cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 480)
            cap.set(cv2.CAP_PROP_FPS, 30)
            cap.set(cv2.CAP_PROP_BUFFERSIZE, 1)
            img = None
            for _ in range(12):
                ok, m = cap.read()
                img = m if ok else img
            if img is not None:
                color = float(np.ptp(img.astype(np.int16), axis=2).mean())
                print(f"camara {i} api {api}: {img.shape[1]}x{img.shape[0]} "
                      f"brillo {img.mean():.0f} color {color:.1f}", file=sys.stderr, flush=True)
                if color > 2:
                    if reserva:
                        reserva.release()
                    return cap
                if reserva is None:
                    reserva = cap
                    break
            cap.release()
    return reserva


def seguir(cap, mandar):
    """Llama a mandar(dict) por cada cuadro; termina si devuelve False."""
    det, escala = None, None
    fx, fy = Suave(), Suave()
    fallos = 0
    while True:
        ok, img = cap.read()
        if not ok:
            fallos += 1
            if fallos > 30:
                mandar({"error": "La cámara dejó de responder"})
                return
            time.sleep(0.02)
            continue
        fallos = 0
        h, w = img.shape[:2]
        h2 = round(h * ANCHO_IA / w)
        chica = cv2.resize(img, (ANCHO_IA, h2), interpolation=cv2.INTER_AREA)
        if det is None:
            det = cv2.FaceDetectorYN.create(MODELO, "", (ANCHO_IA, h2), 0.7)
        _, caras = det.detect(chica)
        if caras is None or len(caras) == 0:
            if mandar({"cara": False}) is False:
                return
            continue
        c = max(caras, key=lambda f: f[2] * f[3])  # la mas cercana
        ojo_a, ojo_b = c[4:6], c[6:8]
        medio = (ojo_a + ojo_b) / 2
        # Al girar la cara los ojos se juntan; el alto de la cara lo compensa.
        dist = max(float(np.hypot(*(ojo_a - ojo_b))), float(c[3]) * 0.36, 4.0)
        escala = dist if escala is None else escala + 0.1 * (dist - escala)
        cm = OJOS_CM / escala
        t = time.perf_counter()
        # La camara te ve de frente: tu derecha es la izquierda de la imagen.
        x = fx(-(float(medio[0]) - ANCHO_IA / 2) * cm, t)
        y = fy((float(medio[1]) - h2 / 2) * cm, t)
        if mandar({"cara": True, "x": round(x, 3), "y": round(y, 3)}) is False:
            return


def principal(puerto):
    s = socket.create_connection(("127.0.0.1", puerto))
    s.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)

    def mandar(m):
        try:
            s.sendall((json.dumps(m) + "\n").encode())
            return True
        except OSError:
            return False  # Godot apago la camara o se cerro

    cap = abrir_camara()
    if cap is None:
        mandar({"error": "No se encontró cámara, o está en uso o bloqueada en Privacidad"})
        return
    try:
        seguir(cap, mandar)
    finally:
        cap.release()


def prueba():
    t = time.perf_counter()
    cap = abrir_camara()
    print(f"abrir: {time.perf_counter() - t:.1f} s")
    if cap is None:
        print("SIN CAMARA")
        return
    fin, m = time.perf_counter() + 6, []

    def mandar(d):
        m.append(d)
        return time.perf_counter() < fin

    seguir(cap, mandar)
    cap.release()
    si = [d for d in m if d.get("cara")]
    print(f"{len(m) / 6:.1f} lecturas/s, cara en {len(si)} de {len(m)}")
    for d in si[::20]:
        print(d)


if __name__ == "__main__":
    prueba() if sys.argv[1] == "--prueba" else principal(int(sys.argv[1]))
