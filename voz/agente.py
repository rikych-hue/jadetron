"""Ayudantes en segundo plano para Tonatiuh. Cada uno trabaja en su propia carpeta (trabajos/...), puede leer y escribir ahi y buscar en internet, pero no ejecutar programas.
agente.py MODELO "tarea" """
import sys, os, json, time, shutil, pathlib, subprocess, re
A = pathlib.Path(__file__).resolve().parent; COLA = A / 'cola'; MODELOS = {'opus': 'claude-opus-5-6', 'sonnet': 'claude-sonnet-5-6', 'haiku': 'claude-haiku-5-5'}
def di(t): n = 'di_%d' % time.time_ns(); (COLA / (n + '.tmp')).write_text(t, encoding='utf-8'); (COLA / (n + '.tmp')).replace(COLA / (n + '.txt'))
if __name__ == '__main__':
    mod, tarea = sys.argv[1], sys.argv[2]; corto = re.sub(r'[^\w\sáéíóúñü-]', '', tarea)[:40].strip() or 'tarea'; D = A.parent / 'trabajos' / (time.strftime('%Y-%m-%d %H-%M-%S ') + corto); D.mkdir(parents=True, exist_ok=True); F = COLA / ('agente_%d.txt' % os.getpid())
    try:
        cl = shutil.which('claude') or str(pathlib.Path.home() / '.local/bin/claude.exe'); regla = 'Eres un ayudante que trabaja en segundo plano. Trabaja solo dentro de esta carpeta y guarda ahi el resultado en archivos con nombres claros. No puedes ejecutar programas: si la tarea lo necesita, dilo. No inventes datos. Al terminar contesta en espanol con una o dos frases cortas, para decirse en voz alta, con lo mas importante del resultado.'
        p = subprocess.Popen([cl, '-p', '--model', MODELOS[mod], '--tools', 'Read,Write,Edit,Grep,Glob,WebSearch', '--allowedTools', 'WebSearch', '--permission-mode', 'acceptEdits', '--strict-mcp-config', '--output-format', 'json', '--append-system-prompt', regla], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, encoding='utf-8', cwd=D, creationflags=0x08000000)
        F.write_text(json.dumps(dict(pid=p.pid, yo=os.getpid(), modelo=mod, tarea=corto, inicio=time.time())), encoding='utf-8'); x, _ = p.communicate(tarea, timeout=1800)
        if (D / 'cancelado').exists(): sys.exit()
        j = json.loads(x); r = (j.get('result') or '').strip(); (D / 'RESPUESTA.txt').write_text(r, encoding='utf-8'); di('El agente %s terminó: %s. %s' % (mod, corto, r[:350])) if not j.get('is_error') else di('El agente %s no pudo con: %s.' % (mod, corto))
    except subprocess.TimeoutExpired: p.kill(); di('El agente %s tardó demasiado y lo detuve: %s.' % (mod, corto))
    except (OSError, ValueError): di('El agente %s no pudo con: %s.' % (mod, corto)) if F.exists() else None
    finally: F.unlink(missing_ok=True)
