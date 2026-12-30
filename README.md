<div align="center">

# 💚 JADETRON

## ¿Y si Claude Code tuviera rostro, voz y te mirara a los ojos?

![Jadetron con sus dos skins](docs/portada.jpg)

**Un guerrero solar mexica que vive en tu pantalla, te lee en voz alta lo que hace Claude y proyecta hologramas desde la frente.**

</div>

---

## ¿Qué hace?

- 🗣️ **Te habla.** Lee las respuestas de Claude Code moviendo la boca, con voz generada en tu computadora.
- 👀 **Te sigue con la mirada** usando una cámara web normal.
- 💎 **Proyecta hologramas:** tu terminal en grande, videos de YouTube, el estado de tu PC o el widget que le pidas.
- ✏️ **Te explica dibujando.** Escribe `explícame cómo se forma un eclipse` y lo ilustra mientras habla.
- 🔧 **Se modifica solo.** Escríbele `modifícate: haz tu gema más brillante` y cambia su propio programa.

## ¿Por qué es divertido?

Porque dejas de ver texto y empiezas a platicar con alguien. Lleva la Piedra del Sol en el pecho, y la energía recorre sus grecas al ritmo de la voz y de la música.

## ¿Y para qué sirve?

- Te enteras de lo que hace Claude **sin estar pegado a la pantalla**.
- Aprendes un tema viéndolo y escuchándolo.
- Pones a trabajar hasta tres agentes y él te avisa cuando terminan.

![Skin mexicano y skin plateado](docs/skins.jpg)

**F8** cambia de skin, o escribe `skin mexicano` o `skin plateado`.

---

## Qué necesitas

- Windows 10 u 11 y una tarjeta de video dedicada (probado con una NVIDIA Quadro P5200: usa cerca del 60 %).
- [Claude Code](https://claude.com/claude-code) instalado y con sesión iniciada.
- Microsoft Edge o Google Chrome para YouTube y widgets.
- Cámara web (opcional) e internet para instalar (cerca de 600 MB).

## Instalar

1. Baja esta carpeta y ponla donde quieras.
2. Doble clic en `INSTALAR.bat`. Si se corta, córrelo de nuevo: sigue donde se quedó.
3. Abre **Jadetron** desde el escritorio.

Si no hay ninguna terminal abierta, abre una con Claude.

## Teclas (con la ventana de Jadetron al frente)

| Tecla | Qué hace |
|---|---|
| Control + Espacio | Gema terminal: tu terminal en letra grande |
| Control + Y | Gema YouTube: escribe qué buscar y elige un resultado con su número |
| Control + M | Gema monitor: procesador, memoria, disco, video y temperaturas |
| Control + W | Gema widgets: pide un timer, un reloj, lo que quieras, y Claude lo construye |
| Control + I | Gema ilustrativa: explica un tema con dibujos animados mientras habla |
| Espacio | Escribir en la gema abierta: platicar, cambiar un widget o preguntar más |
| Clic derecho, Q o Control + Enter | Cierra la gema abierta |
| F4 | Calidad de imagen |
| F8 | Cambiar de skin |
| F2 / F3 / F5 / F6 / F7 / F11 / Esc | Cámara / voz / centrar / callar / corte de cámara / tamaño / salir |

También funcionan escritas en Claude Code: `activa gematerminal`, `activa gemamonitor`, `video de paw patrol`, `quita el video`, `ponme un timer de 10 minutos`, `desactiva gemawidget`, `activa gemailustrativa cómo se forma un eclipse`. En la gema terminal basta con `explícame cómo se forma un eclipse`.

Con un video puesto, las líneas de energía de Jadetron siguen el sonido: brillan con el volumen y cada golpe lanza una onda desde la gema. Solo se mide el nivel de ese reproductor; no se graba nada.

## Se modifica solo, si se lo pides

Con la gema terminal abierta, Espacio y escribe:

- `modifícate: haz tu gema más brillante`: cambia su propio programa, se cierra y vuelve a abrirse.
- `deshaz el cambio`: regresa a la versión anterior.
- `reiníciate` o `ciérrate`.

Trabaja en una copia y no puede ejecutar comandos mientras edita. Antes de aplicar el cambio revisa que no tenga errores; si al abrir algo falla, regresa solo a la versión anterior. Las versiones quedan en `copias/`. Aun así, es código nuevo que correrá en tu computadora: pide solo cambios que quieras de verdad.

Al abrir, Jadetron aparece sin gemas. Conversa y construye con Claude Sonnet 5.6.

## Agentes en segundo plano

- `agente opus: investiga ideas para un video de viajes y haz una lista`
- `pon a un sonnet a escribir un guion corto`
- `¿qué hacen los agentes?` y `cancela los agentes`

Hasta tres a la vez. Cada uno guarda su resultado en su carpeta dentro de `trabajos/`; puede buscar en internet, pero no ejecutar programas ni tocar tus otros archivos. Jadetron avisa al terminar. Gastan de tu plan de Claude, Opus más que Sonnet.

## Privacidad

- La cámara solo se usa para saber dónde está tu cara. Las imágenes no se guardan ni salen de la computadora. F2 la apaga.
- La voz se genera en tu computadora, a partir del registro local de Claude Code (`~/.claude/projects`).
- La gema terminal muestra lo que haya en tu terminal: tenlo en cuenta si compartes pantalla.
- Lo que escribes en la terminal de Jadetron y en los widgets va a Claude, **gasta de tu plan** y no tiene acceso a tus archivos. Las búsquedas de video van a YouTube.
- Los widgets corren aislados: sin internet y sin acceso a tus archivos.

## Calidad de imagen (gráficos integrados)

F4 abre el menú: automática, mínima, baja, media, alta y ultra. También puedes escribirle `calidad baja`. En automática elige según tu tarjeta de video (integrada: baja) y baja un nivel sola si va lenta. Tu elección se guarda.

## Anuncios de YouTube

La gema usa su propio navegador, separado del tuyo. Abre `CONFIGURAR YOUTUBE.bat` (con la gema de YouTube cerrada) para entrar con tu cuenta si tienes YouTube Premium, o para instalar ahí la extensión que prefieras. Tu sesión se queda en `voz/nav`: no compartas esa carpeta.

## Limitaciones

- La temperatura del procesador no se muestra: Windows no la da sin permiso de administrador.
- Algunos videos de YouTube no permiten verse fuera de su sitio.

## Créditos

La cabeza 3D parte de **GNM Head, de Google**. Las voces, el motor 3D y el detector de caras también son de otras personas: Godot, Kokoro, Piper, YuNet, OpenCV y más. **Autores y licencias en [CREDITOS.md](CREDITOS.md).**

Proyecto independiente, sin relación con Anthropic, Google ni YouTube. El personaje está inspirado en Tonatiuh, el dios mexica del sol, y en la Piedra del Sol; los dibujos se generan con código y la cara no es de ninguna persona.

## Licencia

Lo propio de este proyecto se comparte con licencia [MIT](LICENSE), de Rpower: puedes usarlo, cambiarlo y compartirlo conservando el aviso de autoría. La cabeza 3D deriva de GNM Head, de Google, y sigue con licencia Apache 2.0. Las piezas de otras personas conservan su propia licencia: ver [CREDITOS.md](CREDITOS.md).
