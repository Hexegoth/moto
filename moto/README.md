# 🏍 Moto Todoterreno — Llanura Low Poly (Godot 4.7.2)

Proyecto 3D low poly para **Godot 4.7.2** (renderer GL Compatibility).
Moto todoterreno con física real (`VehicleBody3D`), personaje animado que puede
bajarse y caminar, y una llanura amplia (400×400 m) con árboles, piedras y arroyo
para probar la moto.

> Todo el arte es **procedural** (primitivas de Godot, sin assets externos).

---

## Cómo abrirlo

1. Copia la carpeta del proyecto a tu PC (o marca `moto/` como **Disponible sin conexión**
   en Google Drive for desktop). No la abras directamente desde la nube/streaming.
2. Abre **Godot 4.7.2** → *Importar* → selecciona la carpeta que contiene `project.godot`
   (en Drive: **`moto/`**) y espera a que termine la importación
   (la primera vez genera la caché `.godot/`).
3. Pulsa **F5** (o ▶) para jugar. La escena principal es `scenes/main.tscn`.

> **Importante:** la primera vez hay que importar el proyecto (paso 2) antes de
> pulsar F5. Si ejecutas el binario sin importar, las clases `class_name`
> (Bike, Player, WorldGenerator…) todavía no están en la caché y aparecen
> errores del tipo `Identifier "CharacterRig" not declared in the current scope`.
> Importar una vez lo resuelve.

### Si aparece «falló la carga debido a dependencias faltantes, referenciado por main.tscn»

Ese mensaje en el editor significa que Godot no puede leer uno o más scripts
(`scripts/main.gd`, etc.). Casi siempre es porque la carpeta está en **Google
Drive streaming** y los archivos siguen en la nube (marcadores de posición
online‑only): Godot abre la carpeta, ve `project.godot`, pero al importar no
encuentra/lee los datos de los scripts y aborta la carga de `main.tscn`.
Comprobado: la copia en Drive está completa e íntegra (verificada byte a byte
contra el origen), así que el contenido no falta, falta que esté **descargado**.

Soluciones (en orden de fiabilidad):

1. Clic derecho sobre la carpeta **`moto/`** en Drive for desktop →
   **Disponible sin conexión** (o equivalente) y espera a que el icono muestre
   ✓ en todos los archivos; luego Importar en Godot.
2. O copia la carpeta `moto/` completa a tu disco local y abre ahí el
   `project.godot`.
3. O descarga el zip del proyecto (`moto_godot_4.7.2.zip`), descomprime en disco
   local y abre esa carpeta en Godot.

---

## Controles

| Tecla | Acción |
|---|---|
| **W / ↑** | Acelerar (en moto) / avanzar (a pie) |
| **S / ↓** | Frenar o marcha atrás (en moto) / retroceder (a pie) |
| **A / D** | Girar (en moto) / moverse lateral (a pie) |
| **Ratón** | Orbitar la cámara |
| **E** | Subirse / bajarse de la moto (si está caída, la levanta) |
| **ESPACIO** | Saltar (a pie) / freno (en moto) |
| **SHIFT** | Correr (a pie) |
| **R** | Levantar la moto si vuelca (también E si estás cerca) |
| **ESC** | Liberar el ratón (clic para recapturarlo) |
| **Rueda del ratón** | Zoom (acercar / alejar la cámara) |

---

## Correcciones aplicadas (v2, verificada con Godot 4.7.2 headless)

El proyecto se verificó de extremo a extremo con el binario oficial
`Godot_v4.7.2-stable_linux.x86_64` (import + ejecución + física). Se corrigieron:

- **`bike.gd` — API VehicleBody3D/VehicleWheel3D de Godot 4.7:** `is_in_contact()`
  es método (no propiedad), `brake` en lugar de `brake_force`, `wheel_friction_slip`
  (no `friction_slip`), eliminadas propiedades inexistentes (`wheel_width`), y
  añadidas `suspension_max_force`, `use_as_traction` y `use_as_steering`.
- **`world_generator.gd` — colisión del terreno:** el `ConcavePolygonShape3D`
  colisionaba solo por caras frontales; con el orden de triángulos de la malla
  visual, la moto y el jugador atravesaban el suelo y caían sin fin. Activado
  `backface_collision` → la moto apoya en el suelo y el rayo del terreno funciona.
- **`bike.gd` — estabilidad al aparcar:** centro de masa bajo
  (`center_of_mass = (0, 0.25, 0)`), `angular_damp = 0.6`, freno de aparcado
  suave (80) y bloqueo de cabeceo/balanceo (`axis_lock_angular_x/z`) cuando no
  hay piloto. Sin esto, bajarse en marcha tumbaba la moto.
- **Verificado sin errores** en import y en ejecución (subir/bajar de la moto,
  conducción, caída y reposo sobre el suelo).

## Cambios v3

- **Animación de caminar/correr corregida:** rodillas se flexionan hacia atrás (-X)
  con pico en la fase de balanceo, pelvis/torso/cabeza con contrarrotación y brazos opuestos más naturales.
- **La moto ya acelera hacia delante con W:** el signo de `engine_force` de VehicleBody3D
  en Godot 4.7 empuja hacia +Z; se aplicó el signo correcto para el morro en -Z.
- **Levantar la moto:** si queda volcada, pulsa **E** o **R** cerca de ella (o **R** en la moto)
  para ponerla vertical y volver a subir. Animación de agacharse al levantarla a pie.
- **Manos en los manubrios:** manillar/puños/espejos van en la horquilla (giran con la dirección)
  y el piloto usa IK de dos brazos para agarrar los puños en la conducción.

---

## Qué incluye

### 🏍 La moto (`scripts/bike.gd` + `scripts/bike_builder.gd`)
- Física **VehicleBody3D** con suspensión, dirección que se reduce a alta
  velocidad, freno, marcha atrás y limitador de velocidad (~100 km/h).
- Modelo low poly por código: chasis rojo, depósito, asiento, escape cromado,
  horquilla que gira con la dirección, ruedas con tacos y radios, faro, espejos.
- Inclinación visual en curvas, giro de ruedas y **polvo** al acelerar.

### 🚶 El personaje (`scripts/player.gd` + `scripts/character_rig.gd`)
- `CharacterBody3D` con movimiento relativo a la cámara, salto y carrera.
- Rig articulado (cadera, torso, cabeza/casco, hombros, codos, muslos, rodillas)
  con **animación procedural detallada**:
  - *Idle*: respiración y balanceo de cabeza.
  - *Caminar/correr*: ciclo de piernas y brazos opuestos, balanceo de cadera,
    inclinación del torso al correr.
  - *Salto/caída*: piernas recogidas y brazos arriba.
  - *Conduciendo*: postura de piloto (muslos a 90°, brazos al manillar,
    torso inclinado, vibración del motor y tumbada en curvas).
- Casco blanco con visera, chaqueta roja, mochila y botas.

### 🗺️ El mundo (`scripts/world_generator.gd`)
- Llanura de **400×400 m** con colinas suaves (ruido FastNoiseLite) y colinas
  en los bordes que cierran el mapa.
- **Arroyo** sinuoso que cruza todo el mapa, con cauce hundido y agua
  semitransparente.
- **Pista circular de tierra** (radio 24 m) alrededor del spawn para practicar.
- ~190 árboles (pinos de conos y frondosos de copa esférica) con colisión,
  ~130 piedras (algunas grandes como obstáculos) y ~280 arbustos.
- Terreno con colores por vértice (verde, seco, arena en el arroyo).
- Muros invisibles en los bordes.

### 🎥 Cámara y HUD (`scripts/camera_rig.gd`, `scripts/hud.gd`)
- Tercera persona con `SpringArm3D` (no atraviesa árboles), seguimiento suave
  y FOV que se abre con la velocidad.
- HUD con velocidad (km/h), modo (EN MOTO / A PIE) y avisos para pulsar E.

---

## Estructura

```
moto/
├── project.godot
├── icon.svg
├── README.md
├── scenes/
│   ├── main.tscn      ← escena principal (F5)
│   ├── player.tscn
│   └── bike.tscn
└── scripts/
    ├── main.gd            ← cielo/luz, spawn, subir/bajar (E), cámara
    ├── player.gd          ← a pie
    ├── bike.gd            ← física VehicleBody3D (API Godot 4.7)
    ├── bike_builder.gd    ← modelo de la moto por código
    ├── character_rig.gd   ← personaje + animaciones procedurales
    ├── world_generator.gd ← terreno, arroyo, pista, árboles, piedras
    ├── camera_rig.gd      ← cámara tercera persona
    └── hud.gd             ← interfaz
```

---

## Ajustes rápidos (para probar la moto)

En `scripts/bike.gd` (Inspector o código):
- `max_engine_force` — potencia (subir = más aceleración).
- `top_speed` — velocidad máxima (m/s).
- `max_steering` — ángulo máximo de dirección.
- `wheel_friction_slip` (en `_make_wheel`) — agarre en tierra (más bajo = más derrape).

En `scripts/world_generator.gd`:
- `SEGMENTS` — resolución del terreno (más = más detalle, más pesado).
- Cantidades en `_scatter_trees` / `_scatter_rocks` / `_scatter_bushes`.

## Cambios v4 (estabilidad, cámara y brazos)

- **La moto ya no vuelca al acelerar/girar:** el centro de masa estaba *por encima* del origen
  (+0.25 m, tumbaba la moto en los giros a los ~2 s). Ahora está por debajo (−0.30 m) y el
  balanceo (roll) va siempre bloqueado: la tumbada en curvas es solo visual, como en los
  arcade. El cabeceo sigue libre con piloto para seguir el terreno.
- **Ruedas visuales pegadas a la suspensión:** las VehicleWheel3D simuladas viajan más abajo
  que la posición de reposo; las ruedas de adorno se quedaban fijas y la moto se veía flotando
  ~30 cm. Ahora las visuales copian la posición simulada cada frame.
- **Piloto:** si la moto queda volcada con alguien montado, el piloto baja de la moto en vez
  de quedar flotando siguiendo un asiento que ya no está arriba.
- **Cámara con colisión real:** rayo pivot→cámara que acorta el brazo contra árboles, piedras
  y muros (la cámara nunca los atraviesa) y límite de altura sobre el terreno
  (`world.get_height + 0.45 m`). El jugador y la moto se excluyen del rayo.
- **Brazos del piloto:** los codos se resolvían hacia un polo en coordenadas del *mundo*
  (con la moto girada 180°, los brazos se veían al revés, cruzados). Ahora el polo es relativo
  al piloto (fuera/abajo/atrás): los codos salen siempre hacia los lados del piloto y las
  manos se quedan en los puños (verificado también con la moto girada).

Verificado con Godot 4.7.2 headless: importación limpia, aceleración + giro sin vuelco,
volcado forzado → el piloto baja, ruedas visuales == ruedas físicas, cámara sobre el terreno.

## Cambios v5 (conduccion motocross, entorno y levantar)

- **El piloto ya se inclina con la moto** (antes el chasis se tumbaba pero el piloto
  quedaba fijo): la raiz del jugador rota en roll con la inclinacion visual de la moto
  (pivot en los pies, estilo motocross), la cadera se desplaza hacia el lado bajo
  (se cuelga fuera de la curva) y el torso se tumba un poco mas.
- **Wheelie/stoppie:** el morro se levanta al acelerar y baja al frenar
  (inclinacion visual segun aceleracion longitudinal suavizada).
- **Levantar la moto, arreglado y animado:** el enderezado ya no es un teleport de
  0.65 m; es una animacion de 0.45 s (slerp) con un arco, que deja la moto a la altura
  de rodaje sobre el terreno. Funciona cerca de la moto sin umbrales de inclinacion
  que lo bloqueaban (una moto clavada morro abajo asentada casi de pie tambien se
  levanta). R en marcha ya no lanza la moto por los aires.
- **Terreno mucho mas accidentado:** colinas grandes y rugosidad fina fuera del centro,
  una banda de rodillos (lomos de ritmo, 0.45 m) al este-noreste y 6 monticulos de salto
  deterministicos (1.1-1.6 m). El centro (spawn y pista) sigue llano. Malla 128x128.
- **Agua del arroyo:** dentro del cauce la moto patina (agarre 0.55) y con la arena
  mojada 0.85 — cruzar el arroyo a velocidad es divertido y delicado.
- **Sombras:** sol mas alto y potente (1.7), luz ambiente reducida (0.38) para sombras
  marcadas, interpolacion de splits de sombra y alcance 160 m (sombras mas nitidas),
  niebla mas suave.
- **Arranque orientado a la pradera** (antes el morro apuntaba de frente al arroyo)
  y el jugador aparece mirando a la moto.

Verificado con Godot 4.7.2 headless: importacion limpia, W+A sin vuelco a 36 km/h,
rodillos atacados a 30+ km/h aterrizando sin accidentes, enderezado animado
(updot 0.5 -> 1.0) con el piloto desalojado, ruedas visuales == fisicas, camara
sin atravesar el suelo.

## Cambios v6 (suspension realista, brazos IK y entorno exagerado)

- **Suspension con recorrido visual real:** la horquilla delantera es ahora una
  horquilla convencional de dos botellas (negras, con guardabarros) que se comprime
  en la rueda: el slider sube hasta 0.16 m segun la compresion. Atras, el basculante
  gira sobre su pivote y el monoamortiguador rojo se acorta (hasta -42%) al tragar
  baches. La compresion se mide con la geometria real de las ruedas, no con fuerza.
- **Suspension mas blanda y con mas recorrido:** fuerza maxima 12000 N, stiffness 66,
  damping mas bajo en extension: la moto "traga" los baches en vez de rebotar.
- **Direccion A/D corregida:** A gira a la izquierda y D a la derecha
  (antes estaba al reves).
- **Brazos del piloto reescritos:** la IK de dos huesos ya no depende de ejes con
  signo: resuelve el angulo entre brazo superior e inferior y el plano de flexo
  por producto vectorial, de modo que funciona con la moto en cualquier orientacion.
  La cadena pelvica se resuelve manualmente (verificada identica al motor) y los
  brazos tienen longitud igualada (0.33 m): las manos quedan en los punos (~0-5 cm).
- **Piloto no flota ni se tumba de pie:** si la moto vuelca de verdad (>~56 grados),
  el piloto baja; en una curva tumbada o una bajada empinada normal ya no se
  desaloja por error. R/E levantan la moto (enderezado animado, verificado).
- **Sombras en general:** sol 1.85 con contraste 1.12, ambiente 0.30, atlas de
  sombras 4096 con filtro suave y atlas posicional de 16 bits, bias normal 2.2,
  alcance 200 m. Las montanas lejanas y las nubes no proyectan (a proposito).
- **Entorno mucho mas accidentado y exagerado:** colinas grandes (5.2 m), 10 monticulos
  de salto de hasta 4.2 m, rodillos de 0.95 m, rugosidad fuerte, mas arroyos
  hundidos y manchas de barro/arena. Ademas: ~420 briznas de hierba, ~150 flores,
  ~14 troncos/obstaculos con colision, cordillera de 8 conos gigantes con nieve
  (sin sombra, son el horizonte) y 9 nubes low poly flotando alto.
- **Vibracion del motor en los codos** y ajustes de lean de torso/cabeza/cadera
  (la cadera se cuelga un poco mas fuera de la curva, estilo motocross).

Verificado con Godot 4.7.2 headless: importacion limpia, fisica a 30 km/h por el
campo de rodillos con la suspension comprimiendose 0.2-0.45 en las ruedas visuales,
enderezado correcto (E/R), A gira a la izquierda, manos en los puños.

---

## Cambios v6.2 (piloto y moto TUMBAN IGUAL, terreno con desnivel real, tuneles y rampas)

- **El piloto tumba exactamente con la moto:** la raiz del piloto se ancla al
  `visual_root` de la moto (el mismo nodo que hace la tumbada visual del chasis),
  con la MISMA rotacion de roll (yaw + roll, base explicita). Se elimino la
  amplificacion del lean (antes `lean * 2.2`) y se suavizaron los extras del rig
  (cadera apenas fuera, torso/cabeza casi planos): el piloto NO barre mas
  inclinacion que la moto ni se queda atras.
- **Terreno con lugares mas altos y mas bajos:** olas base 4.3 m, colinas grandes
  un 38% mas, y 4 depresiones (cuencas) deterministicas de hasta -4.6 m.
- **2 tuneles:** aforo de roca con portales de hormigon, piso llano garantizado
  (aplanado en estadio a lo largo del eje), taludes de hierba flanqueandolo, luz
  calida interior y colision concava con backface_collision (se puede atravesar
  con la moto). Ademas, el casco tiene irregularidad de roca.
- **4 rampas de salto de madera:** tabla inclinada, laterales, franja blanca en
  el labio y patas; colision BoxShape inclinada. Ideal para el campo de rodillos.
- **Mas plantas:** ~560 briznas de hierba (antes 420), ~240 flores (antes 150),
  ~380 arbustos (antes 280) y ~90 juncos de ribera junto al arroyo (nuevo).
  Toda la vegetacion proyecta sombra.
- **Colisiones mejoradas:** troncos con collider que escala con el arbol
  (0.34 * escala, 3.4 m de alto), rocas con collider esferico que acompaña a la
  escala real de la roca (hasta 2.6x), rampas con colision propia y tuneles con
  colision concava. Los troncos caidos ya colisionaban.
- **Sombras del sol reforzadas:** sol 1.95, ambiente 0.28, contraste 1.14,
  DirectionalLight3D con 4 splits paralelos, blend de splits, normal bias 2.2,
  alcance 200 m. Terreno, vegetacion, arboles, rocas, rampas, tuneles y
  obstaculos proyectan sombra; agua y pista NO (a proposito, son superficies
  planas a ras del suelo).
- **Menos archivos temporales:** se elimino la cache del editor y el scratch de
  Drive del workspace (~3.2 MB liberados); el proyecto empaquetado pesa ~39 KB.

Verificado con Godot 4.7.2 headless: importacion y los 7 scripts compilan sin
errores; escena principal carga; alturas del terreno, tuneles, rampas y
depresiones comprobadas; TICKS OK sin errores de ejecucion.

---

## Cambios v6.5 (sol y sombras, colinas, colisiones y moto detallada)

- **Sombras del sol (arrojadas):** sol algo más alto/carismático (`(-52°, -35°)`,
  energía 2.1, color cálido), distancia de sombra direccional 200 → 180 m
  (más nitidez sobre moto y piloto), `shadow_bias` 0.03 → 0.02 y
  `normal_bias` 2.2 → 1.4 (sombra pegada al objeto, sin acné). El terreno y
  todos los props sólidos reciben/emiten sombra (hierba, flores y juncos siguen
  proyectando, las montañas y nubes no, como antes).
- **Colinas mucho más pronunciadas:** base del terreno 4.3 → 6.2 m, cordillera
  lejana 7.2 → 11.5 m, rugosidad extra 0.75 → 1.35 m y rollers del norte
  0.95 → 1.5 m. La zona de spawn sigue plana y los túneles/raspe depiste siguen
  aterrazados en el mismo `get_height()`, así que la colisión del terreno
  acompaña sola.
- **Colisiones de los props corregidas DE VERDAD:** había un **doble escalado**
  entre el nodo y su `CollisionShape3D`: el cilindro del tronco y la esfera de
  la roca multiplicaban su radio por `s` dos veces → burbujas invisibles
  enormes alrededor de los árboles/rocas grandes (te paraban en el aire) y
  colliders minúsculos en las pequeñas (las atravesabas). Ahora el radio del
  collider va en unidad local y manda la escala del nodo (árbol: 0.34, roca:
  0.95). Además, de v6.4: portales de hormigón de los túneles y laterales de
  madera de las rampas ya son sólidos.
- **Al quedar quieta (piloto montado): pie izquierdo al suelo y la moto se
  inclina levemente a la izquierda.** En parado con ambas ruedas apoyadas, el
  piloto se desliza al borde izquierdo del asiento, estira la pierna izquierda
  hasta el suelo y el peso inclina la moto ~7.5° a la izquierda (`_stand_weight`
  suavizado en `bike.gd`; la raíz del piloto se desplaza a la izquierda en
  `main.gd`; la pose de pierna extendida está en `character_rig.gd`).
  **Comprobado con sonda headless: la bota izquierda toca el suelo (delta ≈ 0.03 m)
  con la moto quieta.** Al arrancar la moto la postura vuelve sola a la normal.
- **Freno con ESPACIO:** ahora es un freno de verdad en la moto (mejorado a
  **300** de potencia máxima, antes 230) — antes era testimonial. Sigue siendo
  salto a pie y freno en moto.
- **La suspensión SE VE en el chasis:** además de la horquilla/basculante/muelle
  ya animados, el chasis entero hunde y cabecea según la compresión REAL de las
  ruedas (`visual_root.position.y = -avg_comp * 0.11`, pitch por diferencia
  delantero-trasero): aterrizar duro se ve como un "tragado" del golpe, y un
  frenazo/acelerón hunden el frente/la cola.
- **Moto detallada (30 piezas nuevas, revisadas y recolocadas):** 4 aletas del
  cilindro, protector de cárter, curva de escape (bajo el motor, no asoma),
  tapón de depósito/aceite, cadena, piñón delantero + tapa, corona trasera +
  centro, shrouds laterales del depósito (finos), portanúmeros laterales con
  círculo de carrera, protector del silenciador (bajo el guardabarros),
  luz trasera roja (emisiva), portanúmeros trasero (bajo y plano), palanca de
  marchas y pedal de freno, protecciones blancas de botella (MX), disco de
  freno delantero + pinza roja, disco trasero, almohadilla del manillar.
  *(Iteración v6.5.1: eliminado el guardabarros delantero duplicado que hacía
  «doble pisada» con el del slider, shrouds ya no son tablones, portanúmeros
  trasero ya no flota como un tabique, el escape curvo queda bajo el motor y
  la silueta lateral es limpia.)*
- Verificado headless: escena carga, montaje OK, 340 ticks sin errores,
  `stand_weight → 1.0`, inclinación estática ≈ 0.085 rad, chasis se hunde con
  la compresión (-0.03 m en parado), terreno nuevo sin errores de concavidad.

---

## Cambios v6.3 (montar en la moto animado, brazos corregidos y estilo motocross)

- **Montaje animado de verdad:** al pulsar **E** cerca de la moto ya no teleporta al
  asiento; el piloto se acerca con un arco, eleva y pasa la pierna derecha por
  encima del asiento (rodilla a ~2.1 rad), abre la pierna de apoyo y se asienta;
  los brazos caen sueltos y al final alcanzan el manillar. Duración 0.9 s.
- **Brazos ya no doblados hacia la espalda:** los codos se flexionan AL FRENTE en
  reposo (+0.15), al caminar/correr (+0.32…+0.92) y en saltos (+0.44). En la
  conducción, la IK coloca los codos ARRIBA y FUERA (postura de ataque de
  motocross), no derrumbados atrás.
- **Piernas ABIERTAS al conducir y al montar** (antes quedaban casi cerradas o
  se cruzaban): muslo izquierdo abre a −Z y derecho a +Z (0.26 rad, más en curva),
  de pie al montar y cerrado al asiento. Distancia de pies en moto ~0.50 m.
- **Piloto 1:1 con el chasis visual, verificado:** la raíz del piloto copia el
  `visual_root` completo (yaw + pitch + tumbado) — probado headless: diferencia
  de roll vs el chasis visual ≈ 0.0001 rad (un frame).
- **Postura de ataque en saltos (inspirado en motocross):** en el aire el piloto
  se agacha (cadera 0.88, torso −0.56, muslos más flexionados).
- **Body english:** el torso echa hacia atrás al acelerar y hacia delante al
  frenar (según la aceleración longitudinal suavizada de la moto).
- **Tumbado más agresivo (estilo motocross):** lean máximo 0.42 rad (antes 0.35)
  y se alcanza antes (divisor 15).
- Verificado headless: importación limpia, escena carga, el piloto monta solo
  (piernas se abren a ~0.62 m y se cierran a ~0.50 m en el asiento), las manos
  quedan a ~4 cm de los puños, antebrazo al frente en reposo, piloto tumba con
  la moto, 60 ticks de física sin errores.

---

## Cambios v6.4 (estabilidad, colisiones y zoom)

- **La moto ya NO escupe al piloto:** se eliminó el desalojo automático por
  "vuelco" cuando la moto caía mal o se ponía bocabajo (era la causa de que la
  moto saliera volando y el jugador se quedara en el sitio). El piloto sigue en
  el asiento gane el salto lo que gane; para bajarse o levantar la moto: **E/R**.
- **La moto ya no vuelca hacia delante (endo):** con piloto, el cabeceo queda
  bloqueado como el balanceo (estilo arcade), así que no puede rodar
  morro-contra-el-suelo por un aterrizaje duro. El cabeceo visual (wheelie/stoppie)
  lo sigue poniendo `_update_visuals`.
- **Suspensión que ya no catapulta:** fuerza máxima de 12000 N → 4200 N,
  stiffness 66 → 52, damping ajustado: la moto traga baches sin saltar por los
  aires (el rebote se sentía como si el motor "lanzase" la moto).
- **Freno motor:** al soltar W la moto retiene (compresión de motor), como una
  MX de verdad; ayuda a dosificar la entrada en curvas y en arrapaladas.
- **Tumbada algo menos salvaje y más suave:** lean máximo 0.42 → 0.38 rad y
  seguimiento con más lerp (menos "derrape de horizonte" al girar de golpe).
- **Colisiones que faltaban, añadidas:** los **portales de hormigón de los
  túneles** (los 2 postes + dintel por boca frenan de verdad), los **laterales
  de madera de las rampas** (cajas inclinadas como la tabla). Todo lo que se ve
  sólido ahora colisiona: terreno, árboles, rocas, troncos, rampas, túneles,
  portales y muros. La hierba, flores y arbustos siguen siendo blandos (se
  atraviesan, como en los juegos de motocross).
- **Zoom con la rueda del ratón:** acercar/alejar la cámara (×0.55…×1.6 sobre la
  distancia base; funciona con el objetivo en el jugador o en la moto).

Verificado con Godot 4.7.2 headless: importación limpia; escena carga; montaje
OK; con la moto forzosamente bocabajo el piloto sigue montado (no hay expulsión
Automática); zoom de cámara responde a la rueda (0.91 / 1.09 / límite 1.6);
190 ticks sin errores.

---

## Ideas para seguir

- Sonido de motor con `AudioStreamPlayer3D` (generar o importar un `.ogg`).
- Huellas de ruedas / barro en el arroyo (decalcomanías o partículas).
- Minimapa, cronómetro de vueltas en la pista y checkpoints.
- Día/noche, nubes low poly y pájaros.
- Modo de dos jugadores o fantasmas de vuelta rápida.
