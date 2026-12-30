"""Gema terminal: manda al holograma la imagen de la terminal que se uso al ultimo en esta PC. Solo la mira (no escribe en ella), nada se guarda ni sale de la computadora.
ventana.py PID_DE_GODOT PUERTO   |   ventana.py 0 0 abre  (abre una terminal con Claude si no hay ninguna)"""
import os, shutil, re, base64, subprocess, pathlib, sys, time, socket, struct, threading, ctypes, zlib, numpy as np, cv2
from ctypes import wintypes as W
PID, PUERTO = int(sys.argv[1]), int(sys.argv[2]); CLASES = ('CASCADIA_HOSTING_WINDOW_CLASS', 'ConsoleWindowClass', 'mintty', 'org.wezfurlong.wezterm', 'Alacritty')
u32, g32, k32 = ctypes.windll.user32, ctypes.windll.gdi32, ctypes.windll.kernel32; u32.SetProcessDPIAware(); k32.OpenProcess.restype = ctypes.c_void_p; k32.WaitForSingleObject.argtypes = [ctypes.c_void_p, W.DWORD]
g32.CreateCompatibleDC.restype = g32.CreateDIBSection.restype = g32.SelectObject.restype = ctypes.c_void_p; g32.CreateCompatibleDC.argtypes = [ctypes.c_void_p]; g32.SelectObject.argtypes = [ctypes.c_void_p] * 2; g32.DeleteObject.argtypes = [ctypes.c_void_p]; g32.CreateDIBSection.argtypes = [ctypes.c_void_p, ctypes.c_char_p, W.UINT, ctypes.POINTER(ctypes.c_void_p), ctypes.c_void_p, W.DWORD]; u32.PrintWindow.argtypes = [W.HWND, ctypes.c_void_p, W.UINT]
def terminal():      # las ventanas vienen de la de mas arriba a la de mas abajo: la primera terminal es la ultima que se uso
    r = []; b = ctypes.create_unicode_buffer(100)
    @ctypes.WINFUNCTYPE(W.BOOL, W.HWND, W.LPARAM)
    def ve(h, _):
        if u32.IsWindowVisible(h): u32.GetClassNameW(h, b, 100); r.append((bool(u32.IsIconic(h)), len(r), h)) if b.value in CLASES else None
        return True
    u32.EnumWindows(ve, 0); return min(r) if r else None
def abre(prueba):      # al abrir Jadetron: si no hay ninguna terminal, abre una con Claude y deja a Jadetron al frente
    if terminal() and not prueba: return
    antes = terminal(); wt = os.path.expandvars(r'%LOCALAPPDATA%\Microsoft\WindowsApps\wt.exe'); cl = shutil.which('claude') or str(pathlib.Path.home() / '.local/bin/claude.exe'); cl = [cl, '--model', 'claude-sonnet-5-6'] if not prueba else ['cmd', '/c', cl + ' --version & ping -n 7 127.0.0.1 >nul']
    dire = str(pathlib.Path.home())
    try:      # claude.json: carpeta, modelo y permisos con los que se abre
        import json; j = json.loads(pathlib.Path(__file__).with_name('claude.json').read_text(encoding='utf-8-sig')); d = os.path.expandvars(os.path.expanduser(str(j.get('carpeta') or '')))
        if os.path.isdir(d): dire = d
        if not prueba and re.fullmatch(r'[\w.\[\]-]+', str(j.get('modelo') or '')): cl[cl.index('--model') + 1] = j['modelo']
        if not prueba and j.get('permisos') in ('default', 'acceptEdits', 'plan', 'auto'): cl += ['--permission-mode', j['permisos']]
    except (OSError, ValueError): pass
    if os.path.exists(wt): subprocess.Popen([wt, '-w', 'new', '-d', dire] + cl)
    else: subprocess.Popen(cl, cwd=dire, creationflags=0x10)
    for _ in range(60):
        time.sleep(.2); q = terminal()
        if q and (not antes or q[2] != antes[2]):
            time.sleep(.6); g = u32.FindWindowW('Engine', None)
            if g: u32.SetWindowPos(q[2], g, 0, 0, 0, 0, 0x13); u32.SetForegroundWindow(g)
            print('abierta', q[2], 'jadetron al frente', bool(g) and u32.GetForegroundWindow() == g); return
if len(sys.argv) > 3: abre(sys.argv[3] == 'prueba'); sys.exit()
HP = k32.OpenProcess(0x100000, False, PID); viva = lambda: k32.WaitForSingleObject(HP, 0) != 0
con = socket.create_connection(('127.0.0.1', PUERTO), 5); con.settimeout(None); fin = threading.Event()
def manda(tipo, d): con.sendall(struct.pack('<IB', len(d) + 1, tipo) + d)
def oye():
    try:
        while con.recv(64): pass
    except OSError: pass
    fin.set()
threading.Thread(target=oye, daemon=True).start()
LP = subprocess.Popen(['powershell', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', str(pathlib.Path(__file__).with_name('lee_terminal.ps1'))], stdin=subprocess.PIPE, stdout=subprocess.PIPE, creationflags=0x08000000)
def letras(h):      # el texto que se ve en la terminal; '' si esa terminal no lo da
    try: LP.stdin.write(b'%d\n' % h); LP.stdin.flush(); return base64.b64decode(LP.stdout.readline()).decode('utf-8', 'ignore')
    except (OSError, ValueError): return ''
def acomoda(x):      # une los renglones que la terminal partio por ancho, para volver a partirlos con letra grande
    ls = x.replace('\r', '').split('\n'); an = max(map(len, ls), default=0); sal = []; ult = 0
    for l in ls:
        l = l.rstrip(); s = l.strip()
        if re.fullmatch(r'[\u2500-\u257f\s]+', s): s = ''
        if re.search(r'shift\+tab to cycle|Tip: |ctrl\+enter to send|Press up to edit|until auto-compact|esc to interrupt$', s) or s in ('>', '\u276f'): s = ''
        if not s:
            if sal and sal[-1]: sal.append('')
            ult = 0; continue
        nuevo = re.match(r'([>\u276f\u25cf\u23bf$*+\u2022\u00b7\u2700-\u27bf|\u2502-]|\d+[.)])\s?', s)
        if ult and not nuevo and ult + 1 + len(s.split()[0]) > an - 3: sal[-1] += ' ' + s
        else: sal.append(s)
        ult = len(l)
    return '\n'.join(sal[-40:]).strip()
dc = g32.CreateCompatibleDC(None); bm = None; tam = None; ant = None; hw = None; let = None; t_b = 0
try:
    while viva() and not fin.is_set():
        t = time.time()
        if t - t_b > .5:
            t_b = t; q = terminal(); hw = q[2] if q and not q[0] else None; l = 'EN VIVO' if hw else ('LA TERMINAL ESTÁ MINIMIZADA' if q else 'NO HAY TERMINAL ABIERTA')
            if l != let: let = l; manda(0, l.encode())
        x = letras(hw) if hw else ''
        if x.strip():
            x = acomoda(x)
            if x != ant: ant = x; manda(2, x.encode())
            time.sleep(.25); continue
        if hw:
            r = W.RECT(); u32.GetWindowRect(hw, ctypes.byref(r)); c = W.RECT(); u32.GetClientRect(hw, ctypes.byref(c)); p = W.POINT(0, 0); u32.ClientToScreen(hw, ctypes.byref(p)); w, h = r.right - r.left, r.bottom - r.top
            if w > 40 and h > 40 and c.bottom > 40:
                if (w, h) != tam:
                    bi = struct.pack('<IiiHHIIiiII', 40, w, -h, 1, 32, 0, 0, 0, 0, 0, 0) + b'\0' * 12; ptr = ctypes.c_void_p(); n = g32.CreateDIBSection(dc, bi, 0, ctypes.byref(ptr), None, 0); g32.SelectObject(dc, n); g32.DeleteObject(bm) if bm else None; bm = n; tam = (w, h); im = np.ctypeslib.as_array(ctypes.cast(ptr, ctypes.POINTER(ctypes.c_uint8)), (h, w, 4))
                u32.PrintWindow(hw, dc, 2); x, y = p.x - r.left, p.y - r.top; f = np.ascontiguousarray(im[y:y + c.bottom, x:x + c.right, :3]); k = zlib.crc32(f)
                if k != ant:
                    ant = k; f = f if f.shape[1] <= 1600 else cv2.resize(f, (1600, int(1600 * f.shape[0] / f.shape[1])), interpolation=cv2.INTER_AREA); manda(1, cv2.imencode('.jpg', f, [cv2.IMWRITE_JPEG_QUALITY, 92, cv2.IMWRITE_JPEG_SAMPLING_FACTOR, cv2.IMWRITE_JPEG_SAMPLING_FACTOR_444])[1].tobytes())
        time.sleep(max(.12 - (time.time() - t), .03))
except OSError: pass
finally: LP.stdin.close()
