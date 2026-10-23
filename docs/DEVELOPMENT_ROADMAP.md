# Hoja de ruta de desarrollo

Esta hoja convierte las conversaciones archivadas en `Fundamentos.txt` en trabajo verificable. No presupone que cada propuesta o resumen generado durante esas conversaciones se haya decidido o implementado.

## Cómo leerla

- `[x]` Implementado y comprobable en el prototipo actual; para tareas de diseño/documentación, decisión acordada y registrada. No significa terminado para producción.
- `[~]` Existe una primera versión, pero falta integración, validación o pulido.
- `[ ]` Pendiente.
- `[?]` Requiere una decisión de diseño antes de implementarse.

`Fundamentos.txt` es el archivo histórico de ideas y conversaciones, no una especificación normativa. En caso de contradicción, usar la decisión más reciente expresada directamente por el usuario y comprobar el estado real en el código. Las recomendaciones redactadas por asistentes no se consideran compromisos por sí solas.

## Dirección vigente

- Juego 3D medieval dark fantasy de baja fantasía, vista isométrica y cooperativo objetivo de hasta cuatro jugadores. El equipo, la ropa, las criaturas y los entornos mantienen una base grounded con estilización ligera.
- Combate en tiempo real centrado en posición, dirección del ataque, defensa, cooperación y entorno. La identidad es táctica, no una carrera por inflar estadísticas.
- Dirección online: primero sesiones LAN/IP con ENet; Steam usará lobbies y P2P al integrar Steamworks. El chat de voz de proximidad se abordará después de cerrar y probar los transportes de juego.
- Razas actuales: humano, elfo y enano. Arquetipos actuales: físico y mágico; el enano no puede elegir mágico.
- Los cinco valores mostrados como base son vida, recurso (maná o energía según arquetipo), resistencia, poder y agilidad. El recurso es una categoría con dos variantes, no dos atributos funcionales simultáneos.
- El arquetipo elegido al crear el personaje fija el recurso (maná para mágico, energía para físico) y los árboles de talentos disponibles; no se puede acceder al árbol del otro arquetipo.
- La personalización definida incluye cinco rostros por cada una de las seis combinaciones de raza/sexo (30), cinco tonos de piel por raza (15) y tres voces por combinación raza/sexo (18); pelo, barba y joyería se filtran según compatibilidad.
- La raza cambia sus valores base, pero no debe cambiar velocidad, salto ni colisión. La escala visual racial es independiente.
- Dirección de siluetas: elfos altos, delgados y de rasgos afilados; enanos bajos, compactos y con barba en hombres y mujeres; humanos con proporciones y rasgos humanos naturales.
- Progresión propuesta: máximo nivel 10; subir nivel concede puntos de talento, no aumentos automáticos de atributos. El árbol actual es solo un placeholder.
- Dirección económica: oro escaso y valioso, con pagos moderados y gastos que compiten entre consumibles, equipo nuevo y reparación. La conversión es `1 oro = 12 platas = 960 cobres`, con normalización automática; una armadura puede servir como referencia de escala entre 1 y 30 oros según su calidad. Los precios y pagos finales quedan sujetos a pruebas para evitar acumulación e inflación.
- Equipo libre de restricciones raciales/de arquetipo salvo reglas físicas del objeto (por ejemplo, manos y ranuras), todavía por cerrar.
- El primer vertical slice será una campaña local de cuatro niveles, “Rescate en el bosque goblin”, con progresión de eventos y presión dirigida por el Director. Bastión, Gharok y Templo son escenas de prueba de mecánicas básicas con eventos definidos: no representan esos cuatro niveles ni tienen todavía el Director o la escala de mapa del slice. El diseño de la campaña y su roster goblin se desarrolla en `CONTENT_ARCHITECTURE.md`.

## Estado actual comprobado

### Base funcional

- [x] Menú principal, rutas de selección de personaje, campaña, lobby, ajustes, extras y pantallas multijugador. Son pantallas de prototipo; el flujo online LAN se registra en la Fase 2.
- [~] Creación de personaje con nombre, sexo, raza, arquetipo, selector placeholder de árbol y opciones de apariencia; cuatro perfiles y sus inventarios se guardan localmente. Falta validar persistencia en ejecución.
- [x] Datos iniciales de raza y arquetipo, recursos máximos, tres atributos funcionales, nivel máximo 10 y puntos de talento en `CharacterData.gd`.
- [x] Escenas de prueba para Bastión, Gharok y Templo, con oleadas y reglas específicas; no son los niveles del vertical slice goblin.
- [x] Bucle local de movimiento/salto, ataque básico, defensa/parry, IA elemental de enemigos y aliados, salud y fin de misión.
- [x] Base de inventario/equipo y tienda: catálogo acotado, compra, peso, daño, velocidad de ataque, resistencia, durabilidad y consumibles.
- [x] Ajustes de gráficos, audio y controles; hay opciones de resolución y modo de ventana en la pantalla gráfica.
- [x] Arquitectura de campaña data-driven con `CampaignDefinition`, `MissionDefinition`, `CampaignCatalog.gd` y `CampaignRouter.gd` activos.
- [x] Extracción del HUD de partida a `GameplayHUD.gd` con paneles de misión, party HUD y quick inventory.
- [x] Extracción de spawns, IA y comportamientos de enemigo a `GameEnemySystem.gd`.
- [x] Extracción del flujo de objetivos a `MissionFlow.gd`.
- [x] El cubo de arma visual (`WeaponColorCube`) se recrea en jugador y enemigos para que no desaparezca durante la actualización de materiales.
- [~] Cartera de oro/plata/cobre conectada a `CurrencySystem.gd`, `CharacterData`, compras de tienda y visualización de UI; el oro y los inventarios se guardan por perfil, pero los precios de catálogo aún se expresan en oro entero. Faltan recompensas de misión, precios directos en plata/cobre y balance final.
- [x] Mapa de dependencias con el fork de Graphify para Godot: `.graphifyignore` excluye caché del editor, addons de terceros, `demo/` y binarios; `graphify-out/` guarda grafo, HTML y reporte, y `graphify update` conserva las etiquetas de comunidad por pertenencia de nodos.

### En curso o por verificar

- [~] Revisión final de `Game.gd`: sigue coordinando la sesión y todavía mantiene parte de la geometría/runtime, pero la lógica más específica ya está delegada a los módulos del dominio.
- [~] Afinar la interfaz: validar navegación por teclado/flechas, foco visible y colores coherentes con los menús. El HUD ya no sale del viewport: el inventario rápido y la barra de acción mantenida crecen hacia dentro (`GROW_DIRECTION_BEGIN`/`BOTH`) y la resolución de ventana se limita y centra en el área útil de la pantalla, comprobado con rects y capturas en 800x600, 1240x760, 1600x900, 1920x1080 y pantalla completa; falta la validación de foco/colores.
- [~] Presentación de vida parcial: ahora se muestran valores numéricos exactos de vida/oleada junto a barras. La intención documentada es comunicar una estimación, por lo que falta acordar y aplicar el nivel de precisión.
- [~] Confirmar que la velocidad, el salto y la colisión son idénticos entre razas en todas las escenas; solo la malla puede escalarse.
- [~] Validar la orientación del cubo de arma y el feedback de cooldown en todos los tipos de enemigo y jefe durante una misión de prueba real.
- [~] Primera versión de armas a distancia y loadouts: Aelrin (bastón/espada corta), Darian (arco/mandoble) y Thorgrim (hacha/escudo + hacha). Los bots usan arco/foco desde distancia, gastan su recurso y mantienen el leash. Validar los tres perfiles en partida; recarga, regeneración de maná, animaciones y balance siguen pendientes.
- [~] IA aliada con persecución limitada: combate dentro del radio del jugador y vuelve a formación al alejarse; probar varios bots, enemigos/jefes y geometría, incluido mantener alcance de disparo sin entrar en melee.
- [~] Menú de pausa en Gameplay: Escape congela la partida y permite continuar, reintentar o volver al lobby. Probar foco/navegación por teclado, clics con el árbol pausado y que no interfiera con los paneles de resultado.
- [~] Visuales de equipo y consumibles con primitivas adjuntas al actor y refresco por `inventory_changed`: probar slots de casco/pechera/brazos/piernas, armas/escudo, vendas y pociones en personajes de distinta escala racial; revisar solapamientos y colores de efectos.
- [~] Acciones mantenidas cooperativas: las vendas curan al jugador con clic izquierdo o al bot herido más cercano con clic derecho; `interact` levanta a bots caídos; la IA también intenta rescatar a miembros caídos. Los orbes curan a miembros activos heridos. Jugador y bots usan el ciclo `downed`/`critical`/`dead`. En red, la salud, los estados, las curas, las reanimaciones y las caídas ya se replican con el anfitrión como autoridad (ver Fase 2); los orbes todavía no tienen autoridad de red. Falta probar en Godot consumo/cancelación, alcance y orbes.
- [~] Definir la mecánica de armas con mochila: un `back_slot` de mochila ocupa el slot de espalda, el `weapon_slot_2` es el arma activa y el intercambio por apuntado reemplaza la arma equipada si el slot lo permite.
- [~] Base de localización implementada para Español (`es`) e Inglés (`en`): selector en Configuración, `LocalizationManager`, `TranslationServer`, catálogo `translations/ui.csv` y persistencia del locale. La creación/selección/ficha de personaje, gestión de equipo, inventario/equipo y tienda, Extras, los ajustes gráficos, de audio y controles, el HUD de misión (objetivos, estado, resultado, grupo, inventario rápido, acciones mantenidas y feedback de combate), el progreso y los rótulos de zona de Bastión, Minas de Gharok y Templo, los paneles de pausa, las pantallas de modo de juego, dificultad, selección de nivel y tablero de misiones, las pantallas de selección de personaje multijugador y el lobby (incluidas tarjetas dinámicas y resumen) y el flujo de salas multijugador local ya usan claves `tr()`; migrar progresivamente el resto de textos visibles.
- [x] Diseñar y documentar las reglas de desbloqueo de Extras: lore al inspeccionar/recoger pergaminos o libros, galería al descubrir la pieza y música al sonar por primera vez en su zona/misión; los desbloqueos son idempotentes y no revelan detalles antes de obtenerse.
- [~] Crear `extras/catalog/catalog.json`, validar el catálogo con `ExtrasCatalog.gd` y guardar los IDs desbloqueados desde `GameState` en `user://extras_unlocked.cfg`; el menú oculta los títulos y detalles bloqueados, y `AudioManager` desbloquea pistas al reproducirlas por primera vez. El guardado aún es global a la instalación (no por personaje), faltan assets de lore/galería y conectar los eventos de descubrimiento de esos coleccionables.
- [x] Definir y documentar los criterios relativos y el contrato de datos de `DifficultyDefinition` para `easy`, `normal`, `hard` y `expert`; los valores numéricos quedan abiertos a pruebas de balance.
- [~] Conectar la pantalla de dificultad a `GameState`: las opciones actuales `easy`, `normal` y `hard` actualizan, resaltan y persisten la selección; `normal` es el valor inicial. Aún no hay opción de menú para `expert` ni efecto sobre Gameplay.
- [ ] Implementar recursos `DifficultyDefinition` para los cuatro perfiles e integrar sus parámetros de balance y la opción `expert` con el futuro `GameDirector`; no existen todavía el Director ni la aplicación de dificultad a salud/daño, spawns y recompensas.
- [x] Implementar la base del menú de Extras para mostrar contenido desbloqueado y dejar bloqueados los elementos aún no descubiertos.

## Estabilización de la demo

Resolver y validar esta lista antes de presentar el flujo de campaña como funcional. Es una auditoría del estado actual del workspace; el parseo y el arranque headless ya se comprobaron, pero falta la prueba manual en el editor. No mezclar estos bloqueos con metas de contenido posterior (Steamworks, voz, mods) ni confundir las escenas de prueba actuales con el vertical slice de cuatro niveles.

### P0: bloqueos confirmados

- [~] Corregir y verificar los errores de compilación de Templo en `scripts/Gameplay/TempleLevel.gd`: se quitó la redeclaración de `GameVisualsScript` heredado y la escena usa la instancia `game_visuals` del padre; el HUD de barras se actualiza desde el sistema de enemigos. El diagnóstico estático y el `--check-only` headless (22/10/2026) ya no reportan errores, pero falta iniciar Templo en el editor.
- [~] Restaurar una única entrada de campaña y usar `CampaignRouter`. Al confirmar en el lobby se inicializa `last_bastion` desde la misión seleccionada, y su `MissionDefinition.scene` determina la escena de inicio; Gameplay ya avanza con el router. Falta validar inicio, continuación y final de campaña en Godot.
- [~] Reparar la ruta duplicada de `LevelSelection`. Los capítulos actualizan la misión seleccionada, y “Jugar” inicializa `last_bastion` y carga la escena de su `MissionDefinition`, conservando el ID y nombre localizado. Falta probar en Godot que las tres escenas muestren sus enemigos y objetivos correctos.
- [x] Definir el alcance del slice y distinguirlo del prototipo actual: la campaña “Rescate en el bosque goblin” tendrá cuatro niveles. Bastión, Gharok y Templo siguen siendo pruebas acotadas de mecánicas básicas y eventos definidos, sin el Director ni la escala de mapa del slice; no cuentan como sus tres primeros niveles. No añadir una cuarta escena placeholder al flujo de pruebas: los cuatro niveles goblin se construirán como contenido propio del slice.


### P1: cierre del recorrido principal

- [~] Pasada estática de diagnósticos GDScript en `Game.gd`, `Extras.gd` y `Shop.gd`: no se reportan problemas en `Game.gd` ni `Shop.gd`; se eliminó la variable sin uso en `Extras.gd`. `project.godot` no declara una opción explícita para convertir warnings en errores. El proyecto parsea con `--check-only` y arranca con `--headless --path . --quit` (22/10/2026); falta la pasada manual en el editor.
- [~] Corregir la victoria prematura por tiempo en `Game._check_mission_end()`: se retiró el límite global de 60 segundos y su contador sin uso; la victoria depende de los objetivos de misión/oleadas. Falta validar en Godot las tres escenas y confirmar que cada una termina únicamente al cumplir su objetivo.
- [ ] Completar la prueba manual de aceptación de abajo en las tres escenas, incluidas derrota, reintento, retorno al lobby y continuación/fin de campaña. No marcar una misión como funcional solo porque carga su escena.
- [ ] Decidir el requisito de persistencia para la demo. Los perfiles/personajes y parte del estado viven en memoria; si se espera cerrar y volver a abrir el juego conservando progreso, guardado/carga de personaje, equipo, monedas y campaña son bloqueantes. Si la demo es de una sola sesión, declarar explícitamente ese límite.
- [~] Alinear y verificar la localización visible. Las pantallas principales, configuración, campaña, inventario/tienda, Extras y los textos HUD de Gameplay ya usan claves o datos localizados; falta probar en Godot el recorrido completo en Español e Inglés y revisar cualquier etiqueta que aparezca durante esas partidas.
- [x] Presentar el multijugador con su alcance real: LAN/IP con ENet y anfitrión autoritativo para enemigos, oleadas, estado de misión y party; no prometer Steamworks, voz ni reconexión. El flujo online ya no es una sala simulada, pero faltan inventario/objetos y la validación manual de transiciones entre dos equipos.

### Prueba manual de aceptación

1. Importar/ejecutar el proyecto con Godot y confirmar que no hay errores de carga o compilación.
2. Desde el menú principal, iniciar solo, crear/seleccionar un personaje y llegar al lobby sin quedar en una pantalla sin acciones.
3. En el flujo de pruebas actual, seleccionar Bastión, Gharok o Templo y confirmar que se carga su escena y objetivo correctos; no debe depender de abrir `Game.tscn` genérico. Estos tres casos no sustituyen la futura prueba de aceptación de los cuatro niveles goblin del slice.
4. En cada misión, probar movimiento, salto, ataque, defensa/parry, consumible, aliados y HUD; confirmar que jugador y bots que caen al vacío vuelven a la última posición segura y reciben el mismo estado de caída que al llegar a cero de salud, sin volver a caer infinitamente. Interrumpir un rescate haciendo daño al rescatador y comprobar que el progreso se reinicia y debe completarse de nuevo. Verificar que la derrota depende del estado de la party y que la condición de victoria corresponde al objetivo.
5. Probar reintento y retorno al lobby desde el resultado. En Bastión y Gharok, continuar hasta la siguiente misión; en Templo, comprobar que el final de campaña no ofrece una misión inexistente.
6. Cerrar y volver a abrir solo si la demo promete persistencia; comprobar personaje, inventario, monedas, ajustes y progreso según el alcance acordado.

## Próximas tareas

### Herramientas de desarrollo

- [~] Consola de desarrollo al estilo L4D/Vermintide, solo en builds de depuración: overlay con historial, `help`, `clear`, `map/load <mission_id|scene>`, `give <item_id> [cantidad]`, `spawn <raider|brute|blocker|boss|ritual_boss> [cantidad]`, `killall`, `heal`, `status` y `list <maps|items|enemies>`. Las mutaciones de partida se ejecutan solo en el anfitrión o en modo local; `map` reutiliza el flujo de escena autoritativo del anfitrión y `give` avisa de que el inventario aún es local. Implementación inicial en `scenes/Systems/DevConsole.tscn` y `scripts/Systems/DevConsole.gd`, registrada como autoload de depuración. Verificación headless (22/10/2026): el proyecto arranca con el autoload, `help`/`list`/`status`/`give` no lanzan errores y `debug_spawn_enemy()`, `debug_kill_all_enemies()` y `debug_heal_party()` responden en una instancia de `BastionLevel`; falta la prueba visual del overlay y de los comandos en una sesión de dos procesos. Pendiente de añadir autocompletado, `god`, `noclip`, control de oleadas y teleporte. Graphify queda pendiente de regenerar en Windows por el nuevo script/escena/autoload.

### Fase 0: fijar el diseño y estabilizar el prototipo

- [x] Definir `CampaignDefinition` y `MissionDefinition`: una campaña contiene misiones ordenadas; cada misión referencia su escena y datos de presentación/progreso.
- [ ] Implementar las capas separadas `LevelEventDefinition` (encuentro local de misión) y `CampaignTwistDefinition` (modificador global de campaña); no representar eventos de holdout/búsqueda/carrera como giros.
- [x] Registrar Bastión, Gharok y Templo como tres escenas de prueba de mecánicas básicas, con eventos definidos; conservar sus escenas/reglas actuales durante la migración. No confundir este flujo provisional con los cuatro niveles del slice.
- [x] Sustituir la selección/ruta de misión hardcodeada por catálogo y router de campaña; al terminar un nivel, avanzar al siguiente o cerrar la campaña.
- [x] Extraer el HUD de `Game.gd` a un módulo `GameplayHUD.gd` dedicado.
- [x] Extraer IA/fábrica de enemigos de `Game.gd` a `scripts/Gameplay/Enemies/`, manteniendo `Game` como coordinador de spawn y estado.
- [x] Extraer el flujo de objetivos de misión a `MissionFlow.gd`.
- [ ] Cerrar el primer slice como la primera campaña completa: “Rescate en el bosque goblin”, sin giro, con 4 misiones y curva de presión progresiva.
- [ ] Definir el recorrido exacto de la misión 1 a la 4: llegada en carreta, entrada a la cueva, emboscada profunda, evacuación con rescate final.
- [ ] Diseñar y probar el roster de trasgos/goblins de la campaña 1: trasgo común, trasgo guerrero, gran trasgo de élite, trasgo con cuerno, domador que separa jugadores, jinete, animal entrenado cazador y dragón joven tipo Tank. Definir telegráficos, contrajuego, frecuencia y presupuesto de amenaza; el balance sigue abierto.
- [ ] Diseñar patrullas de sigilo invocadas por el Director: grupos mixtos de comunes/élites, rutas y puntos de entrada definidos por nivel, reglas de detección/sospecha, y combate difícil si el grupo es descubierto. Si no hay detección, deben continuar y pasar de largo.
- [ ] Definir y configurar eventos reutilizables de nivel: Crescendo finito (1-2 oleadas), Gauntlet infinito con condición de parada, Scavenge/Search bajo presión y plantilla Climax/Escape.
- [ ] Componer la campaña 1 con eventos/segmentos por misión; puzles, parkour, climax, holdout y gauntlet son segmentos del nivel, no giros. Los “descansos” representan el final del nivel o la transición entre misiones.
- [ ] Crear `CampaignTwistDefinition` separado; dejar la campaña 1 en `none` y preparar giros globales pequeños, como hechizo adicional temporal o punto de talento extra.
- [ ] Implementar el soporte de modos de partida: `arena` (2 equipos de 4) y `versus` (4 jugadores vs equipo especial con roles coordinados). El mismo Director debe poder cambiar de perfil por modo sin duplicar la misión base.
- [ ] Diseñar un `GameModeDefinition` y un `DirectorProfile` que separen objetivo, victoria, composición y “presión adaptativa” de los datos del nivel.
- [ ] Agrupar las pantallas previas al nivel bajo una arquitectura Frontend compartida por solo/multijugador; no duplicar selector, lobby ni ajustes por modo.
- [ ] Cerrar el modelo de ranuras. El código actual define cabeza, cuerpo, brazos, botas, cuatro posiciones internas de armas, cinturón y abalorios; las conversaciones alternan entre ranuras de espalda/cintura, dos armas activas, ranura de arma cuerpo a cuerpo/a distancia y consumibles rápidos. Publicar una única matriz de slots antes de rehacer el inventario.
- [ ] Normalizar los cuatro slots de armadura: cabeza, torso, brazos y piernas. Usar “Piernas”/`legs` como ranura anatómica; botas, grebas y pantalones son tipos de pieza que ocupan ese slot. Migrar el ID actual `boots` de forma compatible; mantener `body` como ID interno legado o acordar `torso` antes de renombrarlo.
- [ ] Cerrar reglas de manos y ocupación: arma de una mano, dos manos e híbrida; decidir si el cambio de modo ocurre dentro de combate y qué slot secundario bloquea.
- [ ] Definir el sistema de mochila y armas: la mochila ocupa el slot de espalda y deja solo el `weapon_slot_2` para armas equipadas; el `weapon_slot_1` solo se usa cuando no hay mochila equipada. El intercambio se realiza apuntando la arma del suelo y confirmando la acción.
- [ ] Definir y balancear coste/regeneración de recursos por habilidad: camino mágico usa maná y camino físico usa energía; mantener el bloqueo de acceso a árboles del otro arquetipo. Acordar presentación del recurso y sus reglas de recuperación.
- [ ] Confirmar modificadores raciales y arquetipo con una tabla única. Mantener fija la última regla de locomoción entre razas.
- [ ] Definir bindings definitivos. Hay referencias históricas a habilidades en `1–4`; `GameState.gd` actualmente las asigna a `R/F/V/X`, mientras `1–4` se usan para slots rápidos.
- [ ] Cerrar los IDs de contenido y migrar el catálogo de objetos desde diccionarios codificados a definiciones de datos, separando definición inmutable de durabilidad/cantidad de cada instancia.
- [ ] Definir `EffectDefinition` y `StatModifier` para buffs/debuffs; empezar con activadores `on_equip` persistente y `on_use` temporal, y especificar duración/stacking antes de crear contenido.
- [ ] Definir estados de combate componibles y compartidos por jugador, aliados y enemigos: acciones/locomoción, efectos temporales, prioridades, acumulación, inmunidad y permisos de acción.
- [ ] Implementar un flujo único `DamageContext`/`DamageResolver` y perfiles de actor para resistencia, poise, masa, inmunidad y reglas de equipo.
- [ ] Definir la matriz de armaduras y daño: ropa común, textil acolchado, cuero, malla y placas; cortante, perforante, contundente y mágico/elemental. Acordar cobertura, mitigación de salud, impacto/stagger, penetración y desgaste sin fijar valores hasta probar el balance.
- [ ] Implementar reacciones físicas y control: stagger, knockback/lanzamiento, fuego, hielo, slow y daño por caída; evitar stun-lock y daño duplicado al aterrizar.
- [ ] Crear un adaptador semántico de animación por rig para impactos, congelación, vuelo, caída y recuperación; fallback cuando una raza/enemigo no tenga un clip específico.
- [ ] Definir `AbilityDefinition`, `AbilityExecutor`, `TalentTreeDefinition` y resultados tipados de talento: desbloquear activa, pasivo, competencia y mejora de habilidad.
- [ ] Crear una muestra jugable de ambos caminos: bola de fuego/slow/hielo y golpe con escudo/punto débil/entrenamiento melee; validar que ambos llaman al mismo resolver de daño/estados.
- [ ] Implementar separación entre habilidad aprendida y habilidad asignada: pasivos automáticos, activas en loadout, coste/cooldown y requisitos de arma/competencia.
- [ ] Verificar que el arquetipo no bloquea equipo: mago puede equipar arco/espada/armadura; físico puede usar un bastón como arma contundente, pero nunca como acceso a hechizos.
- [ ] Migrar una muestra vertical de objetos (arma, túnica/armadura, bastón, escudo, anillo y consumible) al catálogo por recursos antes de convertir el stock completo.
- [ ] Crear los catálogos de apariencia y voces por raza/sexo: 30 IDs de rostro, 15 tonos de piel, 18 perfiles de voz, pelo y opción sin pelo, y las reglas de barba/joyería acordadas.
- [ ] Implementar un ensamblador visual compartido para preview y Gameplay; convertir las selecciones actuales por índice a IDs estables con migración de perfiles.
- [ ] Elegir cámara para la primera versión: seguimiento fijo actual o rotación en pasos de 90 grados y zoom, ambos descritos en `Fundamentos.txt`.
- [ ] Completar la limpieza de `Game.gd` y alinear `docs/PROJECT_STRUCTURE.md` con la implementación real. Retirar de `Game.gd` geometría estática duplicada en escenas.
- [~] Pasada de navegación/foco: las pantallas de menú, campaña, personaje, ajustes y multijugador asignan foco inicial y el tema compartido hace visible el foco; falta comprobar el recorrido completo y el overflow a 1280x720 y otras resoluciones.
- [~] Prueba manual de aceptación del prototipo: además del flujo de misión, comprobar cerrar/reabrir para conservar perfiles, inventarios, compras, selección de dificultad y misión; probar restaurar datos iniciales y verificar que Ajustes se mantienen. Pendiente de ejecución en Godot.

### Fase 1: vertical slice local

- [ ] Completar la primera campaña local de cuatro misiones de principio a fin: preparación/lobby, transición entre misiones, resultado de campaña y retorno al lobby.
- [ ] Validar el ritmo vertical slice de la campaña 1: carretera de llegada, bosque, cueva, emboscada, evacuación y rescate final.
- [~] Guardar la campaña/misión seleccionada y el índice actual; falta registrar misiones completadas y definir reglas explícitas para reanudar o reiniciar.
- [ ] Completar un ciclo de cada misión con inicio, evento, combate, clímax y resultado; asegurar que una misión fallida no avance al siguiente nivel.
- [ ] Validar las condiciones de cada evento: Crescendo termina al limpiar sus oleadas finitas; Gauntlet no termina por tiempo/bajas; Scavenge por completar la recolección; Climax/Escape por embarcar/escapar tras su secuencia de oleadas y amenazas pesadas.
- [ ] Probar los estados en las cuatro misiones y en jugador, aliado y enemigos: golpe pesado, superficie de fuego, hielo/slow, lanzamiento con caída y recuperación; validar que cada actor mantiene su animación y control correctos.
- [ ] Conectar habilidades activas asignadas: coste de maná o recurso físico, cooldown, validación de estados/equipo, ejecución de efectos y feedback. Los bindings existen, pero no hay un sistema de habilidades funcional conectado al combate.
- [~] Implementar y validar el ciclo de caída compartido para el jugador local y bots aliados, incluido el vacío: al cruzar el límite ambos vuelven a su última posición segura y cuentan una caída; primera caída `downed`, segunda `critical`, tercera `dead`. Levantar bots por interacción, rescate de miembros por IA, vendas para curar aliados con clic derecho y orbes curativos para miembros activos. Recibir daño interrumpe el rescate y reinicia su progreso. La misión termina al quedar toda la party incapacitada o muerta, sin distinción entre jugador y bot. Falta validar en Godot, recuperación por hechizo/pergamino o punto de respawn y desgaste/pickups; el traspaso a jugadores humanos en red ya replica salud y estados (ver Fase 2). Definir balance de salud al levantarse y excepciones antes de ampliar el sistema.
- [ ] Probar la matriz acordada con ataques y enemigos representativos: corte contra ropa/malla/placa, punta contra malla/placa, impacto contundente contra armadura, y daño mágico/elemental. Ajustar protección y feedback de combate según resultados.
- [ ] Definir friendly fire, incluidas excepciones por ataque, mitigación y si el daño aliado interrumpe acciones.
- [ ] Añadir progresión completa: fuente de experiencia, condición para subir de nivel, persistencia y gasto de puntos de talento. El modelo tiene `gain_level()`, pero no el ciclo de experiencia ni talentos con efectos.
- [~] Persistir perfiles, oro, inventario/equipo y selección de campaña/dificultad en guardados locales; la pantalla de personajes permite restaurar los datos iniciales conservando Ajustes. Falta validar cierre/reapertura en Godot y definir la persistencia del resultado/completado de misiones.
- [ ] Balancear la economía medieval: fijar precios y pagos modestos usando la conversión establecida; probar el ingreso neto por misión y los gastos en consumibles, equipo y reparación para evitar acumulación excesiva sin convertir el mantenimiento en castigo.
- [ ] Integrar reparación, rotura, reemplazo y economía con esas reglas. Los campos y la tienda son una base, no una progresión económica completa.
- [ ] Convertir al menos una misión en una vertical slice con telegráficos de especiales, pausa de tensión, recompensas y criterios de victoria/derrota definidos.

### Fase 2: cooperativo online

- [~] Primera ruta LAN con ENet: crear/anunciar sala por UDP, descubrir salas en la red local, unirse por dirección IP/puerto, roster/readiness básico y transición coordinada a la escena de misión. El descubrimiento usa UDP `24562` y la partida ENet usa `24561` por defecto; fuera de la LAN se requiere IP pública y redirección del puerto. El arranque de misión y las salidas a lobby/reintento/siguiente nivel son autoridad del anfitrión y se replican a los peers; cerrar el lobby o perder al anfitrión devuelve a los clientes al menú principal. Falta validar manualmente los flujos de transición entre dos equipos.
- [~] Autoridad de enemigos (primera etapa): el anfitrión genera y simula enemigos, oleadas, objetivos y fin de misión; replica a los clientes spawn, posición, salud, muerte y jefe con un ID de red estable. Los clientes no generan enemigos ni ejecutan su IA y sus ataques envían peticiones de daño al anfitrión. La instantánea se envía en formato compacto (un array por enemigo) y dividida en lotes de menos de 1.000 bytes medidos con `var_to_bytes`, para no superar el MTU de ENet; las réplicas solo se podan cuando el lote llega completo. Los handlers de red descartan los paquetes que llegan tarde, cuando el nodo ya no está en el árbol de escena o cuando la sesión se ha cerrado. Verificado en una partida LAN de dos procesos (anfitrión y cliente) con `GharokLevel`: 3 enemigos en el anfitrión y 3 réplicas con IDs coincidentes, sin avisos de MTU ni errores de nodo obsoleto. La salud y los estados de la party, el daño enemigo contra los avatares de los clientes y los bots aliados del anfitrión ya se replican (ver el punto siguiente). Falta sincronizar objetos y recogidas. Comprobación headless (22/10/2026): `--check-only` sin errores en `Game.gd`, `RoomManager.gd`, `GameEnemySystem.gd`, `GameplayHUD.gd` y los scripts de `BastionLevel`, `GharokLevel` y `TempleLevel`; `--headless --path . --quit` carga el proyecto con solo los avisos conocidos de cierre de ObjectDB/recursos.
- [x] Estado autoritativo de la party en red: el anfitrión envía cada 0,1 s la salud, el contador de caídas y los flags `downed`/`critical`/`dead` de su jugador, de sus bots y de los avatares de los clientes, junto con el nombre visible, el color y la posición de los bots, por un canal propio con el mismo troceo por MTU que los enemigos. Los clientes aplican ese estado a su propio jugador (salud y derribo autoritativos) sin ceder el control de movimiento, crean réplicas `NetworkBot_<slot>` de los bots del anfitrión y las podan cuando dejan de existir. Las caídas al vacío, las reanimaciones, las curas con venda y las peticiones de rescate de un cliente viajan como RPC al anfitrión, que sigue siendo la única autoridad del fin de misión. El party HUD reconstruye sus filas cuando cambia la composición y añade `[derribado]`, `[crítico]` y `[muerto]`. Verificado en LAN de dos procesos con `GharokLevel`: el cliente ve al anfitrión y al bot del anfitrión con la misma salud (90→20→0), recibe `downed` y después `dead` sobre su propio jugador, reanima al bot por petición (queda a 31,5/90) y su caída al vacío derriba su avatar en el anfitrión. Falta sincronizar inventario, objetos/recogidas y orbes de salud.
- [ ] Integrar Steamworks para publicar/unirse a lobbies de Steam y conectar peers por P2P, manteniendo LAN/IP como opción independiente.
- [~] En lobby ENet, el anfitrión puede añadir bots desde sus perfiles; cada jugador que se une ocupa primero un slot con bot, se sincroniza su personaje y el bot deja de aparecer en la party. Gameplay crea réplicas visuales de los jugadores y transmite su posición/orientación; la salud, los estados `downed`/`critical`/`dead`, la reanimación y la curación ya se sincronizan con el anfitrión como autoridad (ver Fase 2). Falta el inventario y las interacciones con objetos.
- [~] Completar el prototipo de host autoritativo: desconexión, identidad de peer, selección de personaje y spawn sincronizado. Ya están la validación del emisor en los RPC, la selección de personaje en el lobby, el arranque de misión host-driven y la vuelta al menú al perder al anfitrión; faltan reconexión/late-join y probar desconexiones de clientes a mitad de misión.
- [~] Asignar autoridad: el anfitrión valida IA, spawns de enemigos, oleadas, estado de misión, daño de ataques, salud/estados de party, curas, reanimaciones y caídas; los clientes envían esas peticiones. Los ataques de cliente ya validan emisor, distancia máxima y cadencia, y el anfitrión retransmite su efecto visual; falta una validación exacta por arma y llevar objetos, inventario y recogidas a la autoridad del anfitrión.
- [~] Sincronizar movimiento, animación/estados, cooldowns relevantes, vida y resultados de misión. Ya se replican posición/orientación de jugadores, vida/estados de party (`downed`/`critical`/`dead`), resultado de misión y el efecto visual de los ataques (golpe direccional y proyectil); faltan animaciones de combate completas (parry, estados) y cooldowns. Pendiente de probar la réplica del ataque en dos procesos.
- [ ] Después de validar LAN y Steam P2P, implementar chat de voz de proximidad con transmisión/recepción por jugador, distancia, mute y controles de micrófono.
- [ ] Implementar el flujo simple de mods online: al crear sala, el servidor local carga los mods de gameplay habilitados por el host; el navegador muestra una etiqueta y el detalle lista cuáles alteran las reglas.
- [ ] Implementar ventana de administración de mods en Configuración: listar mods instalados, tipo e impacto, permitir activar/desactivar y usar solo paquetes instalados por el host.
- [ ] Mantener los cosméticos locales sin sincronización y evaluar mods de gameplay ejecutados por el servidor autoritativo.
- [ ] Definir más adelante las alternativas de sincronización: exigir instalación/versiones iguales, validar manifiesto/hash, distribuir scripts o assets a clientes, permitir descargas desde fuentes confiables y decidir qué salas aceptan mods. Son ideas abiertas, no requisitos ya seleccionados.
- [~] Probar latencia, reconexión, abandono del host y estados divergentes antes de añadir más contenido. El abandono del anfitrión ya devuelve al cliente al menú y las instantáneas completas corrigen divergencias; faltan pruebas de latencia, pérdida de paquetes y reconexión.

### Fase 3: profundidad sistémica y contenido

- [ ] Implementar clases de colisión/bodyblock por categoría de enemigo y política para cadáveres de élite.
//qué significa política?? - davithos
- [ ] Añadir desniveles, empujones y caída con reglas de daño recuperable para jugadores; comenzar con geometría manual modular. La elección de TileMap/presets frente a escenas modulares sigue abierta.
- [ ] Añadir IA diferenciada por naturaleza del enemigo: hordas simples, combatientes disciplinados y especiales; telegráficos sonoros fiables antes de ataques peligrosos.
- [ ] Implementar eventos de misión y pequeñas variaciones de ruta sin generación procedural completa.
- [ ] Definir sinergias secretas por especialización, texto narrativo sutil y balance que no vuelva obligatoria una composición.
- [ ] Añadir efectos, animación, audio posicional y feedback visual legible a ataques, bloqueos, daño y rescates.
- [ ] Evaluar modo versus solo después de validar el modelo autoritativo cooperativo.

## Decisiones abiertas y conflictos del archivo histórico

| Tema | Estado de la decisión |
| --- | --- |
| Conteo de stats | La formulación reciente separa vida/recurso de resistencia, poder y agilidad. Algunas partes antiguas llaman a maná y energía dos stats separados; tratarlo como un único concepto con variante hasta cerrar UI/datos. |
| Arquetipos/razas | Dirección vigente: al crear el personaje se elige físico o mágico; esto fija energía o maná y restringe el progreso a los árboles de ese arquetipo. No hay acceso cruzado. Hechizos y técnicas comparten ejecución; el arquetipo no bloquea armas/armaduras: un físico puede blandir un bastón como palo, sin magia. Los talentos conceden técnicas o competencia, no el permiso básico de equipar. El código actual permite físico/mágico y prohíbe enano mágico. Costes y balance todavía deben configurarse. |
| Armas y equipo | Equipamiento universal es el principio; número/nombre de ranuras, armas de dos manos y modos híbridos están sin cerrar. La convención actual define que la mochila ocupa el slot de espalda y deja solo `weapon_slot_2` para armas equipadas, mientras el `weapon_slot_1` se reserva solo si no hay mochila. El intercambio por apuntado se mantiene como flujo principal de recogida/equipo. |
| Multiplayer | El objetivo es cooperativo hasta cuatro con LAN/IP mediante ENet y lobbies/P2P de Steam mediante Steamworks. La primera ruta LAN ya implementa descubrimiento, conexión, roster/readiness y transición compartida de escena. La partida es autoritativa del anfitrión: enemigos, oleadas, estado de misión, salud/estados de party y bots aliados se replican por instantáneas troceadas por debajo del MTU, y los clientes envían peticiones de daño, cura, reanimación y caída. Verificado en LAN local de dos procesos con `GharokLevel`. Faltan inventario, objetos/recogidas, orbes con autoridad, reconexión/late-join, voz de proximidad y Steamworks. |
| Cámara | Seguimiento isométrico existe. Rotación cardinal y zoom aparecen como propuestas, no como función actual ni decisión cerrada. |
| Personalización visual y voz | Cinco rostros por cada raza/sexo (30), cinco tonos de piel por raza (15 paletas), tres voces por raza/sexo (18 perfiles) y reglas de compatibilidad de barba/joyería confirmadas. El número de combinaciones es teórico; no requiere un modelo por combinación. |
| Campañas | Decisión vigente: el primer slice es la campaña local goblin de cuatro niveles “Rescate en el bosque goblin” descrita en `CONTENT_ARCHITECTURE.md`. Bastión, Gharok y Templo son escenas de prueba de mecánicas básicas, con eventos definidos y sin el Director ni la escala de mapa del slice; no cuentan como niveles de esa campaña. La campaña debe ser data-driven; no hay que duplicar `Game.gd` ni ramificar por nombre de escena para cada campaña nueva. |
| Modificadores de objetos | Cada objeto podrá referenciar buffs/debuffs reutilizables. Primera versión propuesta: bonus mientras está equipado y efecto temporal al usar; procs y reglas de acumulación quedan fuera hasta que se diseñen. |
| Mapas | Hay escenas estáticas y objetivos con geometría simple. TileMap/presets, mapas modulares y variación semiprocedural aparecen como alternativas aún no elegidas. |
| Sinergias y eventos | Son metas de diseño, no sistemas ya implementados. |
| HUD | La intención es información parcial; la implementación actual muestra números exactos en algunos valores. Falta fijar qué datos se ocultan o estiman. |

## Regla para mantener el plan útil

Al cerrar una tarea, verificarla en el juego/código y moverla a `[x]` con una evidencia breve (escena, sistema o prueba). Si una decisión cambia, editar primero "Dirección vigente" y la tabla de conflictos; no borrar la conversación histórica. Añadir trabajo nuevo solo si desbloquea la siguiente fase o responde a una decisión explícita. La documentación acompaña al cambio: una tarea no se da por cerrada si el código está hecho pero el roadmap, la estructura o el contenido siguen desactualizados. El mapa de Graphify se regenera solo cuando el cambio altera de forma significativa scripts, escenas o dependencias; los cambios de documentación, textos o ajustes menores no lo requieren.
