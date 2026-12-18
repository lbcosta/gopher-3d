# Change 001

Add base family link fields on Gopher and persistent historical name lookup on Colony (first slice of issue #48, REP-11 / GOP-05).

Requirements:
1. On `Gopher` (`src/sim/gopher.gd`), add public fields initialized by default on every Gopher:
   - `var mate: int = 0` (`id` of the current partner, `0` when unpaired)
   - `var parent_ids: PackedInt32Array = PackedInt32Array()`
   - `var child_ids: PackedInt32Array = PackedInt32Array()`
2. On `Colony` (`src/sim/colony.gd`), add `func name_of(id: int) -> String`:
   - Returns the `gopher_name` of any Gopher ever added to the `Colony` via `add()`, both while the Gopher is active in the `Colony` and after `remove_dead()` removes a dead or departed-exiled Gopher from `members` and `_by_id` and releases its name back to `NameBook`.
   - When `NameBook` later assigns a Roman-numeral successor (such as `"Ana II"` after `"Ana"` leaves), `name_of` for the departed Gopher's `id` still returns `"Ana"` while `name_of` for the new Gopher's `id` returns `"Ana II"`, and `by_id` for the departed Gopher still returns `null`.
   - Do not keep dead or departed `Gopher` object references alive after `remove_dead()` (store only the historical `id -> String` mapping).
   - For unknown IDs (`0`, negative IDs, or IDs never added to this `Colony`), `name_of(id)` returns `""`.
3. Add `gdUnit4` unit tests proving all requirements above, following `AGENTS.md` conventions.

Out of scope: `Family`, `Couple`, pairing or breeding rules, `Mind.Intent.SEEK_MATE`, `Event.Type.COUPLE` / `BIRTH`, and `ProfilePanel` UI changes.
