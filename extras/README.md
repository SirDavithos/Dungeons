# Extras del juego

Esta carpeta está pensada para guardar contenido desbloqueable:

- music/: música y temas del juego
- lore/: textos, historias y documentos de trasfondo
- gallery/: imágenes, capturas y videos
- catalog/catalog.json: metadatos, origen y condición de desbloqueo de cada entrada

`scripts/Systems/Extras/ExtrasCatalog.gd` valida y carga el catálogo. Usa IDs estables y rutas `res://` en `source_path`; déjalo vacío mientras el asset aún no exista. Los archivos de cada tipo siguen siendo accesibles en estas carpetas.

`GameState` guarda los IDs desbloqueados por categoría en `user://extras_unlocked.cfg`, fuera de los archivos del juego. El guardado actual es global a la instalación porque los perfiles de personaje todavía no persisten. `AudioManager` desbloquea una pista al reproducir por primera vez la ruta asociada en el catálogo. Los eventos para conceder páginas de lore y piezas de galería deben llamar `GameState.unlock_extra(category, id)`; conectar esos hallazgos del mundo sigue pendiente.
