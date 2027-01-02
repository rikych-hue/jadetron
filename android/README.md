# 📱 Jadetron para Android

**Tu Claude Code, con rostro y voz, en el celular.** Le hablas, él trabaja en tu servidor y te contesta en voz alta. Funciona con datos móviles, sin cable y sin la computadora prendida.

![Traje plateado](docs/plateado.jpg)

## Cómo funciona

```text
Tu voz → texto en el celular → SSH → Claude Code en TU servidor → texto → voz del celular y boca
```

- Solo viaja texto: cerca de 70 KB por pregunta.
- Sigue **siempre la misma conversación**, aunque cierres la app o se reinicie el servidor.
- Si cambias de Wi-Fi a datos o te quedas sin internet, guarda lo dicho y lo manda al volver, una sola vez.

Aquí está **la fórmula, no un servicio**: tú pones tu servidor, tu cuenta de Claude y tus llaves.

## Qué hace

| Tú | Él |
|---|---|
| Un toque | Te escucha |
| Doble toque | Manda lo dicho |
| Botones del volante o Bluetooth | Anterior: hablar. Siguiente: mandar |
| Tocas la gema | Le mandas fotos, videos o archivos, varios a la vez |
| Tocas el pecho | Cambia de traje |
| Dedo presionado | Voces, permisos y guía de rescate |
| «Haz compact», «empieza de cero», «regresa a la conversación anterior» | Cuida la conversación |

También consulta memoria, batería, señal, sensores y ubicación; abre apps, pone música, navega y crea alarmas; lee y responde mensajes; enseña imágenes como holograma y maneja otras apps si le das permiso.

![Orbe de energía: el modo que menos gasta](docs/orbe.jpg)

El **orbe de energía** es el traje de ahorro: sin 3D ni cámara. Se elige con el botón de la esquina.

## Instalarlo

Necesitas Android 10 o posterior (se probó en uno solo, con Android 12), un servidor Linux con systemd y [Claude Code](https://claude.com/claude-code) con sesión iniciada, y una PC con Windows para compilar.

Lo más fácil es que lo haga tu asistente. Abre Claude Code en esta carpeta y pega:

```text
Lee CLAUDE.md. Adapta este Jadetron a mi celular y a mi servidor. Primero pregúntame
qué servidor uso y revisa qué ya tengo. Explícame qué vas a cambiar y espera mi visto
bueno. No publiques ni me pidas pegar llaves privadas.
```

## Léelo antes: seguridad

- **Quien tenga tu celular desbloqueado con la app le da órdenes a tu servidor.** Usa bloqueo de pantalla.
- El cerebro corre con un usuario normal, no como root. Puede hacer todo lo que ese usuario pueda.
- La llave SSH nace dentro del almacén seguro de Android y no se puede sacar. En el servidor solo sirve para abrir el puente.
- Ubicación, mensajes y control de la pantalla vienen **apagados**. Actívalos solo si los quieres: lo que se lea llega a tu Claude.
- El control de pantalla pide permiso en cada sesión, muestra un botón para detenerlo y no entra a bancos, contraseñas ni ajustes. La lista de apps vedadas no es perfecta: revísala en `Control.java`.
- Está configurado para pedir tu «sí» antes de enviar un mensaje. Es una instrucción al modelo, no un candado: vigílalo.
- Gasta de tu plan de Claude.

## Qué está probado

Probado en un celular: voz, conexión con Wi-Fi y datos, cortes de internet, trajes, orbe, holograma, sensores, cámara, linterna, volumen y mapas. **Recién agregado y sin probar a fondo:** ubicación, mensajes, control de pantalla y música. El instalador del servidor es una versión general del que usamos y no se ha corrido desde cero.

## Créditos

La cabeza 3D parte de **GNM Head, de Google** (Apache 2.0). La conexión usa **JSch**, de JCraft y Matthias Wiedemann (BSD). Textos completos en [licencias](licencias). Lo demás, MIT como el resto del proyecto.

Proyecto independiente, sin relación con Anthropic ni Google.
