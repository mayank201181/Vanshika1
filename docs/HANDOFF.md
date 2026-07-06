# Maths Storm — Handoff

A kid-friendly educational Roblox game for **Year 8 (IGCSE)** maths practice,
built from the `kids-edu-game` skill recipe (solo arenas + re-entrant rounds +
Play Again + maths gating).

## The game in one paragraph

Each player gets their **own solo island** with storm water rising around it.
Maths questions appear one at a time, rotating through **fractions, decimals,
percentages, ratio and proportion**. A correct answer pushes the storm back
down (answer-to-survive); a wrong answer makes it jump up and resets your
streak — but always shows the right answer *and the working* (fail-soft).
Answer **10 correctly** to calm the storm and win. Streaks raise the
difficulty tier (★ → ★★★) and every 5-in-a-row triggers a bonus pushback
(answer-to-unlock). Then: **Play Again**.

## File map

| File | Role |
| --- | --- |
| `default.project.json` | Rojo mapping (shared → ReplicatedStorage, server → ServerScriptService, client → StarterPlayerScripts) |
| `src/shared/GameConfig.lua` | All tuning: remotes, arena, storm speeds, questions-to-win, tier thresholds |
| `src/server/MathsProblems.lua` | Year 8 problem generator + server-side answer checking (3 tiers × 5 topics) |
| `src/server/MathsStorm.server.lua` | Authority: per-player arenas, `roundId` lifecycle, storm loop, answer gating, Play Again |
| `src/client/MathsStormGui.client.lua` | Menu, question panel, HUD — all built in code, no assets |

## Maths coverage (tier = streak-driven difficulty)

| Topic | ★ Tier 1 | ★★ Tier 2 (streak ≥ 3) | ★★★ Tier 3 (streak ≥ 6) |
| --- | --- | --- | --- |
| Fractions | simplify; unit fraction of amount | add/subtract unlike denominators; fraction of amount | multiply & divide fractions |
| Decimals | ×/÷ by 10/100/1000; add 1-dp | decimal × whole; subtract 2-dp; round to 1 dp | decimal × decimal; fraction→decimal; decimal ÷ decimal |
| Percentages | easy % of amount | any 5%-step of amount; score as a % | % increase/decrease; reverse percentage |
| Ratio | simplify a ratio | share in a ratio (2 parts) | three-part shares; difference of shares |
| Proportion | unitary method (cost of n) | recipe scaling; money with decimals | inverse proportion (workers/days) |

All generated numbers are constructed so answers come out **exact** — no messy
rounding, which keeps server-side checking honest.

Answer formats the server accepts: plain numbers (`28`, `4.5`, `£3.50`,
`40%` — currency/percent symbols are stripped), fractions (`3/4`, equivalent
forms like `6/8` accepted), ratios (`2:3`). Unparseable input is a free retry
with a format nudge, never a penalty.

## Architecture notes (the load-bearing bits)

- **`roundId` re-entrancy** — every long loop checks
  `roundIsCurrent(player, roundId)`; `startRound` bumps the id, which cancels
  all stale storm/question work. Play Again is safe to spam.
- **Server owns truth** — problems are generated and checked in
  `ServerScriptService`; the client only ever sees question text and a format
  hint. Never trust "I answered correctly" from a client.
- **Zero assets** — arenas, water and the whole GUI are generated in code, so
  the game runs the moment Rojo syncs.
- **Respawn teleport** — `CharacterAdded` waits for `HumanoidRootPart` then
  teleports onto the player's own island.

## Running it

```bash
rojo serve        # then connect from Roblox Studio with the Rojo plugin
```

Press Play (solo test) in Studio. The menu appears; click **Play**.

## Tuning knobs (all in `GameConfig.lua`)

- Too hard? Lower `Water.RiseSpeed`, raise `Water.DropPerCorrect`, or lower
  `QuestionsToWin`.
- Too easy? The inverse, or lower the `TierAtStreak` thresholds.
- Want fewer topics (e.g. fractions week)? Edit `Maths.Topics`.

## Verification status

No Roblox/Luau toolchain (`rojo`, `selene`, `luau-analyze`) was available in
the build environment, so instead:

- **`MathsProblems.lua` was executed for real** under a Lua VM (fengari) with
  shims for the two Luau-only constructs: 30,000 generated problems
  (5 topics × 3 tiers × 2,000) all passed round-trip checks — canonical answer
  accepted, wrong answers rejected, garbage flagged `invalid` not `wrong`,
  fractions/ratios always emitted in simplest form, equivalent-but-unsimplified
  input returns the fail-soft `almost` verdict on simplest-form questions,
  and `£`/`%`/whitespace decorations are stripped.
- All four Luau files pass a **syntax parse check**.
- The Roblox-API parts (arena, storm loop, remotes, GUI) were reviewed but not
  executed. First run in Studio should walk the loop by hand: join → Play →
  answer right → answer wrong → answer nonsense → answer unsimplified →
  win a round → die on purpose → Play Again ×2 rapidly.

## Ideas for next iteration

- Per-topic mastery stats saved with DataStore + a "practice weakest topic" mode.
- Cosmetic unlocks (trail colours) for best-streak milestones.
- A calm "no storm" practice mode for revision before tests.
