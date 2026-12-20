# Adventure Stage C1 — deterministic rules and balance simulation

**Status:** provisional implementation for measurement; none of the numeric rule values are locked.

## Scope

Stage C1 adds a pure-Dart Adventure rules layer under lib/logic/. It does not add a mode selector, Adventure UI, scenery, effects banners or alter the existing Classic GameEngine.

- 4 checkpoints
- 3 treasure squares; landing grants +2 squares
- 3 trap squares; landing moves back 2 squares
- 2 directed portal pairs (one forward, one backward), each 6–10 squares apart
- 14 unique special cells maximum, with at least one square of separation
- Special cells exclude squares 1–5 and 96–100, and all snake/ladder endpoints
- One landing effect maximum per turn; displacement never chains into another special, snake or ladder
- Checkpoints record the latest checkpoint crossed during forward movement and protect against a later snake head below that checkpoint
- Existing exact-finish and extra-turn-on-six switches are reused by the Adventure game state

## Determinism and generation

AdventureRandom uses a versioned 32-bit linear-congruential generator (algorithm version 1). A board seed reproduces the same special-square sets and portal destinations. Generation has a bounded retry count and validates counts, uniqueness, protected ranges, snake/ladder endpoint exclusion, spacing, portal direction/distance and the no-portal-destination-as-source rule. If generation exhausts retries, a fixed fallback is validated against the supplied board before use.

## Simulation matrix

The test suite runs 1,000 games in each of 18 cohorts:

- Modes: Classic and Adventure
- Base boards: Easy, Classic and Hard
- Player counts: 2, 3 and 4
- Safety cap: 200 turns per game

Classic and Adventure cohorts use paired deterministic seed streams. Classic simulations run through the existing GameEngine; Adventure simulations use the separate AdventureGame.

The rules test also validates 10,000 distinct board seeds. The simulation suite prints, for every cohort:

- Average turns per game (unfinished games, if any, count at the 200-turn cap)
- Share completed within the cap
- Win rate for each seat
- Landing counts for checkpoint, treasure, trap and portal source squares

Each cohort continues with deterministic seeds until it has 1,000 completed games, with a maximum of 3,000 attempts. Games that reach the 200-turn cap without a winner remain in the attempted-game denominator for the completion-share metric; they are not silently discarded. Average turns and special-square landing counts are reported over the completed 1,000-game sample, with average turns per attempt reported separately. If the cohort cannot collect 1,000 completed games within the attempt bound, the test fails. The 200-turn cap is a simulation safety bound, not an in-game rule.

## Balance decision gate

Do not lock counts, displacements or portal distances from this implementation alone. Review the CI simulation output across all 18 cohorts first. Compare Adventure against the paired Classic cohort for average game length and seat win-rate skew; then adjust provisional values and rerun the full matrix if the results show unacceptable length or fairness differences. No measured metrics are claimed in this document before CI executes.
