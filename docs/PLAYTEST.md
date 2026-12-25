# Paper Football · Playtest notes

## Local two-player match

Run `godot --path .` from the repository root. Keep the phone upright and hand it to the player named on the card. Tap **Ready** and flick up from the triangle. Each player has three regular flicks. A touchdown gives the scorer an extra point attempt. A third Off gives the opponent a field goal. For either kick, send the center across the red line between the posts.

**Restart** pauses the match for confirmation. **Cancel** preserves the current shot. **Play again** starts a fresh match with the opposite player going first.

Run `./tests/run.sh` to repeat the rules, scene and movement tests. The rules test completed 8,254 paths covering both openers, every six-turn combination of Short, Off and touchdown with a made or missed kick, plus both field goal outcomes. It also checks invalid commands, restarts, and post and line boundaries.

The viewport replay uses mouse clicks and simulated touch flicks. It played three matches, then loaded a fresh scene and played one more shot. A missed final extra point left Player 1 ahead 7–6. Player 2 won the rematch 3–0 with a field goal after the last regular flick. Six short shots produced a draw. Canceling a field goal gesture preserved all three Offs. Pausing and resuming a moving football preserved its trajectory.

[Handoff](../screenshots/handoff.png) · [Field goal](../screenshots/kick.png) · [Final result](../screenshots/final.png)

Still to test with two people on a phone — handoff clarity, kick difficulty, match length and whether players understand that a field goal is a bonus. The three-turn limit and 136-unit post spacing are prototype choices.

## Single-flick prototype

Run `godot --path . res://scenes/table.tscn` to open the original practice table. Touch or click the triangle, swipe and release. Aim through the center for a straight slide or to either side for spin. Tap the table after a shot or use **Reset** at any time.

## Quick Play · Three passes

1. **Input — retained.** Accept flicks in any direction, brighten the triangle on contact and exclude an initial hold from the speed estimate when motion samples are available. The original rejected sideways and downward swipes. Both launched in the rendered replay. For a 90-unit swipe in 90 ms, a 400 ms hold previously reduced launch speed from 885 to 771 units/s. Both timed traces now give 885. All 22 checks passed.
2. **Motion — retained.** Slow spin in proportion to sliding speed so the contact point gives predictable control. Moving contact from 10 to 40 units off-center previously increased the turn from 11° to 182°. The same replay now turns 41° and 163° over the same 309-unit slide. Checked mirrored offsets, deceleration and rest at 60 and 120 physics ticks/s. All 26 checks passed.
3. **Retry — retained.** A fresh press anywhere on the table after a result resets immediately, saving a reach to the top button. Replayed short and off-table flicks, then tested all three outcomes, stale releases and dragging through a reset. The original button still resets mid-slide. All 35 checks passed.

## Desktop verification

Godot 4.7.2 on macOS launched the [initial scene](../screenshots/initial.png) at 432 × 780. In a 390 × 844 window a simulated mouse flick moved the triangle across the table and a simulated touch on Reset returned it to the start.

The project and universal macOS app both launched. The [nine-second recording](../screenshots/practice.mp4) uses scripted touch events in the rendered game. Two spinning shots stop short, then a centered flick overhangs the edge.

## Fixed-step simulation checks

Run `./tests/run.sh` from the repository root with Godot 4.7 and `timeout` available. The suite checks the active Resource and uses baseline settings for repeatable trajectory comparisons while tuning.

All 72 checks passed. A rotated tip crossing the line beyond a table corner previously counted as a touchdown. The corrected test requires overlap with the actual scoring edge. Both corners and a narrow valid overlap are covered.

The same synthetic touch produced a touchdown at (188, 18.35846) before tuning and (188, 19.92104) after tuning at 30, 60, 120 and 144 simulated render FPS, with physics fixed at 120 Hz. Rendered checks used 432 × 780, 390 × 844 and 648 × 960 desktop windows. Final angles agreed within 0.00001 radians across frame rates.

## Arcade · Seven of eight passes

The [before and after measurements](measurements/flicks.csv) cover 96 traces per configuration. Each pass replayed the same 85 traces. Eleven additional short drags and moving releases tested the last two changes. Replaying the final configuration gave identical CSV output.

The table is 568 units long. The initial center is 464 units from the scoring edge. Speeds below are measured in table units/s. Time starts at release and ends at rest or the first physics tick off the table. A filtered gesture stays ready. Angles below are absolute, with signed turns in the CSV.

| Swipe | Distance before → after | Turn before → after | Seconds before → after | Result before → after |
|---|---:|---:|---:|---|
| Light 100 | 41.3 → 15.3 | 0° → 0° | 0.30 → 0.20 | Short → Short |
| Medium 700, offset 6 | 288.8 → 287.8 | 22.8° → 11.9° | 0.78 → 0.88 | Short → Short |
| Medium 700, 20° aim, offset 6 | 288.8 → 287.8 | 29.3° → 15.2° | 0.78 → 0.88 | Short → Short |
| Strong 1080 | 445.6 → 444.1 | 0° → 0° | 0.98 → 1.08 | Touchdown → Touchdown |
| Strong 1080, lift delayed 16 ms | 374.3 → 444.1 | 0° → 0° | 0.89 → 1.08 | Short → Touchdown |
| Deep start at y = 536, 1280, 9° aim | 528.2 → 515.7 | 6.5° → 3.3° | 1.06 → 1.17 | Touchdown → Touchdown |
| Excessive 1600 | 467.3 → 467.7 | 0° → 0° | 0.54 → 0.61 | Off → Off |

### Changes retained in order

1. Lowered the launch cutoff from 250 to 125 and light gain from 1 to 0.30. At 80 units/s the smallest slide in the original set fell from 33.0 to 11.5 units.
2. Reduced spin sensitivity from 0.00023 to 0.00012. At 700 units/s a 20-unit offset still produced about 40° of rotation. Mirrored contacts reversed the turn.
3. Reduced deceleration from 950 to 760 units/s² and sensitivity from 28 to 25. The medium glide lasted about 0.09 s longer while distance changed by one unit. Edge scores temporarily fell from 19 to 18.
4. Raised strong compression from 0 to 0.50. The 45 edge attempts went from 19 touchdowns, 17 short and 9 Off at baseline to 36 touchdowns and 9 short. Straight shots at 1200, 1600 and 2600 still went Off.
5. Increased release grace from 0 to 18 ms. At 5, 9 and 18 drag samples, lifts delayed by 0, 8 or 16 ms all scored. A 40 ms delay stopped short and a 140 ms pause canceled.
6. Estimated idle time from recent speed and final finger travel. With 16 ms delay, changing lift travel from 0.5 to 0.6 units had caused a 55-unit drop in distance. Both now travel 444.1 units.
7. Lowered minimum swipe distance from 12 to 8. At 100 units/s an 80 ms drag now launches the same light shot as a 150 ms drag. A 60 ms drag stays ready.

### Reproduce

Run `./tests/run.sh` for regression checks and the tuned movement targets. To print the measurements separately, run these commands from the project root.

```sh
godot --headless --path . --script res://tests/flick_benchmark.gd -- --baseline
godot --headless --path . --script res://tests/flick_benchmark.gd
```

The edge grid combines speeds 1000–1160 in steps of 40, aim −6°/0°/+6° and contact offsets −6/0/+6. All traces touch six units below the centroid. Append `--sweep` after `--baseline` or `-- --sweep` to the second command for a separate 130 ms centered swipe at every integer speed from 950 through 1249. Touchdowns spanned 1038–1124 before and 1012–1161 after. These counts describe scripted gestures only.

## Next human check

On Android and iOS, alternate taps with tiny swipes to check accidental launches. Try to land just short, score, then deliberately go Off. Check whether the wider speed range still rewards skill, whether the one-second glide feels like paper and whether spin is readable in both directions. Try slowing the thumb before lifting to check the 18 ms allowance. No physical phone or human playtest has been run yet.
