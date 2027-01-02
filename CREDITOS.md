# Créditos y licencias

**Lo propio de este proyecto:** la idea, la dirección, el diseño del personaje y el programa que une las piezas. El código se escribió con ayuda de Claude Code (Anthropic).

**Todo lo de abajo es de otras personas.** Este proyecto lo usa, no se lo adjudica. Cada pieza conserva su autoría y su licencia.

## Incluido en este repositorio, con cambios

**[GNM Head](https://github.com/google/GNM)**, de Google. Licencia Apache 2.0; texto completo en [licencias/GNM-LICENSE.txt](licencias/GNM-LICENSE.txt).

La cabeza parte de la cabeza neutra de ese modelo. **Cambios:** se esculpieron las facciones, se ajustó el cuello y se convirtió a los formatos de este programa. Archivos derivados: `godot/cabeza.bin`, `cabeza.json`, `boca.bin`, `boca_pelo.bin`, `pestanas.bin`, `pestanas_gesto.bin`, `mapas.png` y `normales.png`.

> S. Ploumpis, J. Bednarik, G. Zoss, R. Guseinov, L. Prasso y colaboradores, *GNM Head: A Generative aNthropometric Model of the human head*, 2026. [Artículo](https://arxiv.org/abs/2607.23687)

En la versión de Android, `android/assets/jadetron.bin` también deriva de GNM Head: es la misma cabeza, reducida para el celular.

**[JSch](https://github.com/mwiede/jsch)**, de JCraft, Matthias Wiedemann y colaboradores. Conexión SSH de la versión de Android. Licencia BSD; texto completo en [android/licencias/JSCH-LICENSE.txt](android/licencias/JSCH-LICENSE.txt).

## No incluido: `INSTALAR.bat` lo descarga de su sitio

| Pieza | Para qué se usa | Autores | Licencia |
|---|---|---|---|
| [Godot Engine](https://godotengine.org) | Motor 3D | Juan Linietsky, Ariel Manzur y colaboradores | MIT |
| [Kokoro 82M](https://huggingface.co/hexgrad/Kokoro-82M) | Voz | hexgrad; arquitectura StyleTTS 2 de yl4579 | Apache 2.0 |
| [Kokoro en ONNX](https://huggingface.co/onnx-community/Kokoro-82M-v1.0-ONNX) | Formato para ejecutarla | onnx-community | Apache 2.0 |
| [Piper](https://github.com/OHF-Voice/piper1-gpl) (`piper-tts`) | Voz y pronunciación | The Home Assistant Authors | GPL 3.0 o posterior |
| [Voz davefx](https://huggingface.co/rhasspy/piper-voices) | Voz en español | Colección Piper Voices | Colección MIT; datos de la voz CC0 |
| [YuNet](https://github.com/opencv/opencv_zoo/tree/main/models/face_detection_yunet) | Encuentra la cara en la cámara | Shiqi Yu y colaboradores; OpenCV Zoo | MIT |
| [OpenCV](https://opencv.org) | Cámara | Equipo de OpenCV | Apache 2.0 |
| [ONNX Runtime](https://onnxruntime.ai) | Ejecuta las voces | Microsoft | MIT |
| [NumPy](https://numpy.org) | Cálculo | Travis E. Oliphant y colaboradores | BSD de 3 cláusulas y otras |
| [psutil](https://github.com/giampaolo/psutil) | Datos de la PC | Giampaolo Rodolà | BSD de 3 cláusulas |
| [pycaw](https://github.com/AndreMiras/pycaw) | Nivel del sonido | Andre Miras | MIT |
| [comtypes](https://github.com/enthought/comtypes) | Conexión con Windows | Thomas Heller y colaboradores | MIT |
| msvc-runtime | Archivos de Visual C++ | Microsoft | Propietaria |
| [Python](https://www.python.org) | Lenguaje | Python Software Foundation | PSF |

Estas piezas instalan a su vez otras, con sus propias licencias.

## Servicios y marcas

Claude y Claude Code son de Anthropic. YouTube es de Google. Los videos son de sus autores. Este proyecto no está afiliado a ninguno.

La Piedra del Sol es una escultura mexica conservada en el Museo Nacional de Antropología de México. El dibujo del personaje es una interpretación hecha con código.
