## graphify (fork de Godot, aislado)

Before answering architecture or codebase questions, read `graphify-out/GRAPH_REPORT.md` if it exists.
For deep questions, query `graphify-out/graph.json` with `graphify-godot query "..."`, `graphify-godot path "A" "B"` or `graphify-godot explain "X"`.
To rebuild the code graph, run `graphify-godot update . --no-cluster` (active fork 0.9.95+godot1 in `C:\Users\Davithos\graphify-godot-v095`; `graphify-godot-v050` is the rollback). Use `graphify-godot` for this project's graph, including docs, papers or images when a semantic rebuild is needed; do not invoke the normal global graphify skill here. Never install the fork in the global Python; see the Graphify section of `AGENTS.md`. Do not run `graphify-godot install`: the global `.claude`/`.copilot` skills belong to the normal graphify install. If `cluster-only` refuses to overwrite because docs nodes would be lost, do not force it.

## Documentation

Documentation is part of the task, not an optional extra. When you finish or start work, update the files listed in the "Documentación" section of `AGENTS.md`: `docs/DEVELOPMENT_ROADMAP.md`, `docs/PROJECT_STRUCTURE.md`, `docs/CONTENT_ARCHITECTURE.md`, `translations/ui.csv`, and the Graphify map when dependencies change.
