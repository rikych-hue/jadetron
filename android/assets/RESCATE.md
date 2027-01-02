# Rescate de Jadetron

Para cuando diga «Buscando conexión con tu servidor» y no conteste.

## Desde el celular

1. Comprueba que tengas internet.
2. Cierra Jadetron, ábrelo y espera 20 segundos.
3. Si usas WireGuard, apágalo y vuelve a Jadetron: también entra sin túnel.
4. Si sigue igual, pídele a tu asistente en la computadora: «rescata a Jadetron, lee su RESCATE.md».

## Para el asistente, desde la computadora

Camino: app, SSH con la llave del celular, usuario `jadetron` con orden forzada, `/run/jadetron/puente.sock`, servicio `jadetron-cerebro`, Claude.

1. ¿Entra el SSH al servidor?
2. `systemctl status jadetron-cerebro` y `journalctl -u jadetron-cerebro -n 40`. Si conecta y no contesta, mira `/var/lib/jadetron-cerebro/errores.txt`: suele ser la sesión de Claude vencida o el límite de uso.
3. `jadetron estado` en el servidor dice si el celular está conectado.
4. Con cable y depuración: `adb logcat -d -s Jadetron:I`. `Auth fail`: la llave del celular cambió (se reinstaló la app); autoriza la nueva, que sale en el registro como «llave publica». `HostKey`: cambió la llave del servidor; confirma por qué antes de aceptarla.

Nunca desinstales la app para actualizar: se pierde su llave. No publiques llaves, direcciones ni la carpeta `clave`.
