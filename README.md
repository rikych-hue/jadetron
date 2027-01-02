<div align="center">

# 💚 JADETRON

## ¿Y si Claude Code tuviera rostro, voz y te mirara a los ojos?

![Jadetron con sus dos skins](docs/portada.jpg)

**Un guerrero solar mexica que vive en tu pantalla, te lee en voz alta lo que hace Claude y proyecta hologramas desde la frente.**

</div>

---

## ¿Qué hace?

- 🗣️ **Te habla.** Lee las respuestas de Claude Code moviendo la boca, con voz generada en tu computadora.
- 🎙️ **Te escucha.** Deja apretada la barra, habla, suéltala y pica Enter. Le llega a tu Claude Code abierto y él te contesta en voz alta.
- 👀 **Te sigue con la mirada** usando una cámara web normal.
- 💎 **Proyecta hologramas:** tu terminal en grande, videos de YouTube, el estado de tu PC o el widget que le pidas.
- ✏️ **Te explica dibujando.** Escribe `explícame cómo se forma un eclipse` y lo ilustra mientras habla.
- 🌙 **Descansa cuando te vas.** Si la cámara deja de verte, se desvanece y tu tarjeta de video se enfría. Al volver, se arma frente a ti.
- 🔧 **Se modifica solo.** Escríbele `modifícate: haz tu gema más brillante` y cambia su propio programa.

## 📱 Nuevo: también en tu celular Android

Háblale desde donde estés, con datos móviles. Él trabaja en tu propio servidor con tu Claude Code y te contesta en voz alta. Trae traje plateado, orbe de energía que gasta muy poco y hologramas. **Cómo funciona y cómo adaptarlo a tus cosas: [android/](android/README.md).**

![Jadetron plateado en el celular](android/docs/plateado.jpg)

## ¿Por qué es divertido?

Porque dejas de ver texto y empiezas a platicar con alguien. Lleva la Piedra del Sol en el pecho, y la energía recorre sus grecas al ritmo de la voz y de la música.

## ¿Y para qué sirve?

- Te enteras de lo que hace Claude **sin estar pegado a la pantalla**.
- Aprendes un tema viéndolo y escuchándolo.
- Pones a trabajar hasta tres agentes y él te avisa cuando terminan.

![Skin mexicano y skin plateado](docs/skins.jpg)

**F8** cambia de skin, o escribe `skin mexicano`, `skin plateado` o `skin líneas`.

### Skin de líneas: el que menos gasta

![Skin de líneas](docs/skin-lineas.jpg)

Sus rasgos van en blanco y su energía recorre las grecas en verde y rojo, al azar. Como apaga sombras, piel y desenfoque, **la tarjeta de video trabaja cerca de la mitad**. Medido en la computadora donde se hizo, en calidad Alta y a 60 cuadros por segundo:

| Skin | Uso de la tarjeta | Consumo | Temperatura |
|---|---|---|---|
| Mexicano | 60 % | 85 W | 80 °C |
| Líneas | 35 % | 47 W | 65 °C |

Es buena opción para tenerlo abierto todo el día o si tu computadora se calienta.

---

## Qué necesitas

- Windows 10 u 11 y de preferencia una tarjeta de video dedicada (probado solo con una NVIDIA Quadro P5200). Con gráficos integrados, empieza en calidad baja: ver [Ajústalo a tu computadora](#ajústalo-a-tu-computadora-hazlo-primero).
- [Claude Code](https://claude.com/claude-code) instalado y con sesión iniciada.
- Microsoft Edge o Google Chrome para YouTube y widgets.
- Cámara web (opcional) e internet para instalar (cerca de 600 MB).

## Instalar

¿Prefieres que lo haga tu asistente? Abre Claude Code en esta carpeta y dile: `instálalo y ajústalo a mi computadora`.

1. Baja esta carpeta y ponla donde quieras.
2. Doble clic en `INSTALAR.bat`. Si se corta, córrelo de nuevo: sigue donde se quedó.
3. Abre **Jadetron** desde el escritorio.

Si no hay ninguna terminal abierta, abre una con Claude.

Para hablarle, escribe una vez `/voice hold` en Claude Code: Jadetron usa ese dictado.

## Dos modos

**Pica la gema de su frente** para pasar de uno a otro.

| | Sin terminal | Con la terminal holográfica |
|---|---|---|
| Cómo se ve | Él, a pantalla completa | Un láser dibuja tu terminal y él queda atrás, proyectándola |
| Cómo le hablas | **Con la voz:** deja apretada la barra, habla, suéltala, lee lo que entendió y Enter lo manda | **Con el teclado:** escribe y Enter. Aquí no escucha |

En los dos casos el mensaje va al Claude Code que tengas abierto. Si no hay ninguno, lo que escribas en la terminal lo contesta Jadetron por su cuenta. Antes de mandar lo dictado puedes corregirlo con el teclado, y **Esc** lo borra.

## Ajústalo a tu computadora (hazlo primero)

**Cada computadora es distinta.** Jadetron se hizo y se probó en una sola, con una tarjeta de video potente. En la tuya puede ir lento, calentarse o sonar diferente. No lo abandones por eso: pídele a tu asistente que lo adapte.

**Lo rápido:** presiona **F4** y elige **Baja** o **Mínima**. Prueba también el **skin de líneas** (**F8**), que gasta cerca de la mitad. Si no usas la cámara, apágala con **F2**.

**Lo mejor:** abre Claude Code en la carpeta de Jadetron. Ahí viene [CLAUDE.md](CLAUDE.md), una guía que él lee solo para saber cómo funciona, instalarlo y ajustarlo a tu equipo. Pega esto:

```text
Instala este Jadetron si falta y adáptalo a mi computadora. Primero revisa mi hardware: procesador,
memoria, tarjeta de video y su memoria, pantalla, cámara, salida de audio y si es
laptop. Mide cuántos cuadros por segundo da y cuánto usa la tarjeta de video.
Dime qué conviene cambiar y espera mi visto bueno. Guarda una copia antes de
tocar nada, haz los cambios de uno en uno y vuelve a medir después de cada uno.
Quiero que vaya fluido, sin calentarse, aunque se vea un poco más sencillo.
```

Lo que puede ajustar:

| Parte | Qué se puede cambiar |
|---|---|
| Imagen | Calidad, resolución interna, sombras, reflejos, brillo, desenfoque y piel |
| Fluidez | Límite de cuadros por segundo: 30 en equipos sencillos, 60 en potentes |
| Tarjeta de video | En laptops con dos tarjetas, que use la dedicada |
| Voz | Una voz más ligera si el procesador es lento, o una más natural si le sobra |
| Audio | Salida, volumen y la sincronía de la boca, sobre todo con audífonos Bluetooth |
| Cámara | Cuál usar, su resolución y cuántas veces por segundo busca tu cara, o apagarla |
| Pantalla | Tamaño de la ventana y de las letras en monitores chicos, 4K o ultraanchos |
| Hologramas | Cada cuánto se actualizan la terminal, los videos y el monitor |
| Laptop | Un modo ligero para cuando uses la batería |

Por dónde empezar en **F4**:

| Tu equipo | Calidad |
|---|---|
| Compu vieja o muy lenta | Mínima |
| Gráficos integrados | Baja |
| Tarjeta de video sencilla | Media |
| Tarjeta de video buena | Alta |
| Tarjeta de video potente | Ultra |

Usa **Ultra** solo si te sobra tarjeta: puede ocuparla casi por completo. Si se traba, baja un nivel.

## Teclas (con la ventana de Jadetron al frente)

| Tecla | Qué hace |
|---|---|
| Control + Espacio | Gema terminal: tu terminal en letra grande |
| Control + Y | Gema YouTube: escribe qué buscar y elige un resultado con su número |
| Control + M | Gema monitor: procesador, memoria, disco, video y temperaturas |
| Control + W | Gema widgets: pide un timer, un reloj, lo que quieras, y Claude lo construye |
| Control + I | Gema ilustrativa: explica un tema con dibujos animados mientras habla |
| Clic en la gema de la frente | Prende o apaga la terminal holográfica |
| Mantener Espacio | Sin gemas abiertas: te escucha. Suelta y Enter lo manda |
| Escribir y Enter | Con la gema terminal abierta: le escribes a tu Claude |
| Toque a Espacio | Con widgets o ilustra abiertos: escribir para cambiarlo o preguntar más |
| F9 | Usar un botón de tu presentador, ratón o control para escuchar y mandar |
| Clic derecho, Q o Control + Enter | Cierra la gema abierta |
| F4 | Calidad de imagen |
| F8 | Cambiar de skin |
| F2 / F3 / F5 / F6 / F7 / F11 / Esc | Cámara / voz / centrar / callar / corte de cámara / tamaño / salir |

También funcionan escritas en Claude Code: `activa gematerminal`, `activa gemamonitor`, `video de paw patrol`, `quita el video`, `ponme un timer de 10 minutos`, `desactiva gemawidget`, `activa gemailustrativa cómo se forma un eclipse`. En la gema terminal basta con `explícame cómo se forma un eclipse`.

Con un video puesto, las líneas de energía de Jadetron siguen el sonido: brillan con el volumen y cada golpe lanza una onda desde la gema. Solo se mide el nivel de ese reproductor; no se graba nada.

## Se modifica solo, si se lo pides

Con la gema terminal abierta, escribe:

- `modifícate: haz tu gema más brillante`: cambia su propio programa, se cierra y vuelve a abrirse.
- `deshaz el cambio`: regresa a la versión anterior.
- `reiníciate` o `ciérrate`.

Trabaja en una copia y no puede ejecutar comandos mientras edita. Antes de aplicar el cambio revisa que no tenga errores; si al abrir algo falla, regresa solo a la versión anterior. Las versiones quedan en `copias/`. Aun así, es código nuevo que correrá en tu computadora: pide solo cambios que quieras de verdad.

Al abrir, Jadetron aparece sin gemas. Los widgets y las explicaciones se hacen con Claude Sonnet 5.6.

## Descansa cuando te vas

Si la cámara deja de verte 20 segundos, se desvanece y deja de dibujarse. En la computadora donde se hizo, la tarjeta de video bajó de cerca de 60 % a 2 % de uso. Cuando regresas se arma poco a poco en unos 10 segundos; si tocas una tecla, de inmediato. Mientras tanto sigue hablando si le llega una respuesta. Con la cámara apagada (F2) no se va.

## Agentes en segundo plano

- `agente opus: investiga ideas para un video de viajes y haz una lista`
- `pon a un sonnet a escribir un guion corto`
- `¿qué hacen los agentes?` y `cancela los agentes`

Hasta tres a la vez. Cada uno guarda su resultado en su carpeta dentro de `trabajos/`; puede buscar en internet, pero no ejecutar programas ni tocar tus otros archivos. Jadetron avisa al terminar. Gastan de tu plan de Claude, Opus más que Sonnet.

## Privacidad

- La cámara solo se usa para saber dónde está tu cara. Las imágenes no se guardan ni salen de la computadora. F2 la apaga.
- La voz se genera en tu computadora, a partir del registro local de Claude Code (`~/.claude/projects`).
- La gema terminal muestra lo que haya en tu terminal: tenlo en cuenta si compartes pantalla.
- Lo que dictas o escribes en la terminal de Jadetron entra a **tu Claude Code abierto**, con los permisos que él tenga, y gasta de tu plan.
- El micrófono solo se abre mientras dejas apretada la barra. Jadetron no graba nada: el dictado es el de Claude Code (`/voice`), que manda el audio a Anthropic para convertirlo en texto.
- Los widgets y las explicaciones van a Claude, **gastan de tu plan** y no tienen acceso a tus archivos. Las búsquedas de video van a YouTube.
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

Proyecto independiente, sin relación con Anthropic, Google ni YouTube. Claude y su símbolo, que aparece en el pecho del personaje, son de Anthropic. El personaje está inspirado en Tonatiuh, el dios mexica del sol, y en la Piedra del Sol; los dibujos se generan con código y la cara no es de ninguna persona.

## Licencia

Lo propio de este proyecto se comparte con licencia [MIT](LICENSE), de Rpower: puedes usarlo, cambiarlo y compartirlo conservando el aviso de autoría. La cabeza 3D deriva de GNM Head, de Google, y sigue con licencia Apache 2.0. Las piezas de otras personas conservan su propia licencia: ver [CREDITOS.md](CREDITOS.md).
