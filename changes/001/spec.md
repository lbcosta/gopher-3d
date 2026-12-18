## Goal

Give each Gopher ID-based family links and let a Colony resolve names after death or departure, so future family displays can identify former members (issue #48, REP-11 and GOP-05). History means a snapshot of the full name at successful admission, retained for that Colony's lifetime. The simulation assigns names in `add()` and has no rename operation.

## Acceptance criteria

1. Both `Gopher.new()` and `Colony.new_gopher()` produce public, writable fields `mate: int = 0` (unpaired), `parent_ids: PackedInt32Array = PackedInt32Array()` and `child_ids: PackedInt32Array = PackedInt32Array()`. Setting a partner ID and appending distinct IDs to the two arrays preserves each value independently and leaves a second Gopher's defaults unchanged.
2. After a successful `add()`, `Colony.name_of(id: int) -> String` returns the exact `gopher_name` for the assigned ID, both for a caller-supplied name and for a name drawn by the Colony. While active, `by_id(id)` returns that Gopher.
3. `name_of(0)`, `name_of(-1)` and lookups of unassigned positive IDs return `""`, including an ID assigned only in another Colony and the next unused ID after an addition rejected at capacity.
4. Test both death (`alive = false`) and completed exile (`alive = true`, `exiled = true`, `left = true`). After `remove_dead()`, the Gopher is absent from `members`, its ID is absent from `_by_id`, `by_id(id)` returns `null` and `name_of(id)` still returns the original full name.
5. For each removal path, when the released base name is the only available draw, adding an unnamed Gopher assigns a distinct ID and the name `base + " II"`. The new ID resolves to that suffixed name, the old ID still resolves to `base` and `by_id(old_id)` remains `null`.
6. In each removal case, with no pending events, spatial queries or external strong references to the removed Gopher, `weakref` captured before removal reports `get_ref() == null` while the Colony remains alive and the saved ID still resolves to its name.
7. New gdUnit4 tests cover criteria 1–6. Both affected suites pass headlessly with zero failures or errors. `gdlint src tests` and `gdformat --check src tests` exit with status 0.

## Code seams

Line numbers refer to the pre-change files.

- `src/sim/gopher.gd:68–71` — Declare the three instance fields beside `id`, `gopher_name` and `generation`. Field initializers also cover `Colony.new_gopher()` and `populate()` in `src/sim/colony.gd:111–135,75–93`.
- `src/sim/colony.gd:23–29,96–108,138–142` — Add a per-instance `Dictionary[int, String]` beside `_by_id`. In `add()`, record the final name alongside the live index insertion, after the capacity guard, ID assignment and optional draw. Add `name_of` beside `by_id` using the history dictionary with an empty-string fallback. Preserve live lookup for `src/sim/mind.gd:152,217–231`, `src/sim/social.gd:211–243`, `src/ui/texts.gd:144` and `src/view/game.gd:148`.
- `src/sim/colony.gd:336–360` — Keep both grid removals, live index erasure, name release and member compaction intact. Leave history untouched. `src/sim/simulation.gd:22,30–35,48–58` populates the Colony and runs removal before event delivery. For the lifetime test, set flags directly on a single added Gopher and clear the local reference before checking the weak reference. This avoids temporary event and query references in `colony.gd:151–160,374–383,546–550`.
- `tests/test_gopher.gd:4–16` — Add the REP-11 construction and mutation test near the fixture. In `tests/test_colony.gd:4–34,66–74,94–99`, reuse `_colony(seed, 0)` and the existing factory and capacity test patterns for the Colony cases.
- `src/sim/name_book.gd:27–53` and `tests/test_name_book.gd:28–42` — For deterministic reuse, draw `colony._names.size() - 1` names directly from the fresh book with a seeded RNG. Let `add()` draw the last name, save it and its ID, remove the Gopher, then let the next `add()` draw the released name. This exercises real numbering without exceeding the 200-member cap.
- `project.godot:19` enables gdUnit4. Run the existing suites with the headless runner targeting `-a tests/test_gopher.gd -a tests/test_colony.gd`. No build or registration changes are needed. Use fixed seeds, English `test_...` names, Portuguese failure messages, rule ID comments above each test and `_test_parameters` for parameterized cases.

## Out of scope

No `Family` or `Couple` classes, automatic relationship updates, pairing, breeding, `Mind.Intent.SEEK_MATE`, `Event.Type.COUPLE`, `Event.Type.BIRTH` or UI changes, including `ProfilePanel`. No changes to name allocation, live membership semantics or event delivery. Do not archive Gopher objects, implement renaming or persist history across Colony instances or application runs.
