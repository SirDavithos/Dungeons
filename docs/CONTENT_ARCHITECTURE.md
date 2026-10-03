# Arquitectura de contenido

Este documento define cómo organizar assets, escenas y datos para ampliar el catálogo de objetos y la personalización de personajes. Es la estructura objetivo; no implica que todos estos directorios o recursos ya estén implementados.

## Principios

- Separar archivos visuales importados, definiciones de datos, escenas compuestas y estado mutable de partida.
- Usar IDs estables en minúsculas con `_` (`weapon_sword_short`, `human_male_face_01`); los nombres mostrados se localizan por separado y no se usan como claves de guardado.
- Evitar un script por objeto y una escena completa por combinación cosmética.
- Reutilizar definiciones y ensamblado visual entre preview, ficha, lobby y personaje de Gameplay.
- Validar compatibilidad por datos (raza, sexo, slot), no mediante condiciones repetidas en la UI.
- Crear carpetas de contenido cuando se añada su primer recurso, salvo que el proyecto haya solicitado explícitamente un scaffold local como este.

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
resources/                         Definiciones Godot (.tres), no modelos fuente
  characters/
    races/{human,elf,dwarf}.tres
    appearance/
      faces/
      hairstyles/
      beards/{human/male,dwarf/male,dwarf/female}/
      earrings/{human/female,elf/female}/
      necklaces/{human/female,elf/female}/
      skin_tones/
    voices/{human,elf,dwarf}/{male,female}/
  items/
    catalog.tres
    weapons/
    armor/{head,torso,arms,legs}/
    accessories/{rings,belts}/
    consumables/
    effects/
scenes/
  Character/                       Pantallas actuales + preview reutilizable
  Gameplay/Actors/{Player,Ally,Enemy,Boss}.tscn
  Gameplay/Actors/Enemies/{enemy_id}.tscn
  Items/WorldPickup.tscn           Recogida genérica configurada por definición
scripts/
  Character/
    CharacterData.gd
    Appearance/CharacterAppearanceBuilder.gd
    Appearance/AppearanceOption.gd
    Appearance/RaceDefinition.gd
  Systems/Inventory/
    ItemDefinition.gd
    ItemInstance.gd
    ItemCatalog.gd
    InventorySystem.gd
```

Los directorios de `assets/models` y `assets/textures` contienen fuentes importables (por ejemplo, `.glb`, `.png`). `resources/` contiene datos `.tres` que referencian esos assets. `scenes/` contiene composición de nodos, colisiones y comportamiento de mundo. `scripts/` contiene reglas y herramientas.

El scaffold de contenido ya está creado en el workspace, pero sus carpetas aún están vacías. Git no versiona directorios vacíos; cada ruta aparecerá en un clon/commit cuando reciba su primer asset o recurso real. No añadir `.gitkeep` masivamente.

## Modelos de enemigos

Los modelos de enemigos van en `assets/models/enemies/`, separados de `assets/models/characters/`, que contiene las piezas de personalización del jugador. Agrupar por facción y luego por ID, por ejemplo `assets/models/enemies/undead/skeleton_grunt/` o `assets/models/enemies/orcs/orc_brute/`. Dentro pueden vivir mesh, materiales y variantes de animación propias del enemigo.

La escena jugable del enemigo va en `scenes/Gameplay/Actors/Enemies/<enemy_id>.tscn`: compone modelo, colisiones, puntos de ataque, animación y nodos requeridos. Su script de comportamiento permanece en el dominio de Gameplay. No crear una escena/modelo separado por variación de material si el rig y la forma son los mismos; usar recursos/materiales configurables.

## Catálogo de objetos

### Definición

Cada objeto tendrá una definición de datos, por ejemplo `resources/items/weapons/melee/weapon_sword_short.tres`, basada en `ItemDefinition`, con ID `weapon_sword_short`. El modelo correspondiente puede ser `assets/models/items/weapons/melee/weapon_sword_short.glb`. Contendrá los datos compartidos e inmutables:

- `id`, nombre, descripción y categoría.
- tipo de daño, slot, manos y cantidad de slots ocupados.
- peso, daño, velocidad de ataque, resistencia y durabilidad máxima.
- precio, tags, efectos, icono y referencia visual.

Un catálogo indexa definiciones por ID. La tienda, inventario, HUD y reglas de equipamiento consultan la misma definición; no mantienen copias independientes ni ramas `match` por cada ID.

### Instancia

`ItemInstance` referencia una definición y guarda el estado mutable: durabilidad actual, cantidad/cargas y, si se añade, modificadores aleatorios. Comprar/equipar no debe modificar la definición común.

### Buffs y debuffs

Un `EffectDefinition` reutilizable describe los modificadores, mientras `ItemDefinition` solo referencia sus efectos. Un modificador identifica stat, operación (`add` o `multiply`) y valor; el efecto añade duración y activador. Convención mínima para la primera versión:

- `on_equip`: modificador persistente mientras el objeto siga equipado.
- `on_use`: modificador temporal iniciado al consumir/activar el objeto.
- El mismo sistema representa buffs y debuffs mediante el signo/operación del modificador, sin scripts particulares por objeto.
- No implementar todavía activadores `on_hit`, acumulación arbitraria ni cadenas de efectos; añadirlos cuando exista una mecánica que los necesite.
- Resolver efectos mediante código central tipado, no ejecutar código arbitrario desde recursos `.tres`.

Ejemplos de IDs: `effect_power_add_08`, `effect_resistance_mul_090`. IDs describen el efecto; etiquetas localizadas describen lo que ve el jugador.

`InventorySystem` valida slots, manos ocupadas, peso y equipamiento. `Shop` gestiona compra/precio. La UI solo presenta datos y envía acciones a esos sistemas.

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
- `beard_id`, `earring_id` y `necklace_id`, opcionales.
- `voice_id`, una de las tres voces disponibles para su raza y sexo.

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
- Barba: `human_male_beard_02`, `dwarf_female_beard_04`; ausencia se guarda como `null`.
- Aretes/collar: `human_female_earring_01`, `elf_female_necklace_05`; ausencia se guarda como `null`.
- Piel: `human_skin_03`; el ID no lleva género porque las cinco paletas son compartidas por ambos sexos de la raza.
- Voz: `dwarf_female_voice_02`.

Los IDs persisten en `CharacterData`; las rutas de archivo reflejan el tipo y perfil, pero no sustituyen el ID. No componer un único ID como `human_male_face_01_hair_02_skin_03`: las selecciones son campos independientes.

### Matriz de disponibilidad cosmética

| Opción | Humano hombre | Humano mujer | Elfo hombre | Elfo mujer | Enano hombre | Enano mujer |
| --- | --- | --- | --- | --- | --- | --- |
| Rostro | 5 | 5 | 5 | 5 | 5 | 5 |
| Peinado | 5 + sin pelo | 5 + sin pelo | 5 + sin pelo | 5 + sin pelo | 5 + sin pelo | 5 + sin pelo |
| Barba | 5 | No | No | No | 5 | 5 |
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

Máximo de combinaciones válidas suponiendo que las opciones de cada columna se pueden combinar y que existe un estado "ninguno" para barba y joyería:

- Rostro: 5 por cada uno de 6 perfiles raza/sexo.
- Piel: 5 por raza, compartidos por sexo.
- Pelo: 5 estilos y sin pelo. El catálogo de cada perfil puede reutilizar meshes.
- Barba: 5 estilos más ninguna en hombre humano y ambos sexos enanos; solo ninguna en los otros perfiles.
- Aretes y collar: 5 estilos más ninguno de cada en mujeres humanas y elfas; solo ninguno en los demás perfiles.
- Voz: 3 perfiles por raza/sexo.
- Color de pelo: el selector actual tiene 5 colores; para el cálculo se cuenta 5 colores por cada uno de los 5 peinados, más un estado sin pelo sin color: 26 opciones combinadas.

Con color de pelo hay **177.450 combinaciones de apariencia y voz**. Sin contar color de pelo hay 40.950. Si además se cuenta el arquetipo actual (dos opciones para humanos/elfos y solo físico para enanos), el máximo es **331.500 configuraciones de personaje** (o 76.500 sin color de pelo).

Son combinaciones de IDs seleccionables, no modelos, escenas ni clips distintos por combinación. Se pueden compartir assets. Si se detectan incompatibilidades de composición (por ejemplo, un accesorio que atraviesa un peinado), el catálogo puede restringirlas y el total válido será menor.

## Estado actual y migración

- La campaña ya se carga desde `resources/campaigns` y la progresión de misiones se gestiona con `CampaignCatalog.gd` y `CampaignRouter.gd`.
- El estilo del contenido y del catálogo sigue apuntando al esquema objetivo de definiciones `.tres`, aunque el contenido real aún no está completamente migrado desde diccionarios y valores numéricos.
- `CharacterData.gd` guarda `face`, `skin_tone`, `hairstyle` y `hair_color` como enteros; todavía no guarda IDs de barba, aretes, collar o voz y la UI usa opciones numeradas/texto.
- La composición de cuerpo/partes cosméticas aún no está conectada a los assets.
- La arquitectura de contenido y la estructura de recursos ya están preparadas para que cada campaña, misión, voz y pieza visual se agregue como recurso o definición sin duplicar lógica de runtime.

Migrar por incrementos: primero crear el esquema y un objeto/rostro de prueba; después migrar perfiles antiguos; luego ampliar el catálogo por categorías. No rehacer inventario, creación y modelos a la vez. Registrar los pasos en `docs/DEVELOPMENT_ROADMAP.md`.
