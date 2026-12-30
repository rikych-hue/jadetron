"""Prueba sin camara: finge a alguien que se mueve de lado a lado."""
import socket, sys, time, json, math
s = socket.create_connection(('127.0.0.1', int(sys.argv[1]))); t0 = time.time()
try:
    while True: t = time.time() - t0; s.sendall((json.dumps(dict(cara=True, x=-38 + 24 * math.sin(max(t - 2, 0) * .8), y=6 * math.sin(t * .5))) + '\n').encode()); time.sleep(1 / 30)
except OSError: pass
