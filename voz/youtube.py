"""Gema de YouTube: abre el reproductor oficial en una ventana escondida (perfil aparte) y manda su imagen al holograma. No descarga ni guarda videos.
youtube.py PID_DE_GODOT PUERTO "enlace o palabras" [mudo] [lista]   (lista: ensena resultados y espera a que elija; sin ella pone el primero)"""
import sys, re, json, time, socket, struct, threading, subprocess, ctypes, pathlib, urllib.parse, urllib.request, numpy as np, cv2
from ctypes import wintypes as W
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
A = pathlib.Path(__file__).resolve().parent; PID, PUERTO, PIDE = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3].strip(); MUDO = "mudo" in sys.argv[4:]; LISTA = "lista" in sys.argv[4:]; EXP = "explica" in sys.argv[4:]; WID = EXP or "widget" in sys.argv[4:]; AN, AL = 784, 441      # con este tamano YouTube manda 480p
u32, g32, k32 = ctypes.windll.user32, ctypes.windll.gdi32, ctypes.windll.kernel32; u32.SetProcessDPIAware(); k32.OpenProcess.restype = ctypes.c_void_p; k32.WaitForSingleObject.argtypes = [ctypes.c_void_p, W.DWORD]
for f in (u32.GetDC, g32.CreateCompatibleDC, g32.CreateDIBSection, g32.SelectObject): f.restype = ctypes.c_void_p
u32.GetDC.argtypes = [ctypes.c_void_p]; g32.CreateCompatibleDC.argtypes = [ctypes.c_void_p]; g32.SelectObject.argtypes = [ctypes.c_void_p] * 2; u32.PrintWindow.argtypes = [W.HWND, ctypes.c_void_p, W.UINT]; u32.SetWindowPos.argtypes = [W.HWND, ctypes.c_void_p] + [ctypes.c_int] * 4 + [W.UINT]
HP = k32.OpenProcess(0x100000, False, PID); viva = lambda: k32.WaitForSingleObject(HP, 0) != 0
con = socket.create_connection(('127.0.0.1', PUERTO), 5); con.settimeout(None); cand = threading.Lock(); con.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
def manda(tipo, d):
    with cand: con.sendall(struct.pack('<IB', len(d) + 1, tipo) + d)      # 0 letrero, 1 imagen
def videos(q):      # de un enlace o de palabras a videos
    m = re.search(r'(?:v=|youtu\.be/|shorts/|embed/|live/)([\w-]{11})', q)
    if m: return [{"id": m[1]}]
    h = urllib.request.urlopen(urllib.request.Request('https://www.youtube.com/results?hl=es&search_query=' + urllib.parse.quote(q), headers={'User-Agent': 'Mozilla/5.0', 'Accept-Language': 'es'}), timeout=12).read().decode('utf-8', 'ignore'); m = re.search(r'ytInitialData\s*=\s*', h); r = {}
    def busca(o):
        if isinstance(o, dict):
            v = o.get('videoRenderer')
            if v and v.get('videoId'): r.setdefault(v['videoId'], {'id': v['videoId'], 't': ''.join(x.get('text', '') for x in v.get('title', {}).get('runs', [])), 'c': ''.join(x.get('text', '') for x in v.get('ownerText', {}).get('runs', [])), 'd': v.get('lengthText', {}).get('simpleText', 'en vivo')})
            for x in o.values(): busca(x)
        elif isinstance(o, list):
            for x in o: busca(x)
    busca(json.JSONDecoder().raw_decode(h, m.end())[0]); return list(r.values())[:5]
vol = 70; elige = None; obra = False; version = 0; FW = A / 'widget.html'; FN = A / 'widget.json'; cola = []
try: nace = json.loads(FN.read_text(encoding='utf-8'))
except Exception: nace = {}
SIS = """Construyes widgets que se proyectan en un holograma. Contestas UNICAMENTE con una pagina HTML completa (empieza con <!doctype html>), sin explicaciones ni marcas de codigo.
Reglas: mide exactamente 784x441 px y no tiene barras de desplazamiento; fondo #0d0802, colores ambar #ffb84a, crema #fff0d6 y cian #8fe9ff; letra MUY grande y legible de lejos, textos en espanol; todo el espacio bien aprovechado; animaciones ligeras (setInterval, no mas de 10 por segundo).
Nadie puede dar clic ni teclear en ella: nada de botones ni campos; todo arranca solo. No hay internet: solo HTML, CSS, SVG, canvas y JS dentro de la pagina; no uses localStorage. Si piden algo que necesita internet (clima, noticias), muestra un letrero honesto que diga que ese dato no esta disponible; nunca inventes datos.
Ya existe la funcion nacio('nombre'): da los milisegundos (como Date.now()) en que aparecio por primera vez ese widget y los conserva entre cambios. Todo timer o cronometro DEBE calcularse con Date.now() - nacio('nombre-unico'). Al cambiar la pagina conserva los nombres que ya estaban; si piden reiniciar, usa un nombre nuevo. Al llegar a cero, un timer suena unos 5 segundos con WebAudio y parpadea, solo si llego a cero con la pagina abierta.
Datos reales de la PC cada 2 segundos: addEventListener('message', e => e.data.pc && ...) con {cpu, ram, disco} en porcentaje.
Si te doy la pagina actual, devuelve la pagina completa con el cambio pedido y conserva los demas widgets, acomodandolos para que todos quepan."""
SIS_E = """Eres Jadetron, un androide sereno que explica con dibujos animados en un holograma mientras habla. Contestas UNICAMENTE con escenas, sin nada antes ni despues. Son de 3 a 6 escenas, cada una exactamente asi:
@@@ lo que dices en voz alta en esta escena: una o dos frases cortas, claras y correctas, en espanol sencillo, sin simbolos ni formato
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 784 441">...</svg>
El dibujo muestra justo lo que dices: figuras reconocibles, flechas y pocas etiquetas (maximo 5, de 1 a 3 palabras, letra de 30 o mas). ESTILO: holograma vectorial, como plano tecnico de ciencia ficcion: todo son LINEAS de luz (stroke de 2 a 4), nunca rellenos solidos; las figuras llevan fill del mismo color con fill-opacity entre .06 y .16. Dales volumen con lineas interiores finas: esferas con meridianos y paralelos (elipses), cuerpos con malla de alambre, orbitas y cotas punteadas (stroke-dasharray), circulos concentricos, marcas de medicion pequenas. Colores: cian #8fe9ff principal, ambar #ffb84a para energia o lo importante, crema #fff0d6 para texto. No dibujes fondo ni cuadricula: ya existen. Nada encimado ni fuera del marco; deja 20 de margen.
Animalo con <style> (keyframes) o <animate>: las partes aparecen o se trazan en los primeros 2 segundos y despues hay un movimiento continuo que ayuda a entender (gira, fluye, late). Sin scripts, sin imagenes externas. Cada svg es compacto: menos de 60 lineas. Las escenas mantienen el mismo estilo y posicion de los objetos que se repiten.
Si no estas seguro de un dato, dilo; no inventes."""
escenas = []; letras = lambda t: re.sub(r'[^a-z0-9]', '', __import__('unicodedata').normalize('NFD', t.lower()))
def olvida():
    for f in (A / 'cola').glob('di_e*'): f.unlink(missing_ok=True)
def explica():      # dibuja escena por escena; cada una se dice y se ve en cuanto esta lista, mientras se dibuja la que sigue
    global obra, version
    import shutil, html; antes = ''
    while not fin.is_set():
        if not cola: time.sleep(.05); continue
        q = cola.pop(0); obra = True; olvida(); escenas.clear(); manda(0, q[:46].encode()); manda(2, 'Preparando el dibujo...'.encode()); x = ''; t = 0; c = [shutil.which('claude') or str(pathlib.Path.home() / '.local/bin/claude.exe'), '-p', '--model', 'claude-sonnet-5-6', '--tools', '', '--strict-mcp-config', '--no-session-persistence', '--output-format', 'stream-json', '--include-partial-messages', '--verbose', '--system-prompt', SIS_E]
        try:
            (A / 'charla-jadetron').mkdir(exist_ok=True); p = subprocess.Popen(c, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, cwd=A / 'charla-jadetron', creationflags=0x08000000); reloj = threading.Timer(150, p.kill); reloj.start(); p.stdin.write((('YA EXPLICASTE:\n' + antes + '\n\n' if antes else '') + 'EXPLICA: ' + q).encode()); p.stdin.close()
            for l in p.stdout:
                if fin.is_set() or cola: p.kill(); break
                try: j = json.loads(l)
                except ValueError: continue
                d = j.get('event', {}).get('delta', {}).get('text') if j.get('type') == 'stream_event' else None
                if not d: continue
                x += d
                while True:
                    m = re.search(r'@@@\s*(.+?)\s*(<svg.*?</svg>)', x, re.S)
                    if not m: break
                    x = x[m.end():]; escenas.append((m[1], m[2])); n = 'di_e%d' % time.time_ns(); (A / 'cola').mkdir(exist_ok=True); (A / 'cola' / (n + '.tmp')).write_text(m[1], encoding='utf-8'); (A / 'cola' / (n + '.tmp')).replace(A / 'cola' / (n + '.txt'))
                    if MUDO: print('escena %d %.1f %s' % (len(escenas), time.time() - T0, m[1]), flush=True)
                    if len(escenas) == 1: version = 1 + version // 100 * 100 + 100; time.sleep(.5); obra = False
                if not escenas and time.time() - t > .12: t = time.time(); manda(2, ('$ ' + '\n'.join(k[:80] for k in x.split('\n')[-12:])).encode())
            reloj.cancel(); p.wait(5)
        except (OSError, subprocess.SubprocessError): pass
        if escenas: antes = (antes + '\n' + q + ': ' + ' '.join(e[0] for e in escenas))[-3000:]
        elif not fin.is_set() and not cola: manda(2, 'No pude dibujarlo. Intenta otra vez.'.encode())
def dicho(t):      # Jadetron empezo a decir esta frase: pasa a su escena
    global version
    f = letras(t); k = version % 100 - 1
    for i in range(max(k, 0), len(escenas)):
        if f and f[:28] in letras(escenas[i][0]): version = version // 100 * 100 + i + 1; return
T0 = time.time()
def construye():      # atiende los pedidos uno por uno y ensena el codigo mientras se escribe
    global obra, version
    import shutil
    while not fin.is_set():
        if not cola: time.sleep(.05); continue
        q = cola.pop(0); obra = True; manda(0, ('Construyendo: ' + q)[:46].encode()); manda(2, 'Pensando el diseño...'.encode()); antes = FW.read_text(encoding='utf-8') if FW.exists() else ''; x = ''; t = 0
        try:
            c = [shutil.which('claude') or str(pathlib.Path.home() / '.local/bin/claude.exe'), '-p', '--model', 'claude-sonnet-5-6', '--tools', '', '--strict-mcp-config', '--no-session-persistence', '--output-format', 'stream-json', '--include-partial-messages', '--verbose', '--system-prompt', SIS]; (A / 'charla-jadetron').mkdir(exist_ok=True)
            p = subprocess.Popen(c, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, cwd=A / 'charla-jadetron', creationflags=0x08000000); reloj = threading.Timer(120, p.kill); reloj.start()
            p.stdin.write((('PAGINA ACTUAL:\n' + antes + '\n\n' if antes else '') + 'PEDIDO: ' + q).encode()); p.stdin.close()
            for l in p.stdout:
                if fin.is_set(): p.kill(); break
                try: j = json.loads(l)
                except ValueError: continue
                d = j.get('event', {}).get('delta', {}).get('text') if j.get('type') == 'stream_event' else None
                if d:
                    x += d
                    if time.time() - t > .12: t = time.time(); manda(2, ('$ ' + '\n'.join(k[:80] for k in x.split('\n')[-12:])).encode())
            reloj.cancel(); p.wait(5)
        except OSError: pass
        m = re.search(r'<!doctype html.*</html>', x, re.I | re.S)
        if m: FW.write_text(m[0], encoding='utf-8'); version += 1; manda(0, 'LISTO  //  ESPACIO PARA CAMBIARLO'.encode()); time.sleep(.7)
        else: manda(0, 'No pude construirlo, intenta otra vez'.encode()); manda(2, 'No pude construirlo. Intenta otra vez.'.encode()); time.sleep(3)
        obra = False
CASCO = """<!doctype html><meta charset=utf-8><title>GEMA YOUTUBE %d</title><style>html,body,iframe{margin:0;width:100%%;height:100%%;background:#0d0802;overflow:hidden;border:0;display:block}</style><iframe id=f sandbox="allow-scripts" allow="autoplay"></iframe><script>
let v=-1;addEventListener('message',e=>{if(e.source===f.contentWindow&&typeof e.data.nacio==='string')fetch('/g?'+encodeURIComponent(e.data.nacio))});
setInterval(async()=>{try{let n=await(await fetch('/n')).text();if(n!==v){v=n;f.src='/w?'+n}}catch(e){}},300);setInterval(async()=>{try{f.contentWindow.postMessage({pc:await(await fetch('/pc')).json()},'*')}catch(e){}},2000)</script>"""
def widget():
    if EXP: k = version % 100 - 1; return '<!doctype html><meta charset=utf-8><style>html,body{margin:0;height:100%;background:#0d0802;overflow:hidden}body{background-image:linear-gradient(#8fe9ff12 1px,transparent 1px),linear-gradient(90deg,#8fe9ff12 1px,transparent 1px);background-size:28px 28px}svg{filter:drop-shadow(0 0 5px #8fe9ff99);width:100%;height:100%;display:block;font-family:Segoe UI,sans-serif}</style>' + (escenas[k][1] if 0 <= k < len(escenas) else '')
    x = FW.read_text(encoding='utf-8') if FW.exists() else '<!doctype html><html></html>'; ay = '<script>const _N=%s;function nacio(i){i=String(i);if(!_N[i]){_N[i]=Date.now();parent.postMessage({nacio:i},"*")}return _N[i]}</script>' % json.dumps(nace).replace('<', '\\u003c')
    return re.sub(r'(<!doctype html[^>]*>)', lambda m: m[1] + ay, x, count=1, flags=re.I)
PAG = '''<!doctype html><meta charset=utf-8><title>GEMA YOUTUBE %d</title><style>html,body,#p{margin:0;width:100%%;height:100%%;background:#000;overflow:hidden;border:0}</style><div id=p></div><script>
let l=%s,i=0,p,m=%s;function onYouTubeIframeAPIReady(){p=new YT.Player('p',{width:'100%%',height:'100%%',videoId:l[0],playerVars:{autoplay:1,rel:0,playsinline:1,hl:'es'},events:{onReady:e=>{if(m)e.target.mute();else e.target.unMute();e.target.playVideo()},onError:e=>{i++;i<l.length?p.loadVideoById(l[i]):fetch('/e?'+e.data)},onStateChange:e=>{if(e.data==1){fetch('/t?'+encodeURIComponent(p.getVideoData().title));setTimeout(()=>fetch('/q?'+p.getPlaybackQuality()),6000)}}}});
setInterval(async()=>{try{let v=+(await(await fetch('/v')).text());if(!m&&p.isMuted())p.unMute();let c=p.getVolume();p.setVolume(c+(v-c)*.5)}catch(e){}},200)}</script><script src="https://www.youtube.com/iframe_api"></script>'''
class H(BaseHTTPRequestHandler):
    def log_message(s, *a): pass
    def do_GET(s):
        r = s.path; t = str(0 if MUDO else vol) if r == '/v' else (CASCO % PID if WID else PAG % (PID, json.dumps(ids), 'true' if MUDO else 'false')) if r == '/' else ''
        if WID and r == '/n': t = str(version)
        if WID and r.startswith('/w?'): t = widget()
        if WID and r == '/pc': import psutil; t = json.dumps({'cpu': psutil.cpu_percent(), 'ram': psutil.virtual_memory().percent, 'disco': psutil.disk_usage('C:/').percent})
        if WID and r.startswith('/g?'): nace.setdefault(urllib.parse.unquote(r[3:])[:60], int(time.time() * 1000)); FN.write_text(json.dumps(nace), encoding='utf-8')
        if r.startswith('/t?'): manda(0, urllib.parse.unquote(r[3:]).encode())
        if r.startswith('/q?') and MUDO: print('calidad', r[3:], flush=True)
        if r.startswith('/e?'): manda(0, 'Ese video no se deja proyectar'.encode())
        b = t.encode(); s.send_response(200); s.send_header('Content-Security-Policy', "sandbox allow-scripts; default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src data:; font-src data:; media-src data: blob:") if WID and r.startswith('/w?') else None; s.send_header('Content-Type', 'text/html; charset=utf-8'); s.send_header('Referrer-Policy', 'strict-origin-when-cross-origin'); s.send_header('Content-Length', str(len(b))); s.end_headers(); s.wfile.write(b)
def oye():      # Godot avisa cuando habla, para bajar el volumen
    global vol, elige
    try:
        resto = b''
        while True:
            d = con.recv(4096)
            if not d: break
            if WID:      # 0/1 volumen; W...renglon = pedido
                resto += d
                while resto:
                    if resto[:1] not in b'WS': resto = resto[1:]; continue
                    if b'\n' not in resto: break
                    es = resto[:1]; q, resto = resto[1:].split(b'\n', 1)
                    if es == b'S': dicho(q.decode('utf-8', 'ignore')); continue
                    cola.append(q.decode('utf-8', 'ignore').strip()[:400])
                continue
            for q in d.decode('ascii', 'ignore'):
                if q in '01': vol = 14 if q == '1' else 70
                elif q in 'abcde': elige = 'abcde'.index(q)
    except OSError: pass
    fin.set()
fin = threading.Event(); threading.Thread(target=oye, daemon=True).start(); manda(0, ('Pensando...' if EXP else 'TUS WIDGETS' if WID else 'Buscando...').encode())
if WID: cola.extend([PIDE] if PIDE else []); obra = bool(PIDE); threading.Thread(target=explica if EXP else construye, daemon=True).start()
try: ids = [{'id': ''}] if WID else videos(PIDE)
except Exception: ids = []
if not ids: manda(0, 'No encontré ese video'.encode()); time.sleep(4); sys.exit()
if LISTA and 't' in ids[0]:      # ensena los resultados y espera a que elija
    manda(4, json.dumps(ids).encode()); manda(0, '¿CUÁL QUIERES VER?'.encode())
    while elige is None or elige >= len(ids):
        if fin.is_set() or not viva(): sys.exit()
        time.sleep(.05)
    manda(0, ids[elige]['t'].encode()); ids = [ids[elige]]
ids = [v['id'] for v in ids]; srv = ThreadingHTTPServer(('127.0.0.1', 0), H); threading.Thread(target=srv.serve_forever, daemon=True).start()
EDGE = next(p for p in (pathlib.Path(r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'), pathlib.Path(r'C:\Program Files\Google\Chrome\Application\chrome.exe')) if p.exists())
nav = subprocess.Popen([str(EDGE), '--app=http://localhost:%d/' % srv.server_port, '--user-data-dir=' + str(A / 'nav'), '--no-first-run', '--no-default-browser-check', '--autoplay-policy=no-user-gesture-required', '--disable-features=CalculateNativeWinOcclusion,msEdgeFirstRunExperience,msEfficiencyMode,IntensiveWakeUpThrottling', '--disable-backgrounding-occluded-windows', '--disable-renderer-backgrounding', '--disable-background-timer-throttling', '--disable-direct-composition-video-overlays', '--disable-sync', '--disable-background-mode', '--force-device-scale-factor=1', '--window-position=-3000,0', '--window-size=%d,%d' % (AN + 16, AL + 39)])
def duena(h): p = W.DWORD(); u32.GetWindowThreadProcessId(h, ctypes.byref(p)); return p.value      # el navegador que de verdad tiene la ventana (puede no ser el que lance)
def cierra(h):      # cierra la ventana de la gema; el navegador completo solo si no le queda otra ventana a la vista (por ejemplo, la de configurar)
    if not h: subprocess.run(['taskkill', '/F', '/T', '/PID', str(nav.pid)], capture_output=True, creationflags=0x08000000); return
    pid = duena(h); u32.PostMessageW(h, 0x10, 0, 0); t = time.time()
    while u32.IsWindow(h) and time.time() - t < 2: time.sleep(.05)
    otras = []; b = ctypes.create_unicode_buffer(200)
    @ctypes.WINFUNCTYPE(W.BOOL, W.HWND, W.LPARAM)
    def ve(q, _):
        if q != h and u32.IsWindowVisible(q) and duena(q) == pid: u32.GetWindowTextW(q, b, 200); otras.append(q) if b.value else None
        return True
    u32.EnumWindows(ve, 0)
    if pid and not otras: subprocess.run(['taskkill', '/F', '/T', '/PID', str(pid)], capture_output=True, creationflags=0x08000000)
def escucha(base):      # mide que tan fuerte suena ESTE reproductor (solo el nivel; no graba nada) y se lo manda a Jadetron
    try:
        import comtypes, psutil; from pycaw.pycaw import AudioUtilities, IAudioMeterInformation
        comtypes.CoInitialize(); med = []; t_b = 0
        while not fin.is_set():
            if not med and time.time() - t_b > .7:
                t_b = time.time(); yo = psutil.Process(base); mios = {base} | {h.pid for h in yo.children(recursive=True)}; med = [s._ctl.QueryInterface(IAudioMeterInformation) for s in AudioUtilities.GetAllSessions() if s.ProcessId in mios]
            try: n = max((q.GetPeakValue() for q in med), default=0.)
            except comtypes.COMError: med = []; n = 0.
            manda(5, struct.pack('<f', min(n, 1.))); time.sleep(.02)
    except Exception as e: MUDO and print('sin medidor', repr(e), flush=True)
def ventana():
    r = []; b = ctypes.create_unicode_buffer(200)
    @ctypes.WINFUNCTYPE(W.BOOL, W.HWND, W.LPARAM)
    def ve(h, _): u32.GetWindowTextW(h, b, 200); r.append(h) if 'GEMA YOUTUBE %d' % PID in b.value and u32.IsWindowVisible(h) else None; return True
    u32.EnumWindows(ve, 0); return r[0] if r else None
try:
    t0 = time.time(); hw = None
    while not hw and time.time() - t0 < 20 and viva() and not fin.is_set(): hw = ventana(); time.sleep(.05)
    if hw:
        if not WID: threading.Thread(target=escucha, args=(duena(hw),), daemon=True).start()
        u32.SetWindowLongW(hw, -20, u32.GetWindowLongW(hw, -20) | 0x80 | 0x80000 | 0x20 | 0x08000000); u32.SetLayeredWindowAttributes(hw, 0, 1, 2); u32.SetWindowPos(hw, 1, 40, 40, 0, 0, 0x0001 | 0x0010)      # invisible, atras de todo y sin recibir clics
        r = W.RECT(); u32.GetWindowRect(hw, ctypes.byref(r)); w, h = r.right - r.left, r.bottom - r.top; cr = W.RECT(); u32.GetClientRect(hw, ctypes.byref(cr)); pt = W.POINT(0, 0); u32.ClientToScreen(hw, ctypes.byref(pt)); ox, oy = pt.x - r.left, pt.y - r.top
        dc = g32.CreateCompatibleDC(None); bi = struct.pack('<IiiHHIIiiII', 40, w, -h, 1, 32, 0, 0, 0, 0, 0, 0) + b'\0' * 12; ptr = ctypes.c_void_p(); g32.CreateDIBSection.argtypes = [ctypes.c_void_p, ctypes.c_char_p, W.UINT, ctypes.POINTER(ctypes.c_void_p), ctypes.c_void_p, W.DWORD]; bm = g32.CreateDIBSection(dc, bi, 0, ctypes.byref(ptr), None, 0); g32.SelectObject(dc, bm); im = np.ctypeslib.as_array(ctypes.cast(ptr, ctypes.POINTER(ctypes.c_uint8)), (h, w, 4)); ant = None
        while viva() and not fin.is_set() and u32.IsWindow(hw):
            if obra: ant = None; time.sleep(.05); continue
            t = time.time(); u32.PrintWindow(hw, dc, 2); f = im[oy:oy + cr.bottom, ox:ox + cr.right, :3]; f = f[f.shape[0] - f.shape[1] * 9 // 16:] if f.shape[0] > f.shape[1] * 9 // 16 else f
            # sin la barra de titulo que dibuja el navegador dentro de su ventana
            hu = f[::16, ::16].astype(np.int32).sum()
            if hu != ant: ant = hu; manda(1, cv2.imencode('.jpg', f, [1, 82])[1].tobytes())
            time.sleep(max(.036 - (time.time() - t), .002))
except OSError: pass
finally: EXP and olvida(); cierra(hw)
