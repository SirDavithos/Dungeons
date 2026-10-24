# Arquitectura de contenido

Este documento define cómo organizar assets, escenas y datos para ampliar el catálogo de objetos y la personalización de personajes. Es la estructura objetivo; no implica que todos estos directorios o recursos ya estén implementados.

## Principios

- Separar archivos visuales importados, definiciones de datos, escenas compuestas y estado mutable de partida.
- Usar IDs estables en minúsculas con `_` (`weapon_sword_short`, `human_male_face_01`); los nombres mostrados se localizan por separado y no se usan como claves de guardado.
- Evitar un script por objeto y una escena completa por combinación cosmética.
- Reutilizar definiciones y ensamblado visual entre preview, ficha, lobby y personaje de Gameplay.
- Validar compatibilidad por datos (raza, sexo, slot), no mediante condiciones repetidas en la UI.
- Crear carpetas de contenido cuando se añada su primer recurso, salvo que el proyecto haya solicitado explícitamente un scaffold local como este.

## Dirección visual

La identidad es **dark fantasy de baja fantasía**: un mundo áspero y sombrío donde lo sobrenatural existe, pero el equipo, la ropa, los enemigos y la vida cotidiana conservan una lectura material y funcional. La estilización debe ser ligera: siluetas y rasgos claros a distancia, sin convertir personajes y equipo en caricaturas ni en fantasía ornamental exagerada.

- Armaduras, armas y ropa deben parecer fabricables, utilizables y adecuadas a su función. Materiales, desgaste y capas de ropa comunican oficio, región y recursos disponibles.
- La atmósfera oscura viene de la ambientación, la iluminación, la historia y amenazas inquietantes; no requiere llenar cada diseño de pinchos, adornos o efectos mágicos brillantes.
- La magia puede ser visualmente legible y espectacular durante una habilidad, pero no convierte el equipo y el mundo entero en alta fantasía saturada de magia.
- La estilización prioriza proporciones y rasgos reconocibles sin cambiar las reglas de locomoción o colisión compartidas por las razas.

## Estructura objetivo

```text
assets/
  audio/
    voices/{human,elf,dwarf}/{male,female}/{voice_01,voice_02,voice_03}/
  fonts/
  models/
    characters/
      bodies/{human,elf,dwarf}/{male,female}/
      faces/{human,elf,dwarf}/
      hair/{human,elf,dwarf}/
      beards/{human/male,dwarf/male,dwarf/female}/
      jewelry/
        earrings/{human/female,elf/female}/
        necklaces/{human/female,elf/female}/
    enemies/{faction}/{enemy_id}/
    items/
      weapons/{melee,ranged,focus}/
      armor/{head,torso,arms,legs}/
      accessories/{rings,belts}/
      consumables/
  textures/
    characters/skin/
    items/
  materials/
translations/                       Catálogos fuente CSV, separados del texto visible en escenas/scripts
  ui.csv                             Claves de interfaz con columnas de locale (`en`, `es`)
mods/                               Paquetes instalados por usuario (estructura objetivo)
  <mod_id>/manifest.json            ID, versión, compatibilidad y capacidades declaradas
  <mod_id>/assets/                   Assets incluidos por el mod
resources/                         Definiciones Godot (.tres), no modelos fuente
  characters/
    races/{human,elf,dwarf}.tres
    kits/
      default_kit.tres
    presets/
      {aelrin,darian,torgrim}.tres
    appearance/
      faces/
      hairstyles/
      beards/{human/male,dwarf/male,dwarf/female}/
      earrings/{human/female,elf/female}/
      necklaces/{human/female,elf/female}/
      skin_tones/
    voices/{human,elf,dwarf}/{male,female}/
  items/
    weapons/{melee,ranged,focus}/
    shields/
    armor/{head,torso,arms,legs}/
    accessories/{rings,belts}/
    consumables/
    effects/
  shop/
    bastion_stock.tres
  abilities/
    spells/
    combat_techniques/
  talents/
    trees/
  combat/
    status_effects/
    hit_reactions/
scenes/
  Character/                       Pantallas actuales + preview reutilizable
  Gameplay/Actors/{Player,Ally,Enemy,Boss}.tscn
  Gameplay/Actors/Enemies/{enemy_id}.tscn
  Items/WorldPickup.tscn           Recogida genérica configurada por definición
scripts/
  Character/
    CharacterData.gd
    CharacterPreset.gd
    Appearance/CharacterAppearanceBuilder.gd
    Appearance/AppearanceOption.gd
    Appearance/RaceDefinition.gd
  Systems/Items/
    ItemDefinition.gd
    ItemInstance.gd
    ItemEffect.gd
    ItemCatalog.gd
    StartingKit.gd
  Systems/Inventory/
    InventoryItemIcon.gd
    InventorySlotControl.gd
  Systems/InventorySystem.gd
  Systems/Shop/
    Shop.gd
    ShopStock.gd
  Gameplay/Combat/
    DamageResolver.gd
    StatusEffectController.gd
    ActorReactionController.gd
    ActorAnimationAdapter.gd
    AbilityExecutor.gd
    TalentController.gd
```

Los directorios de `assets/models` y `assets/textures` contienen fuentes importables (por ejemplo, `.glb`, `.png`). `resources/` contiene datos `.tres` que referencian esos assets. `scenes/` contiene composición de nodos, colisiones y comportamiento de mundo. `scripts/` contiene reglas y herramientas.

El catálogo de objetos, los efectos de consumible, el kit inicial, el surtido de la tienda y los tres presets de personaje ya existen como recursos en el workspace. Las carpetas de apariencia, razas, voces, habilidades, talentos, combate y pickups de mundo siguen siendo estructura objetivo; Git no versiona directorios vacíos, así que cada ruta aparecerá en un clon/commit cuando reciba su primer asset o recurso real. No añadir `.gitkeep` masivamente.

### Localización

El idioma de interfaz se elige en Configuración y se aplica con `TranslationServer`; `LocalizationManager` mantiene los locales admitidos (`es`, `en`) y persiste la selección. Los textos visibles deben migrarse gradualmente a claves estables y catálogos CSV (`translations/ui.csv`), consultados con `tr()` desde scripts/escenas. No guardar frases traducidas como IDs de contenido, lógica, red o perfiles. La lista de idiomas vive en el servicio de localización, no duplicada en cada pantalla.

### Extras, lore y contenido desbloqueable

La pestaña de Extras no es un mero catálogo estático: debe funcionar como una biblioteca de curiosidades, arte y memoria del mundo. Los archivos físicos siguen existiendo en la carpeta del juego para quien quiera explorar el directorio; en el menú, las entradas descubiertas se pueden consultar y las bloqueadas solo aparecen como pistas no reveladoras. Esta idea funciona como una versión ligera de la lógica de catálogos de contenido que usan juegos con coleccionables de archivo y arte oculto.

Cada entrada de Extras se modela como un recurso de contenido desbloqueable con estos datos mínimos:

- `id`: identificador estable y único
- `type`: `lore`, `gallery`, `music`
- `title`: nombre visible en el menú
- `source_path`: ruta real del archivo o asset asociado; puede estar vacío mientras el contenido físico no exista
- `unlock_condition`: zona, misión, cofre, evento, interacción o descubrimiento
- `description`: texto de apoyo para la UI, visible solo tras desbloquear la entrada
- `origin`: lugar o momento en el que se descubre el contenido

Los metadatos viven en `extras/catalog/catalog.json`; los archivos físicos se organizan por tipo en `extras/music/`, `extras/lore/` y `extras/gallery/`. El catálogo no contiene el estado de descubrimiento. `GameState` persiste la lista de IDs por categoría en `user://extras_unlocked.cfg`, fuera de `res://` para no ocultar ni modificar los archivos físicos del juego. Este guardado es global a la instalación mientras no exista persistencia de perfiles de personaje; no se debe describir como progreso individual por personaje.

La disponibilidad del contenido debe seguir una regla clara:

- Los archivos físicos deben vivir bajo `extras/` y mantenerse accesibles por curiosidad o por edición manual.
- El menú lista entradas bloqueadas con un indicador genérico que no revela el título; no muestra su descripción, imagen ni permite reproducir su audio antes del desbloqueo.
- El contenido que se encuentra en el mundo puede ser una pista, un poema, un cuadro, un pergamino o una pieza musical; la lógica la define el `unlock_condition`, no la extensión del archivo.
- Cada entrada se desbloquea por su propio evento explícito. Completar una misión no desbloquea automáticamente toda una categoría, salvo que esa recompensa esté declarada como condición de cada entrada.
- Desbloquear una entrada es idempotente y permanente en el guardado local: repetir o volver a activar el evento no duplica ni revoca el desbloqueo. La asociación a perfiles individuales sigue pendiente.

#### Cuándo se desbloquea cada tipo

- **Lore:** al inspeccionar o recoger el pergamino, libro, diario o página asociado. Si está dentro de un cofre, se desbloquea al obtener esa entrada, no por acercarse al cofre sin abrirlo.
- **Galería:** al recoger o descubrir el rollo de pintura, arte de un cofre/cámara, o recompensa explícita de una ruta o evento. Se desbloquea la pieza concreta encontrada.
- **Música:** la primera vez que la pista suena en la zona o misión asociada. No es necesario completar la misión; una recompensa por finalización solo aplica si está configurada explícitamente en la entrada.

El evento de mundo debe referenciar un `id` estable y conceder solo esa entrada. `AudioManager` concede las entradas de música al reproducir por primera vez la ruta asociada en el catálogo. La integración de coleccionables de lore y galería, y las notificaciones de descubrimiento, siguen pendientes.

#### Lore / pergaminos / libros

Los textos narrativos de fondo se distribuyen como páginas, entradas o tomos. Pueden encontrarse en:

- cofres ocultos
- libros de una habitación o biblioteca
- pergaminos en pasillos o cementerios
- diarios de personajes, notas de misión o relatos de la región

Cada entrada puede desbloquear una “página” o un “capítulo” dentro del menú de lore. El diseño favorece páginas cortas, de alta densidad narrativa, en lugar de textos largos e infumables. Es más potente si cada entrada se acompaña de un lugar o momento del mundo que la hizo posible.

#### Galería / rollos de pintura / arte oculto

Las imágenes y arte conceptual se añaden a la galería como piezas descubiertas en el juego. Pueden aparecer en:

- rollos de pintura en zonas de culto o estudio
- cofres o cámaras secretas
- áreas de descanso o compartimentos del mapa
- recompensas por completar rutas o eventos

La galería debe mantener su catálogo visible en `extras/gallery/`, mientras que el menú solo permite consultarlo si el jugador ha desbloqueado la pieza.

#### Música / temas de zona y descubrimiento

La música de Extras se desbloquea al aparecer la pista en la experiencia del juego. Por ejemplo, al llegar a una zona, al completar una misión, al entrar en un refugio o al descubrir un lugar significativo. La pista puede existir en la carpeta de música del proyecto desde el inicio, pero el jugador la percibe como un descubrimiento del mundo: “he oído esto, ahora pertenece a mi colección”.

Esto crea un flujo natural: la música no es solo una opción de fondo, sino un registro auditivo del recorrido del jugador.

### Mods y contenido de usuario

El juego debe permitir instalar, activar, desactivar y administrar mods desde una ventana accesible en Configuración, con una experiencia de lista similar al gestor de L4D2. La ventana debe mostrar nombre, autor, versión, descripción, estado, compatibilidad con la versión del juego, tipo/capacidades y posibles conflictos; permitir ordenar la carga solo cuando el tipo de mod lo requiera. Esta función es diseño objetivo, no implementación existente.

Cada paquete vive bajo `mods/<mod_id>/` y declara en `manifest.json` como mínimo `mod_id`, nombre visible, versión y tipo/capacidades. Los IDs son estables y distintos de los nombres traducidos. Los assets, datos y scripts del paquete se separan por tipo. La ventana de administración muestra qué mods están habilitados para el host y cuáles cambian el gameplay.

Clasificar por efecto observable y autoridad, no solo por extensión de archivo:

- **Cosmético local:** reemplazos de skins/modelos/texturas y otros cambios puramente visuales que no modifican estadísticas, colisiones, animaciones con impacto jugable, visibilidad competitiva ni reglas. Se cargan solo en el cliente que los eligió y no requieren sincronización; otros jugadores pueden ver el aspecto base si no tienen el mismo mod. Deben conservar legibilidad y siluetas funcionales.
- **Presentación/UI local:** traducciones, interfaz y scripts estrictamente visuales pueden permanecer locales si no afectan estado, decisiones, información competitiva ni mensajes de red. Un script que altera el comportamiento compartido se clasifica como mod de gameplay.
- **Mod de gameplay del host:** scripts o datos que afectan combate, IA, movimiento, físicas, objetivos, habilidades, economía, spawns, mapas/colisiones o estado de partida. La dirección inicial es que el servidor local del host cargue los mods habilitados y sea autoridad de esas reglas.

#### Compatibilidad en partidas en línea

- Al crear una sala, el servidor local carga los mods de gameplay que el host tenga habilitados.
- El navegador de salas muestra una etiqueta visible (por ejemplo, **Mods de gameplay**) cuando la partida usa al menos un mod que cambia las reglas. El detalle de la sala puede mostrar los nombres de esos mods para que los jugadores sepan a qué se unen.
- Los mods cosméticos locales no activan esa etiqueta ni se sincronizan: cada jugador puede ver sus propios reemplazos visuales; los demás usan la apariencia base salvo que también tengan el mod.
- La opción simple inicial es ejecutar los mods de gameplay del lado autoritativo del servidor y replicar el estado resultante. La sincronización de scripts/assets en los clientes todavía no está decidida.
- La etiqueta informa que la partida está modificada; no define por sí sola si para unirse bastará con aceptar las reglas del host o si se necesitará tener el mismo mod instalado.
- Los scripts son código ejecutable: solo deben cargarse desde mods que el host haya instalado y habilitado explícitamente. No descargar ni ejecutar paquetes arbitrarios automáticamente.

La primera versión del gestor puede cubrir catálogo local, metadatos y activación/desactivación; el servidor local carga los mods de gameplay habilitados y el navegador etiqueta las salas que los usan. Quedan como ideas por definir: exigir que los clientes tengan los mismos mods, comparar manifiestos/versiones/hashes, distribuir scripts o assets requeridos, ofrecer descargas desde fuentes aprobadas y decidir qué tipos de salas aceptan mods. No se elige todavía entre estos modelos.
### Dificultad del juego

La dificultad no debe tratarse como un ajuste aislado en cada enemigo ni como varios `if` dispersos. Debe existir como un perfil de reglas compartido por el `GameDirector` y el flujo de partida. La selección del usuario define una configuración de juego que afecta salud, daño, número de enemigos, frecuencia de especiales, presión, recompensa y margen de error, sin romper la lógica del contenido ni redefinir los objetivos.

#### Perfil de dificultad

- `easy`: menor salud, daño, cantidad y frecuencia de amenazas enemigas; concede más margen para explorar y recuperarse.
- `normal`: referencia del diseño base. Sus factores son neutros y sirven para comparar las demás dificultades.
- `advanced`: aumenta la cantidad y el daño de enemigos y la frecuencia de amenazas especiales, con menos margen de error que `normal`.
- `expert`: nivel de presión más alto; aumenta salud, daño, cantidad y frecuencia de amenazas respecto a `advanced`, y deja el menor margen de error.
- `lunatic`: nivel de presión al máximo; aumenta daño (como en la vida real, que un buen golpe si no llevas armadura te deja en baja), cantidad y frecuencia de amenazas respecto a `expert`, y no deja margen de error.

Estos criterios definen el orden relativo de los perfiles, no un balance numérico. No se fijan aún multiplicadores, probabilidades, intervalos ni umbrales; deberán medirse y ajustarse con pruebas de juego. Subir la dificultad no cambia el objetivo ni la condición de victoria de una misión.

Cada perfil se representa como un recurso `DifficultyDefinition` en `resources/difficulties/` con un ID estable (`easy`, `normal`, `advanced`, `expert` o `lunatic`), una clave de presentación y los factores necesarios para expresar salud/daño enemigos, cantidad de enemigos, probabilidad de aparición de especiales, intervalo de hordas, daño del jugador y recompensa. Los factores aún no tienen valores acordados. `starting_ammo_bonus` y `allow_retry` no son parte del contrato inicial: requieren decisiones independientes sobre munición inicial y reglas de reintento.

La dificultad se selecciona en el pergamino de cada campaña y se guarda en `GameState.selected_difficulty_id`; el catálogo `DifficultyCatalog.gd` ofrece los cinco perfiles y cada uno declara cuántos sellos se llenan (`seal_count`, de 1 a 5). La selección ya persiste entre sesiones, pero todavía no altera el gameplay: `GameDirector` será el punto central que combine el perfil con el modo y la misión; enemigos, spawns y recompensas recibirán los valores ya resueltos en vez de duplicar condiciones por perfil. Actualmente no hay `GameDirector` ni integración funcional de estos perfiles en el prototipo.

Los perfiles se pueden ampliar con `survival`, `nightmare`, `iron` o similares sin tocar la estructura central. La dificultad es una capa por encima del modo (`arena`, `versus`, `campaign`) y de la campaña, no una definición de misión ni una regla de campaña.
## Modelos de enemigos

Los modelos de enemigos van en `assets/models/enemies/`, separados de `assets/models/characters/`, que contiene las piezas de personalización del jugador. Agrupar por facción y luego por ID, por ejemplo `assets/models/enemies/undead/skeleton_grunt/` o `assets/models/enemies/orcs/orc_brute/`. Dentro pueden vivir mesh, materiales y variantes de animación propias del enemigo.

La escena jugable del enemigo va en `scenes/Gameplay/Actors/Enemies/<enemy_id>.tscn`: compone modelo, colisiones, puntos de ataque, animación y nodos requeridos. Su script de comportamiento permanece en el dominio de Gameplay. No crear una escena/modelo separado por variación de material si el rig y la forma son los mismos; usar recursos/materiales configurables.

## Campañas, eventos de nivel y giros

Separar tres capas: `CampaignDefinition` ordena misiones y puede aplicar un giro; `MissionDefinition` describe una misión y su secuencia de segmentos/eventos; cada `LevelEventDefinition` describe un encuentro reutilizable. Un evento no es un giro, y un giro no define el tipo ni la condición de fin de un encuentro.

### Añadir una campaña

El tablero de campañas (`scenes/Campaign/MissionsBoard.tscn`) se genera desde `resources/campaigns/*.tres`; no hay una lista de campañas hardcodeada en el código.

1. Crear la campaña en `resources/campaigns/<campaign_id>.tres` con `id`, `name_key`, `description_key` y `missions` (`Array[StringName]` en orden).
2. Crear cada nivel en `resources/campaigns/missions/<mission_id>.tres` con `id`, `name_key` y `scene` (`PackedScene` del nivel).
3. Añadir las filas de `name_key`/`description_key` a `translations/ui.csv` (inglés y español) y regenerar con `--import`.
4. Abrir el tablero: la campaña aparece como un anuncio de pergamino; dentro se eligen el nivel (números romanos según el orden de `missions`) y la dificultad (sellos).

`MissionDefinition.scene` es la única referencia a la escena del nivel; `CampaignRouter` y el lobby no conocen IDs concretos. Las dificultades son globales y viven en `resources/difficulties/`; una campaña no define su propia lista.

### Eventos reutilizables de nivel

Una misión compone eventos configurados por datos (`event_id`, tipo, activador, fase, perfil de spawns, objetivo y condición de finalización). El controlador común administra transiciones entre fases y delega el spawn/resolución al runtime existente.

#### Regla de clasificación del contenido

- Puzzles, parkour, climax, holdout, gauntlet y exploración son segmentos o objetivos del nivel; no son giros de campaña.
- Los “descansos” representan el final del nivel o la transición entre misiones: sirven para rearmar, reparar, revisar inventario y reubicar al equipo antes de la siguiente sección, no como un gimmick activo del nivel.
- Un giro de campaña solo modifica reglas a escala de campaña; nunca redefine la estructura del segmento, el objetivo del encuentro ni la secuencia del nivel.

#### Crescendo: resistencia / holdout

- Un interruptor, radio u otro mecanismo inicia el encuentro.
- Genera 1 o 2 oleadas finitas y definidas de hordas comunes.
- Los jugadores defienden una posición/chokepoint y limpian las oleadas para continuar.
- Al derrotar la última oleada, termina el evento y la presión vuelve al estado normal del nivel. No deja una horda persistente activa.

#### Gauntlet: carrera / horda infinita

- Una alarma o trigger inicia una horda que no acaba por tiempo ni por bajas.
- El Director genera enemigos comunes y especiales de forma continua a lo largo del trayecto.
- La condición principal es avanzar juntos sin detenerse a limpiar la horda.
- Solo se detiene al cerrar la puerta de un refugio o al desactivar manualmente el mecanismo final definido por el evento.

#### Scavenge / Search: recolección bajo presión

- El espacio funciona como arena de objetivo: localizar recursos, transportarlos y depositarlos/verterlos en un objetivo central.
- El Director envía ataques en oleadas cronometradas mientras siga activa la recolección.
- Las interacciones de transporte/llenado pueden inmovilizar o exponer al portador; el diseño debe dar al equipo motivos para dividir tareas, cubrir rutas y proteger a quien interactúa.
- El recurso y la cantidad requerida son datos del evento; los bidones de gasolina son un ejemplo de tema/objetivo, no una dependencia técnica obligatoria.

#### Climax / Escape: final de campaña

Es una plantilla reutilizable para el evento final de campaña. La secuencia estándar es: **2 grandes hordas comunes → 1 enemigo Tank (rol de amenaza pesada) → otra gran horda → 1 o 2 Tanks simultáneos → llegada del transporte de escape**.

- El equipo sobrevive al desgaste, concentra daño sobre las amenazas pesadas y mantiene despejada la ruta de evacuación.
- “Tank” describe el rol del encuentro; cada campaña asigna el enemigo/facción apropiado a ese rol sin cambiar el flujo estándar.
- La llegada del transporte inicia la fase de embarque/evacuación y termina el evento cuando se cumple su condición de escape.

### Giros de campaña

`CampaignTwistDefinition` es un modificador de reglas asociado a toda una campaña. No es un tipo de evento, objetivo de misión ni ritmo de oleada. Los eventos se pueden reutilizar con o sin giro; el giro se aplica como una capa aparte sobre las misiones y sus eventos.

- La primera campaña declara `twist_id = none`.
- Un giro debe ser una regla de gameplay pequeña, concreta y visible durante la campaña; no un paquete que reclasifica holdouts, gauntlets, búsqueda o finales.
- El recurso puede conceder un beneficio o cambiar una regla para toda la campaña sin duplicar misiones/eventos.
- Ejemplo futuro `magic_accumulation`: una torre acumula energía mágica y el giro concede a todos los participantes un hechizo adicional mientras dure esa campaña. Es una concesión temporal del giro, no acceso al árbol mágico, cambio de arquetipo ni desbloqueo permanente; el giro define cómo se habilita/paga para que respete el recurso de cada personaje.
- Otro giro puede conceder un punto de talento extra con el alcance y momento de entrega definidos por su recurso.

Esta separación permite combinar distintos eventos dentro de una misión y activar/desactivar giros de campaña de forma independiente, sin duplicar niveles ni confundir el objetivo de una sección con el gimmick global.

### Primera campaña: “Rescate en el bosque goblin”

La primera campaña será la vertical slice desarrollada como la campaña base, y no tendrá giro. Su regla es clara: “rescatar prisioneras atrapadas en un bosque lleno de goblins”.

#### Misiones

1. `arrival_to_the_forest`
  - Se llega al bosque en una carreta.
  - Introducción al mapa y primeras oleadas.
  - Objetivo: abrir el camino y llegar al punto de entrada del bosque.
  - Ritmo: avance lento, presión baja, tutorial de combate y movimiento.

2. `entry_to_the_cave`
  - Se entra a la cueva y aumenta la densidad de enemigos.
  - Se añaden eventos tipo L4D: sostener oleadas, buscar una zona segura, avanzar a un punto de bloqueo.
  - Se introducen los primeros objetos de búsqueda y pequeños payloads/recogida.

3. `ambush_deep_in_the_cave`
  - El mapa se vuelve más cerrado y más tenso.
  - Se mezclan oleadas infinitas hasta un punto de control con pequeños descansos a intervalos.
  - Se añaden puzles de apertura, bloqueo de caminos y parkour corto para llegar a un punto clave.
  - Los enemigos tienen más armadura y más coordinación.

4. `prisoner_rescue`
  - Final de la campaña: se rescatan a las prisioneras y se evacúa por un segundo camino de salida.
  - El nivel final se desarrolla en una carreta de evacuación.
  - El objetivo central es traer a las prisioneras a la salida sin perder la carga ni romper el avance.
  - El rescate culmina en un evento `Climax / Escape`; los enemigos pesados de la secuencia se configuran como roles de amenaza de la facción goblin.

### Composición de misión

La campaña coloca instancias de eventos reutilizables junto con segmentos de exploración, puzles, parkour, cobertura y secuencias de climax/holdout/gauntlet. Una misión puede encadenar, por ejemplo, un Scavenge con un Crescendo, sin convertir esa combinación en un giro de campaña.

Los “descansos” representan el cierre de un nivel o la transición final de la misión: permiten cambiar equipo, reparar armas, revisar inventario y preparar el siguiente tramo, pero no son una mecánica de juego activa dentro del segmento principal. La estructura del nivel se entiende como secuencia de segmentos y cierre del capítulo, no como giro global.

### Enemigos y variedad

La primera campaña usa trasgos (también llamados goblins; es la misma especie y “trasgo” es el nombre en español). Esta lista es una propuesta de roster para probar, no un balance cerrado. La curva debe ir de enemigos comunes débiles, rápidos y numerosos a amenazas más resistentes o especializadas. La variedad viene de equipo, atributos, coordinación y comportamiento, no solo de añadir salud.

#### Enemigos comunes

- **Trasgo común:** enemigo más frecuente de la campaña. Débil, rápido y fácil de abrumar individualmente, pero peligroso en grupo. Lleva un taparrabos y un arma improvisada de piedra o rudimentaria: garrote, hacha de piedra, daga o lanza. Las armas pueden cambiar su alcance, daño y cobertura sin convertir cada variante en una especie distinta.
- **Trasgo guerrero:** soldado de rango medio con armadura de cuero, casco y arma metálica de mala calidad (lanza, espada o hacha). Tiene más daño y resistencia que el común, y mejor coordinación para atacar, cubrirse o presionar en grupo. Sigue siendo un enemigo común/armado, no un especial.
- **Líderes o brutos trasgos:** escalón de amenaza más resistente, con golpes peligrosos y capacidad para ocupar o bloquear espacio. Pueden funcionar como variantes de élite; no requieren ser una especie nueva ni tener siempre un patrón de jefe.

#### Élite

- **Gran trasgo:** criatura de mayor tamaño y fuerza, propuesta como nacida de mujeres humanas secuestradas por los trasgos. Funciona como enemigo de élite: aguanta más y amenaza el espacio cercano, pero no necesita ser un jefe de campaña. Su origen debe comunicarse con sensibilidad y coherencia narrativa, sin convertir a las víctimas en un elemento gráfico o trivial.
- **Trasgo jinete:** combate montado en un lobo o una araña gigante. La montura aporta movilidad y un patrón de ataque distinto; desmontar o derrotar a la montura puede cambiar el encuentro. Puede combinarse con el rol de flanqueador o disruptor.

#### Enemigos especiales

Los especiales aparecen en rutas o encuentros clave para incentivar el juego cooperativo; no son la mayoría de enemigos ni se definen solo por tener más salud. Cada uno introduce un rol de presión y coordinación, con señales de preparación legibles, oportunidades para interrumpirlo o contrarrestarlo y una consecuencia clara si el equipo lo ignora. Los roles son reutilizables y pueden aplicarse a distintas criaturas:

- **Trasgo con cuerno (`horde-puller`):** al detectar al grupo, sopla el cuerno para atraer una horda y abrir presión por otros flancos. El sonido advierte del peligro; el equipo puede intentar interrumpirlo antes de que complete la llamada.
- **Trasgo domador de bestias (`grabber`):** captura, inmoviliza o arrastra a un jugador y trata de separarlo del grupo. Los aliados deben liberarlo; el agarrón necesita anticipación y una oportunidad clara de rescate.
- **Animal entrenado (`hunter`):** lobo u otra bestia leal a los trasgos que caza a integrantes separados del equipo. Prioriza el aislamiento y el rescate cooperativo, pero no persigue indefinidamente a un jugador sin posibilidad de respuesta.
- **Incendiario (`fire-lighter / igniter`):** rol posible para un trasgo con antorcha/brea o para una criatura que escupe fuego. Obliga al equipo a abandonar una zona segura o reposicionarse; el fuego debe tener señales y rutas de salida legibles.
- **Disruptor (`disruptor`):** enemigo especializado en cortar una ruta, bloquear una puerta o interferir con un objetivo/evacuación. Es un rol funcional aún sin criatura asignada; puede usarse en encuentros donde el objetivo necesite presión específica.
- **Dragón joven (`brute / tank`):** amenaza especial de escala similar al rol Tank, no necesariamente un jefe final. Puede golpear cuerpo a cuerpo, lanzar fuego y dar un gran salto para cerrar distancia. Sus ataques se telegráfian y ofrecen ventanas para esquivar, interrumpir o reposicionarse.

El rol de bruto/tank también puede expresarse mediante un líder trasgo o el gran trasgo si el encuentro lo pide; no es necesario crear una unidad distinta para cada etiqueta de rol.

Los roles anteriores pueden combinarse en encuentros, pero no deben aparecer todos juntos por defecto. La frecuencia, el presupuesto de amenaza y las combinaciones corresponden al Director y al evento del nivel; el diseño de cada unidad sigue perteneciendo a su perfil/IA. Así se conserva una base de enemigos comunes numerosos y se reservan los especiales para rutas o momentos clave. Cada enemigo debe cambiar una decisión del equipo y conservar una respuesta justa y legible.

#### Patrullas y sigilo

Las patrullas son grupos móviles de trasgos comunes y élites que el Director puede introducir en puntos y momentos válidos del mapa. Cada patrulla recorre una ruta definida por el nivel, en lugar de perseguir al jugador desde su aparición.

- Si la patrulla no detecta al equipo, continúa su ruta y pasa de largo. Los jugadores pueden esconderse, esperar, distraerla o buscar otra ruta; evitar el combate es una opción válida.
- Si detecta a los jugadores, cambia a alerta y comienza un combate difícil con la patrulla completa. La composición combina unidades comunes con una o más élites según el presupuesto del encuentro.
- La detección debe considerar señales legibles, como línea de visión, distancia, ruido y acciones visibles. La alerta debe tener una fase de sospecha o preparación suficiente para que el equipo pueda reaccionar cuando corresponda.
- El Director solo puede invocar una patrulla en puntos de entrada y rutas preparados por el nivel; no debe hacerla aparecer encima o a la vista inmediata del equipo sin aviso.
- La cantidad, composición y frecuencia de patrullas se configura por misión/segmento y perfil del Director. No todas las patrullas necesitan especiales: su función principal es crear una amenaza evitable y reforzar el sigilo.
- Si el diseño de una misión lo permite, la detección puede alertar a otras fuerzas o aumentar la presión, pero esa consecuencia debe configurarse explícitamente y no ser automática en todos los mapas.

Este sistema hace que el sigilo sea una decisión de recorrido y ritmo: observar la ruta, controlar el ruido y elegir cuándo evitar o aceptar una pelea. Las rutas de patrulla y sus puntos de aparición pertenecen a la composición del nivel; la decisión de cuándo y qué patrulla activar pertenece al Director.

### Regla de contenido reutilizable

La campaña no se construye a base de “un nivel para cada tipo de misión”; usa misiones compuestas y un catálogo de eventos independientes de los giros. Esto permite reutilizar:

- la misma escena base con distintos objetivos
- los mismos enemigos con perfiles de ataque cambiantes
- los mismos templates de Crescendo, Gauntlet, Scavenge y Climax con contenido/configuración distintos
- las mismas misiones/eventos con distintos giros globales, cuando el giro sea compatible

Así, la primera campaña es la base simple y sin giro; campañas futuras pueden activar un gimmick global sin cambiar la identidad ni las condiciones internas de cada tipo de evento.

## Modos de partida: arena y versus

La arquitectura del juego debe soportar dos modos de partida distintos usando la misma base de nivel, director, campañas y sistemas de combate, con reglas de victoria y composición de equipo diferentes.

### Arena: 2 equipos de 4 jugadores

El modo arena es un duelo competitivo por equipo y no tiene la misma lógica de supervivencia que la campaña cooperativa.

- `arena_match_definition`: define equipo rojo vs equipo azul, número de jugadores por lado, duración, puntos de victoria y condiciones de fin.
- La victoria se obtiene por objetivo o por eliminación del rival según la regla del mapa: control de zonas, captura, retención o última supervivencia.
- El Director sigue leyendo presión por equipo, pero en este modo la presión se mide en términos de control del mapa y pérdida de territorio o de objetivo.
- Las hordas y los especiales pueden aparecer como apoyo de presión o como evento de control, pero no sustituyen el objetivo principal del modo.
- La dificultad se empareja con el flujo de arena: el Director compacta la presión en ventanas de enfrentamiento y libera espacio en momentos de control.

### Versus: 4 jugadores vs especiales en equipos de 4

Este modo conserva la lógica del cooperativo de sobrevivencia, pero con un enfoque de comparativa de 4 jugadores contra una facción o “equipo especial” que funge como oposición.

- `versus_definition`: define 4 jugadores humanos vs 4 “equipo especial” o una fuerza de NPCs/elite con roles y activadores.
- La idea es similar a Left 4 Dead, pero con la expansión de que los `specials` actúan como enemigos coordinados en una composición de 4, no como enemigos aislados.
- El equipo especial puede estar compuesto por roles de:
  - agarrador / hunter
  - disparador / igniter
  - disruptor / blocker
  - tank o brute
  - horde-puller / controlador
- El Director de juego monitorea tanto la salud del equipo humano como la del equipo especial; si la fuerza especial queda muy bajo el nivel, puede dar un cambio de postura o un relevo de presión.
- La misión no se centra solo en “limpiar todo”; el objetivo suele ser sostener rutas, defensas, evacuación o controlar un punto crítico mientras los especiales integran la fuerza opuesta.
- La victoria se vuelve cooperativa a través de mantener el objetivo y no dejar que los especiales rompan la línea o la ruta de escape.

### Base compartida para ambos modos

El sistema se puede estructurar con una capa común:

- `GameModeDefinition`: `mode_id`, `title`, `team_size`, `objective_type`, `victory_condition`, `director_profile`.
- `DirectorProfile`: define cómo mide presión, densidad de hordas, ataques especiales, activación de tank y ritmo de eventos.
- `MatchRules`: define si el modo usa puntos, eliminaciones, sobrevivencia, captura, evacuación o defensa.

Así, el mismo `GameDirector.gd` puede funcionar en ambos modos, pero con perfiles y reglas distintas. El Director no cambia por “modo de juego” como un script distinto; cambia su comportamiento según `GameModeDefinition` y la estructura activa del mapa.

La clave es que arena y versus comparten la misma lógica de flujo de partida, pero tienen distintas condiciones táticas: en arena el objetivo es cumplir el objetivo del mapa o romper la formación enemiga; en versus el objetivo es sostener la línea y reaccionar a los roles especiales de la facción opuesta.

## Estados, efectos y reacciones de combate

Jugador, aliados y enemigos deben compartir el mismo contrato de combate. No crear una implementación de quemadura, congelación o knockback por tipo de actor. Cada actor compone controladores reutilizables y aporta sus datos de resistencia, peso, animación y reglas de equipo.

### Composición de estado

No representar todas las combinaciones como estados exclusivos de una máquina enorme. Separar dimensiones que pueden coexistir:

- `locomotion_state`: grounded, moving, airborne, falling.
- `action_state`: free, attacking, defending, casting, interacting, downed, dead.
- `control_effects`: lista de efectos temporales activos, por ejemplo burning, slowed, frozen, stunned.
- `movement_override`: impulso/knockback activo y bloqueo de control opcional.

El controlador resuelve prioridades explícitas: `dead` no se interrumpe; `downed` restringe movimiento y acciones; `frozen`/`stunned` bloquean acciones incompatibles; `slowed` modifica velocidad sin reemplazar locomoción. Los estados incompatibles definen si se reemplazan, se acumulan, refrescan duración o se ignoran. La UI y la IA consultan permisos como `can_move`, `can_attack`, `can_cast` y `can_interact`; no comparan IDs sueltos por toda la lógica.

### Caída, captura y rescate cooperativo

Llegar a cero de salud no mata inmediatamente a ningún miembro de la party. La primera caída aplica `downed`; la segunda, `critical`; una tercera caída causa `dead`. `downed` y `critical` impiden moverse y atacar. Levantar a un miembro lo devuelve al estado activo, pero no borra el número de caídas acumuladas durante la misión. La vida recuperada al levantarse y el reinicio de este contador entre misiones quedan por balancear. Jugadores humanos y bots aliados comparten el mismo contrato de estados y rescate; solo cambia quién controla al actor.

- Un miembro activo de la party debe acercarse e invertir tiempo en liberar a otro miembro capturado. El rescate puede interrumpirse si el rescatador recibe presión o debe abandonar el alcance; el equipo queda vulnerable mientras lo intenta. La IA aliada prioriza el rescate de un miembro caído sobre ataques no urgentes.
- La presentación debe comunicar que el jugador está capturado, no solo mostrar una barra vacía: pose/animación de caída o restricción, señal visual legible y estado de rescate visible en el HUD. El jugador no puede desplazarse ni atacar mientras espera.
- Hechizos y pergaminos pueden levantar a un aliado capturado mediante el mismo contrato de habilidad/efecto, respetando objetivo, alcance, coste y estado del lanzador. Un pergamino consumible es un objeto con un efecto de resurrección, no una segunda implementación de combate.
- Los puntos de respawn se colocan en el mapa por delante del inicio y se activan al progresar. Si se consume su oportunidad de uso, el jugador reaparece en una ubicación segura de ese punto; no debe aparecer dentro de enemigos, geometría ni fuera de la ruta válida. La cantidad de usos y su interacción con la tercera caída quedan por definir.
- Al caer, el equipo equipado pierde durabilidad y los consumibles que aún conserve pasan a pickups en el suelo. El jugador o sus aliados pueden recuperarlos mediante interacción, sujeto a capacidad del cofre. Debe evitarse duplicar objetos al soltarlos y recogerlos.
- La regla de tres caídas es la condición normal de muerte definitiva; las excepciones de hechizo, pergamino y respawn deben resolverse explícitamente antes del balance, sin permitir rescates ilimitados por defecto.

La implementación inicial conecta daño y estados para el jugador controlado y los bots aliados: el primer cero de salud deja al miembro `downed`, el segundo lo marca además como `critical` y el tercero lo mata. Caer al vacío usa este mismo ciclo: al cruzar el límite inferior, el miembro vuelve a su última posición segura registrada mientras estaba en el suelo y cuenta como una caída, evitando que quede cayendo indefinidamente. Un miembro `downed` no puede moverse, atacar ni recibir más daño; `critical` todavía usa el flujo de levantamiento, pero registra la segunda caída. El jugador puede levantar a un bot y la IA puede intentar levantar al jugador o a otro bot. Si un rescatador recibe daño durante el levantamiento, su progreso se cancela y debe empezar de nuevo. La misión termina únicamente cuando toda la party está incapacitada o muerta, sin importar si el último actor en caer era el jugador o un bot. HUD, IA, curación y movimiento consultan el estado del actor. Un jugador controlado y hasta tres bots comparten estas reglas. En red, el anfitrión es la única autoridad de salud y estados: envía cada 0,1 s la salud, las caídas y los flags `downed`/`critical`/`dead` de toda la party, y los clientes aplican ese estado a su propio jugador y a réplicas de los bots aliados del anfitrión. Un jugador humano que ocupa el slot de un bot hereda su actor de party sin cambiar las reglas de estado; las caídas al vacío, las reanimaciones y las curas pedidas desde un cliente se resuelven en el anfitrión. El HUD de party muestra `[derribado]`, `[crítico]` y `[muerto]` junto al nombre. Falta validar estas reglas en Godot y completar animaciones, durabilidad/pickups, puntos de respawn, inventario y objetos de red.

El prototipo incluye una barra HUD de progreso para vendas y acciones de interacción. Mantener `interact` (E predeterminada) cerca de un miembro bot `downed` lo levanta tras tres segundos; la IA de los bots también puede rescatar a un miembro. En la partida local el jugador puede ser reanimado por la IA de los bots; en red, un cliente puede reanimar a un compañero manteniendo `interact` cerca y la petición la valida y aplica el anfitrión, que también resuelve las curas con venda pedidas desde un cliente. Al seleccionar vendas, mantener ataque primario (clic izquierdo predeterminado) cura al jugador y mantener defensa/parry (clic derecho predeterminado) cura al bot herido vivo más cercano dentro de 2,2 unidades; una venda se consume al completar la curación. Las vendas no levantan a miembros `downed`. Los orbes de salud pueden recogerlos el jugador o un bot aliado vivo y no caído; curan solo si el objetivo está herido, actualizan la salud del jugador en el estado de partida y no se consumen si nadie necesita curación. Otros objetos interactuables pueden usar el grupo `hold_interactables`, declarar `interaction_duration` y `interaction_label`, y exponer `interact(player)`; soltar el botón o salir del alcance cancela y reinicia el progreso. La importación y prueba en ejecución todavía están pendientes.

### Flujo único de daño

Todos los ataques y peligros producen un `DamageContext`: fuente, objetivo, daño bruto, tipo, subtipo, tags, dirección, fuerza de impacto, altura/impulso, penetración y efectos solicitados. Un `DamageResolver` aplica la validación de facción/friendly fire, la defensa activa (bloqueo/parry), la mitigación por tipo y resistencia, y después emite el daño y la reacción. Los datos de un golpe describen tags y fuerza; el perfil del objetivo decide cuánto puede resistir. `Game.gd` no debe contener fórmulas de daño: solo construye el contexto y aplica el resultado. En el prototipo actual, `Game.gd` todavía aplica una reducción ad hoc por armadura y usa la resistencia para el bloqueo; la migración a este resolver sigue pendiente.

#### Principio de supervivencia

La vida es el margen de error y la resistencia es el eje defensivo principal. La armadura no es una segunda barra de vida: aporta resistencia física. El bloqueo y el parry dependen del escudo, la agilidad y el timing, no de la resistencia, para no reducir el daño dos veces. La mitigación debe tener rendimientos decrecientes: un personaje con poca resistencia recibe casi todo el golpe y uno con mucha aguante varios impactos más, sin volverse invulnerable.

#### Fórmula provisional

```text
R = clamp(resistencia_base + resistencia_del_tipo + armadura_física - penetración, 0, tope)
daño_final = max(daño_bruto * K / (K + R), daño_bruto * mínimo, 1)
```

`K = 50` es el valor provisional acordado para la primera prueba; también deben probarse `K = 75` y `K = 100` antes de fijarlo. El tope y el mínimo también son provisionales: 85% de reducción máxima y 10% de daño mínimo, respectivamente. La vida efectiva resultante es `vida × (1 + R/K)`.

| Resistencia | Daño recibido | Reducción | Vida efectiva |
| ---: | ---: | ---: | ---: |
| 10 | 83% | 17% | 1,2× |
| 30 | 63% | 37% | 1,6× |
| 50 | 50% | 50% | 2,0× |
| 80 | 38% | 62% | 2,6× |
| 120 | 29% | 71% | 3,4× |

La fórmula por sí sola no hace letales las armas: también hay que calibrar la vida base y el daño. La intención es que, sin resistencia, un personaje caiga en pocos impactos, y que la resistencia sea lo que le permita aguantar muchos más. Esa relación queda pendiente de pruebas de combate.

#### Tipos de daño de la primera versión

| Tipo | ¿Aplica armadura? | Resistencia | Notas |
| --- | --- | --- | --- |
| `physical` | Sí | física | Armas y golpes; los subtipos cortante, perforante y contundente se guardan como tags |
| `fire` | No | fuego | Impacto directo y `burning`; la armadura metálica no protege por defecto |
| `poison` | No | veneno | Daño periódico; ignora armadura y usa resistencia a veneno |
| `arcane` | No | arcano/general | Daño mágico directo; al inicio puede comportarse casi como normal, pero queda tipado |

Los subtipos físicos (`slashing`, `piercing`, `bludgeoning`) existirán como datos desde el principio, aunque la matriz de protección por material se implemente después. Hielo, rayo, sagrado o sombra no entran en la primera versión; se añadirán como datos cuando haya contenido que los use.

#### Armadura, peso y sigilo

La armadura suma resistencia física y no protege fuego, veneno o arcano por defecto. La matriz de protección por subtipo físico queda pendiente: ropa, textil acolchado, cuero, malla y placas tendrán eficacias distintas contra cortante, perforante y contundente. Los escudos aportan resistencia física pasiva y, aparte, bloqueo activo. Los valores concretos se ajustan con pruebas de combate.

El peso es un eje de balance de armaduras ligeras frente a pesadas, pero **no afecta al movimiento, al salto, a la caída ni a la colisión**. El campo `weight` de `ItemDefinition` ya existe y hoy se usa para la capacidad de la mochila y la tienda; no penaliza la locomoción. Puede afectar a un futuro sistema de sigilo/ruido: una armadura de placas o malla es más ruidosa que tela o cuero. Los valores de peso y ruido quedan pendientes de pruebas y de que exista ese sistema de sigilo.

#### Orden de resolución

1. Validar facción y friendly fire.
2. Resolver evasión, bloqueo o parry si el ataque lo permite.
3. Determinar tipo, subtipo, penetración y si la armadura aplica.
4. Calcular la resistencia total y el daño final.
5. Aplicar vulnerabilidades o amplificadores.
6. Aplicar vida, estados y reacciones.

El daño periódico (`burning`, veneno) no se bloquea ni se esquiva: solo lo reducen las resistencias correspondientes. La armadura solo interviene si el tipo de daño la declara aplicable.

Un golpe fuerte puede solicitar `knockback` o `launch`; el controlador aplica velocidad/impulso a `CharacterBody3D` y temporalmente limita input o acciones. El valor de fuerza, masa efectiva, poise/resistencia al stagger, inmunidad y duración vienen de datos del ataque y perfil del actor. Un tank puede recibir el mismo impacto con menor desplazamiento o ser inmune a interrupciones menores, sin necesitar otro sistema de daño.

#### Contratos de datos propuestos

- `DamageTypeDefinition`: `id`, `display_key`, `uses_armor`, `resistance_key` y efecto/estado por defecto.
- `ActorCombatProfile`: vida, resistencia base, resistencias por tipo, armadura, inmunidades, poise y reglas de equipo.
- `DamageContext`: fuente, objetivo, daño bruto, tipo, subtipo, tags, penetración, permisos de bloqueo/parry, si es daño periódico y estados solicitados.
- `DamageResult`: daño final, daño mitigado, bloqueado, parado, inmune, estados aplicados y resultado de derribo/muerte.
- `ItemDefinition`: `damage_type` y `damage_subtype` para armas; `armor` seguirá siendo la resistencia física genérica hasta que exista `protection` por subtipo.
- `DamageResolver`: una sola implementación, autoritativa en el host; la UI y la animación solo consumen el resultado.

#### Pendiente de pruebas

- Comparar `K = 50`, `K = 75` y `K = 100`, además del tope y el mínimo de daño.
- Calibrar vida base y daño de armas para que la resistencia marque una diferencia clara sin volver inútiles los golpes.
- Definir la matriz de protección por material y subtipo físico.
- Definir peso, ruido y su efecto futuro en sigilo, sin penalizar movimiento.
- Confirmar si el arcano ignora armadura, usa resistencia general o recibe un tratamiento especial.

Como **sugerencia de implementación**, no como decisión cerrada: empezar por un `DamageResolver` mínimo y una prueba headless de la fórmula antes de conectar `Game.gd` y los bots. Así se valida la curva y los contratos sin repartir otra fórmula por el código de juego.

### Efectos como definiciones y aplicaciones

`StatusEffectDefinition` es un recurso de datos reutilizable: ID, duración, periodicidad, magnitud, tags, política de acumulación y modificadores de control/movimiento. `StatusEffectInstance` mantiene el tiempo y acumulaciones del actor. El mismo recurso se puede aplicar desde un arma, hechizo, superficie peligrosa o enemigo.

Ejemplos de composición:

- fuego: daño periódico `burning`; salir de la superficie detiene nuevas aplicaciones, no necesariamente el efecto ya aplicado.
- hielo: `frozen` bloquea temporalmente movimiento y acciones; una variante más leve aplica solo ralentización.
- magia de ralentización: `slowed` reduce velocidad por multiplicador y no cancela ataques salvo que el diseño del efecto lo indique.
- caída: daño por impacto al aterrizar, calculado a partir de velocidad vertical de impacto y protección; no es un estado persistente.
- golpe pesado: impulso/launch, posible `stunned` al aterrizar y daño por caída si la velocidad de impacto supera el umbral.

Los efectos deben declarar stacking: reemplazar, refrescar duración, acumular hasta límite o ignorar repetición. Controlar inmunidad temporal y resistencia decreciente a interrupciones repetidas para evitar cadenas de stun/freeze sin salida. El daño por caída debe distinguir una caída natural de un lanzamiento y evitar contabilizar varias veces la misma colisión.

### Animación compartida entre razas y rigs

La lógica solicita acciones semánticas (`hit_light`, `hit_heavy`, `knockback`, `airborne`, `fall`, `get_up`, `burn`, `freeze`, `death`), no nombres de clips. Un `ActorAnimationAdapter` traduce esas acciones al AnimationTree/AnimationPlayer y rig de cada actor. Las razas pueden usar clips distintos o compartirlos si sus rigs son compatibles; el sistema de combate no conoce esa diferencia. Si falta un clip, el adaptador usa fallback (por ejemplo, stagger genérico) y conserva el estado lógico.

El lanzamiento y la caída se resuelven con física compartida; la animación acompaña el movimiento y no lo sustituye. En el aterrizaje, se restaura el control según el efecto y se reproduce recuperación si existe. Así se reutiliza el comportamiento entre jugador, aliado y enemigo aunque cambien modelo, raza, esqueleto o set de animaciones.

### Variación por actor sin duplicar reglas

`ActorCombatProfile` declara salud, masa/poise, resistencias, inmunidades, multiplicadores de movimiento y tags de reacción. Jugador, aliado, soldado blindado, especial y jefe comparten el resolver/controlador, pero pueden tener perfiles diferentes. La facción y el rol deciden objetivos de IA y friendly fire; no cambian la semántica del efecto.

El componente compartido debe emitir señales/eventos de estado para HUD, IA, audio, VFX y animación. El jugador puede mostrar iconos y bloquear input; los aliados pueden cambiar de táctica al estar derribados; los enemigos pueden reaccionar o telegraphar el estado. La autoridad que aplica daño debe ser la misma que valida estos cambios en multiplayer.

En el prototipo actual, los aliados pueden perseguir al enemigo vivo más cercano solo si está a 7 m o menos del jugador. Si un aliado se separa más de 5,5 m del jugador, vuelve a su posición de seguimiento; para golpear debe llegar a 1,8 m del enemigo. Son límites iniciales de comportamiento, sujetos a pruebas con varios aliados, jefes y geometría de mapa; no representan el diseño final del Director ni de una IA online.

### Ataques del prototipo

El ataque principal usa `attack_range` y `attack_mode` del arma equipada. El alcance melee no es una constante: cada arma lo declara en su `.tres` y `Game._perform_attack()` elige el enemigo vivo más cercano dentro de ese valor (`_nearest_enemy(attack_range)`); si no hay ninguno, pero sí enemigos más lejos, el HUD muestra fuera de alcance. Los ataques a distancia eligen un objetivo vivo dentro del alcance y alineado con la dirección apuntada, aplican daño al impacto y muestran un proyectil breve. El coste solo se consume cuando existe un objetivo válido; el HUD muestra la munición del arco o el maná disponible del foco.

| Arma | `id` | `attack_range` |
| --- | --- | --- |
| Espada corta | `weapon_sword_short` | 2,4 |
| Hacha de mano | `weapon_axe_hand` | 2,3 |
| Espada ancha | `weapon_sword_broad` | 2,7 |
| Espada larga | `weapon_sword_long` | 3,1 |
| Hacha a dos manos | `weapon_axe_great` | 3,8 |
| Mandoble | `weapon_sword_great` | 4,3 |

El mandoble alcanza casi el doble que la espada corta; el hacha a dos manos tiene algo menos de alcance que el mandoble, pero más daño. Son valores provisionales de prototipo y se ajustan editando el `.tres`, no una tabla de código.

Los personajes de prueba usan estos loadouts iniciales, declarados en sus recursos `resources/characters/presets/*.tres`:

- Aelrin: bastón arcano en slot 1 y espada corta en slot 2.
- Darian: arco largo en slot 1 y mandoble en slot 2.
- Torgrim: hacha de mano y escudo en slot 1, y una segunda hacha de mano en slot 2.

Las armas con `slot_type = weapon` pueden ocupar cualquiera de los grupos (`weapon_1` o `weapon_2`) respetando la cantidad de slots ocupados. Esto permite equipar la espada corta de Aelrin en el slot 2 sin tratarla como otra clase de arma.

Los bots leen el loadout del perfil que el lobby les asigna. Si disponen de un arco o foco compatible y tienen munición/maná, pueden disparar desde su alcance configurado sin entrar a distancia melee; se reposicionan a unos 5 m del objetivo y respetan el leash de seguimiento del jugador. Al quedarse sin recurso usan el comportamiento melee disponible. Las decisiones de selección de objetivo, dificultad y prioridades de IA siguen pendientes de pruebas más amplias.

- `weapon_bow_long`: arma para arquetipos físicos, con 18 flechas por instancia y 15 m de alcance. Cada disparo válido consume una flecha; el agotamiento impide disparar. La recarga y las fuentes adicionales de flechas todavía no están definidas.
- `weapon_wand_arcane` y `weapon_staff_arcane`: varita y bastón funcionan como focos de ataque a distancia para el arquetipo mágico, con alcances iniciales de 14 m y 17 m, y costes de 8 y 12 de maná por impacto válido, respectivamente. El maná se lee del personaje, se descuenta durante la misión y se regenera tras 3 s sin gastar a 4/s hasta llenar la barra (valores provisionales).
- Un personaje físico puede usar el bastón como arma cuerpo a cuerpo, pero no como foco mágico. El arco está restringido al arquetipo físico; el equipo no concede habilidades ni cambia el arquetipo.
- Daño, alcance, velocidad, coste y durabilidad son parámetros provisionales del prototipo, no balance cerrado. Aún falta validar impacto contra obstáculos, animaciones/feedback definitivos, recarga, reposición de munición y persistencia de munición/maná entre misiones.

## Pausa durante Gameplay

`ui_cancel`/Escape alterna una pausa de partida y un overlay de HUD con `Continuar`, `Reintentar misión` y `Volver al lobby`. La pausa detiene gameplay, IA y física; el HUD permanece en procesamiento siempre activo para recibir Escape y operar los botones. El menú no debe reemplazar ni abrirse sobre el panel de resultado. Validar Escape, foco de teclado, reanudar y ambas transiciones de escena durante una partida real.

## Habilidades y árbol de talentos

Hechizos y técnicas son dos familias de habilidad con distinta fantasía, acceso, recurso y entrenamiento, pero pasan por el mismo runtime. No implementar un sistema de proyectiles/hechizos separado del sistema de golpes/técnicas: ambos ejecutan una `AbilityDefinition`, producen uno o más `DamageContext` y pueden solicitar los mismos efectos y reacciones de actor.

### Definición y ejecución

`AbilityDefinition` describe datos, no lógica particular por habilidad:

- ID, nombre, familia (`spell` o `combat_technique`) y tags.
- arquetipo y árbol que pueden desbloquearla, requisitos y nivel/rango; solo el arquetipo compatible puede aprenderla.
- recurso y coste, cooldown, alcance, selección de objetivo y reglas de área.
- secuencia de ejecución: animación semántica, proyectil/impacto/zona, daño, impulso y efectos solicitados.

`AbilityExecutor` valida desbloqueo, coste, cooldown, estado del actor (por ejemplo, que no esté stunned), objetivo y alcance; después ejecuta la habilidad y entrega cada impacto al `DamageResolver`. La ejecución puede afectar un objetivo o iterar sobre varios objetivos de un área, siempre resolviendo el impacto individualmente contra su perfil de resistencia. Las diferencias entre bola de fuego, flecha de hielo y golpe de pomo son datos de ejecución/efectos, no copias del sistema.

### Familias, recursos y entrenamiento

- Los hechizos pertenecen al camino mágico, consumen maná y representan estudio/práctica arcana. Ejemplos: bola de fuego, ralentizar y flecha de hielo.
- Las técnicas pertenecen a caminos físicos/roles de combate y usan el recurso físico que se defina para ese arquetipo (la dirección actual es energía). Ejemplos: golpe con escudo, golpear puntos débiles y maniobras de arma.
- La creación del personaje fija su arquetipo (`magical` o `physical`), su recurso de clase (maná o energía) y los árboles disponibles durante esa progresión. No se puede comprar, desbloquear ni usar nodos del árbol del otro arquetipo.
- Ser físico no significa conocer automáticamente todas las armas o técnicas; el entrenamiento se adquiere mediante nodos del árbol. Un nodo como `knight_weapon_training` puede otorgar competencia con armas cuerpo a cuerpo y quitar/reducir penalizaciones de uso.
- Ser mago otorga acceso a hechizos del árbol mágico, no entrenamiento marcial implícito. Ser físico otorga acceso a árboles físicos/de rol, no a hechizos del árbol mágico.
- El arquetipo no bloquea equipo: un mago puede equipar arcos, espadas, armaduras, escudos y demás objetos compatibles con sus slots/manos; un físico también puede equipar un bastón. Equipar un objeto no desbloquea las habilidades del otro arquetipo.
- La competencia mejora el dominio o habilita técnicas específicas, pero no es un requisito general para equipar o realizar un ataque básico con el objeto. Cualquier penalización por falta de entrenamiento es una regla de balance, no una restricción de acceso al equipo.
- Un bastón puede tener uso de arma y/o foco arcano según sus datos. Un físico lo usa como palo/arma contundente y no puede lanzar magia con él; un mago puede usarlo como foco para hechizos que lo admitan. El objeto no otorga por sí mismo acceso a hechizos.

El coste y la regeneración exactos, así como el efecto numérico de la falta de entrenamiento, quedan como reglas de balance/configuración; la separación entre arquetipos y árboles no es configurable ni admite cruces.

### Talentos activos y pasivos

`TalentTreeDefinition` declara su arquetipo dueño y organiza nodos y prerequisitos; `TalentDefinition` representa el nodo comprado/desbloqueado. El controlador solo permite progreso en árboles cuyo arquetipo coincide con el elegido al crear el personaje. Cada nodo concede uno o varios resultados tipados:

- `unlock_ability`: desbloquea un hechizo o técnica activa, que luego puede asignarse a un espacio de habilidad disponible.
- `passive_modifier`: aplica una bonificación persistente al personaje, sin ocupar espacio activo ni requerir activación.
- `grant_proficiency`: concede competencia con una familia de armas o técnica.
- `ability_upgrade`: modifica una habilidad aprendida, por ejemplo alcance, coste o duración.

Ejemplos: `arcane_affinity` aumenta ligeramente el maná máximo; `backstab_cunning` aumenta daño al golpear por la espalda; `knight_weapon_training` concede competencia con armas melee. Los modificadores se expresan con el mismo modelo tipado de stats y se agregan al perfil del actor, pero comprar un talento no altera globalmente la definición compartida.

Desbloquear no equivale a equipar: las habilidades activas aprendidas se asignan al loadout/slots del personaje; los pasivos se aplican automáticamente. Los inputs definitivos y el número de slots activos se documentan aparte de los nodos del árbol.

### Ejemplos de habilidades que usan los estados compartidos

- Bola de fuego: proyectil/impacto de área con daño de fuego y fuerza de lanzamiento. Cada actor afectado recibe el impulso y puede terminar airborne/falling; su masa, poise, resistencia al fuego e inmunidades determinan el resultado. El aterrizaje puede causar daño por caída conforme al umbral.
- Flecha de hielo: impacto dirigido con daño y aplicación de `slowed` o `frozen` según la definición/rango de la habilidad.
- Hechizo de ralentización: aplica `slowed` por duración, sin cancelar acciones salvo que esa definición lo especifique.
- Golpe de pomo: golpe melee que solicita `stunned` o `knockdown`; el `DamageResolver`/perfil del objetivo decide si el stagger supera su resistencia. Un jefe puede sufrir interrupción breve sin ser derribado.
- Golpe con escudo: técnica física desbloqueada por talento, con daño/impulso y requisitos de escudo; el mismo resolver determina bloqueo, stagger y desplazamiento.
- Ataque con bastón: un físico puede usar el ataque básico contundente del arma sin magia; un mago puede usar el bastón como foco solo para hechizos ya desbloqueados que acepten ese foco.

Los efectos de habilidades y del entorno reutilizan las mismas definiciones (`StatusEffectDefinition`) y controladores. Así, un hechizo puede aplicar a un enemigo el mismo estado que un peligro del mapa, y un enemigo especial puede aplicar al jugador la misma reacción física que un ataque de jefe.

## Catálogo de objetos

### Estado implementado

El catálogo ya no es un `match` en GDScript. `ItemCatalog.create_instance(id)` escanea `res://resources/items/**/*.tres` la primera vez y registra cada `ItemDefinition` por su `id`; los ids duplicados o los datos inválidos se reportan en consola. El catálogo actual tiene 30 definiciones (27 anteriores + 3 pociones de vida, maná y energía), 7 efectos y 29 ids a la venta en `bastion_stock.tres`. Añadir un objeto consiste en crear su `.tres` y, si debe venderse o aparecer en un kit, añadir su id a `ShopStock`, a `StartingKit` o al loadout de un `CharacterPreset`. Un consumible que reutiliza `heal`, `mana`, `energy`, `power` o `agility` no requiere código; un campo de efecto nuevo sí exige extender el consumidor de `Game.gd`.

### Definición

Cada objeto tiene una definición de datos, por ejemplo `resources/items/weapons/melee/weapon_sword_short.tres`, basada en `ItemDefinition`, con ID `weapon_sword_short`. El modelo correspondiente puede ser `assets/models/items/weapons/melee/weapon_sword_short.glb`. Contiene los datos compartidos e inmutables:

- `id`, `name_key` (clave de `translations/ui.csv`) y `item_type` (`weapon`, `shield`, `armor`, `bandage`, `potion`, `scroll`, `jewelry`).
- `slot_type`, `occupied_slots`, `weight` e `icon_color`.
- `damage`, `attack_speed`, `attack_range` (unidades de mundo; cada arma melee declara el suyo), `attack_mode` (`melee`, `bow`, `arcane_focus`), `ammo_capacity`, `mana_cost`, `armor` y `max_durability`.
- `price_gold` y una referencia opcional a un `ItemEffect`.

No guarda estado de partida: la durabilidad, la munición y la cantidad pertenecen a `ItemInstance`.

### Convención de IDs y alias

Los ids nuevos llevan prefijo de categoría y coinciden con el nombre del archivo:

| Categoría | Prefijo | Ejemplos |
| --- | --- | --- |
| Armas | `weapon_` | `weapon_sword_short`, `weapon_sword_broad`, `weapon_sword_long`, `weapon_sword_great`, `weapon_axe_hand`, `weapon_axe_great`, `weapon_bow_long`, `weapon_wand_arcane`, `weapon_staff_arcane` |
| Escudos | `shield_` | `shield_buckler`, `shield_round`, `shield_wooden`, `shield_heater`, `shield_kite` |
| Armaduras | `armor_` | `armor_chest_clothing`, `armor_chest_cloth`, `armor_chest_leather`, `armor_chest_plate`, `armor_helmet_cloth`, `armor_helmet_leather`, `armor_helmet_iron`, `armor_helmet_plate` |
| Consumibles | `consumable_` | `consumable_bandage`, `consumable_potion_health`, `consumable_potion_mana`, `consumable_potion_energy`, `consumable_potion_strength`, `consumable_potion_swiftness`, `consumable_scroll_fire` |
| Accesorios | `accessory_` | `accessory_ring_ruby` |
| Efectos | `effect_` | `effect_heal_35`, `effect_heal_40`, `effect_mana_40`, `effect_energy_50`, `effect_power_add_08`, `effect_agility_add_06`, `effect_power_add_12` |

`ItemCatalog.LEGACY_ALIASES` traduce los ids antiguos al cargar partidas o loadouts (`short_sword` → `weapon_sword_short`, `greatsword` → `weapon_sword_great`, `longbow` → `weapon_bow_long`, `wand` → `weapon_wand_arcane`, `staff` → `weapon_staff_arcane`, `hatchet` → `weapon_axe_hand`, `shield_wood` → `shield_wooden`, `helmet_iron` → `armor_helmet_iron`, `armor_leather` → `armor_chest_leather`, `bandage` → `consumable_bandage`, `potion_strength` → `consumable_potion_strength`, `potion_swiftness` → `consumable_potion_swiftness`, `scroll_fire` → `consumable_scroll_fire`, `ring_ruby` → `accessory_ring_ruby`). El contenido nuevo debe usar solo los ids nuevos.

### Familias actuales

| Familia | IDs | Ranura | Huecos | Nota |
| --- | --- | --- | --- | --- |
| Espadas | `weapon_sword_short`, `weapon_sword_broad`, `weapon_sword_long`, `weapon_sword_great` | `weapon` / `weapon_2` | 1 / 1 / 2 / 2 | Corta y ancha a una mano; larga y mandoble ocupan dos huecos |
| Hachas | `weapon_axe_hand`, `weapon_axe_great` | `weapon` / `weapon_2` | 1 / 2 | Hacha de mano y hacha a dos manos |
| Arcos y focos | `weapon_bow_long`, `weapon_wand_arcane`, `weapon_staff_arcane` | `weapon` | 1 / 1 / 2 | Arco físico; varita y bastón mágicos; el bastón ocupa dos huecos |
| Escudos | `shield_buckler`, `shield_round`, `shield_wooden`, `shield_heater`, `shield_kite` | `weapon_1` | 1 | Rodela, redondo, madera, heater y cometa; solo cintura |
| Armadura de cuerpo | `armor_chest_clothing`, `armor_chest_cloth`, `armor_chest_leather`, `armor_chest_plate` | `body` | 1 | Ropa, tela, cuero y placas |
| Armadura de cabeza | `armor_helmet_cloth`, `armor_helmet_leather`, `armor_helmet_iron`, `armor_helmet_plate` | `head` | 1 | Capucha, casco de cuero, casco de hierro y yelmo de placas |

“Ropa”, “tela”, “cuero” y “placas” no son ramas de código: se distinguen por `armor`, `weight`, `max_durability`, `price_gold` e `icon_color` en cada `.tres`. La misma lógica sirve para añadir brazos (`arms`), botas (`boots`) u otra ranura disponible.

### Cómo añadir un objeto

1. Elegir la carpeta según el tipo: `resources/items/weapons/{melee,ranged,focus}/`, `resources/items/shields/`, `resources/items/armor/{head,torso,arms,legs}/` o `resources/items/consumables/`.
2. Crear un `.tres` con el script `ItemDefinition.gd`. El nombre del archivo y el `id` deben coincidir y llevar el prefijo de su categoría.
3. Rellenar los datos inmutables: `name_key`, `item_type`, `slot_type`, `occupied_slots`, peso, combate/armadura (`attack_range` propio si es un arma melee), durabilidad, precio, color y efecto opcional.
4. Añadir `name_key` a `translations/ui.csv` con columnas `en` y `es`, y ejecutar `--headless --path . --import`.
5. Si debe venderse, añadir el id a `resources/shop/bastion_stock.tres`. Si debe aparecer en el equipo inicial, añadirlo a `resources/characters/kits/default_kit.tres` o al `loadout` de un preset.
6. Arrancar en headless: el catálogo valida el recurso al cargarlo y reporta ids duplicados, campos inválidos o referencias inexistentes.

No hace falta crear un `match`, una entrada en `InventorySystem` ni una rama en la tienda o el HUD.

### Instancia y guardado

`ItemInstance` referencia una definición y guarda el estado mutable: `definition_id`, `durability`, `ammo` y `quantity`. Comprar o equipar no modifica la definición común. Una instancia rota conserva su desgaste, pero `get_damage()` y `get_armor()` devuelven 0 hasta repararla.

El guardado por perfil usa `format: 2` y serializa cada instancia como `{definition_id, durability, ammo, quantity}`. `InventorySystem.load_save_data()` acepta también el formato antiguo (diccionario completo con `id`) y lo migra mediante los alias. Un objeto de dos huecos se guarda en sus dos ranuras y, al cargar, ambas comparten la misma instancia para que el desgaste y el desequipado sigan siendo coherentes.

El cofre es el único contenedor de objetos del personaje, con `chest_weight_limit` (80 kg por defecto). No hay un inventario de personaje separado ni `bag_weight_limit`: `InventorySystem` mantiene solo `chest`, `to_save_data()` guarda únicamente esa lista y `load_save_data()` fusiona el antiguo campo `inventory` con `chest` para migrar guardados anteriores. En el lobby, la pantalla de inventario muestra el equipo y la lista del cofre; el doble clic equipa desde el cofre y arrastrar un objeto equipado al área de desequipar lo devuelve al cofre, con comprobación de capacidad. En una misión, `Game` abre la misma pantalla como superposición pausada en lugar de cambiar de escena, pero oculta el cofre y deja solo las ranuras de equipo para reorganizar lo que el personaje lleva puesto; las pociones equipadas se usan desde el inventario rápido del HUD. Los cambios de equipo refrescan el inventario rápido y los visuales mediante `InventoryController.inventory_changed`.

### Contenido derivado

- `StartingKit` (`resources/characters/kits/default_kit.tres`): ids del cofre inicial y equipo por ranura. `InventoryController` lo aplica cuando un perfil todavía no tiene `inventory_state`.
- `ShopStock` (`resources/shop/bastion_stock.tres`): lista ordenada de los 29 ids que vende la tienda. Los precios y las estadísticas viven en cada `ItemDefinition`; la compra crea una instancia nueva.
- `CharacterPreset` (`resources/characters/presets/*.tres`): identidad, apariencia, estadísticas, loadout y kit inicial de los tres perfiles de prueba. `CharacterManager` los convierte al diccionario que ya consumen las pantallas y normaliza loadouts antiguos con los alias.

Un catálogo indexa definiciones por ID. La tienda, inventario, HUD y reglas de equipamiento consultan la misma definición; no mantienen copias independientes ni ramas `match` por cada ID.

La pantalla de tienda agrupa el surtido en pestañas derivadas de la definición, no de una lista de ids: `melee` (arma con `attack_mode = melee`), `ranged` (arco o foco), `shield`, `armor`, `consumable`, `accessory` y `other`. Solo aparecen las categorías con stock; añadir un id a `ShopStock` lo coloca en su pestaña sin editar `Shop.gd`. Con el surtido actual se muestran cinco pestañas: cuerpo a cuerpo (6), a distancia (3), escudos (5), armaduras (8) y consumibles (7). Los títulos se localizan con `UI_SHOP_TAB_*` en `translations/ui.csv`.

### Consumibles y recuperación de recursos

Las pociones de vida, maná y energía son consumibles de uso instantáneo (`use_time = 0.0`) que se activan desde el inventario rápido. La poción de vida restaura 35 de salud, la de maná 40 y la de energía 50; son valores provisionales de prototipo. La poción de vida reutiliza la curación autoritativa de la party, de modo que en red la valida el anfitrión. Cada consumible se gasta solo si al menos uno de sus efectos se aplica: usar una poción del recurso equivocado, con la barra llena o estando derribado no consume el objeto y muestra `UI_CONSUMABLE_NO_EFFECT`. Las tres están en el surtido de la tienda y en el kit inicial compartido de prueba.

Además de las pociones, el recurso del arquetipo se recupera de forma acotada: tras gastar maná o energía hay un retardo de 3 s y después se regeneran 4 de maná o 5 de energía por segundo hasta llenar la barra. La regeneración se detiene al alcanzar el máximo y mientras el actor está derribado, crítico o muerto. Jugador y bots usan las mismas constantes `RESOURCE_REGEN_DELAY`, `MANA_REGEN_PER_SECOND` y `ENERGY_REGEN_PER_SECOND` en `Game.gd`; los bots avisan del gasto de maná desde `GameEnemySystem.gd`. Estos valores son provisionales y deben ajustarse con pruebas de combate.

La matriz de protección de armaduras y daño sigue pendiente de diseño y pruebas de balance. Las categorías históricas de armadura y los tipos de daño son ejes de configuración, no valores ni eficacias ya acordados. Definir y validar cobertura, mitigación de salud, impacto/stagger, penetración y desgaste antes de fijar números o afirmar que una categoría es inmune a otra.

### Economía y valor de las monedas

La economía debe sentirse medieval y mantener el oro como un recurso escaso y valioso, no como un contador que crece sin límite durante la campaña. Para el mundo del juego, las tres denominaciones usan una moneda estándar del mismo peso aproximado (3,5–4 g) y pureza constante del 80%; esto es una convención interna inspirada en monedas históricas, no una afirmación de que esas monedas reales compartieran esas propiedades. La cartera usa oro, plata y cobre, con conversión fija de `1 oro = 12 platas`, `1 plata = 80 cobres` y, por tanto, `1 oro = 960 cobres`. Al obtener suficientes monedas de menor denominación, el sistema las normaliza automáticamente a la denominación mayor y conserva cualquier resto. La intención es evitar la acumulación excesiva mediante ingresos moderados y decisiones frecuentes entre ahorrar, comprar consumibles, adquirir equipo o reparar el equipo existente.

- El oro debe conservar poder adquisitivo: como referencia inicial, una pieza de armadura podría costar aproximadamente entre 1 y 30 monedas de oro según su tipo y calidad. Ejemplos de escala para probar: gambesón 1 oro, camisote de malla 4, cota de malla completa 10 y arnés de placas 30. Son referencias de diseño, no precios finales ni una equivalencia histórica estricta.
- Mantener la equivalencia de valor al pagar o mostrar precios en cualquiera de las tres denominaciones; la cartera puede pagar usando su valor total aunque la cantidad esté repartida entre oro, plata y cobre.
- Los pagos y recompensas deben ser modestos y coherentes con esa escala. Evitar pagos extravagantes por misión, enemigo o actividad que invaliden los precios y llenen la bolsa demasiado pronto.
- El gasto debe ofrecer alternativas útiles: comprar pociones y otros consumibles para la próxima salida, ahorrar para equipo nuevo o invertir en reparar una pieza desgastada. Ninguna opción debería ser siempre la compra correcta.
- La tienda debe ofrecer equipo como una decisión de mejora o especialización, no como una escalera de reemplazo obligatorio en cada parada. La reparación permite conservar equipo valioso, pero su coste debe competir razonablemente con sustituirlo.
- Evitar recompensas repetibles que permitan farmear oro indefinidamente. Priorizar pagos por completar objetivos, misiones o encargos; las fuentes recurrentes y sus límites se definirán al diseñar la progresión.
- El balance debe considerar el ingreso neto a lo largo de varias misiones, no solo el precio individual: cuánto oro entra, cuánto se gasta en consumibles y reparaciones, y cuánto queda para equipo.

#### Estado de implementación

`CurrencySystem.gd` normaliza las carteras y realiza las conversiones; `CharacterData` puede recibir oro, plata o cobre, la tienda descuenta el valor equivalente en cobres y la UI presenta las tres denominaciones. Las carteras antiguas con solo `gold` se interpretan como oro y se normalizan al operar con ellas. Por ahora, el campo `price_gold` de `ItemDefinition` sigue expresado en oro entero; admitir precios definidos directamente en plata o cobre requiere ampliar el formato del catálogo. La persistencia de perfiles, las recompensas de misión y los costes de reparación todavía no están integrados.

Los precios, pagos, costes de reparación, disponibilidad de consumibles y posibles límites de recompensa siguen pendientes de balance. La conversión entre denominaciones sí es fija; no se fija todavía una tabla económica completa ni una regla de bancarrota. El jugador debe sentir que el oro importa y que hay que elegir, sin que el mantenimiento se convierta en un castigo inevitable.

### Armas, mochila y intercambio por apuntado

Las armas son items de equipamiento, no solo meshes del mundo. Cada arma debe cumplir una separación entre:

- definición común (`ItemDefinition`): daño base, velocidad, alcance, peso, slot compatible, durabilidad máxima y mesh visual.
- instancia del personaje (`ItemInstance`): durabilidad actual, si está rota, si está equipada, en la mochila o en el cofre, y si el jugador la ha usado recientemente.

La lógica de slots debe quedar así:

- `back_slot`: espacio de mochila/paquete de espalda. Si el personaje lleva una mochila, ese slot ocupa el lugar de arma 1 de espalda y deja solo el `weapon_slot_2` para armas activas.
- `weapon_slot_2`: arma equipada y usable en combate.
- `weapon_slot_1`: solo se usa si no hay mochila; la mochila bloquea ese hueco corporal para mantener la coherencia del avatar.

El intercambio por apuntado funciona como un flujo de pickup/equip directo:

1. El arco o la arma del suelo aparece como `WorldPickup` con el `ItemInstance` asociado.
2. El jugador apunta a la arma y ejecuta la acción de interacción.
3. Si tiene espacio en mochila/inventario, la arma pasa a ese contenedor.
4. Si el objetivo es equiparla inmediatamente, el sistema reemplaza la arma activa del slot disponible.
5. Si la nueva arma no cabe en el slot permitido, se guarda en la mochila o se descarta al cofre por capacidad.
6. La arma vieja se deja en la mochila o se devuelve al suelo si el cofre está lleno.

La durabilidad sigue viva en la instancia, no en la definición. Si una arma se rompe, queda inutilizable hasta repararla o sustituirla; no se vuelve a crear un arma “nueva” sin conservar su estado de desgaste.

### Representación visual de equipo y consumibles

En el prototipo, `GameVisuals.update_player_equipment_visuals()` representa el equipo con primitivas 3D sencillas adjuntas al actor y reconstruye esa capa al recibir `InventoryController.inventory_changed`. Los accesorios siguen la escala visual racial y los consumibles cargados se distribuyen alrededor del cinturón. La representación solicitada es:

- casco: cono centrado en la cabeza;
- pechera: caja sobre el torso;
- armadura de brazos y piernas: cilindros sobre cada extremidad;
- armas y escudos equipados: siluetas primitivas coloreadas según el objeto;
- vendas: cilindro verde; pociones: esfera roja para vida, azul para maná y amarilla para energía;
- pergaminos: cilindro de color pergamino.

Los colores de poción se derivan del `ItemEffect` tipado (`heal`, `mana`, `energy`; el fallback actual es amarillo). La geometría es placeholder de Gameplay, no sustituye modelos importados ni cambia colisiones, estadísticas o alcance. Mantenerla sincronizada al equipar, desequipar y consumir objetos; revisar solapamientos con animaciones y siluetas antes de reemplazarla por assets finales.

### Buffs y debuffs

Un `EffectDefinition` reutilizable describe los modificadores, mientras `ItemDefinition` solo referencia sus efectos. Un modificador identifica stat, operación (`add` o `multiply`) y valor; el efecto añade duración y activador. Convención mínima para la primera versión:

- `on_equip`: modificador persistente mientras el objeto siga equipado.
- `on_use`: modificador temporal iniciado al consumir/activar el objeto.
- El mismo sistema representa buffs y debuffs mediante el signo/operación del modificador, sin scripts particulares por objeto.
- No implementar todavía activadores `on_hit`, acumulación arbitraria ni cadenas de efectos; añadirlos cuando exista una mecánica que los necesite.
- Resolver efectos mediante código central tipado, no ejecutar código arbitrario desde recursos `.tres`.

Ejemplos de IDs: `effect_power_add_08`, `effect_resistance_mul_090`. IDs describen el efecto; etiquetas localizadas describen lo que ve el jugador.

`InventorySystem` valida slots, manos ocupadas, peso y equipamiento. `Shop` gestiona compra/precio y `ItemCatalog` resuelve ids a definiciones e instancias. La UI solo presenta datos y envía acciones a esos sistemas.

### Escenas y modelos

- Un arma/armadura estática usa su modelo importado y material referenciados por la definición.
- Crear `.tscn` individual solo si necesita jerarquía, animación, hitbox o comportamiento propios.
- Los pickups comparten una escena base que recibe la definición del objeto.
- No duplicar un modelo para cada color; usar material, paleta o parámetros cuando baste.

## Perfil y personalización

`CharacterData` guardará IDs estables de selección, no el índice visual del botón:

- `race_id`: `human`, `elf` o `dwarf`.
- `sex`: `male` o `female`.
- `face_id`, `skin_tone_id`, `hairstyle_id`, `hair_color_id`.
- `beard_id`, `earring_id` y `necklace_id`, según disponibilidad del perfil. La barba es obligatoria para ambos sexos enanos.
- `voice_id`, una de las tres voces disponibles para su raza y sexo.

### Siluetas de raza

- Elfos: altos, delgados y de rasgos afilados; estas proporciones son visuales y no otorgan más velocidad, salto o alcance.
- Enanos: bajos, compactos y robustos. Tanto hombres como mujeres llevan barba; el catálogo ofrece estilos de barba para ambos perfiles y no un estado sin barba.
- Humanos: apariencia humana reconocible, con variedad natural de complexión y rasgos; no tienen una silueta fantástica obligatoria.

Las siluetas deben seguir siendo legibles con ropa y armadura grounded. Las diferencias de escala del mesh no deben alterar cápsula de colisión, movimiento, hitboxes ni balance.

### Rostros

Hay **5 rostros por combinación de raza y sexo**, 30 opciones seleccionables en total:

| Perfil | IDs de rostro |
| --- | --- |
| Humano hombre | `human_male_face_01` a `human_male_face_05` |
| Humano mujer | `human_female_face_01` a `human_female_face_05` |
| Elfo hombre | `elf_male_face_01` a `elf_male_face_05` |
| Elfo mujer | `elf_female_face_01` a `elf_female_face_05` |
| Enano hombre | `dwarf_male_face_01` a `dwarf_male_face_05` |
| Enano mujer | `dwarf_female_face_01` a `dwarf_female_face_05` |

Cada ID referencia una variante visual propia; si un mesh/material se comparte realmente entre perfiles, los recursos pueden apuntar al mismo asset sin compartir el ID de selección.

### Convención de IDs de apariencia

Usar el patrón `race_gender_feature_variant`, sin espacios ni nombres traducidos:

- Rostro: `human_male_face_01`, `dwarf_female_face_05`.
- Peinado: `elf_female_hairstyle_03`; ausencia de pelo: `elf_female_hairstyle_none`.
- Barba: `human_male_beard_02`, `dwarf_female_beard_04`; ausencia se guarda como `null` solo en perfiles donde esté permitida. Para los dos perfiles enanos el `beard_id` es obligatorio.
- Aretes/collar: `human_female_earring_01`, `elf_female_necklace_05`; ausencia se guarda como `null`.
- Piel: `human_skin_03`; el ID no lleva género porque las cinco paletas son compartidas por ambos sexos de la raza.
- Voz: `dwarf_female_voice_02`.

Los IDs persisten en `CharacterData`; las rutas de archivo reflejan el tipo y perfil, pero no sustituyen el ID. No componer un único ID como `human_male_face_01_hair_02_skin_03`: las selecciones son campos independientes.

### Matriz de disponibilidad cosmética

| Opción | Humano hombre | Humano mujer | Elfo hombre | Elfo mujer | Enano hombre | Enano mujer |
| --- | --- | --- | --- | --- | --- | --- |
| Rostro | 5 | 5 | 5 | 5 | 5 | 5 |
| Peinado | 5 + sin pelo | 5 + sin pelo | 5 + sin pelo | 5 + sin pelo | 5 + sin pelo | 5 + sin pelo |
| Barba | 5 | No | No | No | 5 obligatorios | 5 obligatorios |
| Aretes | No | 5 | No | 5 | No | No |
| Collares | No | 5 | No | 5 | No | No |
| Tono de piel | 5 por raza | 5 por raza | 5 por raza | 5 por raza | 5 por raza | 5 por raza |
| Voz | 3 | 3 | 3 | 3 | 3 | 3 |

Hay 15 paletas de piel en total: cinco por raza, compartidas por ambos sexos. El catálogo declarará disponibilidad por perfil y slot; `CharacterCreation.gd` consultará esa configuración y no codificará las excepciones. Color de pelo y paletas también deben ser datos, separados del mesh de peinado.

### Voces

Hay tres perfiles de voz por cada una de las seis combinaciones de raza/sexo, 18 perfiles en total. Cada `VoiceDefinition` tiene un ID estable (por ejemplo, `elf_female_voice_02`) y agrupa clips por evento (`attack`, `damage`, `fall`, `revive`, `interact`). Los audios fuente viven bajo `assets/audio/voices/<race>/<sex>/<voice_id>/`; las definiciones `.tres` bajo `resources/characters/voices/<race>/<sex>/` referencian esos clips. `CharacterData.voice_id` guarda la selección y `AudioManager` reproduce el evento adecuado. La UI solo ofrece las tres voces compatibles con el perfil.

### Ensamblado

`CharacterAppearanceBuilder` recibe el perfil y compone cuerpo base por raza/sexo, rostro, tono de piel, pelo, barba, aretes, collar y equipo visible. El preview y el actor de Gameplay usan el mismo ensamblador para evitar diferencias de apariencia. Los sockets/anclajes de orejas y cuello pertenecen al rig/modelo base.

El perfil debe conservar selecciones aunque falte temporalmente un asset. Al cargar, validar IDs contra la matriz actual y aplicar un fallback válido si se retiró una opción.

## Combinatoria teórica

Máximo de combinaciones válidas suponiendo que las opciones de cada columna se pueden combinar. La barba no tiene estado "ninguno" para los enanos; la joyería sí puede omitirse en perfiles compatibles:

- Rostro: 5 por cada uno de 6 perfiles raza/sexo.
- Piel: 5 por raza, compartidos por sexo.
- Pelo: 5 estilos y sin pelo. El catálogo de cada perfil puede reutilizar meshes.
- Barba: 6 opciones (5 estilos y ninguna) en hombre humano; 5 estilos obligatorios en ambos sexos enanos; solo ninguna en los otros perfiles.
- Aretes y collar: 5 estilos más ninguno de cada en mujeres humanas y elfas; solo ninguno en los demás perfiles.
- Voz: 3 perfiles por raza/sexo.
- Color de pelo: el selector actual tiene 5 colores; para el cálculo se cuenta 5 colores por cada uno de los 5 peinados, más un estado sin pelo sin color: 26 opciones combinadas.

Con color de pelo hay **1.735.500 combinaciones de apariencia y voz**. Sin contar color de pelo hay 400.500. Si además se cuenta el arquetipo actual (dos opciones para humanos/elfos y solo físico para enanos), el máximo es **3.276.000 configuraciones de personaje** (o 756.000 sin color de pelo).

Son combinaciones de IDs seleccionables, no modelos, escenas ni clips distintos por combinación. Se pueden compartir assets. Si se detectan incompatibilidades de composición (por ejemplo, un accesorio que atraviesa un peinado), el catálogo puede restringirlas y el total válido será menor.

## Estado actual y migración

- La campaña ya se carga desde `resources/campaigns` y la progresión de misiones se gestiona con `CampaignCatalog.gd` y `CampaignRouter.gd`.
- El estilo del contenido y del catálogo sigue apuntando al esquema objetivo de definiciones `.tres`, aunque el contenido real aún no está completamente migrado desde diccionarios y valores numéricos.
- `CharacterData.gd` guarda `face`, `skin_tone`, `hairstyle` y `hair_color` como enteros; todavía no guarda IDs de barba, aretes, collar o voz y la UI usa opciones numeradas/texto.
- La composición de cuerpo/partes cosméticas aún no está conectada a los assets.
- La arquitectura de contenido y la estructura de recursos ya están preparadas para que cada campaña, misión, voz y pieza visual se agregue como recurso o definición sin duplicar lógica de runtime.

Migrar por incrementos: primero crear el esquema y un objeto/rostro de prueba; después migrar perfiles antiguos; luego ampliar el catálogo por categorías. No rehacer inventario, creación y modelos a la vez. Registrar los pasos en `docs/DEVELOPMENT_ROADMAP.md`.
