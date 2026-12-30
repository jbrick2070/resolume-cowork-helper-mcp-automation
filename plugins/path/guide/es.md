# 3Dster: guía rápida

**Suelta cualquier modelo 3D y tocará con tu música.** Gratis, para Resolume Avenue y Arena 7.4 o posterior en Windows. Los controles tienen nombres en inglés en todos los países; esta página explica qué hacen.

## Instalar

1. Cierra Resolume.
2. Copia `3Dster.dll` y `3DsterFX.dll` en `Documents\Resolume Avenue\Extra Effects`. Con Arena la carpeta se llama `Resolume Arena`. Si falta `Extra Effects`, créala.
3. Abre Resolume. **3Dster** está en Sources y **3Dster FX** en Effects.

## El primer minuto

1. Arrastra **3Dster** a un clip vacío. Gira por sí solo. Pon **Sound From** (en la sección **Sound**) en **External** y se moverá con tu entrada de sonido. Si la música suena en un clip de Resolume, déjalo en **Composition**.
2. Pulsa **Next Scene**. Cada una de las 76 escenas ajusta a la vez el aspecto, la luz y el movimiento.
3. Pulsa **Next Model** para ver uno de los 38 modelos, o pon Model en **My File** y arrastra tu propio archivo 3D a **File**.
4. Pulsa **Next Shader** para poner detrás una de las 163 imágenes en movimiento. Con **No Model** en el menú Model se ve solo el shader.
5. Elige el modelo **Robot** y la escena **Dance Floor**. Encuentra el ritmo y baila.

## Los controles

La mayoría de los controles están en secciones plegables, como **Sound** y **Look**. Haz clic en una para abrirla.

| control | qué hace |
|---|---|
| **Drive** | empuja el modelo: a mano, con un fader o con una banda del sonido |
| **Music**, **Listen To**, **Sound From** | cuánto sigue el sonido por sí solo, qué escucha (graves, medios, agudos o todo) y de dónde viene el sonido |
| **Auto** | pasa solo a los siguientes shaders, modelos o escenas cuando vuelve a entrar la música |
| **Random**, **Random Back** | otro modelo, shader, look, color y forma con una sola pulsación, y vuelta atrás. Los interruptores de la sección **Keep** dejan una parte como está |
| **Look**, **Skin** | el material, del cromo y el vidrio al plano técnico, y encima un patrón de la ciencia |
| **Size**, **Spin** | el tamaño y hacia dónde gira. En el centro, Spin se detiene |
| **Explode**, **Shards**, **Split**, **Twist**, **Ripple**, **Lathe**, **Hole** | desarman y deforman la figura |
| **Copies**, **Array**, **Echo** | hasta 40 copias, cómo se colocan, y el ritmo que las recorre |
| **Object Turn**, **Object Spin**, **Copy Step** | giran cada copia sobre su propio eje, la mantienen girando, y giran cada copia un poco más que la anterior |
| **Scene Turn**, **Scene Spin**, **Face Camera**, **Solo** | giran alrededor de toda la escena, mantienen cada copia de cara a ti, y muestran una sola copia, al frente |
| **Camera** | se mueve sola con la música. **Orbit** oscila alrededor del frente, **Push In** se acerca y llega justo al ritmo, **Fly Past** pasa muy cerca, **Cuts** salta a otro ángulo al ritmo, y **Director** lo mezcla todo |
| **Text**, **Font**, **Depth** | palabras como modelo sólido: qué dicen, la fuente y su grosor |
| **Dance**, **Play**, **Smooth** | qué baile, a qué velocidad y con qué suavidad se mueve |
| **Light**, **Bright**, **Gel**, **Lamps**, **Glow**, **Hue** | luz y color |
| **Floor**, **Mirror**, **Level** | un escenario pulido, cuánto refleja el metal del shader, y el brillo del shader |

## Tus propios modelos

- `.glb` es la opción más segura: incluye colores, imágenes, huesos y hasta ocho bailes, pero no las claves de forma (morph targets).
- `.gltf`, `.fbx` y `.obj` también traen sus colores si sus imágenes están al lado. `.stl` es solo la forma.
- Convierte los textos y las curvas en malla antes de exportar, y oculta el suelo del estudio.
- Un material cuyo nombre contiene `screen` muestra el clip o el shader.
- Si un archivo no se puede leer, el motivo aparece junto a **File**.

## Palabras y formas

- Elige **Your Words** en el menú Model y escribe en **Text**. `|` empieza una línea nueva. **Font** acepta el nombre de una fuente de tu ordenador.
- **Shader Letters** son las mismas palabras, rellenas con el shader, o con el clip en **3Dster FX**.
- Una estrella, un corazón, un anillo, un rayo, un bloque, una flecha y un hexágono están al final del menú.
- Con Model en **My File**, un dibujo `.svg` en **File** se convierte en una forma sólida. Convierte antes su texto en trazados y desvincula sus clones (`<use>`).

## Nochevieja

Los seis shaders del pack **Countdown** cuentan hasta la medianoche de Nochevieja y después desean un feliz año nuevo. Usan el reloj de tu ordenador: comprueba que esté en hora.

## Conviene saber

- **¿No sigue la música?** En Resolume, en Preferences, Audio, elige tu dispositivo en **Audio Input Device** y sus canales en **External Audio FFT Input**. Después pon **Sound From** en **External**, o sube **Music**.
- **La primera vez:** un shader que nunca ha funcionado en este ordenador puede dar un tirón. Pasa una vez por tus escenas antes del show y después irá fluido.
- **3Dster FX** necesita los dos archivos en la misma carpeta.
- **Otro ordenador:** pon tus modelos en una carpeta llamada `models` junto a los dos archivos del plugin.
- **Actualizaciones:** una vez al día, 3Dster pregunta a GitHub si hay una versión más nueva. Solo envía su número de versión. Como con cualquier página, GitHub también ve tu dirección de internet. Nada se descarga solo. Para desactivarlo, abre la sección con el número de versión, debajo de **Drive**, y pulsa **Check: On**.
- **Quitarlo:** borra los dos archivos y la carpeta `%LOCALAPPDATA%\3Dster`.
- **Destellos:** 3Dster está hecho para un máximo de tres destellos grandes (más de un cuarto de la imagen) por segundo. Lo comprobamos con nuestro propio medidor, que no está certificado. Mira tu propio show antes de ponerlo ante el público.

## En pocas palabras

Modelos 3D + shaders que tocan tu música. Suelta tu propio archivo o empieza con los 38 modelos incluidos. 163 shaders, 76 escenas, 11 aspectos, seis personajes que bailan al ritmo. Gratis y de código abierto.
