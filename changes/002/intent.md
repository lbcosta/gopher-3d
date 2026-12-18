# Change 002

Implement the rest of issue #48 (Casal, Filhote e Herança) on top of change 001, which already added `Gopher.mate`, `Gopher.parent_ids`, `Gopher.child_ids` and `Colony.name_of(id)`.

Source of truth: rules REP-01 to REP-10, SOC-11, CMP-03, CMP-06, CMP-09, SIM-08/SIM-09 (item 4 of the Tick), GOP-01 and GOP-32 as written in `docs/spec/` (mainly `docs/spec/reproducao.md`). Read them; do not change them. Create every `Family` parameter with the values in the "Parâmetros" section of `docs/spec/reproducao.md`, because a test checks the whole table.

Expected interface:
- `src/sim/family.gd`: `class_name Family extends RefCounted`, reachable as `Colony.family`, with the constants and:
  - `var couples: Array[Couple]` (`src/sim/couple.gd`: both ids and the Tick of the last Filhote; never stores Gopher objects)
  - `func can_pair(a: Gopher, b: Gopher) -> bool` (REP-01 without the Conversa, plus REP-02), `func pair(a: Gopher, b: Gopher) -> void`
  - `func can_breed(couple: Couple) -> bool`, `func couple_of(gopher: Gopher) -> Couple` (or `null`)
  - `func make_child(a: Gopher, b: Gopher) -> Gopher`: builds the Filhote with Herança, without adding it to the Colony
  - `func update() -> void`: item 4 of the Tick. The Casal forms in the same Tick the Conversa ends.
- Keep `Gopher.mate`, `parent_ids` and `child_ids` updated by pairing, breaking a Casal and birth.
- `Mind.Intent` becomes `{ LEAVE, EAT, TALK, SEEK_MATE, WANDER }`. Touching is a gap between the Raios of at most one Passo, as in the Conversa; whoever reaches the partner waits touching until item 4 of the Tick.
- The Filhote's place is drawn around the midpoint between the parents, within 4 cm of it, overlapping no Gopher or Planta, with the full adult collision Raio inside the Chão.
- `Event.Type` gains `COUPLE` ("Ana e Beto formaram um Casal") and `BIRTH` ("Ana e Beto tiveram Caio") at the end of the enum. One Event, delivered to the Linha do tempo of everyone involved, and a single Log line. In `Event`, add `var others: Array[Dictionary]` with `{"id", "name"}` for each one involved besides the main one. `Texts.event_bbcode` links every name.

Tests: create `tests/test_family.gd` and extend existing suites where a rule lives, one test per rule ID with the rule ID in a comment above it, fixed seeds, following `AGENTS.md`. All existing suites must keep passing.

Files: you may create or change `src/sim/*.gd`, `src/ui/texts.gd` and `tests/**`. Do not change `docs/**`, `data/**`, `GLOSSARY.md`, `AGENTS.md`, `CLAUDE.md`, `.claude/**`, `.github/**`, `addons/**`, `project.godot`, `tools/**`, `scenes/**`, `src/view/**`, `kit/**` or `*.toml`.

Out of scope: the Painel (issue 49), the Toca, population calibration (issue 50), and any UI outside `src/ui/texts.gd`.
