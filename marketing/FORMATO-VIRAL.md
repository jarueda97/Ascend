# Ascend · El formato

Un solo formato, el que sale del mecanismo real del producto. Todo lo demás es secundario hasta que este funcione.

---

## La rep que no contó

El contador se niega a subir.

Haces cinco sentadillas, el número dice 2. El cue en ámbar dice "Más abajo…". El esqueleto encima de tu cuerpo cambia de color. Tú sabes que hiciste cinco. La cámara dice que no.

Eso es todo. Ese es el video.

---

## Por qué este y no otro

Ascend tiene la misma propiedad rara que hace fuerte a Antes: **el producto dice que no, y la negativa es el contenido.** En Antes el clasificador rechaza una oración de trámite. Aquí la cámara rechaza una sentadilla a medias.

Cuatro razones concretas:

**1. Una grabación de pantalla captura todo.** Ascend es una app de cámara, así que la grabación de pantalla de iOS contiene la vista de la cámara. En una sola toma queda la persona haciendo el ejercicio **y** la interfaz negándose. No hay segunda cámara, no hay edición, no hay que sincronizar nada. Es el único formato de la lista donde el creador de contenido y la demo del producto son la misma toma.

**2. El conflicto es legible sin audio.** Un número grande que no se mueve mientras alguien claramente se está esforzando se entiende en dos segundos, en silencio, en un feed.

**3. Genera pelea en comentarios.** La gente discute con el árbitro. "Esa sí bajó", "está mal calibrado", "a mí me contaría". Cada uno de esos comentarios es distribución, y ninguno requiere que respondas.

**4. Es exactamente la promesa de la ficha.** El listing ya dice "THE CAMERA IS THE REFEREE" y "Shallow reps don't count. There is no mark as done button." El video no está inventando un ángulo, está mostrando la línea que ya vendes.

Compáralo con lo obvio: un video de transformación de 30 días. Ese formato lo puede hacer cualquier app de fitness, tarda 30 días en existir, y no prueba nada porque el espectador asume que mentiste. La rep que no cuenta se graba hoy y prueba el moat en 8 segundos.

---

## Beat sheet

Objetivo 10 a 14 segundos.

```
0.0 - 2.0   arrancas bien, el contador sube normal        1, 2, 3
2.0 - 6.0   empiezas a acortar el rango                   el número se congela
            el cue pasa a ámbar, "Más abajo…"
            sigues bajando a medias, 3 o 4 veces más      sigue congelado
6.0 - 8.5   pausa. te quedas quieto mirando la pantalla   el beat cómico
8.5 - 12    una repetición completa, honesta               el número por fin sube
```

La pausa del segundo 6 es la parte que la gente se salta y es la que hace el video. Sin ese silencio, es una demo. Con ese silencio, es una escena.

---

## Producción

| Qué | Cómo |
| --- | --- |
| Equipo | un iPhone en el piso o apoyado, nada más |
| Grabación | Grabador de Pantalla de iOS, micrófono **encendido** |
| Duración de la sesión | 20 minutos para sacar 6 u 8 tomas |
| Edición | ninguna, salvo recortar la cabeza y la cola |
| Caption | va encima con la plantilla, no quemado en el video |

El micrófono encendido importa: se escucha tu respiración y el bufido cuando el número no sube. Ese audio es la mitad del video y no se puede recrear después.

Recorta la toma para que empiece **ya en movimiento**. Nadie se queda a ver a alguien acomodar el teléfono.

---

## Ganchos

El listing de la App Store está en inglés (Estados Unidos) como idioma principal, así que dejo las dos versiones. Ver la nota de idioma más abajo antes de decidir.

**Español**
- "hice cinco. contó dos."
- "llevo 10 minutos discutiendo con una cámara"
- "esta app no me deja hacer trampa y estoy furioso"
- "creí que hacía sentadillas completas. no las hacía."
- "no hay botón de 'ya lo hice'"
- "la cámara es el árbitro y el árbitro me odia"

**Inglés**
- "i did five. it counted two."
- "this app will not let me cheat and i'm furious"
- "i thought i was doing full squats. i was not."
- "arguing with a camera at 7am"
- "there is no mark as done button"

Los dos que más prometen son "hice cinco, contó dos" y "creí que hacía sentadillas completas, no las hacía". El primero es conflicto puro. El segundo es la versión vulnerable, que convierte mejor porque el espectador se ve reflejado en vez de sentirse retado.

---

## Tres variantes, en orden de fuerza

**1. La escalada del tramposo.** Intentas hacer trampa de formas cada vez más descaradas: rebotar, medias repeticiones, hacerlas rapidísimo, moverte más cerca de la cámara. El contador se niega a cada una. Termina con una limpia. Es el mismo formato con estructura de sketch y aguanta 20 segundos.

**2. El que llega confiado.** Le pasas el teléfono a alguien que entrena y está seguro de su técnica. Ves su cara cuando el número no sube. Funciona porque el conflicto no es contigo, y porque valida el producto por encima del ego de alguien más.

**3. Día 1 contra día 30, pero con el contador.** La transformación estándar es débil porque nadie la cree. Esta versión usa el contador como prueba: día 1 son 12 repeticiones válidas de 20 intentos, día 30 son 20 de 20. El número reemplaza al testimonio. Requiere 30 días, así que se planifica ahora y se graba después.

---

## Dos cosas que hay que resolver antes de publicar

### 1. La app todavía no está aprobada

Según mis notas, Ascend lleva 3 rechazos, el último el 12 de julio por 5.1.1(iv), y el build 3 con el CTA "CONTINUAR" quedó montado en App Store Connect esperando que le des Update Review. Confírmalo antes de gastar tomas.

No es razón para no grabar. Sí es razón para no pautar. El contenido orgánico puede salir antes y construir cuenta, pero cualquier peso invertido en tráfico hacia una ficha que no existe se pierde entero.

### 2. La interfaz que se graba tiene español quemado en el build en inglés

Esto pega directo en el formato, porque la pantalla que se graba **es** la que tiene el problema.

Hay localización real (`Ascend/en.lproj/` y `Ascend/es.lproj/`) y algunas cadenas sí la usan, por ejemplo `String(localized: "SIN CUERPO")` en la línea 246. Pero la mayoría quedó escrita a mano en las dos superficies que más se comparten:

**`Ascend/UI/Screens/WorkoutHUDView.swift`**, unas 14 cadenas visibles sin localizar. Las peores son justamente **los cues en vivo, que son el corazón del formato**:

```
223   case .standing:   return "¡BAJA!"
224   case .descending: return "MÁS ABAJO"      ← el texto del video
225   case .bottom:     return "¡SUBE!"
217   case .holding:    return "¡AGUANTA!"
218   case .broken:     return "CUERPO RECTO"
209   case .squat:      return "1 SENTADILLA = 1 PIEDRA"
115   Text("SECTOR \(...) · DÍA \(...)")
167   Text("SIGUIENTE · SET ... REPS")
186   Text("rodilla:%03.0f°")
```

**`Ascend/UI/Screens/ShareView.swift`**, las 14 cadenas de la brag card, ninguna localizada: `"VERIFICADO POR CÁMARA"`, `"¡SUPERADO!"`, `"SECTOR 01 · NIVEL"`, `"REPS"`, `"TIEMPO"`, `"RACHA"`.

Corrijo un número que di antes en este mismo documento: había escrito 7 cadenas y son cerca de 14 por archivo. La diferencia importa, porque incluye los cues de coaching y esos son literalmente el texto que aparece en pantalla en el momento en que el contador se niega a subir.

O sea que un usuario en inglés graba su pantalla y le salen etiquetas en español, y la tarjeta que la app genera para compartir sale entera en español. La brag card es un canal de crecimiento que ya está construido y que hoy solo funciona bien para un mercado.

Y hay una decisión de fondo debajo: la ficha está en inglés como idioma principal, la interfaz está en español. Antes de producir el lote hay que definir a qué mercado le hablas, porque el idioma que salga en la grabación no se puede cambiar después en la edición.

---

## Quién, con qué, en cuántas horas

| Paso | Quién | Recursos | Horas |
| --- | --- | --- | --- |
| Decidir mercado e idioma | Juan | ninguno | 15 min |
| Arreglar las cadenas quemadas | Juan + Claude | el repo | 2h (son ~28, no 14) |
| Sesión de grabación, 6 a 8 tomas | Juan | un iPhone | 20 min |
| Plantilla de captions sobre la toma | Claude | `antes-formats/` ya sirve | 1h |
| Primer lote de 10 videos | Claude | las tomas | 30 min |

Total hasta tener 10 videos publicables: alrededor de 3 horas, y la mayoría es el arreglo de las cadenas, no el contenido.

El motor de render ya existe en `~/Desktop/antes-formats/`. La plantilla `reaction_demo` sirve tal cual si tratas la toma de sentadillas como el clip de reacción, así que no hay que construir infraestructura nueva.
