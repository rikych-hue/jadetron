"""Gema monitor: manda al holograma como va la PC (procesador, memoria, disco, tarjeta de video y temperaturas). Solo lee.
monitor.py PID_DE_GODOT PUERTO   |   monitor.py  (sin nada: lo imprime una vez)"""
import sys, time, json, socket, struct, ctypes, subprocess, psutil
from ctypes import wintypes as W
k = ctypes.WinDLL('kernel32'); k.CreateFileW.restype = ctypes.c_void_p; k.CreateFileW.argtypes = [W.LPCWSTR, W.DWORD, W.DWORD, ctypes.c_void_p, W.DWORD, W.DWORD, ctypes.c_void_p]; k.DeviceIoControl.argtypes = [ctypes.c_void_p, W.DWORD, ctypes.c_void_p, W.DWORD, ctypes.c_void_p, W.DWORD, ctypes.c_void_p, ctypes.c_void_p]
def disco_c():      # temperatura del disco, sin permisos de administrador; None si el disco no la da
    h = k.CreateFileW(r'\\.\PhysicalDrive0', 0, 3, None, 3, 0, None)
    if h in (None, ctypes.c_void_p(-1).value): return None
    try:
        for prop in (52, 51):
            q = struct.pack('<III', prop, 0, 0); b = ctypes.create_string_buffer(512); n = W.DWORD()
            if k.DeviceIoControl(h, 0x2D1400, q, 12, b, 512, ctypes.byref(n), None) and n.value >= 28:
                num = struct.unpack_from('<H', b.raw, 12)[0]; t = struct.unpack_from('<h', b.raw, 26)[0]
                if num and 0 < t < 120: return t
    finally: k.CloseHandle(ctypes.c_void_p(h))
def video():
    try: a = [float(x) for x in subprocess.run(['nvidia-smi', '--query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total', '--format=csv,noheader,nounits'], capture_output=True, text=True, timeout=4, creationflags=0x08000000).stdout.split('\n')[0].split(',')]; return a
    except Exception: return None
def mide(io, dt):
    m = psutil.virtual_memory(); d = psutil.disk_usage('C:/'); n = psutil.disk_io_counters(); v = video(); g = 2 ** 30
    r = {'cpu': psutil.cpu_percent(), 'ram': m.percent, 'ram_t': '%.1f de %.0f GB' % ((m.total - m.available) / g, m.total / g), 'disco': d.percent, 'disco_t': '%.0f GB libres' % (d.free / g), 'mb': (n.read_bytes + n.write_bytes - io.read_bytes - io.write_bytes) / 1e6 / dt, 'disco_c': disco_c()}
    if v: r.update(gpu=v[0], gpu_c=v[1], gpu_t='%.1f de %.0f GB' % (v[2] / 1024, v[3] / 1024))
    return r, n
io = psutil.disk_io_counters(); psutil.cpu_percent(); t = time.time()
if len(sys.argv) < 3: time.sleep(1); print(mide(io, 1)[0]); sys.exit()
con = socket.create_connection(('127.0.0.1', int(sys.argv[2])), 5); con.settimeout(1.0); time.sleep(.4)
while psutil.pid_exists(int(sys.argv[1])):
    try: r, io = mide(io, max(time.time() - t, .1)); t = time.time(); d = json.dumps(r).encode(); con.sendall(struct.pack('<IB', len(d) + 1, 3) + d)
    except OSError: break
    fin = time.time() + 1.5
    while time.time() < fin:
        try:
            if not con.recv(64): sys.exit()
        except socket.timeout: pass
        except OSError: sys.exit()
