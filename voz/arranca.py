"""Carga primero la libreria de Microsoft de esta carpeta (la del sistema es de 2017 y el motor de voz pide una mas nueva)."""
import ctypes, pathlib, sys
R = pathlib.Path(sys.prefix)
for n in ('vcruntime140', 'vcruntime140_1', 'msvcp140', 'msvcp140_1', 'msvcp140_2'):
    for d in (R / 'Scripts', R, R / 'Lib/site-packages', R / 'Library/bin'):
        p = d / (n + '.dll')
        if p.exists(): ctypes.WinDLL(str(p)); break
