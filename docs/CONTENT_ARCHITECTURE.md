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
    {arcano,elemental,sacerdote,arquero_cazador,picaro,caballero}/
    comun/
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
  Systems/Talents/
    TalentDefinition.gd
    TalentTreeDefinition.gd
    TalentCatalog.gd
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

El catálogo de objetos, los efectos de consumible, los kits iniciales (incluidos los seis de clase), el surtido de la tienda, los tres presets de personaje y los 36 talentos con sus seis ramas ya existen como recursos en el workspace. Las carpetas de apariencia, razas, voces, habilidades activas, combate y pickups de mundo siguen siendo estructura objetivo; Git no versiona directorios vacíos, así que cada ruta aparecerá en un clon/commit cuando reciba su primer asset o recurso real. No añadir `.gitkeep` masivamente.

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

La dificultad no debe tratarse como un ajuste aislado en cada enemigo ni como varios `if` dispersos. Debe existir como un perfil de reglas compartido por el `GameDirector` y el flujo de partida. La selección del usuario define una configuración de juego que afecta salud, daño, número de enemigos, frecuencia de especiales, presión, multiplicador de recompensa y margen de error, sin romper la lógica del contenido ni redefinir los objetivos.

#### Perfil de dificultad

- `easy`: menor salud, daño, cantidad y frecuencia de amenazas enemigas; concede más margen para explorar y recuperarse.
- `normal`: referencia del diseño base. Sus factores son neutros y sirven para comparar las demás dificultades.
- `advanced`: aumenta la cantidad y el daño de enemigos y la frecuencia de amenazas especiales, con menos margen de error que `normal`.
- `expert`: nivel de presión más alto; aumenta salud, daño, cantidad y frecuencia de amenazas respecto a `advanced`, y deja el menor margen de error.
- `lunatic`: nivel de presión al máximo; aumenta daño (como en la vida real, que un buen golpe si no llevas armadura te deja en baja), cantidad y frecuencia de amenazas respecto a `expert`, y no deja margen de error.

Estos criterios definen el orden relativo de los perfiles, no un balance numérico. No se fijan aún multiplicadores, probabilidades, intervalos ni umbrales; deberán medirse y ajustarse con pruebas de juego. Subir la dificultad no cambia el objetivo ni la condición de victoria de una misión.

Cada perfil se representa como un recurso `DifficultyDefinition` en `resources/difficulties/` con un ID estable (`easy`, `normal`, `advanced`, `expert` o `lunatic`), una clave de presentación y los factores necesarios para expresar salud/daño enemigos, cantidad de enemigos, probabilidad de aparición de especiales, intervalo de hordas, daño del jugador y multiplicador de recompensa. Los factores aún no tienen valores acordados. `starting_ammo_bonus` y `allow_retry` no son parte del contrato inicial: requieren decisiones independientes sobre munición inicial y reglas de reintento.

La dificultad se selecciona en el pergamino de cada campaña y se guarda en `GameState.selected_difficulty_id`; el catálogo `DifficultyCatalog.gd` ofrece los cinco perfiles y cada uno declara cuántos sellos se llenan (`seal_count`, de 1 a 5). La selección ya persiste entre sesiones, pero todavía no altera el gameplay: `GameDirector` será el punto central que combine el perfil con el modo y la misión; enemigos, spawns y multiplicadores de recompensa recibirán los valores ya resueltos en vez de duplicar condiciones por perfil. Actualmente no hay `GameDirector` ni integración funcional de estos perfiles en el prototipo.

Los perfiles se pueden ampliar con `survival`, `nightmare`, `iron` o similares sin tocar la estructura central. La dificultad es una capa por encima del modo (`arena`, `versus`, `campaign`) y de la campaña, no una definición de misión ni una regla de campaña.
## Modelos de enemigos

Los modelos de enemigos van en `assets/models/enemies/`, separados de `assets/models/characters/`, que contiene las piezas de personalización del jugador. Agrupar por facción y luego por ID, por ejemplo `assets/models/enemies/undead/skeleton_grunt/` o `assets/models/enemies/orcs/orc_brute/`. Dentro pueden vivir mesh, materiales y variantes de animación propias del enemigo.

La escena jugable del enemigo va en `scenes/Gameplay/Actors/Enemies/<enemy_id>.tscn`: compone modelo, colisiones, puntos de ataque, animación y nodos requeridos. Su script de comportamiento permanece en el dominio de Gameplay. No crear una escena/modelo separado por variación de material si el rig y la forma son los mismos; usar recursos/materiales configurables.

### Arquitectura de enemigos y encuentros

> El apartado separa el estado implementado de las reglas acordadas y de los detalles que siguen pendientes de diseño o validación.

#### 1. Fundamentos generales

El sistema de enemigos debe permitir diseñar campañas cooperativas de fantasía medieval oscura y *low fantasy*, con enfrentamientos variados, amenazas que obliguen a cooperar y encuentros que puedan adaptarse al comportamiento de los jugadores.

Las principales referencias de diseño son *Left 4 Dead 2*, *Vermintide 1*, *Dragon Age: Origins*, *Warhammer Fantasy*, *Goblin Slayer* y el *Dungeons & Dragons* clásico.

Se distinguen cuatro categorías funcionales de enemigos:

- **Enemigos comunes:** constituyen la mayor parte de los enfrentamientos y generan presión mediante su número, equipo, posicionamiento y comportamiento colectivo.
- **Élites:** variantes menos frecuentes de enemigos comunes, con mejor equipo, identidad visual diferenciada o comportamientos más complejos.
- **Jefes:** enemigos establecidos en el diseño del mapa, vinculados a encuentros con mecánicas propias y condiciones particulares.
- **Enemigos especiales:** amenazas que introducen mecánicas específicas para contrarrestar determinados comportamientos de los jugadores y generar situaciones que requieran cooperación.

Las categorías son excluyentes en `EnemyDefinition`: un tipo es común, élite, jefe o especial. Los roles especiales pertenecen únicamente a la categoría `special`; no son sinónimos de ser resistente, de liderar una patrulla ni de ser jefe. Un jefe aparece por un encuentro diseñado, no por selección dinámica del Director.

Estas categorías describen funciones de diseño y no implican necesariamente cuatro sistemas de combate independientes. Se propone reutilizar los sistemas compartidos siempre que resulte compatible con las necesidades de cada categoría.

---

#### 2. Enemigos comunes

##### 2.1. Función

Los enemigos comunes constituyen la base de los enfrentamientos. Su peligrosidad puede depender de la cantidad, el equipo, la posición, la coordinación y las oportunidades que encuentren para atacar.

No todos los enemigos comunes deben comportarse de la misma manera. Se propone disponer de tipos especializados que compartan una base de estadísticas y combate, pero tengan diferentes equipos, perfiles de IA y funciones tácticas.

##### 2.2. Clasificación inicial propuesta

Como ejemplo inicial, se plantearon tres variantes de goblin:

**Goblin de combate cuerpo a cuerpo (`goblin_melee`)**
- Busca alcanzar a los jugadores y combatir a corta distancia.
- Puede intentar aproximarse desde diferentes ángulos.
- Utiliza armas sencillas y equipo relativamente ligero.
- Su amenaza aumenta cuando combate acompañado.

**Goblin guerrero (`goblin_warrior`)**
- Está preparado para el combate frontal.
- Puede utilizar armadura superior, espada, hacha o escudo.
- Puede defenderse, bloquear o mantener posiciones según su perfil de comportamiento.
- Tiene mayor capacidad de resistencia gracias a su equipo y sus estadísticas, sin que eso implique convertirlo en un jefe.

**Goblin arquero (`goblin_archer`)**
- Prioriza mantener distancia respecto a los jugadores.
- Busca línea de visión para realizar ataques a distancia.
- Puede reposicionarse cuando los jugadores se acercan demasiado.
- Es vulnerable cuando pierde distancia o queda expuesto al combate cuerpo a cuerpo.

Estos nombres y comportamientos son propuestas iniciales, no un catálogo definitivo.

##### 2.3. Estadísticas y equipo

Los enemigos deben utilizar el sistema de estadísticas existente en el juego. Se pretende evitar la creación de un sistema paralelo exclusivo para enemigos.

Las estadísticas existentes incluyen:

- Fuerza.
- Destreza/agilidad.
- Inteligencia.
- Constitución/resistencia.
- Voluntad/espíritu.

El equipo modifica las estadísticas y capacidades mediante las fórmulas compartidas del juego. Por tanto, dos enemigos del mismo tipo pueden presentar pequeñas diferencias si utilizan armas, armaduras o equipamientos distintos.

Se propone separar conceptualmente:

- **Tipo de enemigo:** determina su identidad, comportamiento general y función.
- **Perfil de equipo:** determina qué armas, armaduras y objetos puede utilizar.
- **Instancia de equipo:** conserva las propiedades particulares de los objetos que lleva el enemigo.
- **Perfil de IA:** define su comportamiento y prioridades durante el combate.

Esta separación permitiría crear variaciones de enemigos sin tener que implementar una criatura completamente nueva para cada combinación de equipo.

##### 2.4. Reutilización entre campañas

Cada campaña declara su roster de enemigos. El Director consulta ese roster como fuente de candidatos: añadir un tipo al roster de campaña lo habilita para la selección del Director, sin mantener una lista duplicada de candidatos. Todas las misiones de la campaña heredan el roster completo y no declaran un filtro adicional por misión.

Por ejemplo, la primera campaña podría utilizar goblins, mientras que una campaña posterior podría introducir muertos vivientes u otras criaturas.

Los jefes pueden pertenecer al roster de campaña, pero el Director los excluye de la selección dinámica: aparecen mediante encuentros diseñados. La incorporación de una nueva familia debería requerir principalmente nuevos recursos, escenas, perfiles y habilidades, evitando modificaciones innecesarias del código central.

---

#### 3. Élites

##### 3.1. Definición

Un élite es una variante menos frecuente de un enemigo común que presenta un comportamiento más complejo, equipo de mejor calidad o una identidad visual más destacada.

**Un élite no es necesariamente un jefe ni constituye una categoría de enemigo completamente independiente.**

Su función es aumentar la complejidad táctica de los enfrentamientos y modificar la manera en que los jugadores deben tratar a los enemigos comunes.

##### 3.2. Características propuestas

Un élite puede diferenciarse por:

- Apariencia y equipamiento reconocibles.
- Armas o armaduras de mayor calidad.
- Comportamientos tácticos adicionales.
- Capacidad de coordinar o potenciar a otros enemigos.
- Mayor importancia dentro de una formación o patrulla.
- Aparición menos frecuente que la de los enemigos comunes.

No se propone que todos los élites tengan simplemente más vida y daño. Su identidad debe proceder principalmente de sus capacidades y su comportamiento.

##### 3.3. Ejemplos conceptuales

**Líder de patrulla**

El liderazgo es una función dentro de una patrulla, no una especie ni una categoría de enemigo. Cada diseño de patrulla declara qué tipos pueden ocupar esa función. Un líder podría coordinar a los goblins cercanos o modificar temporalmente su comportamiento; estas capacidades concretas siguen siendo propuestas.

**Sacerdote goblin de apoyo**

Podría combatir a distancia y apoyar a otros goblins mediante una habilidad de protección, una bendición o un ritual interrumpible.

El hobgoblin (gran trasgo) es una criatura de categoría élite; no equivale al líder de patrulla. Estos ejemplos no constituyen un catálogo definitivo y las habilidades del líder y del sacerdote siguen siendo propuestas.

##### 3.4. Patrullas y composición

Los élites pueden aparecer individualmente o formar parte de patrullas y grupos diseñados para aumentar la presión.

Una patrulla de élites no debe tratarse automáticamente como un encuentro de jefe. El Director puede utilizar estas formaciones para variar la composición de los enfrentamientos, siempre que respete el ritmo y las restricciones de la misión.

---

#### 4. Jefes

##### 4.1. Definición y presencia en el mapa

Los jefes son enemigos establecidos en el diseño del mapa. Su presencia no depende de que el Director decida generarlos aleatoriamente.

Cada vez que se juegue el nivel correspondiente, el jefe estará previsto en su ubicación o en el estado preparado definido por el diseño del nivel.

En la facción goblin, el cacique es el jefe; no debe confundirse con el hobgoblin (élite) ni con quien cumple la función de líder de patrulla.

El jefe puede permanecer inactivo hasta que se cumpla una condición de activación. Su presencia en el mapa no significa que el combate tenga que comenzar inmediatamente.

##### 4.2. Encuentros compuestos

Se ha acordado utilizar encuentros compuestos como modelo de referencia. El combate puede incluir:

- Un jefe con mecánicas propias.
- Enemigos comunes y élites asociados.
- Refuerzos durante determinadas fases.
- Peligros ambientales.
- Elementos interactivos.
- Cambios en las condiciones del combate.

No todos los encuentros necesitan incluir todos estos elementos. La composición depende del diseño del jefe y de la misión.

La activación también puede variar: proximidad, interacción, evento de misión u otra condición particular.

##### 4.3. Separación entre jefe y encuentro

Se propone distinguir tres elementos:

**Definición del jefe**

Contiene su identidad, escena, estadísticas, equipo, habilidades, comportamiento y reglas particulares.

**Definición del encuentro**

Contiene la referencia al jefe, las fases, la composición de enemigos, las condiciones de activación, los eventos y las condiciones de victoria o fracaso.

**Instancia del encuentro en el mapa**

Define su ubicación, los puntos de aparición asociados, las referencias a los recursos y las conexiones con los objetivos de la misión.

Esta separación permitiría reutilizar un mismo jefe en distintos niveles con composiciones, condiciones y secuencias diferentes.

Los nombres de recursos anteriores son propuestas arquitectónicas y no archivos cuya existencia se haya confirmado.

##### 4.4. Fases y ciclo de vida

Se propone que los encuentros puedan utilizar un ciclo de estados común:

1. Inactivo.
2. Activado.
3. En combate.
4. En transición, cuando corresponda.
5. Victoria.
6. Fallido, si el encuentro contempla esa condición.

Las fases son opcionales. Un jefe puede tener varias fases, una sola fase o cambios de comportamiento activados por condiciones concretas.

Entre las condiciones posibles se encuentran:

- Alcanzar un umbral de vida.
- Eliminar a un enemigo que protege al jefe.
- Destruir o activar un objeto.
- Completar o interrumpir un ritual.
- Activar un evento del escenario.
- Cumplir un objetivo de misión.

##### 4.5. Persistencia del encuentro

Se ha acordado que el jefe permanezca en su zona y conserve su estado de combate cuando los jugadores se alejen.

Esto implica conservar, según corresponda:

- Vida y efectos de estado.
- Fase actual.
- Estado de los enemigos asociados.
- Estado de los eventos y objetivos del encuentro.

Conservar el estado no obliga a que todos los enemigos persigan indefinidamente a los jugadores. Cada IA puede tener reglas de persecución, defensa de zona, retorno o retirada.

##### 4.6. Relación con el Director

El encuentro controla su composición principal y sus fases.

El Director puede ajustar la presión ambiental, pero debe respetar las restricciones del encuentro y evitar que las apariciones dinámicas rompan transiciones o condiciones importantes.

La muerte del jefe no tiene por qué ser la única condición de victoria. Las condiciones deben definirse de acuerdo con el diseño de cada misión.

---

#### 5. Enemigos especiales

##### 5.1. Función

Los enemigos especiales introducen amenazas mecánicas específicas que contrarrestan determinados patrones de comportamiento de los jugadores.

La referencia principal es *Left 4 Dead 2*. El objetivo no es copiar necesariamente sus criaturas, sino adaptar la función que cumplen dentro de un juego cooperativo.

Los especiales deben fomentar la cooperación, romper estrategias excesivamente seguras y generar situaciones que requieran decisiones rápidas.

##### 5.2. Relación entre comportamiento del jugador y amenaza

Se han utilizado los siguientes enemigos de *Left 4 Dead 2* como ejemplos funcionales:

**Hunter: castigar el aislamiento**

Su función de referencia es atacar a los jugadores que se separan del grupo o avanzan solos. La amenaza puede incapacitar a un jugador y obligar a sus compañeros a intervenir.

**Smoker: castigar quedarse atrás**

Su función de referencia es atrapar o arrastrar a jugadores rezagados, creando oportunidades para separar a un integrante de la formación.

**Spitter: castigar permanecer en una posición**

Su función de referencia es convertir una zona en un lugar peligroso, obligando a los jugadores a desplazarse en lugar de defender indefinidamente una posición.

**Charger: castigar la agrupación excesiva**

Su función de referencia es romper formaciones demasiado compactas mediante cargas o desplazamientos potentes.

**Boomer: aumentar la presión**

Su función de referencia es agravar temporalmente la situación del equipo, por ejemplo, atrayendo enemigos o facilitando una horda.

Estos son ejemplos de diseño. No implican que las criaturas equivalentes de nuestro juego ya estén definidas.

##### 5.3. IA compartida

Se ha acordado utilizar una estructura común de IA con los siguientes estados generales:

- Detección.
- Aproximación.
- Ataque.
- Recuperación.
- Muerte o retirada.

También se contemplan estados o transiciones opcionales para interrupciones, capturas, liberaciones y otras mecánicas particulares.

La estructura debe permitir que cada especial tenga comportamientos propios sin duplicar toda la IA para cada criatura.

Se propone separar conceptualmente:

- Controlador común de IA.
- Perfil de comportamiento.
- Habilidades especiales.
- Contramedidas y condiciones de vulnerabilidad.

Los nombres y la distribución exacta de estos componentes deben revisarse contra el código existente antes de implementarlos.

##### 5.4. Contramedidas

Las contramedidas deben variar según la habilidad del enemigo:

- Eliminar al enemigo.
- Interrumpir una habilidad.
- Esquivar un ataque.
- Liberar a un compañero capturado o inmovilizado.
- Empujar al enemigo con bloqueo mantenido y ataque: cono frontal definido por el arma, desplazamiento e interrupción/aturdimiento sin daño, y cooldown propio. El escudo abre un cono más amplio que la espada; el alcance inicial es común y queda pendiente de balance.
- Aprovechar una ventana de vulnerabilidad.
- Utilizar el entorno para evitar o neutralizar una amenaza, cuando el diseño lo permita.

Cada habilidad especial debería definir, según corresponda, su preparación, condiciones de ejecución, efecto, interrupciones admitidas, consecuencias de la interrupción y finalización.

No todas las habilidades deben ser interrumpibles ni todas tienen que utilizar las mismas ventanas de vulnerabilidad.

##### 5.5. Control de enemigos especiales por jugadores

Los enemigos especiales deben diseñarse para poder ser controlados tanto por la IA como por jugadores humanos. Esto permitirá reutilizar las mismas criaturas y mecánicas en el modo cooperativo y en un posible modo versus futuro.

La arquitectura no debe implementar una versión de la criatura para la IA y otra completamente diferente para el jugador. Se propone separar la lógica de control de la lógica propia del enemigo.

###### 5.5.1. Separación entre control y comportamiento

Se propone distinguir tres componentes conceptuales:

- **Controlador:** determina las acciones que solicita la entidad. Puede ser la IA o un jugador.
- **Comportamiento y habilidades:** define las acciones disponibles, sus condiciones de ejecución, sus efectos y sus limitaciones.
- **Sistemas compartidos de combate:** resuelven daño, efectos de estado, reacciones, animaciones y sincronización de red.

Cuando el enemigo esté controlado por la IA, el controlador evaluará el entorno, seleccionará objetivos y decidirá cuándo utilizar sus habilidades.

Cuando esté controlado por un jugador, las decisiones de movimiento, selección de objetivos y activación de habilidades procederán de sus entradas, respetando las mismas reglas de ejecución y las restricciones de la criatura.

La diferencia estará en quién decide qué acción realizar, no en la existencia de dos implementaciones independientes del enemigo.

###### 5.5.2. Lógica específica de cada especial

Cada enemigo especial debe conservar su identidad mecánica independientemente de quién lo controle.

Por ejemplo, un enemigo especializado en capturar jugadores seguirá necesitando las condiciones apropiadas para iniciar una captura, mientras que uno especializado en ataques de área deberá respetar las reglas de preparación, alcance, impacto y recuperación.

El primer caso será el **Animal entrenado: Lobo**: la IA cooperativa solicitará el mismo ataque normal y la misma habilidad pounce que podrá solicitar un controlador humano en el futuro. En el control humano, el ataque normal usa clic derecho y el pounce clic izquierdo. El pounce fija su dirección al iniciar el salto y agarra al primer rival válido que cruce su trayectoria; no reserva ni persigue a una víctima individual durante la carga. Al agarrar, la víctima queda inmovilizada y recibe daño gradual hasta que un aliado empuja o mata al lobo; sin ayuda, el daño y el sangrado pueden matarla. El impacto también empuja a los demás rivales cercanos, pero no a la víctima que queda agarrada. El empujón de un aliado libera a la víctima.

La arquitectura debe permitir que el controlador humano gestione aspectos como:

- Movimiento y posicionamiento.
- Selección y seguimiento de objetivos.
- Preparación y ejecución de ataques.
- Uso de habilidades especiales.
- Retirada y reposicionamiento.
- Gestión de tiempos de recuperación y oportunidades de ataque.

Las acciones disponibles dependerán de cada criatura. No todos los especiales necesitan las mismas entradas ni las mismas habilidades.

###### 5.5.3. Reglas de ejecución y contramedidas

El control humano no debe permitir ignorar las reglas que se aplican a la IA.

Las habilidades deben mantener sus requisitos de alcance, línea de visión, preparación, recuperación, recursos y condiciones de impacto, según corresponda.

También deben conservarse las contramedidas definidas para cada mecánica, como interrumpir una habilidad, esquivar un ataque, liberar a un compañero o aprovechar una ventana de vulnerabilidad.

Esto permite que las habilidades sigan siendo reconocibles y contrarrestables sin importar quién controle al enemigo.

La entrada humana futura solo seleccionará la acción: no sustituirá su validación ni su ejecución compartida. En el cooperativo actual, la IA toma esa decisión; no se implementa todavía el modo versus ni el control humano de especiales.

###### 5.5.4. Integración con la red

La arquitectura existente utiliza ENet y autoridad del anfitrión. Se propone conservar el anfitrión como autoridad sobre el estado del enemigo, el daño y los resultados de sus habilidades.

Cuando un jugador controle un especial, sus entradas deberán convertirse en solicitudes de acciones que el anfitrión pueda validar. Los clientes recibirán los cambios de estado necesarios para representar correctamente el movimiento, las animaciones y los efectos.

La implementación debe evitar que el cliente pueda declarar por sí mismo impactos, capturas, daño o interrupciones no válidas.

Para el inventario de cada peer se acepta una instantánea completa del cliente como estado inicial de la sesión. El anfitrión valida definiciones, ranuras, durabilidad, munición, cantidades, peso y contenidos de faltiqueras, mantiene la copia autoritativa en `RoomManager` incluso al cambiar de misión y la elimina al desconectar el peer o cerrar la sala. También valida las redistribuciones de objetos antes de replicarlas. Los ataques y empujones toman las propiedades del equipo del anfitrión, que autoriza el gasto de munición, durabilidad y recursos; consumibles, vendas y botín modifican esa misma copia. Las instantáneas se fragmentan para respetar el tamaño de paquete. Como los perfiles se guardan localmente y no hay backend de cuentas, esta regla no autentica la procedencia del inventario inicial. La prueba en dos procesos sigue pendiente.

En cooperativo, el controlador del especial es la IA; en versus, lo controla un jugador humano. La criatura y sus habilidades son las mismas: cambia quién decide sus acciones. La asignación del control, la transferencia entre controladores y los detalles de incorporación al modo versus siguen pendientes de implementación.

###### 5.5.5. Compatibilidad con la IA

Se propone utilizar una interfaz común de acciones para que la IA y el controlador humano puedan solicitar las mismas habilidades cuando sean compatibles con su modo de control.

La IA podrá seguir utilizando su estructura de detección, aproximación, ataque, recuperación y muerte o retirada. El controlador humano no necesita reproducir esa toma de decisiones automática, pero sí debe utilizar las mismas reglas de ejecución de habilidades y combate.

No se debe asumir que todas las decisiones de IA necesitan ejecutarse mientras el enemigo está controlado por un jugador. La detección automática de objetivos y la selección autónoma de acciones pueden desactivarse o adaptarse según el modo de control.

###### 5.5.6. Objetivo arquitectónico

El objetivo es que un enemigo especial pueda alternar entre control por IA y control humano sin duplicar su escena, estadísticas, habilidades, sistemas de daño ni animaciones.

Esta separación también facilitará ampliar el juego con modos competitivos o asimétricos en el futuro, sin que sea necesario rediseñar desde cero todas las criaturas especiales.

Esta propuesta debe integrarse con los sistemas existentes y validarse frente a la implementación real antes de crear nuevos controladores o recursos.

##### 5.6. Aparición de especiales

Se combinan dos fuentes de aparición, con reglas distintas:

**Apariciones predefinidas**

El diseñador establece eventos o condiciones de aparición en el mapa. Pueden depender de la proximidad, una interacción, un objetivo o una condición de misión. Pueden utilizar una posición fija y ser visibles para los jugadores.

**Apariciones dinámicas**

El Director decide si conviene introducir una amenaza especial según el comportamiento de los jugadores, la presión y las restricciones de la partida. No utiliza puntos fijos: busca una posición válida alrededor de cada jugador, incluidos los bots, y debe quedar oculta para todos los miembros de la party.

La evaluación es una decisión global: el Director introduce una aparición o ninguna, no una por jugador. Si no encuentra una posición válida que esté oculta para todos, espera al siguiente intervalo común para volver a evaluar. Las apariciones predefinidas y dinámicas utilizan las mismas definiciones y sistemas de creación de enemigos, pero solo las dinámicas requieren búsqueda oculta.

##### 5.7. Reglas de diseño

Los especiales no deben aparecer indiscriminadamente ni responder instantáneamente a cada acción de los jugadores.

Se propone que el Director:

- Evalúe tendencias de comportamiento en lugar de movimientos aislados.
- Considere la presión actual y los especiales que ya están activos.
- Evite encadenar amenazas de control de forma excesiva.
- Compruebe que existe una posición dinámica válida y oculta para toda la party.
- Permita que las estrategias de los jugadores funcionen en determinadas circunstancias.
- Mantenga señales y oportunidades de reacción razonables.

El objetivo es generar variedad y decisiones interesantes, no neutralizar automáticamente cada estrategia del grupo.

El máximo de cuatro especiales limita las decisiones dinámicas del Director. Todo especial activo ocupa un cupo para esas decisiones, incluidas las apariciones guionizadas; el Director los incluye también al medir la presión. Un evento guionizado no queda bloqueado por el tope: puede producir su aparición aunque eso eleve el total activo por encima de cuatro. Mientras se exceda el tope, el Director no añade especiales dinámicos hasta que haya cupo.

---

#### 6. Director de encuentros: hordas, presión, composición de grupos y frecuencia de aparición

##### 6.1. Responsabilidad general

`GameDirector.gd` es el sistema encargado de evaluar la situación de la partida y decidir cómo gestionar la presión y la composición de los enfrentamientos.

Su responsabilidad no es controlar individualmente la IA de cada enemigo, sino decidir qué amenazas conviene introducir, cuándo hacerlo y qué composición resulta adecuada para el contexto actual.

Debe coordinarse con `GameEnemySystem.gd`, que gestiona la creación y las operaciones correspondientes sobre los enemigos.

##### 6.2. Hordas

Las hordas representan aumentos importantes de presión mediante grandes grupos de enemigos comunes.

Se propone que el Director pueda controlar:

- Cuándo comienza una horda.
- La composición general del grupo.
- La cantidad de enemigos según el contexto.
- Los puntos y las rutas de aparición válidos.
- La duración o las condiciones de finalización.
- La relación entre hordas y enemigos especiales.

Las hordas no tienen que ser idénticas en todas las partidas. Pueden variar según la misión, la dificultad y las condiciones de la partida.

Si un especial convoca una horda, esa acción debe integrarse con el control general de presión para evitar que el Director y el propio especial generen cantidades de enemigos incompatibles.

##### 6.3. Presión

La presión representa el nivel de exigencia que experimenta el equipo durante la misión.

Se propone que el Director tenga en cuenta factores como:

- Número de jugadores activos y su estado.
- Separación entre los jugadores.
- Cantidad y tipo de enemigos activos.
- Presencia de especiales que estén controlando o amenazando a jugadores.
- Estado de los objetivos.
- Contexto del nivel y fase actual.
- Tiempo transcurrido desde acontecimientos importantes.

La presión no debe calcularse exclusivamente mediante el número de enemigos. Un solo especial que mantiene a un jugador inmovilizado puede ser más exigente que varios enemigos comunes.

Los factores anteriores son candidatos de diseño; la fórmula concreta y las métricas disponibles deben determinarse durante la implementación.

##### 6.4. Composición de grupos

El Director decide la composición de los grupos dinámicos usando el roster declarado por la campaña. Todas las misiones heredan ese roster completo, sin filtros adicionales por misión.

Puede combinar enemigos comunes de distintos tipos, élites y especiales, siempre que la composición tenga sentido y no exceda las restricciones de presión.

Aunque un jefe pueda estar en el roster de campaña, no es candidato a selección dinámica: aparece mediante un encuentro diseñado. La composición principal de un encuentro de jefe está definida por ese encuentro. El Director puede modificar la presión ambiental, pero no debe alterar arbitrariamente sus fases o su composición esencial.

##### 6.5. Frecuencia de aparición

La frecuencia de aparición debe adaptarse al ritmo de la partida.

Se propone que el Director considere:

- Tiempo desde la última aparición.
- Cantidad de especiales activos, incluidos los guionizados, que ocupan cupos para apariciones dinámicas.
- Presión acumulada.
- Estado de la horda actual.
- Oportunidades de aparición válidas.
- Eventos de misión y restricciones de encuentro.
- Comportamiento observado de los jugadores.

No se recomienda que cada patrón detectado genere inmediatamente un enemigo. El Director debe poder esperar, elegir otra amenaza o no generar ninguna.

##### 6.6. Selección adaptativa de especiales

El Director analiza los patrones de los jugadores para decidir qué función especial podría generar una situación interesante.

Ejemplos:

- Separación prolongada: considerar una amenaza de aislamiento.
- Jugador rezagado: considerar una amenaza de captura a distancia.
- Permanencia excesiva en una posición: considerar una amenaza de área.
- Formación excesivamente compacta: considerar una amenaza de desplazamiento.
- Ventana de presión baja o situación propicia: considerar una amenaza que aumente la presión.

Estos ejemplos describen el funcionamiento conceptual. Los umbrales, prioridades y fórmulas quedan pendientes de diseño.

La detección debe basarse en métricas observables y reglas ajustables, sin requerir que el Director interprete intenciones de los jugadores.

##### 6.7. Restricciones de aparición

Antes de solicitar una aparición, el Director debería comprobar:

- Si quedan cupos dinámicos entre los cuatro especiales activos permitidos para sus decisiones. Los especiales guionizados cuentan como activos y consumen esos cupos, pero el tope no impide que su propio evento los genere.
- Si el grupo ya está atendiendo una amenaza de control importante.
- Si existe una posición válida oculta para todos los jugadores y bots aliados, buscada alrededor de cada uno de ellos.
- Si el encuentro o la misión restringen nuevas amenazas.
- Si la aparición ofrece una oportunidad razonable de reacción.
- Si una transición crítica debe quedar libre de interferencias.

La decisión global puede ser generar una aparición, aplazarla o no generar ninguna. Si no se encuentra una posición oculta válida, el Director vuelve a evaluar en el siguiente intervalo común; no recurre a una posición visible o no validada.

##### 6.8. Suministros adaptativos

Las misiones declaran puntos de suministro tipados para armas, munición y consumibles. El punto no fija necesariamente un objeto: el Director decide qué objeto aparece o lo deja vacío, según el contexto de misión, el estado del grupo, el equipo y los consumibles que lleva la party, y su velocidad de progreso, entre otras señales.

El Director puede atender a un grupo que está teniendo dificultades o abstenerse de añadir suministros si la partida resulta demasiado fácil. Reevalúa estos puntos en el intervalo común que usa para sus demás decisiones periódicas. Puede cambiar la selección solo mientras ningún miembro de la party los vea; el punto queda bloqueado cuando cualquier jugador o bot aliado tiene alcance visual y línea de visión. El intervalo, las métricas, umbrales y catálogo de objetos candidatos quedan pendientes de diseño.

Una vez elegido un objeto, el punto utiliza el flujo compartido de objetos del mundo. El anfitrión decide y replica el resultado para que los clientes no observen selecciones distintas.

---

#### 7. Arquitectura técnica: integración con el código existente y extensibilidad para futuras campañas

##### 7.1. Principio general

La arquitectura propuesta debe aprovechar los sistemas existentes y evitar duplicar la lógica de estadísticas, combate, inventario, animaciones, red y gestión de enemigos.

Los elementos de arquitectura descritos en este apartado son recomendaciones de organización. Debe comprobarse el estado real del código antes de crear nuevos scripts o recursos.

##### 7.2. Sistemas existentes y responsabilidades

**`Game.gd`**

Actúa como coordinador del juego y delega responsabilidades en los sistemas especializados. Se recomienda evitar que acumule nuevas reglas específicas de cada enemigo.

**`GameEnemySystem.gd`**

Gestiona la creación y las operaciones de enemigos, incluidas las relacionadas con los jefes y las amenazas especiales.

**`GameDirector.gd`**

Evalúa la presión, la composición de los encuentros dinámicos, las hordas y las oportunidades de aparición.

**`GameVisuals.gd`**

Gestiona los aspectos visuales de los actores, las armas y los ataques.

**`EnemySpecialRole.gd`**

Contiene los conceptos de roles especiales existentes, entre ellos `grabber`, `horde-puller`, `disruptor`, `igniter` y `tank`. Debe revisarse su implementación real antes de ampliar sus responsabilidades.

**Sistemas compartidos de combate**

- `DamageResolver.gd`: resolución de daño.
- `StatusEffectController.gd`: efectos de estado.
- `ActorReactionController.gd`: reacciones de los actores.
- `ActorAnimationAdapter.gd`: adaptación de animaciones.
- `AbilityExecutor.gd`: ejecución de habilidades.
- `TalentController.gd`: gestión de talentos.

Se propone reutilizar estos sistemas cuando las mecánicas de los enemigos sean compatibles con sus responsabilidades.

##### 7.3. Datos y recursos

El proyecto ya utiliza recursos de datos para campañas, misiones, dificultades, objetos y talentos.

Se recomienda mantener el mismo enfoque para las definiciones de enemigos y encuentros.

Entre los recursos que podrían resultar útiles se encuentran:

- Definición de enemigo.
- Perfil de combate.
- Perfil de IA.
- Definición de habilidad.
- Perfil de equipo.
- Definición de encuentro.
- Perfil de Director.

Estos son conceptos propuestos y no implican que todos deban convertirse en clases o archivos independientes. La organización final debe evitar una fragmentación innecesaria.

Los datos deberían determinar qué contenido se utiliza y cómo se configura; los scripts compartidos deberían encargarse de ejecutar las reglas.

##### 7.4. Integración con las campañas

Las campañas y misiones ya utilizan recursos de datos y un sistema de catálogo y resolución.

Se propone extender ese enfoque para declarar qué familias de enemigos, élites, especiales y jefes están disponibles en cada campaña.

Por ejemplo:

- Una campaña de goblins puede utilizar diferentes tipos de goblins comunes, élites goblins y especiales compatibles.
- Una campaña de muertos vivientes puede introducir nuevas escenas, habilidades y perfiles sin modificar el comportamiento de los goblins.
- Una misión puede establecer qué enemigos están permitidos, qué encuentros son predefinidos y qué especiales puede seleccionar el Director.

La disponibilidad de un enemigo en una campaña no implica que el Director pueda generarlo en cualquier momento. La misión, el encuentro y las reglas de aparición siguen delimitando las opciones válidas.

##### 7.5. Compatibilidad con el multijugador

La arquitectura de red utiliza ENet y autoridad del anfitrión.

Se propone mantener al anfitrión como autoridad sobre:

- IA y selección de objetivos.
- Aparición y muerte de enemigos.
- Daño y efectos de estado.
- Interrupciones y capturas.
- Fases y resultados de encuentros.
- Refuerzos y hordas.

Los clientes reciben los cambios de estado necesarios para representar la partida.

La arquitectura actual ya replica determinados estados de enemigos, pero todavía hay aspectos de combate y sincronización pendientes. La implementación de nuevas mecánicas debe integrarse con esas limitaciones y no asumir que todas las acciones están replicadas.

el anfitrión también valida las acciones solicitadas por los jugadores que controlen especiales, manteniendo la autoridad sobre daño, habilidades, capturas e interrupciones.

##### 7.6. Extensibilidad y futuras campañas

El objetivo es incorporar nuevas familias de enemigos y nuevos encuentros sin modificar continuamente los sistemas centrales.

Para ello se propone:

1. Mantener definiciones de contenido separadas de la lógica común.
2. Reutilizar estadísticas, equipo, daño, efectos y animaciones cuando sea posible.
3. Permitir que las campañas declaren los conjuntos de enemigos disponibles.
4. Habilitar comportamientos personalizados cuando una mecánica no pueda expresarse mediante los perfiles existentes.
5. Mantener la composición de los encuentros de jefe separada de las decisiones dinámicas del Director.
6. Evitar referencias rígidas a nombres concretos de criaturas dentro del código central.
7. Validar los recursos y sus referencias para detectar configuraciones incompletas.

El sistema de modificaciones o *mods* constituye una línea futura del proyecto. La compatibilidad, la sincronización de recursos y la distribución de contenido en multijugador deben diseñarse por separado, sin asumir que el gestor de mods ya está implementado.

##### 7.7. Detección, ruido y estado de consciencia (fase 0 implementada)

Esta fase ya está en el código: cada enemigo percibe por su cuenta y el estado de cada jugador se deriva de cuántos enemigos lo conocen. No hay indicador en el HUD; la información se obtiene del comportamiento enemigo y, para depurar, del comando `status` de la consola de desarrollo.

**Sentidos por enemigo (`EnemySenses.gd`)**

- Cada enemigo creado por `GameEnemySystem` recibe su propia instancia de sentidos, con `sight_range`, `sight_angle_deg`, `hearing_acuity`, `shout_radius` y `forget_time`. Los valores provisionales salen de `SENSES_BY_TYPE` en `GameEnemySystem.gd` y migrarán a `EnemyDefinition`.
- La visión es un cono horizontal con oclusión por raycast: la pared corta la línea de visión. El oído no necesita línea de visión.
- El conocimiento es memoria, no posición: guarda a qué actores conoce el enemigo y durante cuánto tiempo. Volver a verlo refresca la memoria; al agotarse `forget_time` lo olvida. La posición se sigue en vivo desde el actor.
- Cuando un enemigo percibe a alguien, avisa a los enemigos vivos dentro de su `shout_radius`, que pasan a conocerlo también. Así un avistamiento escala el encuentro sin que todos los enemigos del nivel se enteren.
- El jefe (`_boss_ai`) sigue sin usar sentidos: está siempre al tanto. No se añadió un campo `always_aware` porque todavía no hay datos de enemigo donde declararlo.

**Ruido (`NoiseSystem.gd`)**

- Las fuentes emiten eventos con posición y radio a una cola que se vacía cada tick; los sentidos deciden quién oye cada evento (`radio × hearing_acuity`). El ruido no es un estado persistente.
- Ruido provisional del grupo, emitido 4 veces por segundo: parado 1,5 m; andando `3.0 + peso_de_armadura × 0.4`; ataque 12 m. Un pícaro con ropa se oye a pocos metros y un caballero con placas se oye antes de ser visto.
- El peso es la suma de `weight` de las piezas de armadura equipadas; sigue sin afectar a movimiento, salto, caída ni colisión.
- Solo emite el anfitrión o el modo local, donde se simulan los enemigos.

**Estado por jugador (`GameEnemySystem.get_actor_awareness()`)**

- `oculto`: ningún enemigo vivo lo conoce.
- `encontrado`: lo conocen entre 1 y `min(3, enemigos vivos) - 1`.
- `buscado`: lo conocen al menos `min(3, enemigos vivos)`. Al cruzar el umbral, todos los enemigos vivos lo conocen una vez (de flanco); después el conocimiento vuelve a decaer, así que romper el contacto permite huir y volver a `oculto`/`encontrado`.
- El estado es por jugador, no por grupo: cada actor tiene su propio recuento.
- Las oleadas y los spawns de depuración nacen con `knows_party = true` para no atascar las misiones actuales; las patrullas futuras pasarán `false` y solo conocerán a quien detecten.

Pendiente en esta línea: pasar los valores a `EnemyDefinition`, sospecha/investigación intermedia, ruido de puertas, hechizos y objetos, y sincronizar el conocimiento en red si el cliente necesita representarlo.

##### 7.8. Contrato de `EnemyDefinition`, equipo, botín y patrullas

`EnemyDefinition`, su catálogo y el equipo real ya existen para los tres comunes del primer roster. El botín está implementado en parte: el arma y el escudo caen siempre al suelo como `GroundWeapon` y el resto del equipo queda en un `EnemyCorpse`; el arma caída se cambia automáticamente al mantener `E` y el cadáver abre el menú de equipo. El diseño final acordado reemplaza ese cadáver por pickups de equipo y objetos del mundo; la migración sigue pendiente. El resto del contrato (patrullas, perfiles de IA y Director) continúa en desarrollo.

**`EnemyDefinition` (`.tres` en `resources/enemies/`, catálogo `EnemyCatalog.gd`)**

- Implementado: `id`, `category` (`common`, `elite`, `boss`, `special`), stats (`max_health`, `power`, `resistance`, `move_speed`), `damage_type_id` del ataque natural, aspecto (`body_size`, `body_color`), sentidos y `equipment_profile`. `spawn_enemy()` recibe el id; un id desconocido avisa y cae a `goblin_melee`.
- El daño total es `power + daño del arma`; la armadura, la protección y el bloqueo salen del equipo. La definición ya no declara `damage`, `armor`, `block_cost_factor` ni `blocks`.
- `equipment_profile` (`EnemyEquipmentProfile`, `.tres` en `resources/enemies/equipment/`): ranura → `ItemDefinition` (`weapon_1_1`, `weapon_1_2`, `body`, `head`). El spawn crea `ItemInstance` propias con `ItemCatalog.create_instance()`, así que dos enemigos del mismo tipo no comparten durabilidad ni munición. Bloquea quien lleva escudo.
- Roster inicial: `goblin_melee` (palo, ropa común y capucha acolchada), `goblin_warrior` (palo, escudo agrietado, cuero raído y gorro de cuero) y `goblin_archer` (arco corto, cuero raído y capucha acolchada). Los objetos son de calidad baja y no entran en tienda.
- Cooldown y alcance salen del arma: cada enemigo lleva su propio `attack_cooldown` (`1.0 / attack_speed`) y golpea dentro de `attack_range`; no hay temporizador global, así que varios comunes pueden atacar a la vez. Un arma con `attack_mode` distinto de `melee` dispara un `Projectile` real que viaja a `projectile_speed` y resuelve el daño al impactar, así que se puede esquivar y no se puede parar.
- `special` identifica un rol de amenaza que puede usar un controlador distinto según el modo: IA en cooperativo y jugador humano en versus. La criatura y sus habilidades no se duplican; el anfitrión mantiene la autoridad de red. Los roles especiales no se asignan a las demás categorías.
- Primer especial del roster: **Animal entrenado: Lobo**, cazador que usa un pounce sostenido sobre un jugador y causa daño gradual. Empujar al lobo desde el cono frontal del arma o matarlo termina el agarre; sin ayuda, la víctima puede morir. Sus parámetros de daño/cadencia y los valores del empujón quedan ajustables para balance. En cooperativo lo controla la IA; el jugador humano y el versus quedan pendientes, pero deberán invocar la misma ejecución de acciones.
- La habilidad del Lobo se configura con `EnemyPounceProfile` en `resources/enemies/abilities/` y se referencia desde `EnemyDefinition.pounce_profile`. El controlador de IA comparte `GameEnemySystem.try_start_pounce()` y la ejecución de windup, trayectoria, agarre, daño por ticks e interrupción. Durante el salto se comprueba cada tramo recorrido y se captura al primer rival que lo cruza; así no se fija una víctima si otra se interpone. En el impacto, el radio y la fuerza provisionales del perfil empujan a los demás rivales cercanos, excluyendo a quien queda agarrado. Durante el agarre se conserva la posición de la víctima y se anula su velocidad para que la colisión entre actores no la arrastre fuera del nivel; al liberar se elimina el anclaje. Además del spawn de depuración, su aparición se prueba provisionalmente en `GharokLevel`: tras derrotar a los enemigos iniciales del pasillo, aparece en `GharokWolfSpawn`, antes de completar la misión; no forma parte del Director ni de las oleadas de campaña.
- `GharokLevel.tscn` usa suelo y paredes CSG y no tiene datos de Terrain3D. No debe declarar un nodo Terrain3D apuntando a `res://terrain_data`, ruta inexistente que provoca errores al cargar la misión; los niveles del bosque goblin sí mantienen sus datos Terrain3D propios por misión.
- `ai_profile` (`EnemyAIProfile`, `.tres` en `resources/enemies/ai/`): comportamiento de espera de quien ataca a distancia. `preferred_distance`, `retreat_distance`, `reposition_interval` y `reposition_speed_factor` deciden si se acerca, retrocede o rodea; sin perfil se acerca hasta su alcance de arma, como un melee.
- Pendiente: `name_key`/`description_key` cuando un enemigo muestre nombre, `faction` y los jefes como definición (hoy conservan su propia función de spawn).
- `loot`: no se añade una tabla de recompensa paralela. La regla final acordada para la muerte es soltar únicamente las instancias intactas del equipo equipado; otros drops de enemigos requieren una decisión explícita aparte.
- `patrol`: si puede aparecer en patrulla, ruta o marcadores del nivel y tamaño de grupo.

**Equipo y objetos del mundo**

- **Implementación actual:** al morir, un enemigo con equipo genera contenedores del mundo (`loot_id`, `display_ids`, grupo `loot_containers`): `EnemyCorpse` (`scripts/Gameplay/Enemies/EnemyCorpse.gd`) conserva la ropa y el equipo (cuerpo, cabeza) del tipo de goblin, y `GroundWeapon` (`scripts/Gameplay/Items/GroundWeapon.gd`) representa cada arma o escudo, que siempre cae al suelo. El anfitrión posee las instancias y el cofre es local por jugador; los clientes solo reciben ids.
- **Cambio y botín implementados:** toda arma o escudo cae siempre al suelo y se retira del cadáver, que conserva la ropa y el equipo del tipo de goblin. Mantener `E` sobre un `GroundWeapon` hace el cambio automático: el arma va a la mano principal del set activo y el escudo a la secundaria, para no reemplazar el arma principal; lo sustituido queda en el mismo montón (o en otro al lado si el objeto ocupaba dos ranuras). Mantener `E` sobre un `EnemyCorpse` abre el menú de equipo (pausa el árbol solo en un jugador); el jugador arrastra una pieza a una ranura compatible y el anfitrión la coloca con `InventorySystem.replace_in_slot()`, devolviendo al cadáver lo que ocupaba la ranura. Nada entra al cofre en misión, un contenedor vacío desaparece y el anfitrión resuelve la petición del cliente.
- **Diseño final acordado:** al morir, cada instancia intacta de equipo equipado pasa a un pickup del mundo y el cadáver desaparece. El objeto conserva su estado real; una pieza que ocupa varios slots produce un solo pickup. Los pickups permanecen hasta recogerse o terminar la misión. Un enemigo sin equipo recuperable no genera pickups de equipo.
- Los objetos soltados manualmente por jugadores y los suministros del mapa usan el mismo modelo de instancia, representación y recogida. No se crea una recompensa paralela por enemigo.
- La rotura destruye inmediatamente cualquier instancia, de jugador o enemigo; no existe después como equipo, material, reparación, drop ni pickup. El código actual aún conserva instancias rotas y debe migrarse.
- En red, el anfitrión es la autoridad sobre la creación, estado compartido, intercambios y recogidas de objetos del mundo. Cada personaje conserva su inventario propio; el cofre no se hace compartido.
- El Director elige el contenido de los puntos tipados del mapa (armas, munición, consumibles) o los deja vacíos. Reevalúa periódicamente solo puntos que ningún miembro de la party pueda ver; la visibilidad requiere alcance visual y línea de visión, incluidos los bots. Usa el intervalo común de sus decisiones periódicas, cuya duración y fórmula adaptativa siguen pendientes.

**Patrullas**

- El Director elige composición y punto de entrada entre los declarados por la misión; la ruta vive en el nivel (marcadores), no en el código del Director.
- Nacen con `knows_party = false`. Si no detectan a nadie, siguen su ruta y se marchan; si detectan, el aviso encadena el encuentro y lo vuelve difícil.
- La patrulla no debe poder aparecer encima del grupo: los puntos de entrada y las rutas los fija el nivel.

---

#### 8. Principios generales de diseño y arquitectura

Se proponen los siguientes principios como guía para futuras decisiones:

1. **Reutilización:** las categorías de enemigos deben compartir estadísticas y sistemas de combate cuando sea posible.
2. **Identidad mecánica:** los enemigos deben diferenciarse por sus decisiones y capacidades, no únicamente por sus valores numéricos.
3. **Cooperación:** los especiales deben crear oportunidades para ayudar a otros jugadores y coordinar acciones.
4. **Composición controlada:** el Director debe evaluar las amenazas en conjunto y evitar combinaciones excesivamente exigentes.
5. **Encuentros diseñados:** los jefes y los eventos principales pertenecen al diseño del nivel, no a la aparición aleatoria.
6. **Adaptación moderada:** el Director debe responder a patrones de juego sin castigar automáticamente cada estrategia.
7. **Extensibilidad:** incorporar una nueva criatura no debería exigir reescribir los sistemas centrales.
8. **Autoridad de red:** el anfitrión debe resolver los estados autoritativos de los enemigos y los encuentros.
9. **Datos separados de ejecución:** los recursos describen el contenido y los sistemas compartidos ejecutan sus reglas.
10. **Implementación incremental:** cada nuevo sistema debe revisarse frente a la arquitectura existente antes de crear scripts o recursos adicionales.

#### 9. Estado de las decisiones

##### Decisiones de diseño vigentes

- Los enemigos comunes tendrán tipos especializados y utilizarán las estadísticas existentes.
- El equipo modificará las estadísticas mediante los sistemas compartidos.
- Los élites serán variantes menos frecuentes y más complejas de enemigos comunes, no una categoría equivalente a los jefes.
- Los jefes estarán establecidos en el mapa y tendrán mecánicas distintivas.
- En la facción goblin, el hobgoblin (gran trasgo) es élite, el líder de patrulla es una función que pueden ocupar los tipos elegibles declarados por cada patrulla, y el cacique es el jefe.
- Los encuentros de jefe serán compuestos y podrán activarse de distintas maneras según el jefe y el nivel.
- Los jefes conservarán su estado cuando los jugadores se alejen.
- El encuentro controlará su composición principal, mientras que el Director podrá ajustar la presión ambiental sin romper sus fases.
- Un especial usa la misma criatura y habilidades con control por IA en cooperativo o por un jugador humano en versus. La estructura de IA compartida contempla detección, aproximación, ataque, recuperación y muerte o retirada.
- Las contramedidas de los especiales podrán incluir eliminación, interrupción, evasión, rescate y vulnerabilidades.
- Los roles especiales son exclusivos de la categoría `special`; varios tipos de criatura especial pueden compartir un rol funcional.
- Cada campaña declara el roster que consulta el Director; todas sus misiones lo heredan completo, sin filtros adicionales por misión. Los jefes quedan fuera de la selección dinámica aunque pertenezcan al roster.
- Las apariciones guionizadas pueden ser fijas y visibles; las dinámicas no usan puntos fijos y requieren una posición oculta para todos los jugadores y bots, buscada alrededor de cada miembro de la party.
- Cada decisión dinámica del Director es global: una aparición o ninguna. Si no hay posición oculta válida, vuelve a evaluar en el siguiente intervalo común.
- El tope de cuatro especiales se aplica a la selección dinámica. Todo especial activo, también si fue guionizado, ocupa cupo y cuenta para la presión; un evento puede generar su aparición guionizada aunque se exceda el tope.
- El jinete es élite y su lobo domado es el mismo especial cazador del roster: como montura no ocupa cupo; si el jinete muere, el lobo vivo se recupera, pasa al rol de cazador y ocupa cupo; si el lobo muere, el jinete sigue a pie; si queda aturdido o derribado, el jinete intenta volver a montarlo.
- El dragón joven es el especial Tank de la campaña goblin, no un jefe; el cacique es el jefe. El Climax mantiene fases no solapadas y espera a que el Tank activo de la fase deje de estar activo antes de avanzar; la fase final puede tener uno o dos Tanks simultáneos.
- El Director analizará el comportamiento del grupo para seleccionar amenazas que contrarresten patrones de juego.
- La arquitectura debe reutilizar los sistemas existentes y permitir nuevas campañas.
- La detección es por enemigo (cono de visión con oclusión, oído por radio de ruido y memoria con olvido) y el estado es por jugador: `oculto`, `encontrado` o `buscado` según cuántos enemigos vivos lo conocen, con umbral `min(3, enemigos vivos)`. Sin indicador en el HUD.
- El ruido de pasos depende del peso de la armadura equipada; el peso sigue sin afectar a la locomoción.
- El orden general de implementación es sentidos/ruido, `EnemyDefinition` y roster, Director, equipo/botín, patrullas/encuentros y especiales/versus. El botín de cadáver llegó a implementarse como prototipo, pero el flujo final de pickups compartidos, destrucción de instancias rotas y suministros adaptativos del Director todavía está pendiente.

##### Propuestas pendientes de validación técnica

- La creación de recursos independientes para definiciones de jefes, encuentros, perfiles de IA y habilidades.
- Los estados exactos y las interfaces de los controladores.
- Las métricas, umbrales y fórmulas de presión.
- Las reglas de composición y frecuencia de aparición.
- Los mecanismos concretos de interrupción y vulnerabilidad.
- Los parámetros que modificará la dificultad.
- La estructura final de carpetas y recursos adicionales.

##### Decisiones de contenido aún abiertas

- Si el domador y el cazador animal comparten un rol amplio de control individual o son roles distintos.
- Si otras criaturas especiales, además del dragón joven, podrán ocupar el rol Tank.
- La composición definitiva del roster goblin, la duración de estados del lobo y los detalles de balance de cada especial.


## Campañas, eventos de nivel y giros

Separar tres capas: `CampaignDefinition` ordena misiones, declara la recompensa de cierre (`completion_reward_gold`) y puede aplicar un giro; `MissionDefinition` describe una misión y su secuencia de segmentos/eventos; cada `LevelEventDefinition` describe un encuentro reutilizable. Un evento no es un giro, y un giro no define el tipo ni la condición de fin de un encuentro.

### Añadir una campaña

El tablero de campañas (`scenes/Campaign/MissionsBoard.tscn`) se genera desde `resources/campaigns/*.tres`; no hay una lista de campañas hardcodeada en el código.

1. Crear la campaña en `resources/campaigns/<campaign_id>.tres` con `id`, `name_key`, `description_key` y `missions` (`Array[StringName]` en orden).
2. Crear cada nivel en `resources/campaigns/missions/<mission_id>.tres` con `id`, `name_key` y `scene` (`PackedScene` del nivel).
3. Añadir las filas de `name_key`/`description_key` a `translations/ui.csv` (inglés y español) y regenerar con `--import`.
4. Abrir el tablero: la campaña aparece como un anuncio de pergamino; dentro se eligen el nivel (números romanos según el orden de `missions`) y la dificultad (sellos).

`MissionDefinition.scene` es la única referencia a la escena del nivel; `CampaignRouter` y el lobby no conocen IDs concretos. Las dificultades son globales y viven en `resources/difficulties/`; una campaña no define su propia lista.

### Eventos reutilizables de nivel

Una misión compone eventos configurados por datos. Cada evento es un `LevelEventDefinition` (`.tres` en `resources/level_events/`) con su tipo, ids de enemigo, tamaño de oleada, tope de vivos y cadencia. Se coloca en la escena con un nodo `LevelEventTrigger`, que declara su `definition`, su `trigger_radius` y si arranca solo (`auto_start`). El trigger es de un solo uso y solo actúa en el anfitrión: volver a pasar no respawnea. El runtime común es `GoblinForestLevel.gd`: un `crescendo` spawnea `waves` oleadas y se apaga; un `gauntlet` no termina solo, pero nunca supera `max_alive` enemigos vivos y termina al ganar la misión. El spawn actual de eventos usa `GameEnemySystem.find_hidden_spawn_position()`, que comprueba la cámara del jugador principal; no garantiza que el enemigo quede oculto a todos los miembros de la party.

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

Es una plantilla reutilizable para el evento final de campaña. La secuencia estándar es: **2 grandes hordas comunes → 1 enemigo Tank (rol de amenaza pesada) → otra gran horda → 1 o 2 Tanks simultáneos → llegada del transporte de escape**. Son fases no solapadas: la fase posterior espera hasta que los Tanks de la fase actual dejen de estar activos. El último grupo puede contener dos Tanks a la vez.

- El equipo sobrevive al desgaste, concentra daño sobre las amenazas pesadas y mantiene despejada la ruta de evacuación.
- “Tank” es un rol de enemigo especial, no una categoría de jefe ni una etiqueta genérica para cualquier enemigo resistente. Cada campaña asigna una criatura especial a ese rol sin cambiar el flujo estándar.
- Las apariciones del Climax son guionizadas. En la primera campaña, el dragón joven es el especial Tank y no un jefe; el cacique sigue siendo el jefe de la facción.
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

La primera campaña es la vertical slice desarrollada como la campaña base, y no tiene giro. Su regla es clara: “rescatar prisioneras atrapadas en un bosque lleno de goblins”. Los trasgos secuestraron a las mujeres del valle para un culto a un dragón antiguo: roban huevos de dragón y corrompen crías y adultos con un ritual. Ese contexto pertenece a la facción y al nivel, no a un giro: la campaña no añade una regla global ni un sistema aparte.

#### Misiones

1. `arrival_to_the_forest`
  - Se llega al bosque en una carreta.
  - Introducción al mapa y primeras oleadas.
  - Objetivo: abrir el camino y llegar al punto de entrada del bosque.
  - Ritmo: avance lento, presión baja, tutorial de combate y movimiento.
  - Esqueleto actual: `scenes/Gameplay/GoblinForest/ArrivalToTheForest.tscn`, una oleada de 3 trasgos comunes.

2. `occupied_ruins`
  - Se cruzan unas ruinas antiguas ocupadas por el culto.
  - Aparecen trasgos guerreros con escudo y sube la densidad de enemigos.
  - Se introducen los primeros objetos de búsqueda y pequeños payloads/recogida.
  - Ritmo: dos oleadas de comunes y guerreros.
  - Esqueleto actual: `scenes/Gameplay/GoblinForest/OccupiedRuins.tscn`.

3. `goblin_cave`
  - Se entra a la cueva; el mapa se vuelve más cerrado y más tenso.
  - Se mezclan guerreros y arqueros, y llegan los eventos tipo L4D: sostener oleadas, buscar una zona segura y avanzar a un punto de bloqueo.
  - Se añaden puzles de apertura, bloqueo de caminos y parkour corto para llegar a un punto clave.
  - Ritmo: dos oleadas con las tres variantes comunes.
  - Esqueleto actual: `scenes/Gameplay/GoblinForest/GoblinCave.tscn`.

4. `prisoner_rescue`
  - Final de la campaña: se rescatan a las prisioneras y se evacúa por un segundo camino de salida.
  - El nivel final se desarrolla en una carreta de evacuación.
  - El objetivo central es traer a las prisioneras a la salida sin perder la carga ni romper el avance.
  - El rescate culmina en un evento `Climax / Escape`; el dragón joven de la facción goblin ocupa el rol especial Tank de sus fases guionizadas y no es el jefe de campaña.
  - Esqueleto actual: `scenes/Gameplay/GoblinForest/PrisonerRescue.tscn`, tres oleadas con las tres variantes.

Las cuatro escenas comparten `scripts/Gameplay/GoblinForestLevel.gd` y usan una base plana de Terrain3D como suelo: los datos viven en `scenes/Gameplay/GoblinForest/terrain/<mission_id>/` y el recurso compartido en `resources/terrain/goblin_terrain_assets.tres`. Cada escena coloca sus `LevelEventTrigger` con los eventos de `resources/level_events/`; la geometría, los objetivos y el cierre de cada nivel se diseñan en la escena.

### Composición de misión

La campaña coloca instancias de eventos reutilizables junto con segmentos de exploración, puzles, parkour, cobertura y secuencias de climax/holdout/gauntlet. Una misión puede encadenar, por ejemplo, un Scavenge con un Crescendo, sin convertir esa combinación en un giro de campaña.

El recorrido de cada misión es de A a B, como en L4D: el nivel declara una entrada y una salida, y la victoria es llegar a la salida (o completar la evacuación), no limpiar una arena. Las oleadas, el Crescendo y el Gauntlet presionan o frenan el avance; solo el holdout detiene al equipo en una posición concreta.

La salida funciona como refugio de L4D: es un `Area3D` con una caja editable (`MissionExit/Shape`) y la misión solo termina cuando el jugador (si sigue vivo) y todos los aliados no muertos están dentro. Un aliado derribado que ya está dentro cuenta como dentro; uno derribado fuera bloquea hasta que lo metan o muera. La comprobación es por posición, no por `overlaps_body`, porque el derribado lleva el colisionador desactivado. Un aliado derribado pierde 240 puntos de sangrado a 2 por segundo (dos minutos): los golpes que recibe también consumen ese depósito y, al llegar a 0, muere.

Los “descansos” representan el cierre de un nivel o la transición final de la misión: permiten cambiar equipo, reparar armas, revisar inventario y preparar el siguiente tramo, pero no son una mecánica de juego activa dentro del segmento principal. La estructura del nivel se entiende como secuencia de segmentos y cierre del capítulo, no como giro global.

### Enemigos y variedad

La primera campaña usa trasgos (también llamados goblins; es la misma especie y “trasgo” es el nombre en español). Esta lista es una propuesta de roster para probar, no un balance cerrado. La curva debe ir de enemigos comunes débiles, rápidos y numerosos a amenazas más resistentes o especializadas. La variedad viene de equipo, atributos, coordinación y comportamiento, no solo de añadir salud.

La arquitectura compartida de categorías, definiciones, equipo, IA, botín, patrullas y Director está en [Modelos de enemigos](#modelos-de-enemigos), bajo «Arquitectura de enemigos y encuentros».

#### Enemigos comunes

- **Trasgo común:** enemigo más frecuente de la campaña. Débil, rápido y fácil de abrumar individualmente, pero peligroso en grupo. Lleva un taparrabos y un arma improvisada de piedra o rudimentaria: garrote, hacha de piedra, daga o lanza. Las armas pueden cambiar su alcance, daño y cobertura sin convertir cada variante en una especie distinta.
- **Trasgo guerrero:** soldado de rango medio con armadura de cuero, casco y arma metálica de mala calidad (lanza, espada o hacha). Tiene más daño y resistencia que el común, y mejor coordinación para atacar, cubrirse o presionar en grupo. Sigue siendo un enemigo común/armado, no un especial.
- **Trasgo bruto (candidato):** posible escalón de amenaza más resistente, con golpes peligrosos y capacidad para ocupar o bloquear espacio. Podría funcionar como variante de élite; no es automáticamente jefe ni líder de patrulla. Su inclusión en el roster queda pendiente.

#### Élite

- **Hobgoblin (gran trasgo):** criatura de mayor tamaño y fuerza, propuesta como nacida de mujeres humanas secuestradas por los trasgos. Es una unidad de élite, no un jefe ni el líder de patrulla por definición. Su origen debe comunicarse con sensibilidad y coherencia narrativa, sin convertir a las víctimas en un elemento gráfico o trivial.
- **Trasgo jinete:** élite que combate montado en un lobo especial domado. El jinete continúa a pie si el lobo muere; si el lobo queda aturdido o derribado, intenta volver a montarlo. Mientras sirve de montura, el lobo no cuenta como especial activo ni ocupa cupo. Si el jinete muere con el lobo aún vivo, el lobo se recupera, pasa a actuar como el especial cazador del roster y cuenta como activo para la capacidad dinámica.

#### Enemigos especiales

Los especiales aparecen en rutas o encuentros clave para incentivar el juego cooperativo; no son la mayoría de enemigos ni se definen solo por tener más salud. Cada uno introduce un rol de presión y coordinación, con señales de preparación legibles, oportunidades para interrumpirlo o contrarrestarlo y una consecuencia clara si el equipo lo ignora. Los roles describen funciones mecánicas y pueden reutilizarse en distintas criaturas especiales; por ejemplo, distintas criaturas pueden compartir el rol de control individual. Los roles especiales no se asignan a comunes, élites o jefes.

- **Trasgo con cuerno (`horde-puller`):** al detectar al grupo, sopla el cuerno para atraer una horda y abrir presión por otros flancos. El sonido advierte del peligro; el equipo puede intentar interrumpirlo antes de que complete la llamada.
- **Trasgo domador de bestias (`grabber`, propuesta):** captura, inmoviliza o arrastra a un jugador y trata de separarlo del grupo. Los aliados deben liberarlo; el agarrón necesita anticipación y una oportunidad clara de rescate.
- **Animal entrenado: Lobo (`hunter`):** se abalanza sobre un jugador y lo desgarra mientras lo mantiene inmovilizado. El daño continúa hasta que un aliado lo empuja con bloqueo+ataque o mata al lobo; si no intervienen, la víctima puede morir por daño/sangrado. El empujón es un cono frontal definido por el arma, con alcance común provisional, apertura mayor con escudo, desplazamiento/aturdimiento sin daño y cooldown propio. En cooperativo el controlador es la IA; el futuro controlador humano utilizará los mismos ataques (normal con clic derecho y pounce con clic izquierdo). La cadencia, señales y balance del pounce siguen pendientes.
- **Incendiario (`fire-lighter / igniter`):** rol posible para un trasgo con antorcha/brea o para una criatura que escupe fuego. Obliga al equipo a abandonar una zona segura o reposicionarse; el fuego debe tener señales y rutas de salida legibles.
- **Disruptor (`disruptor`):** enemigo especializado en cortar una ruta, bloquear una puerta o interferir con un objetivo/evacuación. Es un rol funcional aún sin criatura asignada; puede usarse en encuentros donde el objetivo necesite presión específica.
- **Dragón joven (`Tank`):** especial de amenaza pesada disponible durante la campaña y también como aparición guionizada en el Climax. No es un jefe. Puede golpear cuerpo a cuerpo, lanzar fuego y dar un gran salto para cerrar distancia; sus ataques se telegráfian y ofrecen ventanas para esquivar, interrumpir o reposicionarse.

El rol Tank no equivale a ser simplemente grande o resistente. Está por definir si otra criatura especial, además del dragón joven, podrá ocuparlo. El hobgoblin continúa siendo élite y el líder de patrulla una función de formación; ninguno obtiene un rol especial por esas características.

Los roles candidatos pueden combinarse en encuentros, pero no deben aparecer todos juntos por defecto. La frecuencia, el presupuesto de amenaza y las combinaciones corresponden al Director y al evento del nivel; el diseño de cada unidad sigue perteneciendo a su perfil y controlador. Así se conserva una base de enemigos comunes numerosos y se reservan los especiales para rutas o momentos clave. Cada enemigo debe cambiar una decisión del equipo y conservar una respuesta justa y legible.

#### Patrullas y sigilo

Las patrullas son grupos móviles de trasgos comunes y élites que el Director puede introducir en puntos y momentos válidos del mapa. Cada patrulla recorre una ruta definida por el nivel, en lugar de perseguir al jugador desde su aparición.

- Si la patrulla no detecta al equipo, continúa su ruta y pasa de largo. Los jugadores pueden esconderse, esperar, distraerla o buscar otra ruta; evitar el combate es una opción válida.
- Si detecta a los jugadores, cambia a alerta y comienza un combate difícil con la patrulla completa. La composición combina unidades comunes con una o más élites según el presupuesto del encuentro.
- El líder de patrulla es una función asignada por el diseño del grupo, no una especie ni una categoría. Cada patrulla declara qué tipos de enemigo son elegibles para ocuparla.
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

Todos los ataques y peligros producen un `DamageContext`: fuente, objetivo, daño bruto, tipo, tags, dirección, si es a distancia o periódico, resistencias extra y permisos de bloqueo/parry. `DamageResolver` aplica la defensa activa (bloqueo/parry), la mitigación por tipo y resistencia, y devuelve un `DamageResult`; no muta nodos. `Game.gd` construye el contexto, llama al resolver y aplica el resultado en un único punto (`_apply_damage_result`), que es el único que toca salud o energía. Jugador, aliados, enemigos y ataques remotos pasan por ese flujo.

Implementado en `scripts/Gameplay/Combat/` (`DamageContext`, `DamageResult`, `DamageTypeDefinition`, `DamageTypeCatalog`, `ActorCombatProfile`, `DamageResolver`), con los tipos en `resources/combat/damage_types/*.tres`. `Game.gd` ya no contiene fórmulas de daño ad hoc.

#### Principio de supervivencia

La vida es el margen de error (80/100/105 en los tres perfiles) y la resistencia es el eje defensivo principal. La armadura no es una segunda barra de vida: aporta resistencia física. El bloqueo depende de la energía y del escudo, no de la resistencia, para no reducir el daño dos veces. La mitigación tiene rendimientos decrecientes: un personaje con poca resistencia recibe casi todo el golpe y uno con mucha aguanta varios impactos más, sin volverse invulnerable.

#### Fórmula vigente

```text
R = resistencia_base + resistencia_del_tipo + armadura_física + protection[tipo]
daño_final = max(daño_bruto * K / (K + R), daño_bruto * 0,05, 0,5)
```

`K = 10` es el valor acordado. La reducción máxima práctica la fija el suelo del 5 % de daño y el mínimo absoluto de 0,5. La vida efectiva resultante es `vida × (1 + R/K)`.

| Resistencia | Daño recibido | Reducción | Vida efectiva |
| ---: | ---: | ---: | ---: |
| 2 | 83% | 17% | 1,2× |
| 10 | 50% | 50% | 2,0× |
| 20 | 33% | 67% | 3,0× |
| 55 | 15% | 85% | 6,5× |
| 72 | 12% | 88% | 8,2× |

Los valores de armadura se rebalancearon en consecuencia: placas de torso 40 y yelmo 15; cuero 20; tela 10; ropa 3; túnica 5; escudos 6/12/15/18/21. Un caballero con placas completas queda en ~6,8 de daño por espada corta (50 bruto) y aguanta 10-15 impactos; sin armadura recibe ~41,7 y cae en 2-3. La autocomprobación headless confirma estos números; falta la prueba manual en las tres misiones.

#### Tipos de daño implementados

| Tipo | ¿Aplica armadura? | Claves de resistencia | Notas |
| --- | --- | --- | --- |
| `slashing` | Sí | `physical` | Cortante; las placas añaden `protection` y el contundente la penaliza |
| `piercing` | Sí | `physical` | Perforante; el cuero y algunos escudos añaden protección |
| `bludgeoning` | Sí | `physical` | Contundente; penaliza placas y escudos, favorece el impacto |
| `fire` | No | `fire` | Tick de `on_fire`; la misma fórmula, la armadura no protege |
| `arcane` | No | `magic` | Ataque del mago con foco; ignora armadura y usa la clave `magic`. Falta contenido de conjuros y resistencia mágica de equipo |

Cada `DamageTypeDefinition` declara `id`, `name_key`, `category`, `uses_armor`, `resistance_keys` y `tags`. Añadir un tipo es crear su `.tres` y sus filas de `ui.csv`; no se ramifica por ID. Hielo, rayo, veneno, sagrado o sombra no existen todavía.

#### Armadura, protección y sigilo

`ItemDefinition.armor` sigue siendo la resistencia física genérica de cada pieza. `protection` añade o resta resistencia por tipo (por ejemplo, placas +5 cortante, +1 perforante, -5 contundente) y se suma en `ActorCombatProfile`. Los escudos aportan `armor` pasiva y su `block_cost_factor` para el bloqueo activo.

El peso **no afecta al movimiento, al salto, a la caída ni a la colisión**: solo se usa para capacidad de mochila y tienda. Podrá afectar a un futuro sistema de sigilo/ruido; no hay valores de ruido todavía.

#### Bloqueo con energía y parry

El bloqueo cubre el golpe frontal mientras haya energía para pagarlo. El coste es `daño bruto × factor`: 0,5 sin escudo; 0,7 buckler; 0,6 redondo y madera; 0,5 heater; 0,4 cometa. Si la energía no alcanza, se paga lo disponible y el resto pasa con la resistencia normal (desbordamiento proporcional). Al vaciar la barra el actor queda con `guardia rota` hasta llenarla de nuevo. El parry efectivo es gratis y contrarresta; el fallido deja vulnerable. El mago usa energía oculta con la misma lógica. La regeneración es de 2 s de retardo y 10/s, provisional.

#### Fuego determinista

Un hazard de fuego llama a `apply_on_fire(actor, daño_por_tick, intervalo, persistencia)`. Mientras el actor está dentro, el estado se refresca sin acumular ticks ni reiniciar el contador; al salir, `on_fire` dura el tiempo configurado y sigue aplicando ticks. Cada tick pasa por `DamageResolver` con tipo `fire`, sin bloqueo ni parry. No existe `flammability` ni una fórmula paralela. `FireHazard.gd` y su prefab `scenes/Gameplay/Systems/FireHazard.tscn` están implementados y validados, con un primer hazard colocado en Bastión como zona de prueba. La simulación queda limitada al anfitrión o al modo local (`Game.simulates_hazards()`), de modo que los clientes no aplican ticks propios y reciben la salud autoritativa; un enemigo cuya vida cae a 0 por un tick se derrota por la misma ruta `_kill_enemy` que los golpes.

#### Orden de resolución

1. Validar facción y friendly fire (pendiente de contrato explícito).
2. Resolver bloqueo o parry si el ataque lo permite.
3. Determinar tipo, `uses_armor`, resistencias y `protection`.
4. Calcular la resistencia total y el daño final.
5. Aplicar el resultado: salud, energía, guard break o estado.

El daño periódico no se bloquea ni se esquiva: solo lo reducen las resistencias correspondientes. La armadura solo interviene si el tipo declara `uses_armor = true`.

#### Contratos de datos

- `DamageTypeDefinition`: `id`, `name_key`, `category`, `uses_armor`, `resistance_keys`, `tags`.
- `ActorCombatProfile`: `base_resistance`, `armor`, `resistances`, `protection`; se construye desde `CharacterData`, el equipo o los metas del enemigo.
- `DamageContext`: fuente, objetivo, daño bruto, tipo, dirección, tags, resistencias extra, permisos de bloqueo/parry, si es periódico o a distancia.
- `DamageResult`: daño bruto, resistencia aplicada, daño tras resistencia, daño bloqueado, daño final, energía antes/gastada/después, `blocked`, `parried`, `guard_broken` y estados.
- `ItemDefinition`: `damage_type_id`, `protection`, `block_cost_factor`; `armor` como resistencia física genérica.
- `DamageResolver`: una sola implementación estática, autoritativa en el anfitrión; la UI y la animación solo consumen el resultado.

#### Pendiente de pruebas y decisiones

- Daño mágico: el ataque con foco ya pasa por el resolver como `arcane` e ignora armadura, pero faltan conjuros, habilidades y resistencia mágica de equipo. Pendiente de análisis del usuario antes de implementar.
- Confirmar si el bloqueo físico detiene magia y si el parry aplica a proyectiles mágicos.
- Añadir hazards de fuego temáticos a otras escenas (braseros, lava) y validar en partida y en red el colocado en Bastión; el HUD ya muestra `UI_ON_FIRE` mientras el jugador está en llamas.
- Probar la matriz de protección con corte/punta/contundente en ropa, cuero y placas.
- Afinar el resto de reacciones: stagger, knockback, hielo, slow y daño por caída.
- Afinar la IA aliada: ya usa el resolver, su arma, la energía de bloqueo y el parry; faltan consumibles, durabilidad de su equipo y coordinación de objetivos.
- Decidir la penalización de agilidad a 0 o menos; la agilidad positiva no altera locomoción.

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

El ataque principal usa `attack_range`, `attack_arc`, `max_targets` y `attack_mode` del arma equipada. La cara del jugador sigue la posición del ratón, no la dirección de movimiento, y el ataque no fija objetivo: el melee lanza un cono horizontal de radio `attack_range` y apertura `attack_arc`, y daña hasta `max_targets` cuerpos del más cercano al más lejano. Los aliados también entran en el cono y reciben fuego amigo: es el castigo por mal posicionamiento, no una selección de objetivo. Los ataques a distancia son fuego libre hacia el ratón: siempre disparan y consumen munición o maná aunque no haya enemigo, y el proyectil resuelve el daño al impactar al primer cuerpo. El multiplicador por dirección (frontal 1,0; lateral 1,2; trasero 1,6) se aplica por objetivo en melee y al impactar en proyectiles, y se mide contra la **cara de quien recibe el golpe**, no la del atacante: golpear la espalda de un enemigo duele más, y por eso el bloqueo y el parry solo cubren lo que llega de frente. El talento `backstab_damage_pct` del pícaro suma un porcentaje extra en esos golpes por la espalda. El HUD muestra la munición del arco o el maná disponible del foco.

| Arma | `id` | `attack_range` | `attack_arc` | `max_targets` |
| --- | --- | --- | --- | --- |
| Espada corta | `weapon_sword_short` | 2,4 | 90° | 1 |
| Hacha de mano | `weapon_axe_hand` | 2,3 | 90° | 1 |
| Espada ancha | `weapon_sword_broad` | 2,7 | 90° | 1 |
| Espada larga | `weapon_sword_long` | 3,1 | 110° | 2 |
| Hacha a dos manos | `weapon_axe_great` | 3,8 | 150° | 3 |
| Mandoble | `weapon_sword_great` | 4,3 | 140° | 3 |

El mandoble alcanza casi el doble que la espada corta; el hacha a dos manos tiene algo menos de alcance que el mandoble, pero más daño y un barrido más ancho. Son valores provisionales de prototipo y se ajustan editando el `.tres`, no una tabla de código.

Los personajes de prueba no declaran equipo propio: cada preset solo indica su `talent_tree_id`, y su equipo inicial sale del `starting_kit` de la raíz de esa rama. Aelrin usa el kit elemental y Darian/Torgrim el de caballero, con el mismo equipo y distintos atributos y apariencia. Cambiar el kit de una raíz cambia también el equipo de sus presets y de los personajes nuevos que eligen esa raíz.

Las armas con `slot_type = weapon` pueden ocupar cualquiera de los grupos (`weapon_1` o `weapon_2`) respetando la cantidad de slots ocupados.

Los bots leen el equipo guardado del perfil que el lobby les asigna y, si aún no tiene inventario, el kit de su raíz. Si disponen de un arco o foco compatible y tienen munición/maná, pueden disparar desde su alcance configurado sin entrar a distancia melee; se reposicionan a unos 5 m del objetivo y respetan el leash de seguimiento del jugador. Al quedarse sin recurso usan el comportamiento melee disponible. También levantan la guardia cuando tienen un enemigo vivo a menos de 3 m: el bloqueo pasa por el mismo `DamageResolver`, gasta energía por golpe, se desactiva sin energía o con la guardia rota, frena su movimiento mientras bloquean y arriesga un parry cada 3 s. Las decisiones de selección de objetivo, dificultad y prioridades de IA siguen pendientes de pruebas más amplias.

- `weapon_bow_long`: arma para arquetipos físicos, con 18 flechas por instancia y 15 m de alcance. Cada disparo válido consume una flecha; el agotamiento impide disparar. La recarga y las fuentes adicionales de flechas todavía no están definidas.
- `weapon_wand_arcane` y `weapon_staff_arcane`: varita y bastón funcionan como focos de ataque a distancia para el arquetipo mágico, con alcances iniciales de 14 m y 17 m, y costes de 8 y 12 de maná por impacto válido, respectivamente. El maná se lee del personaje, se descuenta durante la misión y se regenera tras 2 s sin gastar a 10/s hasta llenar la barra (valores provisionales).
- Un personaje físico puede usar el bastón como arma cuerpo a cuerpo, pero no como foco mágico. El arco está restringido al arquetipo físico; el equipo no concede habilidades ni cambia el arquetipo.
- Daño, alcance, velocidad, coste y durabilidad son parámetros provisionales del prototipo, no balance cerrado. Aún falta validar impacto contra obstáculos, animaciones/feedback definitivos, recarga, reposición de munición y persistencia de munición/maná entre misiones.

## Pausa durante Gameplay

`ui_cancel`/Escape alterna una pausa de partida y un overlay de HUD con `Continuar`, `Reintentar misión` y `Volver al lobby`. En un jugador la pausa detiene gameplay, IA y física; en red ningún menú pausa el árbol: el menú de pausa y el de botín solo bloquean la entrada del jugador local (`Game.pause_menu_open`, `Game.inventory_open`) y el anfitrión sigue simulando el mundo. El HUD permanece en procesamiento siempre activo para recibir Escape y operar los botones. El menú no debe reemplazar ni abrirse sobre el panel de resultado. Validar Escape, foco de teclado, reanudar y ambas transiciones de escena durante una partida real.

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

El modelo implementado es data-driven. `TalentTreeDefinition` (un `.tres` por rama en `resources/talents/trees/`) declara su arquetipo dueño (`físico` o `mágico`), `id`, `name_key` y `description_key`. `TalentDefinition` (un `.tres` por nodo bajo `resources/talents/<rama>/` o `resources/talents/comun/`) declara `id`, `tree_id`, `tier` (0 = raíz), `min_level`, `requires`, `starting_kit` (solo la raíz) y `bonuses`. `TalentCatalog.gd` escanea y valida ambas carpetas; no hay ningún `match` por talento ni por rama. La UI reutiliza `TalentTreeView.gd`: el paso 3 de creación y la ficha muestran las tres ramas del arquetipo en columnas; los comunes se dibujan como nodos sueltos en una columna aparte.

Reglas actuales:

- Seis ramas: arcano, elemental y sacerdote para mágico; arquero/cazador, pícaro y caballero para físico. Dentro del arquetipo se ven las tres ramas, pero solo se puede aprender una raíz de clase; las raíces de las otras ramas quedan bloqueadas.
- Un punto por nivel desde el nivel 1 (máximo 10). El primer punto solo puede ir a una raíz de clase, que fija `talent_tree_id`; sin raíz, Lobby y Campaña redirigen a `CharacterSheet.tscn`.
- Las demás ramas no se ocultan: sus nodos se bloquean por sus propios `requires` (normalmente la raíz de esa rama). Los nodos sueltos sin `requires`, como los comunes, sí se pueden elegir una vez existe la raíz.
- La raíz es permanente y entrega el kit de clase una única vez (`starting_kit`). El kit no cambia; los personajes antiguos conservan su equipo. El respec (`Restaurar`) devuelve gratis todos los talentos no raíz del borrador y nunca retira la raíz ni el kit. La ficha solo persiste al pulsar `Guardar`; `Reiniciar` descarta el borrador y vuelve al último estado guardado.
- Los talentos comunes (`tree_id` vacío) no tienen requisitos y solo piden un nivel mínimo; valen para cualquier rama y se pueden elegir tras la raíz.
- Los pasivos usan las claves de `TalentDefinition.BONUS_KEYS`: atributos planos (`max_health`, `max_mana`, `max_energy`, `resistance`, `power`, `agility`) y porcentajes sobre el valor base (`melee_damage_pct`, `ranged_damage_pct`, `magic_damage_pct`, `backstab_damage_pct`, `move_speed_pct`). Se aplican al calcular los stats efectivos, no mutando el guardado.
- Para añadir un talento: crear su `.tres` con `id`, `name_key`, `description_key`, `tree_id`, `tier`, `min_level`, `requires` y `bonuses`; añadir las filas de texto a `translations/ui.csv` y regenerar con `--import`. Para añadir una rama: crear además su `TalentTreeDefinition` y una raíz con `starting_kit`. No hay que tocar código.

Pendiente para una fase posterior: resultados tipados `unlock_ability`, `grant_proficiency` y `ability_upgrade`, habilidades activas con coste/cooldown y su asignación a las cuatro ranuras (R/F/V/B).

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

El catálogo ya no es un `match` en GDScript. `ItemCatalog.create_instance(id)` escanea `res://resources/items/**/*.tres` la primera vez y registra cada `ItemDefinition` por su `id`; los ids duplicados o los datos inválidos se reportan en consola. El catálogo actual tiene 41 definiciones, 7 efectos y 31 ids a la venta en `bastion_stock.tres`. Añadir un objeto consiste en crear su `.tres` y, si debe venderse o aparecer en un kit, añadir su id a `ShopStock` o a un `StartingKit`; los presets heredan el kit de la raíz de su rama. Un consumible que reutiliza `heal`, `mana`, `energy`, `power` o `agility` no requiere código; un campo de efecto nuevo sí exige extender el consumidor de `Game.gd`.

### Definición

Cada objeto tiene una definición de datos, por ejemplo `resources/items/weapons/melee/weapon_sword_short.tres`, basada en `ItemDefinition`, con ID `weapon_sword_short`. El modelo correspondiente puede ser `assets/models/items/weapons/melee/weapon_sword_short.glb`. Contiene los datos compartidos e inmutables:

- `id`, `name_key` (clave de `translations/ui.csv`) y `item_type` (`weapon`, `shield`, `armor`, `focus`, `bandage`, `potion`, `scroll`, `jewelry`, `pouch`).
- `slot_type`, `occupied_slots`, `weight` e `icon_color`. Las faltiqueras usan `slot_type = "belt"` y `pouch_category` (`bandage` o `potion_scroll`).
- `damage`, `attack_speed`, `attack_range` (unidades de mundo; cada arma melee declara el suyo), `attack_arc` (apertura del cono en grados) y `max_targets` (cuerpos que alcanza el golpe), `attack_mode` (`melee`, `bow`, `arcane_focus`), `ammo_capacity`, `mana_cost`, `armor`, `damage_type_id`, `protection` y `block_cost_factor`.
- `damage` es el daño total base del arma; el poder del personaje solo añade una fracción pequeña (`power × 0,2`). Las armas sin golpe (escudos, focos) lo dejan en 0.
- `damage_type_id` debe coincidir con un `DamageTypeDefinition` de `resources/combat/damage_types/` (`slashing`, `piercing`, `bludgeoning`, `fire`, `arcane`).
- `protection` es un diccionario por tipo (`{"slashing": 5.0, "piercing": 1.0, "bludgeoning": -5.0}`) que se suma a la resistencia del portador. `block_cost_factor` solo lo usan los escudos (0,4-0,7).
- `price_gold` y una referencia opcional a un `ItemEffect`.

No guarda estado de partida: la durabilidad, la munición, la cantidad y el consumible contenido en una faltiquera pertenecen a `ItemInstance`.

### Convención de IDs y alias

Los ids nuevos llevan prefijo de categoría y coinciden con el nombre del archivo:

| Categoría | Prefijo | Ejemplos |
| --- | --- | --- |
| Armas | `weapon_` | `weapon_sword_short`, `weapon_sword_broad`, `weapon_sword_long`, `weapon_sword_great`, `weapon_axe_hand`, `weapon_axe_great`, `weapon_dagger`, `weapon_mace_morningstar`, `weapon_bow_long`, `weapon_wand_arcane`, `weapon_staff_arcane`, `weapon_book_holy` |
| Escudos | `shield_` | `shield_buckler`, `shield_round`, `shield_wooden`, `shield_heater`, `shield_kite` |
| Armaduras | `armor_` | `armor_chest_clothing`, `armor_chest_cloth`, `armor_chest_leather`, `armor_chest_plate`, `armor_chest_robe`, `armor_helmet_cloth`, `armor_helmet_leather`, `armor_helmet_iron`, `armor_helmet_plate` |
| Consumibles | `consumable_` | `consumable_bandage`, `consumable_potion_health`, `consumable_potion_mana`, `consumable_potion_energy`, `consumable_potion_strength`, `consumable_potion_swiftness`, `consumable_scroll_fire` |
| Faltiqueras | `pouch_` | `pouch_bandage`, `pouch_potion_scroll` |
| Accesorios | `accessory_` | `accessory_ring_ruby` |
| Efectos | `effect_` | `effect_heal_35`, `effect_heal_40`, `effect_mana_40`, `effect_energy_50`, `effect_power_add_08`, `effect_agility_add_06`, `effect_power_add_12` |

`ItemCatalog.LEGACY_ALIASES` traduce los ids antiguos al cargar partidas (`short_sword` → `weapon_sword_short`, `greatsword` → `weapon_sword_great`, `longbow` → `weapon_bow_long`, `wand` → `weapon_wand_arcane`, `staff` → `weapon_staff_arcane`, `hatchet` → `weapon_axe_hand`, `shield_wood` → `shield_wooden`, `helmet_iron` → `armor_helmet_iron`, `armor_leather` → `armor_chest_leather`, `bandage` → `consumable_bandage`, `potion_strength` → `consumable_potion_strength`, `potion_swiftness` → `consumable_potion_swiftness`, `scroll_fire` → `consumable_scroll_fire`, `ring_ruby` → `accessory_ring_ruby`). El contenido nuevo debe usar solo los ids nuevos.

### Familias actuales

| Familia | IDs | Ranura | Huecos | Nota |
| --- | --- | --- | --- | --- |
| Espadas | `weapon_sword_short`, `weapon_sword_broad`, `weapon_sword_long`, `weapon_sword_great` | `weapon` / `weapon_2` | 1 / 1 / 2 / 2 | Corta y ancha a una mano; larga y mandoble ocupan dos huecos |
| Hachas y mazas | `weapon_axe_hand`, `weapon_axe_great`, `weapon_mace_morningstar` | `weapon` / `weapon_2` | 1 / 2 / 1 | Hacha de mano, hacha a dos manos y maza lucero |
| Dagas | `weapon_dagger` | `weapon` | 1 | Rápida y de alcance corto |
| Arcos y focos | `weapon_bow_long`, `weapon_wand_arcane`, `weapon_staff_arcane`, `weapon_book_holy` | `weapon` | 1 / 1 / 2 / 1 | Arco físico; varita, bastón y libro sagrado mágicos; el bastón ocupa dos huecos |
| Escudos | `shield_buckler`, `shield_round`, `shield_wooden`, `shield_heater`, `shield_kite` | `weapon_1` | 1 | Rodela, redondo, madera, heater y cometa; solo cintura |
| Armadura de cuerpo | `armor_chest_clothing`, `armor_chest_cloth`, `armor_chest_leather`, `armor_chest_chainmail`, `armor_chest_plate`, `armor_chest_robe` | `body` | 1 | Ropa, tela, cuero, cota de malla, placas y túnica |
| Armadura de cabeza | `armor_helmet_cloth`, `armor_helmet_leather`, `armor_helmet_iron`, `armor_helmet_plate` | `head` | 1 | Capucha, casco de cuero, casco de hierro y yelmo de placas |

“Ropa”, “tela”, “cuero”, “malla” y “placas” no son ramas de código: se distinguen por `armor`, `weight`, `max_durability`, `price_gold` e `icon_color` en cada `.tres`. La misma lógica sirve para añadir brazos (`arms`), botas (`boots`) u otra ranura disponible.

### Cómo añadir un objeto

1. Elegir la carpeta según el tipo: `resources/items/weapons/{melee,ranged,focus}/`, `resources/items/shields/`, `resources/items/armor/{head,torso,arms,legs}/`, `resources/items/consumables/` o `resources/items/pouches/`.
2. Crear un `.tres` con el script `ItemDefinition.gd`. El nombre del archivo y el `id` deben coincidir y llevar el prefijo de su categoría.
3. Rellenar los datos inmutables: `name_key`, `item_type`, `slot_type`, `occupied_slots`, peso, combate/armadura (`attack_range`, `attack_arc` y `max_targets` propios si es un arma melee), `damage_type_id` si golpea, `protection` y `block_cost_factor` si es armadura/escudo, durabilidad, precio, color y efecto opcional. Si es una faltiquera, usar `slot_type = "belt"`, `pouch_category` (`bandage` o `potion_scroll`) y `occupied_slots = 1`.
4. Añadir `name_key` a `translations/ui.csv` con columnas `en` y `es`, y ejecutar `--headless --path . --import`.
5. Si debe venderse, añadir el id a `resources/shop/bastion_stock.tres`. Si debe aparecer en el equipo inicial, añadirlo a `resources/characters/kits/default_kit.tres` o al kit de una clase en `resources/characters/kits/`; los presets lo heredan de la raíz de su rama.
6. Arrancar en headless: el catálogo valida el recurso al cargarlo y reporta ids duplicados, campos inválidos o referencias inexistentes.

No hace falta crear un `match`, una entrada en `InventorySystem` ni una rama en la tienda o el HUD.

### Instancia y guardado

`ItemInstance` referencia una definición y guarda el estado mutable: `definition_id`, `durability`, `ammo`, `quantity` y, en las faltiqueras, `contained_item` con la instancia del consumible cargado. Comprar o equipar no modifica la definición común. El comportamiento actual conserva una instancia rota con durabilidad cero y deja de aplicarle daño/armadura; la regla final acordada es destruir cualquier objeto en el instante en que se rompe. No debe permanecer disponible para repararlo, soltarlo o recogerlo; la implementación todavía debe actualizarse.

El guardado por perfil usa `format = 2` y serializa cada instancia como `{definition_id, durability, ammo, quantity}`; una faltiquera añade `contained_item` de forma anidada y el peso de la instancia incluye ese contenido. `InventorySystem.load_save_data()` acepta también el formato antiguo (diccionario completo con `id`) y lo migra mediante los alias. Un objeto de dos huecos se guarda en sus dos ranuras y, al cargar, ambas comparten la misma instancia para que el desgaste y el desequipado sigan siendo coherentes.

La implementación actual de `InventorySystem` persiste el cofre por perfil (`chest_weight_limit`, 80 kg por defecto) y fusiona el antiguo campo `inventory` con `chest` al migrar guardados. El cofre solo se gestiona en el lobby; no se lleva durante la misión. La arquitectura acordada añade una mochila como almacenamiento limitado por peso durante el viaje: su capacidad pertenece a cada definición de mochila y sigue pendiente de balance. Llevarla ocupa el lugar de una segunda arma; pulsar `I` permite administrar sus contenidos aunque no esté activa. Sin mochila, `I` muestra el equipo puesto y permite soltar objetos, pero no abre el cofre. Al terminar la campaña, los objetos normales que conserve el jugador siguen con él al volver al lobby: no se transfieren automáticamente al cofre. El jugador decide cuáles trasladar manualmente al cofre desde el lobby, sujeto a sus reglas de capacidad.

Los objetos requeridos por secciones concretas de una misión pueden marcarse en los datos de campaña/nivel como temporales, mediante validación. No requieren una clase de objeto distinta ni se fija aquí el nombre del campo. Se eliminan al usarse y, si quedan, al cerrar la campaña por victoria, derrota o abandono.

En el lobby, la pantalla de inventario actual muestra el equipo y la lista del cofre; el doble clic equipa desde el cofre y arrastrar un objeto equipado al área de desequipar lo devuelve al cofre, con comprobación de capacidad. La misma pantalla muestra una sección de faltiqueras por cada ranura de cinturón: un consumible se carga arrastrándolo desde el cofre o con doble clic, y el botón de vaciado lo devuelve al cofre. Un personaje que empieza con un kit de clase no recibe equipo en el cofre: todo su equipo va equipado y sus consumibles, cargados en las faltiqueras del cinturón. El inventario rápido del HUD lee solo los consumibles cargados en faltiqueras equipadas; nunca el cofre. Los cambios de equipo refrescan el inventario rápido y los visuales mediante `InventoryController.inventory_changed`.

### Contenido derivado

- `StartingKit` (`resources/characters/kits/default_kit.tres`): ids del cofre inicial, equipo por ranura y `pouch_contents` (faltiquera equipada -> consumible cargado). `InventoryController` lo aplica cuando un perfil todavía no tiene `inventory_state`, y no se reaplica al entrar en misión. Los kits de clase (`arcano_kit.tres`, `elemental_kit.tres`, `sacerdote_kit.tres`, `arquero_kit.tres`, `picaro_kit.tres`, `caballero_kit.tres`) son los que entrega la raíz del árbol y los que usan los presets: equipan todo su equipo y cargan sus vendas/pociones en faltiqueras, sin dejar objetos en el cofre. El kit compartido solo queda como respaldo de guardados antiguos sin `starting_kit_path`.
- `ShopStock` (`resources/shop/bastion_stock.tres`): lista ordenada de los 31 ids que vende la tienda. Los precios y las estadísticas viven en cada `ItemDefinition`; la compra crea una instancia nueva.
- `CharacterPreset` (`resources/characters/presets/*.tres`): identidad, apariencia, estadísticas y `talent_tree_id` de los tres perfiles de prueba. `CharacterManager` los convierte al diccionario que ya consumen las pantallas y resuelve `starting_kit_path` desde la raíz de esa rama; el equipo no se declara en el preset.

Un catálogo indexa definiciones por ID. La tienda, inventario, HUD y reglas de equipamiento consultan la misma definición; no mantienen copias independientes ni ramas `match` por cada ID.

La pantalla de tienda agrupa el surtido en pestañas derivadas de la definición, no de una lista de ids: `melee` (arma con `attack_mode = melee`), `ranged` (arco o foco), `shield`, `armor`, `consumable`, `pouch`, `accessory` y `other`. Solo aparecen las categorías con stock; añadir un id a `ShopStock` lo coloca en su pestaña sin editar `Shop.gd`. Con el surtido actual se muestran seis pestañas: cuerpo a cuerpo (6), a distancia (3), escudos (5), armaduras (8), consumibles (7) y faltiqueras (2). Los títulos se localizan con `UI_SHOP_TAB_*` en `translations/ui.csv`.

### Consumibles y recuperación de recursos

Las pociones de vida, maná y energía son consumibles de uso instantáneo (`use_time = 0.0`) que se activan desde el inventario rápido. La poción de vida restaura 35 de salud, la de maná 40 y la de energía 50; son valores provisionales de prototipo. La poción de vida reutiliza la curación autoritativa de la party, de modo que en red la valida el anfitrión. Cada consumible se gasta solo si al menos uno de sus efectos se aplica: usar una poción del recurso equivocado, con la barra llena o estando derribado no consume el objeto y muestra `UI_CONSUMABLE_NO_EFFECT`. Las tres están en el surtido de la tienda y en los kits de clase.

El inventario rápido no lee el cofre: usa solo consumibles cargados en faltiqueras de cinturón equipadas. Hay tres ranuras de cinturón (`belt_1` a `belt_3`); cada faltiquera declara qué categoría acepta (vendas o pociones/pergaminos) y permite llevar un consumible usable. Por tanto, una faltiquera de vendas permite una venda usable y dos faltiqueras de vendas permiten dos; el loadout general de referencia es dos faltiqueras de pociones/pergaminos y una de vendas. Los kits de clase ya cargan sus faltiqueras con lo declarado en `pouch_contents`, así que un personaje nuevo empieza con el inventario rápido listo. Los consumibles se compran, se guardan en el cofre y se eligen/cargan antes de iniciar misión. `ItemDefinition` declara `item_type = "pouch"`, `slot_type = "belt"` y `pouch_category`; `ItemInstance.contained_item` guarda el consumible y se serializa de forma anidada. `InventorySystem` expone `get_quick_consumables()`, `load_pouch()`, `unload_pouch()` y `consume_pouch_item()`, y `Inventory.tscn` permite cargar arrastrando desde el cofre o con doble clic y vaciar con un botón. El HUD conserva cuatro accesos rápidos: dos armas, vendas y pociones/pergaminos; las dos categorías de consumibles agregan el contenido de las tres faltiqueras y muestran `xN` cuando hay varias vendas. Evidencia headless: `POUCH_CHECK_OK definitions=41 pouches=3 shop_ids=31`; falta la revisión visual manual.

Además de las pociones, el recurso del arquetipo se recupera de forma acotada: tras gastar maná o energía hay un retardo de 2 s y después se regeneran 10 de maná o 10 de energía por segundo hasta llenar la barra. La regeneración se detiene al alcanzar el máximo y mientras el actor está derribado, crítico o muerto. Jugador y bots usan las mismas constantes `RESOURCE_REGEN_DELAY`, `MANA_REGEN_PER_SECOND` y `ENERGY_REGEN_PER_SECOND` en `Combat/ActorResources.gd`; los bots avisan del gasto de maná desde `GameEnemySystem.gd`. Estos valores son provisionales y deben ajustarse con pruebas de combate.

La matriz de protección de armaduras y daño sigue pendiente de diseño y pruebas de balance. Las categorías históricas de armadura y los tipos de daño son ejes de configuración, no valores ni eficacias ya acordados. Definir y validar cobertura, mitigación de salud, impacto/stagger, penetración y desgaste antes de fijar números o afirmar que una categoría es inmune a otra.

### Economía y valor de las monedas

La economía debe sentirse medieval y mantener el oro como un recurso escaso y valioso, no como un contador que crece sin límite durante la campaña. Para el mundo del juego, las tres denominaciones usan una moneda estándar del mismo peso aproximado (3,5–4 g) y pureza constante del 80%; esto es una convención interna inspirada en monedas históricas, no una afirmación de que esas monedas reales compartieran esas propiedades. La cartera usa oro, plata y cobre, con conversión fija de `1 oro = 12 platas`, `1 plata = 80 cobres` y, por tanto, `1 oro = 960 cobres`. Al obtener suficientes monedas de menor denominación, el sistema las normaliza automáticamente a la denominación mayor y conserva cualquier resto. La intención es evitar la acumulación excesiva mediante ingresos moderados y decisiones frecuentes entre ahorrar, comprar consumibles, adquirir equipo o reparar el equipo existente.

- El oro debe conservar poder adquisitivo: como referencia inicial, una pieza de armadura podría costar aproximadamente entre 1 y 30 monedas de oro según su tipo y calidad. Ejemplos de escala para probar: gambesón 1 oro, camisote de malla 4, cota de malla completa 10 y arnés de placas 30. Son referencias de diseño, no precios finales ni una equivalencia histórica estricta.
- Mantener la equivalencia de valor al pagar o mostrar precios en cualquiera de las tres denominaciones; la cartera puede pagar usando su valor total aunque la cantidad esté repartida entre oro, plata y cobre.
- Los pagos y recompensas deben ser modestos y coherentes con esa escala. Evitar pagos extravagantes que invaliden los precios y llenen la bolsa demasiado pronto.
- El gasto debe ofrecer alternativas útiles: comprar pociones y otros consumibles para la próxima salida, ahorrar para equipo nuevo o invertir en reparar una pieza desgastada. Ninguna opción debería ser siempre la compra correcta.
- La tienda debe ofrecer equipo como una decisión de mejora o especialización, no como una escalera de reemplazo obligatorio en cada parada. La reparación permite conservar equipo valioso, pero su coste debe competir razonablemente con sustituirlo.
- Evitar recompensas repetibles que permitan farmear oro indefinidamente. La recompensa de cierre de campaña exige jugar todas las misiones en orden; las fuentes recurrentes y sus límites se definirán al diseñar la progresión.
- El balance debe considerar el ingreso neto a lo largo de varias misiones, no solo el precio individual: cuánto oro entra, cuánto se gasta en consumibles y reparaciones, y cuánto queda para equipo.

#### Estado de implementación

`CurrencySystem.gd` normaliza las carteras y realiza las conversiones; `CharacterData` puede recibir oro, plata o cobre, la tienda descuenta el valor equivalente en cobres y la UI presenta las tres denominaciones. Las carteras antiguas con solo `gold` se interpretan como oro y se normalizan al operar con ellas. Por ahora, el campo `price_gold` de `ItemDefinition` sigue expresado en oro entero; admitir precios definidos directamente en plata o cobre requiere ampliar el formato del catálogo. La persistencia de perfiles está implementada. La única recompensa integrada es el cierre de campaña: `CampaignDefinition.completion_reward_gold` (100 oro provisional en `last_bastion`) se anuncia en el pergamino de campaña y se abona a la cartera del personaje jugable al completar la última misión, sin pagos por nivel ni costes de reparación. `GameState.campaign_missions_completed` solo avanza cuando la misión ganada es la siguiente por orden, y empezar la campaña por la primera misión reinicia el contador; por eso saltarse un nivel no permite cobrar y repetir la campaña entera vuelve a pagar. Las fuentes recurrentes y el límite anti-farm de la lista anterior quedan pendientes de la progresión.

Los precios, pagos, costes de reparación, disponibilidad de consumibles y posibles límites de recompensa siguen pendientes de balance. La conversión entre denominaciones sí es fija; no se fija todavía una tabla económica completa ni una regla de bancarrota. El jugador debe sentir que el oro importa y que hay que elegir, sin que el mantenimiento se convierta en un castigo inevitable.

### Armas, mochila y recogida por apuntado

Las armas son items de equipamiento, no solo meshes del mundo. Cada arma debe cumplir una separación entre:

- definición común (`ItemDefinition`): daño base, velocidad, alcance, peso, slot compatible, durabilidad máxima y mesh visual.
- instancia del personaje (`ItemInstance`): durabilidad actual, munición y estado particular. Si se rompe, la instancia se destruye inmediatamente.

La regla de mochila acordada es:

- La mochila ocupa el espacio de una segunda arma. Cada definición de mochila declara su capacidad de peso; los valores aún no están decididos.
- Llevar una mochila permite acceder a sus contenidos con `I`, aunque no esté seleccionada como objeto activo.
- En un pickup, una mochila seleccionada como objeto activo ofrece guardar el objeto; si no cabe, muestra el aviso de mochila llena y cancela la recogida.
- Sin la mochila activa, se ofrece reemplazar el objeto equipado compatible.

El flujo de objetos del mundo es:

1. El pickup representa una sola instancia real y se recoge mediante una acción explícita.
2. Si la mochila está activa, la única opción es guardarlo en ella, sujeto a su capacidad por peso.
3. Si la mochila no está activa, la interacción puede reemplazar el objeto compatible equipado.
4. El reemplazo es atómico: se equipa el objeto nuevo y el sustituido pasa al mundo conservando su durabilidad, munición y estado.
5. La transacción de reemplazo no duplica ni descarta la instancia; en red la valida el anfitrión. Una vez soltado, el objeto queda sujeto a la física normal del mundo.
6. El objeto sustituido aparece cerca de los pies del jugador y queda sujeto a la física normal del mundo. No se busca automáticamente una ubicación segura ni se cancela el intercambio por estar en un lugar peligroso; si cae al vacío, se pierde por decisión del jugador.

Al soltar un objeto manualmente, el jugador puede dejar equipo equipado o un consumible; en este último caso sale el contenido de la faltiquera, no la faltiquera. Cualquier miembro de la party puede recoger voluntariamente el objeto. Los objetos soltados persisten hasta que se recojan o termine la misión. El reemplazo y los drops conservan la instancia; un objeto que ya se rompió fue destruido y no puede aparecer como pickup.

Un objeto pertenece a un solo lugar a la vez: no puede seguir equipado o dentro del inventario de un actor mientras está disponible como pickup del mundo.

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


---
