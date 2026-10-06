# Hoja de ruta de desarrollo

Esta hoja convierte las conversaciones archivadas en `Fundamentos.txt` en trabajo verificable. No presupone que cada propuesta o resumen generado durante esas conversaciones se haya decidido o implementado.

## Cómo leerla

- `[x]` Implementado y comprobable en el prototipo actual; no significa terminado para producción.
- `[~]` Existe una primera versión, pero falta integración, validación o pulido.
- `[ ]` Pendiente.
- `[?]` Requiere una decisión de diseño antes de implementarse.

`Fundamentos.txt` es el archivo histórico de ideas y conversaciones, no una especificación normativa. En caso de contradicción, usar la decisión más reciente expresada directamente por el usuario y comprobar el estado real en el código. Las recomendaciones redactadas por asistentes no se consideran compromisos por sí solas.

## Dirección vigente

- Juego 3D medieval dark fantasy de baja fantasía, vista isométrica y cooperativo objetivo de hasta cuatro jugadores. El equipo, la ropa, las criaturas y los entornos mantienen una base grounded con estilización ligera.
- Combate en tiempo real centrado en posición, dirección del ataque, defensa, cooperación y entorno. La identidad es táctica, no una carrera por inflar estadísticas.
- Razas actuales: humano, elfo y enano. Arquetipos actuales: físico y mágico; el enano no puede elegir mágico.
- Los cinco valores mostrados como base son vida, recurso (maná o energía según arquetipo), resistencia, poder y agilidad. El recurso es una categoría con dos variantes, no dos atributos funcionales simultáneos.
- El arquetipo elegido al crear el personaje fija el recurso (maná para mágico, energía para físico) y los árboles de talentos disponibles; no se puede acceder al árbol del otro arquetipo.
- La personalización definida incluye cinco rostros por cada una de las seis combinaciones de raza/sexo (30), cinco tonos de piel por raza (15) y tres voces por combinación raza/sexo (18); pelo, barba y joyería se filtran según compatibilidad.
- La raza cambia sus valores base, pero no debe cambiar velocidad, salto ni colisión. La escala visual racial es independiente.
- Dirección de siluetas: elfos altos, delgados y de rasgos afilados; enanos bajos, compactos y con barba en hombres y mujeres; humanos con proporciones y rasgos humanos naturales.
- Progresión propuesta: máximo nivel 10; subir nivel concede puntos de talento, no aumentos automáticos de atributos. El árbol actual es solo un placeholder.
- Dirección económica: oro escaso y valioso, con pagos moderados y gastos que compiten entre consumibles, equipo nuevo y reparación. La conversión es `1 oro = 12 platas = 960 cobres`, con normalización automática; una armadura puede servir como referencia de escala entre 1 y 30 oros según su calidad. Los precios y pagos finales quedan sujetos a pruebas para evitar acumulación e inflación.
- Equipo libre de restricciones raciales/de arquetipo salvo reglas físicas del objeto (por ejemplo, manos y ranuras), todavía por cerrar.

## Estado actual comprobado

### Base funcional

- [x] Menú principal, rutas de selección de personaje, campaña, lobby, ajustes, extras y pantallas multijugador. Son pantallas de prototipo; la lista de salas no equivale a red online.
- [x] Creación de personaje con nombre, sexo, raza, arquetipo, selector placeholder de árbol y opciones de apariencia; perfiles en cuatro slots durante la sesión.
- [x] Datos iniciales de raza y arquetipo, recursos máximos, tres atributos funcionales, nivel máximo 10 y puntos de talento en `CharacterData.gd`.
- [x] Escenas de misión para Bastión, Gharok y Templo, con oleadas y reglas específicas.
- [x] Bucle local de movimiento/salto, ataque básico, defensa/parry, IA elemental de enemigos y aliados, salud y fin de misión.
- [x] Base de inventario/equipo y tienda: catálogo acotado, compra, peso, daño, velocidad de ataque, resistencia, durabilidad y consumibles.
- [x] Ajustes de gráficos, audio y controles; hay opciones de resolución y modo de ventana en la pantalla gráfica.
- [x] Arquitectura de campaña data-driven con `CampaignDefinition`, `MissionDefinition`, `CampaignCatalog.gd` y `CampaignRouter.gd` activos.
- [x] Extracción del HUD de partida a `GameplayHUD.gd` con paneles de misión, party HUD y quick inventory.
- [x] Extracción de spawns, IA y comportamientos de enemigo a `GameEnemySystem.gd`.
- [x] Extracción del flujo de objetivos a `MissionFlow.gd`.
- [x] El cubo de arma visual (`WeaponColorCube`) se recrea en jugador y enemigos para que no desaparezca durante la actualización de materiales.
- [~] Cartera de oro/plata/cobre conectada a `CurrencySystem.gd`, `CharacterData`, compras de tienda y visualización de UI; los precios de catálogo aún se expresan en oro entero. Faltan persistencia de perfiles, recompensas de misión, precios directos en plata/cobre y balance final.

### En curso o por verificar

- [~] Revisión final de `Game.gd`: sigue coordinando la sesión y todavía mantiene parte de la geometría/runtime, pero la lógica más específica ya está delegada a los módulos del dominio.
- [~] Afinar la interfaz: validar navegación por teclado/flechas, foco visible, colores coherentes con los menús y que ningún panel/HUD salga del viewport en las resoluciones soportadas.
- [~] Presentación de vida parcial: ahora se muestran valores numéricos exactos de vida/oleada junto a barras. La intención documentada es comunicar una estimación, por lo que falta acordar y aplicar el nivel de precisión.
- [~] Confirmar que la velocidad, el salto y la colisión son idénticos entre razas en todas las escenas; solo la malla puede escalarse.
- [~] Validar la orientación del cubo de arma y el feedback de cooldown en todos los tipos de enemigo y jefe durante una misión de prueba real.
- [~] Primera versión de armas a distancia y loadouts: Aelrin (bastón/espada corta), Darian (arco/mandoble) y Thorgrim (hacha/escudo + hacha). Los bots usan arco/foco desde distancia, gastan su recurso y mantienen el leash. Validar los tres perfiles en partida; recarga, regeneración de maná, animaciones y balance siguen pendientes.
- [~] IA aliada con persecución limitada: combate dentro del radio del jugador y vuelve a formación al alejarse; probar varios bots, enemigos/jefes y geometría, incluido mantener alcance de disparo sin entrar en melee.
- [~] Menú de pausa en Gameplay: Escape congela la partida y permite continuar, reintentar o volver al lobby. Probar foco/navegación por teclado, clics con el árbol pausado y que no interfiera con los paneles de resultado.
- [~] Visuales de equipo y consumibles con primitivas adjuntas al actor y refresco por `inventory_changed`: probar slots de casco/pechera/brazos/piernas, armas/escudo, vendas y pociones en personajes de distinta escala racial; revisar solapamientos y colores de efectos.
- [~] Barra de progreso para acciones mantenidas: vendajes, levantar bots caídos e interactuables del grupo `hold_interactables`. Probar cancelación al soltar/moverse y que la barra desaparezca al completar o abrir el panel de resultado. La caída/captura del jugador sigue pendiente.
- [~] Definir la mecánica de armas con mochila: un `back_slot` de mochila ocupa el slot de espalda, el `weapon_slot_2` es el arma activa y el intercambio por apuntado reemplaza la arma equipada si el slot lo permite.
- [~] Base de localización implementada para Español (`es`) e Inglés (`en`): selector en Configuración, `LocalizationManager`, `TranslationServer`, catálogo `translations/ui.csv` y persistencia del locale. Migrar progresivamente el resto de textos visibles a claves `tr()`.
- [ ] Diseñar y documentar el sistema de Extras desbloqueables: lore por pergaminos/libros, galería por rollos de pintura o cofres, y música que se revela cuando aparece en la zona o misión.
- [ ] Definir la estructura de contenido de Extras en `extras/` y el catálogo de desbloqueo persistido en `GameState`/`ExtrasUnlockManager`, manteniendo los archivos físicos accesibles sin ocultarlos del directorio del juego.
- [ ] Definir los perfiles de dificultad `easy`, `normal`, `hard`, `expert` como un `DifficultyDefinition` aplicado por `GameDirector` a salud, daño, presión, spawn y recompensa.
- [ ] Implementar la base del menú de Extras para mostrar contenido desbloqueado y dejar bloqueados los elementos aún no descubiertos.

## Estabilización de la demo

Resolver y validar esta lista antes de presentar el flujo de campaña como funcional. Es una auditoría estática del estado actual del workspace; no se pudo confirmar el comportamiento en ejecución. No mezclar estos bloqueos con metas futuras como online, mods o la campaña completa de cuatro misiones.

### P0: bloqueos confirmados

- [ ] Corregir los errores de compilación de Templo en `scripts/Gameplay/TempleLevel.gd`: `_spawn_initial_guardians()` referencia `enemy_health_bar`, y la aparición del jefe referencia `game_visuals`; ninguno está declarado en el script actual. Criterio: Godot importa el proyecto y se puede abrir/iniciar Templo sin errores de script.
- [ ] Restaurar una única entrada de campaña y usar `CampaignRouter`. Actualmente `start_campaign()` no se llama desde el flujo de scripts, `GameState.active_campaign_id` queda vacío y el índice en `-1`; por eso `has_next_mission()` no habilita “Siguiente nivel”. `MissionsBoard` y `Lobby` seleccionan/lanzan escenas directamente, sin inicializar la campaña. Criterio: seleccionar misión inicia una campaña válida, terminar una misión carga la siguiente definida en `resources/campaigns/last_bastion.tres` y la última termina sin intentar avanzar.
- [ ] Reparar o retirar del flujo de demo la ruta duplicada de `LevelSelection`. Sus botones de capítulo solo imprimen mensajes; “Jugar” abre `scenes/Gameplay/Game.tscn` en vez de la escena asociada a la misión seleccionada. El `Game` genérico no ejecuta la oleada propia de `BastionLevel`. Criterio: cada capítulo inicia su `MissionDefinition.scene`, conserva su ID/nombre y muestra los enemigos/objetivos de esa misión.
- [ ] Definir el alcance de campaña de esta demo y hacerlo consistente en menús y documentación. El recurso activo `last_bastion.tres` contiene tres niveles (Bastión, Gharok y Templo), mientras la descripción del vertical slice habla de cuatro. Para la demo actual, usar los tres recursos/escenas existentes; no mostrar ni prometer una cuarta misión hasta que tenga contenido jugable.

### P1: cierre del recorrido principal

- [ ] Ejecutar una pasada de diagnósticos GDScript y limpiar los problemas reportados además de los bloqueos de Templo: `SHADOWED_VARIABLE` en `scripts/Gameplay/Game.gd` y variables sin uso en `scripts/Menu/Extras.gd` y `scripts/Systems/Shop.gd`. Confirmar si la configuración del proyecto convierte warnings en errores; no dar por limpia la compilación hasta volver a consultar diagnósticos.
- [ ] Verificar la condición de victoria por tiempo en `Game._check_mission_end()`. El límite global de 60 segundos puede declarar victoria sin terminar las oleadas en las misiones que usan la ruta estándar; acordar si es una regla intencional de supervivencia o quitarla del flujo de campaña. Criterio: ninguna misión de campaña muestra victoria antes de cumplir su objetivo.
- [ ] Completar la prueba manual de aceptación de abajo en las tres escenas, incluidas derrota, reintento, retorno al lobby y continuación/fin de campaña. No marcar una misión como funcional solo porque carga su escena.
- [ ] Decidir el requisito de persistencia para la demo. Los perfiles/personajes y parte del estado viven en memoria; si se espera cerrar y volver a abrir el juego conservando progreso, guardado/carga de personaje, equipo, monedas y campaña son bloqueantes. Si la demo es de una sola sesión, declarar explícitamente ese límite.
- [ ] Alinear la localización con lo que se mostrará. El menú principal y Ajustes usan `translations/ui.csv`, pero muchas pantallas y textos de Gameplay siguen escritos directamente en español. Criterio: o se presenta solo en español, o se completa y prueba el recorrido visible en ambos idiomas.
- [ ] Presentar el multijugador como sala local simulada, no como juego online. El transporte, autoridad de host, sincronización y reconexión siguen pendientes y no forman parte de la demo cooperativa online.

### Prueba manual de aceptación

1. Importar/ejecutar el proyecto con Godot y confirmar que no hay errores de carga o compilación.
2. Desde el menú principal, iniciar solo, crear/seleccionar un personaje y llegar al lobby sin quedar en una pantalla sin acciones.
3. Seleccionar cada misión disponible y confirmar que se carga la escena y el objetivo correctos; no debe depender de abrir `Game.tscn` genérico.
4. En cada misión, probar movimiento, salto, ataque, defensa/parry, consumible, aliados y HUD; verificar que la condición de victoria/derrota corresponde al objetivo y no a un temporizador accidental.
5. Probar reintento y retorno al lobby desde el resultado. En Bastión y Gharok, continuar hasta la siguiente misión; en Templo, comprobar que el final de campaña no ofrece una misión inexistente.
6. Cerrar y volver a abrir solo si la demo promete persistencia; comprobar personaje, inventario, monedas, ajustes y progreso según el alcance acordado.

## Próximas tareas

### Fase 0: fijar el diseño y estabilizar el prototipo

- [x] Definir `CampaignDefinition` y `MissionDefinition`: una campaña contiene misiones ordenadas; cada misión referencia su escena y datos de presentación/progreso.
- [ ] Implementar las capas separadas `LevelEventDefinition` (encuentro local de misión) y `CampaignTwistDefinition` (modificador global de campaña); no representar eventos de holdout/búsqueda/carrera como giros.
- [x] Registrar Bastión, Gharok y Templo como los tres niveles de pruebas, con orden y transición definidos; conservar sus escenas/reglas actuales durante la migración.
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
- [ ] Hacer una pasada de navegación/foco/overflow de UI a 1280x720 y otras resoluciones soportadas, con una lista de escenas comprobada.
- [ ] Definir una prueba manual de aceptación del prototipo: crear/seleccionar personaje, iniciar cada misión, moverse, atacar, defender, usar consumible, finalizar/reintentar y volver al lobby.

### Fase 1: vertical slice local

- [ ] Completar la primera campaña local de cuatro misiones de principio a fin: preparación/lobby, transición entre misiones, resultado de campaña y retorno al lobby.
- [ ] Validar el ritmo vertical slice de la campaña 1: carretera de llegada, bosque, cueva, emboscada, evacuación y rescate final.
- [ ] Guardar progreso de campaña (misiones completadas y nivel actual) y permitir reanudar o reiniciar con reglas explícitas.
- [ ] Completar un ciclo de cada misión con inicio, evento, combate, clímax y resultado; asegurar que una misión fallida no avance al siguiente nivel.
- [ ] Validar las condiciones de cada evento: Crescendo termina al limpiar sus oleadas finitas; Gauntlet no termina por tiempo/bajas; Scavenge por completar la recolección; Climax/Escape por embarcar/escapar tras su secuencia de oleadas y amenazas pesadas.
- [ ] Probar los estados en las cuatro misiones y en jugador, aliado y enemigos: golpe pesado, superficie de fuego, hielo/slow, lanzamiento con caída y recuperación; validar que cada actor mantiene su animación y control correctos.
- [ ] Conectar habilidades activas asignadas: coste de maná o recurso físico, cooldown, validación de estados/equipo, ejecución de efectos y feedback. Los bindings existen, pero no hay un sistema de habilidades funcional conectado al combate.
- [ ] Implementar el ciclo de caída y captura descrito en `CONTENT_ARCHITECTURE.md`: primera caída `downed`, segunda `critical`, tercera `dead`; rescate por aliado, recuperación por hechizo/pergamino o punto de respawn; desgaste de equipo y caída/recogida de consumibles. Definir antes el balance de usos, salud al levantarse y excepciones a la muerte definitiva; exponer al rescatador a interrupciones.
- [ ] Probar la matriz acordada con ataques y enemigos representativos: corte contra ropa/malla/placa, punta contra malla/placa, impacto contundente contra armadura, y daño mágico/elemental. Ajustar protección y feedback de combate según resultados.
- [ ] Definir friendly fire, incluidas excepciones por ataque, mitigación y si el daño aliado interrumpe acciones.
- [ ] Añadir progresión completa: fuente de experiencia, condición para subir de nivel, persistencia y gasto de puntos de talento. El modelo tiene `gain_level()`, pero no el ciclo de experiencia ni talentos con efectos.
- [ ] Definir persistencia para perfiles, oro, equipo y preferencias; hoy los personajes del `CharacterManager` están en memoria y se siembran al inicio.
- [ ] Balancear la economía medieval: fijar precios y pagos modestos usando la conversión establecida; probar el ingreso neto por misión y los gastos en consumibles, equipo y reparación para evitar acumulación excesiva sin convertir el mantenimiento en castigo.
- [ ] Integrar reparación, rotura, reemplazo y economía con esas reglas. Los campos y la tienda son una base, no una progresión económica completa.
- [ ] Convertir al menos una misión en una vertical slice con telegráficos de especiales, pausa de tensión, recompensas y criterios de victoria/derrota definidos.

### Fase 2: cooperativo online

- [ ] Sustituir `RoomManager` local/mock por una decisión de transporte y arquitectura de red.
- [ ] Prototipar host autoritativo: crear/unirse, desconexión, identidad de peer, selección de personaje y spawn sincronizado.
- [ ] Asignar autoridad: el host valida daño, IA, spawns, objetos, inventario y estados; los clientes envían intención/input.
- [ ] Sincronizar movimiento, animación/estados, cooldowns relevantes, vida y resultados de misión.
- [ ] Implementar el flujo simple de mods online: al crear sala, el servidor local carga los mods de gameplay habilitados por el host; el navegador muestra una etiqueta y el detalle lista cuáles alteran las reglas.
- [ ] Implementar ventana de administración de mods en Configuración: listar mods instalados, tipo e impacto, permitir activar/desactivar y usar solo paquetes instalados por el host.
- [ ] Mantener los cosméticos locales sin sincronización y evaluar mods de gameplay ejecutados por el servidor autoritativo.
- [ ] Definir más adelante las alternativas de sincronización: exigir instalación/versiones iguales, validar manifiesto/hash, distribuir scripts o assets a clientes, permitir descargas desde fuentes confiables y decidir qué salas aceptan mods. Son ideas abiertas, no requisitos ya seleccionados.
- [ ] Probar latencia, reconexión, abandono del host y estados divergentes antes de añadir más contenido.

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
| Multiplayer | El objetivo es cooperativo hasta cuatro, idealmente con red desde temprano. El código actual solo tiene salas locales simuladas; no describirlo como online funcional. |
| Cámara | Seguimiento isométrico existe. Rotación cardinal y zoom aparecen como propuestas, no como función actual ni decisión cerrada. |
| Personalización visual y voz | Cinco rostros por cada raza/sexo (30), cinco tonos de piel por raza (15 paletas), tres voces por raza/sexo (18 perfiles) y reglas de compatibilidad de barba/joyería confirmadas. El número de combinaciones es teórico; no requiere un modelo por combinación. |
| Campañas | El primer slice se fija como una campaña de tres niveles (Bastión, Gharok, Templo). La campaña debe ser data-driven; no hay que duplicar `Game.gd` ni ramificar por nombre de escena para cada campaña nueva. |
| Modificadores de objetos | Cada objeto podrá referenciar buffs/debuffs reutilizables. Primera versión propuesta: bonus mientras está equipado y efecto temporal al usar; procs y reglas de acumulación quedan fuera hasta que se diseñen. |
| Mapas | Hay escenas estáticas y objetivos con geometría simple. TileMap/presets, mapas modulares y variación semiprocedural aparecen como alternativas aún no elegidas. |
| Sinergias y eventos | Son metas de diseño, no sistemas ya implementados. |
| HUD | La intención es información parcial; la implementación actual muestra números exactos en algunos valores. Falta fijar qué datos se ocultan o estiman. |

## Regla para mantener el plan útil

Al cerrar una tarea, verificarla en el juego/código y moverla a `[x]` con una evidencia breve (escena, sistema o prueba). Si una decisión cambia, editar primero "Dirección vigente" y la tabla de conflictos; no borrar la conversación histórica. Añadir trabajo nuevo solo si desbloquea la siguiente fase o responde a una decisión explícita.
