# Hoja de ruta de desarrollo

Esta hoja convierte las conversaciones archivadas en `Fundamentos.txt` en trabajo verificable. No presupone que cada propuesta o resumen generado durante esas conversaciones se haya decidido o implementado.

## Cómo leerla

- `[x]` Implementado y comprobable en el prototipo actual; no significa terminado para producción.
- `[~]` Existe una primera versión, pero falta integración, validación o pulido.
- `[ ]` Pendiente.
- `[?]` Requiere una decisión de diseño antes de implementarse.

`Fundamentos.txt` es el archivo histórico de ideas y conversaciones, no una especificación normativa. En caso de contradicción, usar la decisión más reciente expresada directamente por el usuario y comprobar el estado real en el código. Las recomendaciones redactadas por asistentes no se consideran compromisos por sí solas.

## Dirección vigente

- Juego 3D medieval low/dark fantasy, vista isométrica y cooperativo objetivo de hasta cuatro jugadores.
- Combate en tiempo real centrado en posición, dirección del ataque, defensa, cooperación y entorno. La identidad es táctica, no una carrera por inflar estadísticas.
- Razas actuales: humano, elfo y enano. Arquetipos actuales: físico y mágico; el enano no puede elegir mágico.
- Los cinco valores mostrados como base son vida, recurso (maná o energía según arquetipo), resistencia, poder y agilidad. El recurso es una categoría con dos variantes, no dos atributos funcionales simultáneos.
- La personalización definida incluye cinco rostros por cada una de las seis combinaciones de raza/sexo (30), cinco tonos de piel por raza (15) y tres voces por combinación raza/sexo (18); pelo, barba y joyería se filtran según compatibilidad.
- La raza cambia sus valores base, pero no debe cambiar velocidad, salto ni colisión. La escala visual racial es independiente.
- Progresión propuesta: máximo nivel 10; subir nivel concede puntos de talento, no aumentos automáticos de atributos. El árbol actual es solo un placeholder.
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

### En curso o por verificar

- [~] Revisión final de `Game.gd`: sigue coordinando la sesión y todavía mantiene parte de la geometría/runtime, pero la lógica más específica ya está delegada a los módulos del dominio.
- [~] Afinar la interfaz: validar navegación por teclado/flechas, foco visible, colores coherentes con los menús y que ningún panel/HUD salga del viewport en las resoluciones soportadas.
- [~] Presentación de vida parcial: ahora se muestran valores numéricos exactos de vida/oleada junto a barras. La intención documentada es comunicar una estimación, por lo que falta acordar y aplicar el nivel de precisión.
- [~] Confirmar que la velocidad, el salto y la colisión son idénticos entre razas en todas las escenas; solo la malla puede escalarse.
- [~] Validar la orientación del cubo de arma y el feedback de cooldown en todos los tipos de enemigo y jefe durante una misión de prueba real.

## Próximas tareas

### Fase 0: fijar el diseño y estabilizar el prototipo

- [x] Definir `CampaignDefinition` y `MissionDefinition`: una campaña contiene misiones ordenadas; cada misión referencia su escena y datos de presentación/progreso.
- [x] Registrar Bastión, Gharok y Templo como los tres niveles de la primera campaña, con orden y transición definidos; conservar sus escenas/reglas actuales durante la migración.
- [x] Sustituir la selección/ruta de misión hardcodeada por catálogo y router de campaña; al terminar un nivel, avanzar al siguiente o cerrar la campaña.
- [x] Extraer el HUD de `Game.gd` a un módulo `GameplayHUD.gd` dedicado.
- [x] Extraer IA/fábrica de enemigos de `Game.gd` a `scripts/Gameplay/Enemies/`, manteniendo `Game` como coordinador de spawn y estado.
- [x] Extraer el flujo de objetivos de misión a `MissionFlow.gd`.
- [ ] Agrupar las pantallas previas al nivel bajo una arquitectura Frontend compartida por solo/multijugador; no duplicar selector, lobby ni ajustes por modo.
- [ ] Cerrar el modelo de ranuras. El código actual define cabeza, cuerpo, brazos, botas, cuatro posiciones internas de armas, cinturón y abalorios; las conversaciones alternan entre ranuras de espalda/cintura, dos armas activas, ranura de arma cuerpo a cuerpo/a distancia y consumibles rápidos. Publicar una única matriz de slots antes de rehacer el inventario.
- [ ] Normalizar los cuatro slots de armadura: cabeza, torso, brazos y piernas. Usar “Piernas”/`legs` como ranura anatómica; botas, grebas y pantalones son tipos de pieza que ocupan ese slot. Migrar el ID actual `boots` de forma compatible; mantener `body` como ID interno legado o acordar `torso` antes de renombrarlo.
- [ ] Cerrar reglas de manos y ocupación: arma de una mano, dos manos e híbrida; decidir si el cambio de modo ocurre dentro de combate y qué slot secundario bloquea.
- [ ] Cerrar el recurso por arquetipo: decidir si el personaje solo usa maná o energía, cómo se presenta el recurso alterno y si las habilidades físicas/mágicas cruzadas pueden consumirlo.
- [ ] Confirmar modificadores raciales y arquetipo con una tabla única. Mantener fija la última regla de locomoción entre razas.
- [ ] Definir bindings definitivos. Hay referencias históricas a habilidades en `1–4`; `GameState.gd` actualmente las asigna a `R/F/V/X`, mientras `1–4` se usan para slots rápidos.
- [ ] Cerrar los IDs de contenido y migrar el catálogo de objetos desde diccionarios codificados a definiciones de datos, separando definición inmutable de durabilidad/cantidad de cada instancia.
- [ ] Definir `EffectDefinition` y `StatModifier` para buffs/debuffs; empezar con activadores `on_equip` persistente y `on_use` temporal, y especificar duración/stacking antes de crear contenido.
- [ ] Migrar una muestra vertical de objetos (arma, túnica/armadura, bastón, escudo, anillo y consumible) al catálogo por recursos antes de convertir el stock completo.
- [ ] Crear los catálogos de apariencia y voces por raza/sexo: 30 IDs de rostro, 15 tonos de piel, 18 perfiles de voz, pelo y opción sin pelo, y las reglas de barba/joyería acordadas.
- [ ] Implementar un ensamblador visual compartido para preview y Gameplay; convertir las selecciones actuales por índice a IDs estables con migración de perfiles.
- [ ] Elegir cámara para la primera versión: seguimiento fijo actual o rotación en pasos de 90 grados y zoom, ambos descritos en `Fundamentos.txt`.
- [ ] Completar la limpieza de `Game.gd` y alinear `docs/PROJECT_STRUCTURE.md` con la implementación real. Retirar de `Game.gd` geometría estática duplicada en escenas.
- [ ] Hacer una pasada de navegación/foco/overflow de UI a 1280x720 y otras resoluciones soportadas, con una lista de escenas comprobada.
- [ ] Definir una prueba manual de aceptación del prototipo: crear/seleccionar personaje, iniciar cada misión, moverse, atacar, defender, usar consumible, finalizar/reintentar y volver al lobby.

### Fase 1: vertical slice local

- [ ] Completar una campaña local de tres niveles de principio a fin: preparación/lobby, transición entre misiones, resultado de campaña y retorno al lobby.
- [ ] Guardar progreso de campaña (misiones completadas y nivel actual) y permitir reanudar o reiniciar con reglas explícitas.
- [ ] Completar un ciclo de cada misión con inicio, evento, combate, clímax y resultado; asegurar que una misión fallida no avance al siguiente nivel.
- [ ] Conectar habilidades 1–4: carga de recursos, cooldown, validación de estado, aplicación de efecto y feedback. Los bindings existen, pero no hay un sistema de habilidades funcional conectado al combate.
- [ ] Implementar estados de caída y rescate cooperativo: dos caídas antes de morir, aliado derribado vulnerable y rescatador expuesto durante la reanimación.
- [ ] Definir efectos del daño por tipo (cortante, contundente, perforante y mágico/elemental) y resistencias de armadura; probarlos en armas y enemigos concretos.
- [ ] Definir friendly fire, incluidas excepciones por ataque, mitigación y si el daño aliado interrumpe acciones.
- [ ] Añadir progresión completa: fuente de experiencia, condición para subir de nivel, persistencia y gasto de puntos de talento. El modelo tiene `gain_level()`, pero no el ciclo de experiencia ni talentos con efectos.
- [ ] Definir persistencia para perfiles, oro, equipo y preferencias; hoy los personajes del `CharacterManager` están en memoria y se siembran al inicio.
- [ ] Integrar reparación, rotura, reemplazo y economía con reglas acordadas. Los campos y la tienda son una base, no una progresión económica completa.
- [ ] Convertir al menos una misión en una vertical slice con telegráficos de especiales, pausa de tensión, recompensas y criterios de victoria/derrota definidos.

### Fase 2: cooperativo online

- [ ] Sustituir `RoomManager` local/mock por una decisión de transporte y arquitectura de red.
- [ ] Prototipar host autoritativo: crear/unirse, desconexión, identidad de peer, selección de personaje y spawn sincronizado.
- [ ] Asignar autoridad: el host valida daño, IA, spawns, objetos, inventario y estados; los clientes envían intención/input.
- [ ] Sincronizar movimiento, animación/estados, cooldowns relevantes, vida y resultados de misión.
- [ ] Probar latencia, reconexión, abandono del host y estados divergentes antes de añadir más contenido.

### Fase 3: profundidad sistémica y contenido

- [ ] Implementar clases de colisión/bodyblock por categoría de enemigo y política para cadáveres de élite.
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
| Arquetipos/razas | El código actual permite físico/mágico y prohíbe enano mágico. Propuestas más antiguas alternan entre roles, especializaciones y acceso libre; conservar la regla implementada salvo decisión explícita nueva. |
| Armas y equipo | Equipamiento universal es el principio; número/nombre de ranuras, armas de dos manos y modos híbridos están sin cerrar. |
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
