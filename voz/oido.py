"""El oido usa el dictado de Claude Code (/voice): le pasa a tu Claude abierto la barra apretada y el Enter, y lee lo que va entendiendo para mostrarlo.
Aqui no se graba nada; el microfono y la transcripcion son de Claude Code. oido.py PID_DE_LA_VENTANA PUERTO"""
import sys, re, json, time, socket, pathlib, ctypes
from ctypes import wintypes as W
k = ctypes.WinDLL('kernel32', use_last_error=True); k.CreateFileW.restype = ctypes.c_void_p; k.CreateFileW.argtypes = [W.LPCWSTR, W.DWORD, W.DWORD, ctypes.c_void_p, W.DWORD, W.DWORD, ctypes.c_void_p]; k.CloseHandle.argtypes = [ctypes.c_void_p]
class Tecla(ctypes.Structure): _fields_ = [('tipo', W.WORD), ('_', W.WORD), ('baja', W.BOOL), ('veces', W.WORD), ('vk', W.WORD), ('scan', W.WORD), ('letra', W.WCHAR), ('modo', W.DWORD)]
class Info(ctypes.Structure): _fields_ = [('tam', W._COORD), ('cur', W._COORD), ('atr', W.WORD), ('win', W.SMALL_RECT), ('mx', W._COORD)]
k.WriteConsoleInputW.argtypes = [ctypes.c_void_p, ctypes.POINTER(Tecla), W.DWORD, ctypes.POINTER(W.DWORD)]; k.GetConsoleScreenBufferInfo.argtypes = [ctypes.c_void_p, ctypes.POINTER(Info)]; k.ReadConsoleOutputCharacterW.argtypes = [ctypes.c_void_p, W.LPWSTR, W.DWORD, W._COORD, ctypes.POINTER(W.DWORD)]
class Consola:      # la terminal donde vive Claude Code: solo se le pasan teclas y se lee lo que muestra
    def __init__(s, pid):
        k.FreeConsole()
        if not k.AttachConsole(pid): raise OSError('attach %d' % ctypes.get_last_error())
        s.i = k.CreateFileW('CONIN$', 0xC0000000, 3, None, 3, 0, None); s.o = k.CreateFileW('CONOUT$', 0xC0000000, 3, None, 3, 0, None)
    def tecla(s, vk, letra, scan):
        a = (Tecla * 2)(*[Tecla(1, 0, b, 1, vk, scan, letra, 0) for b in (1, 0)]); n = W.DWORD(); return bool(k.WriteConsoleInputW(s.i, a, 2, ctypes.byref(n)))
    def ve(s):
        f = Info(); k.GetConsoleScreenBufferInfo(s.o, ctypes.byref(f)); w = f.tam.X; r = []
        for y in range(f.win.Top, f.win.Bottom + 1):
            b = ctypes.create_unicode_buffer(w + 1); n = W.DWORD(); k.ReadConsoleOutputCharacterW(s.o, b, w, W._COORD(0, y), ctypes.byref(n)); r.append(b.value.rstrip())
        return r
    def cierra(s): k.CloseHandle(s.i); k.CloseHandle(s.o); k.FreeConsole()

CL = pathlib.Path.home() / '.claude'; TOPE = 120
def vivo(pid):
    h = k.OpenProcess(0x101000, False, pid)
    if not h: return False
    r = k.WaitForSingleObject(h, 0) != 0; k.CloseHandle(h); return r
def sesion():      # el Claude Code interactivo donde se escribio lo ultimo
    r = []
    for f in (CL / 'sessions').glob('*.json'):
        try: j = json.loads(f.read_text(encoding='utf-8'))
        except (OSError, ValueError): continue
        if j.get('kind') == 'interactive' and j.get('entrypoint') == 'cli' and vivo(int(j['pid'])): r.append((j.get('promptedAt') or j.get('startedAt') or 0, int(j['pid'])))
    return max(r)[1] if r else 0
def dictado():      # True si /voice esta listo para mantener apretado
    try: v = json.loads((CL / 'settings.json').read_text(encoding='utf-8')).get('voice') or {}
    except (OSError, ValueError): return False
    return bool(v.get('enabled')) and v.get('mode', 'hold') == 'hold'
def lee(ls):      # (hay renglon para escribir, texto, escuchando, nivel, aviso)
    raya = [i for i, l in enumerate(ls) if '\u2500' * 20 in l]; oye = any(re.search(r'listening\u2026|listening\.\.\.', l) for l in ls); aviso = next((l.strip() for l in ls if re.search(r'No speech detected|[Mm]icrophone|dictation stopped|[Vv]oice .*(unavailable|failed|error)', l) and not l.startswith(('\u25cf', ' ', '\u276f', '>')) or 'No speech detected' in l and l.startswith(' ' * 20)), '')
    if len(raya) < 2: return False, '', oye, 0, aviso
    a, b = raya[-2:]; c = ls[a + 1:b]
    if not c or not c[0].startswith(('\u276f', '>')) or re.match(r'.\s*\d+\.', c[0]): return False, '', oye, 0, aviso      # hay un menu o una pregunta: no se toca
    t = re.sub(r'\s+', ' ', ' '.join([c[0][1:]] + c[1:])).strip(); n = re.search(r'[\u2581-\u2588]', t); t = re.sub(r'\s*[\u2581-\u2588]\s*', ' ', t).strip()
    return True, '' if re.match(r'Try "|Press up to edit queued', t) else t, oye, (ord(n[0]) - 0x2580) / 8 if n else 0, aviso

def al_frente(pid):      # recien abierto, Windows puede dejar el teclado en la ventana anterior y la barra no llega: se lo pasa a Jadetron, una sola vez
    u = ctypes.WinDLL('user32'); u.GetForegroundWindow.restype = W.HWND; u.GetWindowThreadProcessId.argtypes = [W.HWND, ctypes.POINTER(W.DWORD)]; F = ctypes.WINFUNCTYPE(W.BOOL, W.HWND, W.LPARAM)
    for n in ('IsWindowVisible', 'SetForegroundWindow', 'BringWindowToTop'): getattr(u, n).argtypes = [W.HWND]
    def dueno(h): p = W.DWORD(); u.GetWindowThreadProcessId(h, ctypes.byref(p)); return p.value
    fin = time.time() + 12
    while time.time() < fin and vivo(pid):
        f = u.GetForegroundWindow()
        if f and dueno(f) == pid: return 'ya tenia' if time.time() > fin - 11.7 else 'lo tomo'
        r = []; u.EnumWindows(F(lambda h, _: (r.append(h) if u.IsWindowVisible(h) and dueno(h) == pid else None) or True), 0)
        if r:
            yo = k.GetCurrentThreadId(); otro = u.GetWindowThreadProcessId(f, None) if f else 0
            if otro: u.AttachThreadInput(yo, otro, True)
            u.BringWindowToTop(r[0]); u.SetForegroundWindow(r[0])
            if otro: u.AttachThreadInput(yo, otro, False)
        time.sleep(.3)
    return 'no se pudo'

def main():
    pid, puerto = int(sys.argv[1]), int(sys.argv[2]); k.SetConsoleCtrlHandler(None, True)
    so = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); so.connect(('127.0.0.1', puerto)); so.settimeout(.03); REG = pathlib.Path(__file__).with_name('oido_tarda.txt'); REG.unlink(missing_ok=True); viejo = ''
    def anota(x):      # hora, si el holograma esta prendido y que paso; nunca lo que se dice
        nonlocal viejo
        if x == viejo: return
        viejo = x
        try: tele = REG.with_name('gema.txt').read_text().strip()
        except OSError: tele = '-'
        try:
            with REG.open('a', encoding='utf-8') as h: h.write('%s %s %s\n' % (time.strftime('%H:%M:%S'), 'con' if tele == 'terminal' else 'sin', x))
        except OSError: pass
    def di(t):
        if t[0] == 'E': anota('aviso: ' + t[1:])
        elif t[0] in 'RM': anota({'R': 'entendio', 'M': 'mandado'}[t[0]])
        so.send(t.encode('utf-8'))
    anota('teclado: ' + al_frente(pid)); rev = 0.; borra = False; c = None; fase = ''; t0 = ts = tl = aviso = 0.; oyo = False; ult = ''; quieto = 0.; antes = ''
    def suelta():
        nonlocal c, fase
        if c: c.cierra()
        c = None; fase = ''
    def entra():      # se conecta al Claude abierto; solo si esta esperando que escribas
        nonlocal c
        p = sesion()
        if not p: di('ENo hay ningún Claude Code abierto'); return False
        try: c = Consola(p)
        except OSError: c = None; di('ENo pude conectarme con tu terminal'); return False
        if not lee(c.ve())[0]: suelta(); di('EClaude está mostrando un menú o una pregunta. Contéstala en la terminal'); return False
        return True
    def quita(t):
        for _ in range(len(t) + 4): c.tecla(0x08, '\x08', 0x0E)
    def envia(t):      # Enter, y comprueba que el renglon quedo vacio; si no entro, lo repite una vez
        for _ in range(2):
            c.tecla(0x0D, '\r', 0x1C); fin = time.time() + 1.2
            while time.time() < fin:
                time.sleep(.06); hay, x = lee(c.ve())[:2]
                if not hay or x != t: return True
        return False
    while vivo(pid):
        car = ''
        try: q = so.recv(64); car = q[1:].decode('utf-8', 'ignore'); q = q[:1]
        except socket.timeout: q = b''
        except OSError: time.sleep(.03); q = b''
        ya = time.time()
        if q and q not in b'KB': anota('pide ' + q.decode('ascii', 'ignore') + (' (ocupado: ' + fase + ')' if fase else ''))
        try:
            if q == b'S' and not fase: di('ENo alcancé a abrir el micrófono. Inténtalo otra vez')
            if q == b'O' and not fase:
                if not dictado(): di('EEscribe /voice hold en Claude Code para encender el dictado')
                elif entra(): fase = 'aprieta'; t0 = ya; oyo = borra = False; antes = ult = lee(c.ve())[1]
            elif q == b'S' and fase == 'aprieta': fase = 'espera'; ts = quieto = ya
            elif q == b'X' and fase: borra = True; fase = 'espera'; ts = quieto = ya      # cancelar: al terminar quita lo dictado
            elif q in (b'K', b'B') and not fase:      # escribe o borra en el renglon de Claude, junto a lo dictado
                if entra():
                    if q == b'B': c.tecla(0x08, '\x08', 0x0E)
                    else: [c.tecla(0x20 if x == ' ' else 0, x, 0x39 if x == ' ' else 0) for x in car if x.isprintable()]
                    suelta(); rev = ya + .25
            elif q in (b'M', b'X') and not fase:
                if entra():
                    t = lee(c.ve())[1]
                    if not t: di('ENo hay nada que mandar') if q == b'M' else None
                    elif q == b'M': di('M' + t[:300]) if envia(t) else di('ENo entró el Enter. Mándalo en la terminal')
                    else: quita(t)
                    time.sleep(.05); suelta()
            if fase:
                if fase == 'aprieta':
                    if ya - t0 > TOPE: fase = 'espera'; ts = quieto = ya; di('P')
                    else: c.tecla(0x20, ' ', 0x39)
                if ya - tl > .08:
                    tl = ya; hay, t, oye, nivel, av = lee(c.ve()); 
                    if oye and not oyo: anota('microfono abierto en %.2f s' % (ya - t0))
                    oyo = oyo or oye
                    if not hay: suelta(); di('EClaude abrió un menú. Contéstalo en la terminal'); continue
                    if oye and fase == 'aprieta': di('N%.2f' % nivel)
                    if t != ult: ult = t; quieto = ya; di('T' + t[:3000])
                    if fase == 'espera' and not oye and ya - ts > .5 and ya - quieto > .7:
                        sin = 'No speech' in av or not oyo or t == antes
                        if sin and ya - ts < 4 and oyo and 'No speech' not in av: continue      # la transcripcion puede tardar
                        if borra: quita(t); time.sleep(.05); suelta(); continue
                        suelta(); di('R' + t[:3000]) if not sin else di('E' + ('No te escuché. Inténtalo otra vez' if oyo else 'Mantén el botón un poco más y habla'))
                    elif fase == 'espera' and ya - ts > 25: suelta(); di('R' + t[:3000])
            elif rev and ya > rev:      # lee como quedo de verdad
                rev = 0.
                if entra(): t = lee(c.ve())[1]; suelta(); di('T' + t[:3000])
            elif ya - aviso > 1: aviso = ya; di('L1' if sesion() else 'L0')
        except OSError as e: suelta(); di('ESe cerró la terminal de Claude')
    if c: c.cierra()
if __name__ == '__main__': main()
