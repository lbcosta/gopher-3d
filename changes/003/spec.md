## Goal

Make food sharing reliable when a hungry offspring touches a parent, including after the parent becomes an elder. I interpret “older” as `Stage.ELDER`, “family” as direct offspring of any age, and scarcity as individual hunger under GOP-28. SOC-10 and SOC-11 already allow elders to give and double the chance for parents. Close the remaining gap where a draw of 1.0 can defeat a high-generosity parent's 100% chance.

## Acceptance criteria

1. For both adult and elder parents, `Social.gift_chance` returns 0.10, 0.40 and 1.00 for LOW, MEDIUM and HIGH generosity toward their own offspring. For a mate, an unrelated Gopher or the giver's own parent, the respective values are 0.05, 0.20 and 0.50.
2. With chance 1.00, draws of 0.0, 0.999 and 1.0 all succeed. With chance 0.40, a draw of 0.399 succeeds and draws of 0.40 and 1.0 fail. An eligible attempt consumes exactly one RNG draw even at certainty, verifiable against a second RNG with the same fixed seed.
3. After a birth through `Family.update()`, age one parent into `ELDER`. With HIGH generosity, satiety 7.0 and the newborn touching that parent at satiety 3.0, `try_gift` returns true. Parent and offspring satiety become 5.0 and 5.0. Their affinities toward each other rise from 50 to 55 and 70 respectively. The parent's mate and offspring IDs remain unchanged.
4. In fresh instances of that scenario, parent satiety 6.9, offspring satiety 3.1 or separation beyond contact reach each independently makes the attempt return false without changing satiety, affinity or RNG state.
5. After a successful gift at Tick T, restore the same eligible satieties and keep the pair touching. A retry at T + 1199 fails without consuming a draw and a retry at T + 1200 succeeds.
6. Headless gdUnit4 runs of `tests/test_food_sharing.gd`, `tests/test_family.gd` and `tests/test_aging.gd` report zero failures or errors. Both `gdlint src tests` and `gdformat --check src tests` exit 0.

## Code seams

- Edit `src/sim/social.gd:104–144`. Keep `gift_chance` and the eligibility checks in `try_gift`. At lines 137–139 draw once after setting the cooldown and isolate the success comparison in a pure helper taking chance and draw so tests can supply the exact endpoint. Preserve the strict comparison below certainty. Lines 30–47 define the values and 417–433 implement the directed cooldown against the world Tick.
- Extend `tests/test_food_sharing.gd:178–203` for elder and relationship cases. Add deterministic comparison, eligibility and cooldown cases alongside lines 71–149. The fixture at lines 8–25 sets lifespan to zero, so set lifespan to 10000 before aging from 7999 to 8000. Use the world Tick directly for cooldown checks to avoid movement and metabolism.
- Add the birth-to-elder gift case beside `tests/test_family.gd:259–270` using the seeded fixture and `_pair` at lines 14–43. In `src/sim/family.gd:100–113,123–155`, `make_child` sets parent IDs while successful birth in `_try_birth` fills both parents' child IDs and initializes affinity. Use the admitted baby.
- Unchanged dependencies include `src/sim/gopher.gd:166–168,195–207,224–226,292–293` for age, donation and hunger, and `tests/test_aging.gd:64–76` for the elder boundary. `src/sim/colony.gd:234–236,448,544–548,566` routes conversation and collision attempts through `try_gift`. Keep its signature. Existing suites use the CI path in `.github/workflows/ci.yml:30–38` without build changes.

## Out of scope

Do not add a colony-wide scarcity threshold, an elder bonus, gifts at a distance, active searches for relatives or new recipient priorities. Leave food supply, hunger, generosity levels, cooldown duration, aging, pair formation, reproduction, inheritance, UI and events unchanged.
