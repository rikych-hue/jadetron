# Guía para el asistente que instala o adapta Jadetron Android

Tu trabajo es adaptar esto a la persona: su celular, su servidor y sus gustos. Pregunta poco, revisa antes de cambiar, explica y espera su visto bueno antes de tocar el servidor.

## Mapa

- `src/mx/jadetron/ligero/`: `Nucleo` (servicio que une todo), `Oido` (voz a texto), `Enlace` (SSH con llave en AndroidKeyStore), `Voz` (texto a voz y boca), `Principal` (pantalla y OpenGL), `Ahorro` (orbe), `Holograma`, `Envio` (archivos por trozos), `Mando` (órdenes del servidor), `Sentidos` (estado, sensores, GPS, foto), `Acciones` (apps, música, mapas), `Avisos` (mensajes), `Control` (pantalla), `Ojos` (sigue la cara).
- `assets/`: personaje y sombreadores. Falta `servidor.txt`, que hace cada quien a partir de `servidor.ejemplo.txt`.
- `servidor/`: `cerebro.py` (Claude residente), `instala.sh`, `jadetron` (orden de terminal).
- `convertir/Convierte.java`: cómo se hizo `jadetron.bin` desde la carpeta `godot` del proyecto.

## Instalar

1. **Servidor.** Linux con systemd, `socat`, `python3` y Claude Code con sesión iniciada en un usuario normal. Corre `sudo servidor/instala.sh USUARIO`. Al final muestra la llave pública del servidor.
2. **Datos.** Crea `assets/servidor.txt` con tres renglones: dirección dentro de la VPN, dirección de internet y llave pública ECDSA del servidor. Sin VPN, repite la de internet en los dos. Sin IP pública (CGNAT), hace falta una VPN como WireGuard.
3. **Compilar.** `compilar.ps1` usa el SDK de Android (platform 36, build-tools 36.0.0) en `%LOCALAPPDATA%\Android\Sdk` y un JDK en `%LOCALAPPDATA%\Android\jdk`; ajusta las rutas. Crea su propia firma en `clave/`: respáldala, sin ella no se puede actualizar.
4. **Celular.** `adb install -r Jadetron.apk` y ábrelo.
5. **Autorizar.** La app escribe su llave pública en `adb logcat -d -s Jadetron:I`. Agrégala a `/var/lib/jadetron/.ssh/authorized_keys` con el formato que muestra `instala.sh`, dueño `jadetron`, permisos 600.
6. **Comprobar.** `jadetron estado` en el servidor y una pregunta hablada. Prueba también con datos móviles.

Después se actualiza sin cable: copia el APK a `/opt/jadetron/Jadetron.apk` y corre `jadetron actualiza`.

## Qué suele cambiarse

- Modelo: `USO` en `cerebro.py`. Carácter, idioma y límites: `PERSONA`, ahí mismo.
- Idioma de la voz: `Oido.java` y `Voz.java`. Detector offline: el celular necesita el paquete de idioma de Google.
- Si se calienta o va lento: traje de líneas u orbe; límite de cuadros en `Principal.java`.
- Apps vedadas al control de pantalla: `VEDADAS` en `Control.java`. Agrega los bancos de la persona.

## Protocolo

Un JSON por renglón. Del celular: `di` (con `id`), `calla`, `ping`, `archivo`, `respuesta`, `oido`. Al celular: `hola`, `frase`, `fin`, `aviso`, `recibido`, `pong`, `envio_sigue`, `envio_listo`, `orden`. Las frases llevan `n`; el celular acusa con `oido` y se repite lo que no tenga acuse.

## Reglas

- No publiques `assets/servidor.txt`, `clave/`, el APK (lleva la dirección dentro) ni llaves.
- No corras el cerebro como root.
- No agregues órdenes para abrir el micrófono a distancia.
- No quites el permiso por sesión ni el botón Detener del control de pantalla.
- Cada permiso de Android lo concede la persona en su celular.
