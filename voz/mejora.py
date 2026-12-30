"""Jadetron se modifica solo cuando se lo piden en su terminal: Claude edita una COPIA del programa (sin poder ejecutar nada), se revisa, se aplica, se cierra y se vuelve a abrir.
Si no abre bien, regresa solo a como estaba. Este archivo no se deja cambiar: es la red de seguridad.
mejora.py PID cambia "que cambiar" | mejora.py PID deshaz | mejora.py PID reinicia | mejora.py PID cierra"""
import sys, re, json, time, shutil, filecmp, pathlib, subprocess, py_compile
A = pathlib.Path(__file__).resolve().parent; R = A.parent; COLA = A / 'cola'; COPIAS = R / 'copias'; TALLER = R / 'taller'; PID = int(sys.argv[1]); QUE = sys.argv[2]; PIDE = sys.argv[3] if len(sys.argv) > 3 else ''
GODOT = next((R / 'herramientas').glob('Godot_v*_win64.exe')); TIPOS = ('.gd', '.gdshader', '.gdshaderinc', '.py', '.ps1'); NADA = 0x08000000
def codigo(base): return [f.relative_to(base) for d in ('godot', 'voz') for f in sorted((base / d).glob('*')) if f.suffix in TIPOS and f.name != 'mejora.py']
def avisa(t): 
    with open(COLA / 'pantalla.log', 'a', encoding='utf-8') as h: h.write(json.dumps(dict(tipo='hace', texto=t), ensure_ascii=False) + '\n')
def di(t): (COLA / 'di.tmp').write_text(t, encoding='utf-8'); (COLA / 'di.tmp').replace(COLA / 'di.txt')
def cierra(pid): subprocess.run(['taskkill', '/F', '/PID', str(pid)], capture_output=True, creationflags=NADA); time.sleep(1.5)
def abre():      # abre y vigila que de verdad arranque; devuelve (bien, pid)
    e = A / 'estado.txt'; e.unlink(missing_ok=True); log = COLA / 'arranque.txt'; log.unlink(missing_ok=True); p = subprocess.Popen([str(GODOT), '--path', str(R / 'godot'), '--log-file', str(log), '--', '--platica'], creationflags=0x8 | 0x200); t = time.time()
    while time.time() - t < 40 and p.poll() is None and not e.exists(): time.sleep(.3)
    time.sleep(5); x = log.read_text(encoding='utf-8', errors='ignore') if log.exists() else ''; return p.poll() is None and e.exists() and not re.search(r'SCRIPT ERROR|SHADER ERROR|Parse Error', x), p.pid
def revisa(b):      # revisa sin abrir ventana
    for f in codigo(b):
        if f.suffix == '.py':
            try: py_compile.compile(str(b / f), cfile=str(b / 'revisa.pyc'), doraise=True)
            except py_compile.PyCompileError as e: return str(e)
        if f.suffix == '.gd':
            q = subprocess.run([str(GODOT), '--headless', '--path', str(b / 'godot'), '--check-only', '--script', 'res://' + f.name], capture_output=True, text=True, encoding='utf-8', errors='ignore', timeout=60, creationflags=NADA); x = q.stdout + q.stderr
            if 'Parse Error' in x: return x[:1500]
REGLAS = """Eres Jadetron, un personaje 3D hecho en Godot 4.8 (carpeta godot/, GDScript con TABULADORES) con ayudantes en Python (carpeta voz/). La persona te pide cambiar tu propio programa. Estas en una copia de trabajo.
Archivos: godot/cara.gd (cuerpo, mirada, teclas), godot/holograma.gd (gemas: terminal, youtube, monitor, widgets), godot/personaje.gdshaderinc y demas shaders (colores y brillos), voz/voz.py (voz y ordenes escritas), voz/youtube.py (video y widgets), voz/monitor.py, voz/ventana.py.
Haz el cambio mas chico que cumpla lo pedido, sin romper lo demas. No puedes ejecutar nada; revisa bien lo que escribes. No borres archivos de la persona, no guardes ni mandes imagenes de la camara, no mandes datos a internet y no quites avisos de privacidad. Si lo pedido no se puede o seria danino, no cambies nada y dilo.
Al terminar contesta en espanol con UNA frase corta, para decirse en voz alta, sin nombres de archivos."""
def aplica(de, fs):
    for f in fs: (R / f).parent.mkdir(exist_ok=True); shutil.copy2(de / f, R / f)
def guarda():
    c = COPIAS / time.strftime('%Y-%m-%d %H-%M-%S'); c.mkdir(parents=True)
    for f in codigo(R): (c / f).parent.mkdir(exist_ok=True); shutil.copy2(R / f, c / f)
    return c
def regresa(c):
    viejos = codigo(c)
    for f in codigo(R):
        if f not in viejos: (R / f).unlink()      # archivo nuevo que creo el cambio
    aplica(c, viejos)
if QUE == 'cierra': cierra(PID)
elif QUE == 'reinicia': cierra(PID); abre()
elif QUE == 'deshaz':
    cs = sorted(p for p in COPIAS.glob('*') if p.is_dir() and not p.name.endswith('usada')) if COPIAS.exists() else []
    if not cs: di('No tengo ningún cambio que deshacer.'); sys.exit()
    cierra(PID); regresa(cs[-1]); cs[-1].rename(cs[-1].with_name(cs[-1].name + ' usada')); di('Listo, regresé a como estaba antes del último cambio.'); abre()
elif QUE == 'cambia':
    candado = COLA / 'cambiando'
    if candado.exists() and time.time() - candado.stat().st_mtime < 900: di('Todavía estoy trabajando en el cambio anterior.'); sys.exit()
    candado.touch()
    try:
        shutil.rmtree(TALLER, ignore_errors=True)
        for f in codigo(R): (TALLER / f).parent.mkdir(parents=True, exist_ok=True); shutil.copy2(R / f, TALLER / f)
        for n in ('project.godot', 'cara.tscn'): shutil.copy2(R / 'godot' / n, TALLER / 'godot' / n)
        cl = shutil.which('claude') or str(pathlib.Path.home() / '.local/bin/claude.exe'); base = [cl, '-p', '--model', 'claude-sonnet-5-6', '--tools', 'Read,Edit,Write,Grep,Glob', '--permission-mode', 'acceptEdits', '--strict-mcp-config', '--output-format', 'json', '--append-system-prompt', REGLAS]; ses = None; pide = PIDE; malo = None
        for vez in range(3):
            avisa('Modificando mi programa...' if not vez else 'Corrigiendo un detalle...'); q = subprocess.run(base + (['--resume', ses] if ses else []), input=pide, capture_output=True, text=True, encoding='utf-8', cwd=TALLER, timeout=600, creationflags=NADA); j = json.loads(q.stdout); ses = j.get('session_id'); dice = (j.get('result') or '').strip()[:400]
            nuevos = [f for f in codigo(TALLER) if not (R / f).exists() or not filecmp.cmp(TALLER / f, R / f, shallow=False)]
            if not nuevos or j.get('is_error'): di(dice or 'No hice ningún cambio.'); sys.exit()
            avisa('Revisando el cambio...'); malo = revisa(TALLER)
            if not malo: break
            pide = 'La revision encontro este error, corrigelo:\n' + malo
        if malo: di('No me salió bien el cambio, así que no toqué nada.'); sys.exit()
        c = guarda(); aplica(TALLER, nuevos); avisa('Me cierro y vuelvo...'); cierra(PID); di('Ya volví. ' + dice); bien, p = abre()
        if not bien: cierra(p); regresa(c); shutil.rmtree(c); di('El cambio no funcionó, así que regresé a como estaba.'); abre()
    except (OSError, ValueError, subprocess.SubprocessError) as e: (COLA / 'mejora_error.txt').write_text(repr(e), encoding='utf-8'); di('No pude hacer el cambio. No toqué nada.')
    finally: candado.unlink(missing_ok=True)
