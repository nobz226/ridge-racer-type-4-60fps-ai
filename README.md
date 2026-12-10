# R4 – Ridge Racer Type 4: 60 fps, chase cam and racing AI (PS1, JP)

A RetroArch / SwanStation cheat file for the Japanese **R4 – Ridge Racer Type 4** (SLPS-01800). It adds:

- **60 fps with true interpolation.** The game still runs its logic at 30 Hz. Every other frame draws the cars, the camera and the zoom halfway between the last two logic ticks, so motion is smooth with no speed-up.
- **A GT3-style chase camera.** The camera sits further back, swings into turns and looks along the car's direction of travel in a drift. It also lowers gradually as a drift deepens and rises back afterwards.
- **A rewritten racing AI.** Opponents race each other as well as you, pass and defend cleanly, and keep the race close without obvious rubber-banding. See [Racing AI](#racing-ai).

All of it is cheat codes; no disc patching is needed.

## Requirements

- The Japanese disc, **SLPS-01800**. The codes use JP memory addresses and won't work on the US or PAL versions.
- RetroArch with the **SwanStation** core.

## Install

1. Copy `cheats/R4 - Ridge Racer Type 4.cht` to `RetroArch/cht/SwanStation/`. Rename it to match your disc image's file name if that's different.
2. Optional but recommended: copy `core-options/R4 - Ridge Racer Type 4.opt` and `.cfg` to `RetroArch/config/SwanStation/`, again named after your disc image. They set a CPU overclock of 350% (needed for a steady 60 fps), NTSC timings, PGXP and 2x resolution, and `apply_cheats_after_load = "true"`.
3. Start the game, open **Quick Menu → Cheats**, load the file and switch on the cheats you want.

| Cheat | What it does | Needs |
|---|---|---|
| 0–6 | 60 fps base, parts 1–7 (by AEONG_AEONG, from the libretro cheat database) | all seven together |
| 7 | True interpolation and zoom smoothing; also installs the helper code that cheats 8 and 9 use | 0–6 |
| 8 | GT3-style chase cam, drift camera and drift lowering | 7 |
| 9 | Racing AI | 7 |

## Racing AI

The AI was tuned on Normal and checked on all three difficulties. It is close to the original game in raw pace. Most of the change is in how the opponents behave.

- **Natural start.** Every car uses its own launch, capped so the field can't vanish in the first seconds. A car may not ram the car ahead in its lane off the line.
- **Race arc** (inspired by Black Rock's *Pure*). Each driver type aims for a position relative to you that changes over the race:

  | Driver type | Opponents | Target at the start | Target at the finish |
  |---|---|---|---|
  | Aggressive | 1–2 | 2,500 ahead | level with you |
  | Steady | 3–5 | 1,000 ahead | 1,000 behind |
  | Cautious | 6–7 | 500 behind | 2,500 behind |

  A car away from its target is nudged towards it, and a car behind its target may run a little faster to get there. In the final 20% of the race there is no catch-up at all, so a late mistake costs a car for real. The race length is worked out from the lap length the game provides, and the arc assumes 2-lap races.
- **Biorhythm pace.** Each car runs at +3% most of the time and dips to −4% for about 3 seconds in every 34, at its own moment. Those dips are the natural chances to pass it.
- **Personalities.** Aggressive cars try a pass with a smaller speed edge and push harder alongside. Cautious cars wait for a bigger edge and never block.
- **Overtaking.** A car pulls out only when the target lane is clear. It holds the new line to finish the pass, and gives up and returns to the racing line if nobody is left to pass. It waits at least 4 seconds between attempts, so it doesn't weave. It is quicker to try a pass when the car ahead starts braking for a corner and it hasn't yet. The faster car of a side-by-side pair pushes through; the slower one lets it go.
- **Defending.** A car defends once when someone starts a pass on it, by moving to the line that car is heading for. It never defends under braking or against a car that is already alongside.
- **Clean racing.** A car never drives faster than a car directly ahead of it in its lane, gets no boosts while braking for a corner, and has a speed cap tied to your own best speed in the race. The weaker cars sometimes brake a little too much in corners.
- **Difficulty.** The game's own Easy / Normal / Hard setting (address `0x800AD308`) still does the main scaling, as in the original: it picks how strong opponents become when the game's own catch-up kicks in. The patch adds leaders easing off when far ahead of you: the top 3 on Easy (more than 1,500 ahead), the leader on Normal (more than 2,500 ahead), and on Hard only the leader once it is more than 6,000 ahead.

## Source

`src/` holds the MIPS (R3000) assembly for every routine in cheats 7–9. `tools/build.sh` assembles each file at its load address and runs `tools/ldcheck.py`, which catches load-delay-slot bugs. The build output matches the words in the cheat file exactly. You need `mipsel-linux-gnu` binutils and Python 3.

| File | Address | Purpose |
|---|---|---|
| `interp.s` | `0x8000DC00` | interpolation core |
| `drift.s` | `0x8000D900` | drift camera aim |
| `chase.s`, `tail.s`, `gate.s` | `0x8000DA60`, `0x8000D8C0`, `0x8000DF50` | nearest cars ahead/behind, chase bonus |
| `ai.s` | `0x8000DB20` | pace: biorhythm, field compression, applies the speed multiplier |
| `lane.s` | `0x801F0000` | race arc, leader easing, attack and spread, blocking |
| `pass.s` | `0x801F0400` | start, speed caps, floors, overtakes, push, no-ram rule, difficulty table |
| `hcam.s` | `0x801F1100` | camera lowering during drifts |

The code in the `0x8000D000` range is written once by cheat 7. The code at `0x801F0000` and up is written while racing and only hooked in once it is complete.

## Credits

- 60 fps base (cheats 0–6): **AEONG_AEONG**, via the libretro cheat database.
- Research help: the [R4 recompilation project](https://github.com/RidgeRacerForever/RidgeRacerType4Modernized) (US version), whose field notes helped map the JP addresses.
- AI design inspiration: Black Rock Studio's write-up on *Pure*'s racing AI, and *Game AI Pro* chapter 38, "An Architecture Overview for AI in Racing Games".
