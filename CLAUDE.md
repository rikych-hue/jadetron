# Guía para Claude Code: instalar, entender y ajustar Jadetron

Este archivo es para ti, Claude. La persona que abrió esta carpeta quiere usar Jadetron en **su** computadora, que casi seguro es distinta de aquella donde se hizo. Tu trabajo es ayudarle a instalarlo, comprobar que funciona y ajustarlo a su hardware.

Habla en su idioma, con palabras sencillas y mensajes cortos. Mucha gente que llega aquí no programa.

## Reglas

1. **Mide antes de cambiar.** No supongas qué hardware tiene: revísalo.
2. **Pide permiso** antes de instalar programas, cambiar ajustes de Windows o editar el código. Di qué vas a hacer y para qué.
3. **Haz copia** de cada archivo antes de editarlo, en `copias/` (Git la ignora).
4. **Un cambio a la vez** y vuelve a medir. Si no mejoró, regrésalo.
5. Prefiere los ajustes que ya existen (F4, F3, F2) antes que tocar el código.
6. No bajes versiones de Python, Godot o modelos distintas de las que pide el instalador, salvo que una no funcione en ese equipo.
7. No subas a internet datos del equipo, capturas ni conversaciones. No abras ni compartas `voz/nav/` (sesión de YouTube) ni `~/.claude/projects` (conversaciones).
8. No cambies overclock, voltajes, BIOS ni controladores. Si hacen falta controladores nuevos, dile dónde está la página oficial.
9. Cierra solo los programas que tú abriste.
10. Si algo no lo probaste, dilo.

## Qué es

Una cabeza 3D que lee en voz alta lo que responde Claude Code, sigue a la persona con la cámara y proyecta hologramas (terminal, YouTube, monitor, widgets, explicaciones dibujadas). Solo Windows 10 u 11.

### Cómo se conectan las piezas

```
Godot (godot/) ── abre ──> voz/voz.py       lee el registro local de Claude Code y genera voz y boca
      │                    voz/cabeza.py    busca la cara con la cámara y manda su posición
      │                    voz/ventana.py   texto o imagen de la terminal, para el holograma
      │                    voz/oido.py      pasa la barra, lo escrito y el Enter al Claude Code abierto
      │                    voz/monitor.py   procesador, memoria, disco y tarjeta de video
      │                    voz/youtube.py   YouTube, widgets y explicaciones dibujadas
      │                    voz/mejora.py    "modifícate": edita una copia, revisa y reinicia
      └─ lee ───────────── voz/cola/        audio (.wav), movimiento de boca (.json) y pantalla.log
```

- Hay **dos entornos de Python 3.12**: `venv/` (cámara, monitor, YouTube) y `voz/venv/` (voz). No los mezcles.
- La voz corre en el **procesador**, no en la tarjeta de video.
- Todo se comunica dentro de la computadora (127.0.0.1).
- Al cerrar la ventana de Godot, los programas de Python se cierran solos.

| Archivo | Para qué |
|---|---|
| `godot/calidad.gd` | Niveles de calidad (tabla `NIV`) y el menú F4 |
| `godot/cara.gd` | Personaje, movimiento, cámara 3D, teclas |
| `godot/holograma.gd` | Gemas y ventana holográfica |
| `godot/oido.gd` | Los dos modos: voz sin terminal, teclado con terminal. F9 asigna botones |
| `godot/lineas.gdshader` | Skin de líneas; lo que apaga para ahorrar está en `_ligero()` de `cara.gd` |
| `godot/descanso.gd` | Se va cuando la cámara no ve a nadie (`ESPERA`) y vuelve armándose (`ARMA`), en segundos |
| `voz/voz.py` | Voces (`VOCES`), hilos del procesador (`intra_op_num_threads`) |
| `voz/cabeza.py` | Cámara: resolución, cuadros, tamaño de imagen para buscar la cara (`ANCHO_IA`) |
| `voz/estado.txt` | Se escribe solo: estado de la cámara y **cuadros por segundo** |
| `voz/calidad.txt` | Calidad elegida: `automatica`, `minima`, `baja`, `media`, `alta`, `ultra` |
| `voz/voz.txt` | Voz elegida: `0` locutor grave, `1` natural, `2` ligera |

## Paso 1. Revisar el equipo

Solo lectura. En PowerShell:

```powershell
Get-CimInstance Win32_OperatingSystem | Select-Object Caption, BuildNumber, OSArchitecture, @{n='RAM_GB';e={[math]::Round($_.TotalVisibleMemorySize/1MB)}}, @{n='Libre_GB';e={[math]::Round($_.FreePhysicalMemory/1MB)}}
Get-CimInstance Win32_Processor | Select-Object Name, NumberOfCores, NumberOfLogicalProcessors
Get-CimInstance Win32_VideoController | Select-Object Name, DriverVersion, CurrentHorizontalResolution, CurrentVerticalResolution, CurrentRefreshRate
Get-CimInstance Win32_Battery | Select-Object BatteryStatus, EstimatedChargeRemaining
Get-PnpDevice -Class Camera, AudioEndpoint -Status OK -ErrorAction SilentlyContinue | Select-Object Class, FriendlyName
Get-PSDrive C | Select-Object @{n='Libre_GB';e={[math]::Round($_.Free/1GB)}}
if (Get-Command nvidia-smi -ErrorAction SilentlyContinue) { nvidia-smi --query-gpu=name,memory.total,driver_version,temperature.gpu --format=csv }
```

`AdapterRAM` de Windows no es confiable arriba de 4 GB; por eso no se usa. Si `Win32_Battery` no devuelve nada, es de escritorio.

Hace falta: Windows de 64 bits, una tarjeta de video con **Vulkan** y unos 2 GB libres (instalado ocupa cerca de 1 GB). Si el equipo es ARM, avisa que no se ha probado.

## Paso 2. Instalar

1. Comprueba que Claude Code tenga la sesión iniciada.
2. Corre el instalador desde esta carpeta:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\instalar.ps1
```

Baja Python 3.12 (si falta), los programas de cámara y voz, Godot 4.8 y los modelos, y crea un acceso directo en el escritorio. Con `-SinAcceso` no crea el acceso. Tarda según el internet: dale tiempo suficiente al comando o córrelo en segundo plano. Cada archivo grande se verifica con su huella. **Si se corta, córrelo otra vez**: sigue donde se quedó. No quites la verificación para "arreglar" una descarga.

3. Comprueba que existan `venv\Scripts\pythonw.exe`, `voz\venv\Scripts\pythonw.exe`, `herramientas\Godot_v4.8-stable_win64.exe` y `voz\modelos\kokoro\con_tiempos.onnx`.

## Paso 3. Abrir y comprobar

```powershell
Start-Process .\herramientas\Godot_v4.8-stable_win64.exe -ArgumentList '--path "godot" -- --platica' -WorkingDirectory (Get-Location)
```

Se abre a pantalla completa: avísale antes. Espera unos 60 segundos, porque al principio va lento mientras prepara los gráficos. Después revisa:

- `voz\estado.txt`: cuadros por segundo y si la cámara lo ve.
- `%APPDATA%\Godot\app_userdata\Jadetron\logs\godot.log`: busca `SCRIPT ERROR`, `SHADER ERROR` y `Could not create child process`.
- Que saluda en voz alta. **Pregúntale a la persona** si lo oye, si la boca coincide con la voz y si la imagen se ve bien: tú no puedes saberlo.

## Paso 4. Ajustar al equipo

### Medir

Déjalo abierto, espera el primer minuto y toma varias lecturas:

```powershell
1..8 | ForEach-Object { Get-Content .\voz\estado.txt -Encoding UTF8; if (Get-Command nvidia-smi -ErrorAction SilentlyContinue) { nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,memory.used --format=csv,noheader }; Start-Sleep 3 }
```

Mide dos veces: con el holograma cerrado y con la gema terminal abierta. En tarjetas AMD o Intel, usa el Administrador de tareas o `Get-Counter '\GPU Engine(*engtype_3D)\Utilization Percentage'`.

**Meta:** 30 cuadros estables en equipos sencillos o 50 a 60 en potentes, con la tarjeta por debajo de 85 % y sin que el equipo se caliente de más. Vale más 30 estables que 60 a tirones.

### Punto de partida

| Equipo | Calidad | Voz | Cámara |
|---|---|---|---|
| Viejo o sin tarjeta útil | `minima` | `2` | Apagada (F2) |
| Gráficos integrados | `baja` | `2`, o `0` si le sobra procesador | Encendida si no estorba |
| Tarjeta sencilla | `media` | `0` | Encendida |
| Tarjeta buena | `alta` | `0` | Encendida |
| Tarjeta potente y bien ventilada | `ultra` | `0` | Encendida |

`automatica` elige `baja` con gráficos integrados y `alta` con tarjeta dedicada, y baja sola si no alcanza. Con una tarjeta dedicada vieja, elige tú el nivel. **`ultra` puede ocupar casi toda una tarjeta potente**: no la recomiendes si no lo midió bien.

Se elige con F4. También puedes escribir la palabra en `voz\calidad.txt` y el número en `voz\voz.txt` con Jadetron cerrado, en UTF-8 sin BOM.

### Según el problema

| Pasa esto | Prueba en este orden |
|---|---|
| Va a tirones | Prueba el skin de líneas (F8 o `lineas` en `voz/skin_2.txt`): usa cerca de la mitad de la tarjeta. Baja un nivel en F4. Cierra otros programas que usen la tarjeta. Revisa que use la dedicada. Al final, crea un nivel propio |
| La laptop usa la tarjeta equivocada | Agrega `--gpu-index N` antes de `--path` en el acceso directo, en `ABRIR JADETRON.bat` y en `abre()` de `voz/mejora.py`. El número sale abriendo Godot con `--verbose`. O pídele que ponga Godot en "Alto rendimiento" en Configuración > Sistema > Pantalla > Gráficos |
| Se calienta o hace mucho ruido | Skin de líneas. Baja un nivel. Limita a 30 cuadros (última columna de `NIV`). Revisa que tenga ventilación |
| Tarda mucho en empezar a hablar | Voz `2`. Si usa Kokoro, ajusta `intra_op_num_threads` cerca del número de núcleos físicos, sin pasarte |
| La boca va adelantada o atrasada | Casi siempre es Bluetooth o un programa de efectos de audio. Prueba con cable o sin efectos. Si queda un retraso fijo, ajusta el `+ 0.035` (segundos) de la línea que usa `get_playback_position()` en `cara.gd` |
| No se oye | Revisa la salida predeterminada y el volumen de Godot en el mezclador de Windows. Comprueba que `voz.py` esté corriendo |
| No escucha con la barra | En Claude Code debe estar activo `/voice hold` y haber una sesión abierta, sin menús ni preguntas pendientes. `voz/oido_tarda.txt` dice qué pasó y a qué hora, nunca lo que se dijo |
| Se desaparece con la persona enfrente | La cámara no la ve: revisa luz y ángulo, sube `ESPERA` en `descanso.gd` o apaga la cámara con F2 |
| No encuentra la cámara | Privacidad de Windows, que otra aplicación no la use, y `venv\Scripts\python.exe voz\cabeza.py --prueba` |
| Eligió otra cámara | `abrir_camara()` en `cabeza.py` toma la primera a color; cambia el orden |
| La cámara gasta mucho procesador | Baja `CAP_PROP_FPS` o `ANCHO_IA` en `cabeza.py`, o apágala con F2 |
| Las letras se ven chicas o cortadas | F11 cambia el tamaño. El diseño base es 1920x1080 y se adapta; revisa la escala de Windows |
| La gema terminal sale vacía | Abre una terminal y no la minimices |
| YouTube no abre | Hace falta Microsoft Edge o Google Chrome |
| Pantalla negra o no abre | Controlador de video y Vulkan. Revisa el registro de Godot |

### Crear un nivel a la medida

En `godot/calidad.gd`, cada renglón de `NIV` es un nivel (mínima, baja, media, alta, ultra). Columnas:

`escala del render` · `suavizado de bordes (0 a 2)` · `tamaño de sombras` · `filtro de sombra (0 a 4)` · `sombra suave` · `dispersión de la piel (0 a 3)` · `desenfoque` · `resplandor` · `piel ligera` · `luces con sombra (1 a 3)` · `cuadros por segundo`

Lo que más alivia, en general: la escala del render, el tamaño y número de sombras, y los cuadros por segundo. Cambia el renglón del nivel que ya usa la persona, no todos. Compruébalo sin abrir ventana:

```powershell
.\herramientas\Godot_v4.8-stable_win64.exe --headless --path godot --check-only --script res://calidad.gd
```

## Paso 5. Entregar

Dile en pocas líneas: qué equipo tiene, cómo iba antes y cómo va ahora (con números), qué cambiaste, dónde está la copia y cómo regresar. Enséñale solo lo básico: **mantener la barra** para hablarle, **clic en la gema** para abrir su terminal, **F4** cambia la calidad, **F8** el traje y **Esc** cierra.

## Datos útiles

- Lo que la persona escribe en la gema terminal, los widgets y las explicaciones usa **su plan de Claude**. Avísale.
- La prueba original se hizo en un solo equipo, con una NVIDIA Quadro P5200. Todo lo demás está por probarse: si algo falla, no es culpa de la persona.
- Para desinstalar: borra esta carpeta y el acceso directo del escritorio. Python queda instalado; pregúntale antes de quitarlo, porque otros programas pueden usarlo.
- Licencias: lo propio es MIT; la cabeza 3D y otras piezas tienen la suya. Ver `CREDITOS.md` y no borres esos avisos.
