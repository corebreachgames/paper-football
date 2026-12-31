# Paper Football · Playtest notes

## Opponent popup and Continue

Godot 4.7.2 passed the [popup](../tests/start_menu_test.gd) and [Continue](../tests/continue_test.gd) replays with synthetic input. They covered both new-game choices, keyboard navigation, replaying an interrupted flick, rotated handoffs, both bonus kicks, invalid saves and clearing Continue after a win. The [settings replay](../tests/settings_test.gd) reopened a bot turn in a second process and verified the bot waited for Continue.

A separate headless test killed the game process with SIGKILL during a local extra point. Relaunch restored the 6–0 score and the left post at x = 244. Making the kick gave Player 1 seven points and passed play to Player 2.

Embedded captures verified the popup at [360 × 640](../screenshots/opponents/360x640/continue-bot.png), [390 × 844](../screenshots/opponents/390x844/continue-local.png) and [768 × 1024](../screenshots/opponents/768x1024/opponents.png). Physical phone input and OS termination on Android and iOS remain untested.

## Bot matches and settings

Tap the gear, choose **Vs Bot** and select **New match**. Flick up and watch the red boundary move to the bottom for the bot. Try **Low** and **High** friction with similar swipes. Switch back with **2 Players**. Changing mode or target starts a fresh match after confirmation. Restart, rematch and relaunch keep the confirmed settings.

The [settings replay](../tests/settings_test.gd) uses two headless Godot processes and an isolated preferences file. The second process opened a fresh 0–0 bot match at 21 points with Hard difficulty and Low friction. It verified that Cancel left the saved choices intact, a truncated file recovered the previous choices and a newer version was left untouched.

Godot 4.7.2 passed the [bot replay](../tests/bot_test.gd) with synthetic input. It covered a 6-point target, the bot’s 7–0 finish after its extra point, a third-Off field goal, pausing, restart, changing friction during flight and returning to two seats. Across 600 seeded regular shots and 600 kicks per level, Easy made 155 touchdowns and 264 kicks, Medium made 272 and 414, and Hard made 434 and 549. The sample mixes starting marks and sideline handoffs across all three friction settings.

Embedded screenshots covered 360 × 640, 390 × 844 and 768 × 1024. An initial preview crashed during Godot shutdown after saving its images. The fixed-size replays rendered only the capture frames and exited cleanly. Physical phone input, native window behavior and human difficulty tuning remain untested.

## Randomized kicks

Reduced post spacing from 136 to 88 units. With seed 2103 the crossing test sampled 1,000 placements and found 239 distinct positions. A center crossing at x = 188 scored 386 times. This measures the opening for a straight shot. Human accuracy still needs phone testing.

The 28-shot headless and rendered replays aimed at the actual target, checked a deliberate miss and verified that the posts stayed fixed through restart cancellation, canceled touches, layout refresh and flight. Compare [Player 1’s extra point](../screenshots/kick-targets/extra.png) with [Player 2’s field goal](../screenshots/kick-targets/kick.png).

## First to 42 · fixed-table matches

Run `godot --path .`. Sit at opposite ends of the phone. Flick up as Player 1 or down as Player 2. Read the scores and Off counts across the table from your seat. The arrow marks the active player. The scoring edge and kick prompt turn to face Player 2 on their turn. No confirmation tap is needed. After a short, flick the paper from the exact spot and angle left by the other player. A touchdown or Off ends that exchange. Flick between the posts for an earned kick. **Restart** asks for confirmation and **Cancel** preserves the shot. **Play again** changes the opener.

Godot 4.7.2 passed 87 checks, 96 movement traces, 8,254 simulated matches and all four simulated rendering rates. The rules suite extends six-flick openings to a win and separately tests 1,000 handoffs, a winning field goal and both outcomes of the kick after reaching 42.

The 37-shot replay used synthetic touch and mouse input. It checked both scoreboards through handoffs, a downward touchdown, play past 21, a 42–6 finish, a downward field goal and restart. The replay also checked inherited rotation, ignored releases during the result hold and retained possession after the field goal. The full replay passed headlessly and in a 390 × 844 embedded viewport (linked below). After a 60-second timeout at 360 × 640, the [small phone](../screenshots/first-to-42/360x640/inherit.png) and [tablet](../screenshots/first-to-42/768x1024/inherit.png) runs passed with rendering limited to the six captured frames per size.

[Opening](../screenshots/first-to-42/390x844/opening.png) · [Handoff](../screenshots/first-to-42/390x844/inherit.png) · [Bottom touchdown](../screenshots/first-to-42/390x844/bottom.png) · [Field goal](../screenshots/first-to-42/390x844/kick.png) · [Final](../screenshots/first-to-42/390x844/final.png)

Still to test on phones with two people — reading both scoreboards at arm’s length, reaching balls near either edge, downward flick comfort and match duration. Earlier entries below describe the previous rules and builds.

## Mobile development builds · 0.1.0 (1)

- Godot 4.7.2 on macOS passed 80 checks including inset conversion, viewport clipping and small-screen fits, 96 movement traces, 8,254 simulated matches, the 22-shot replay and four frame rates. All three export presets passed 300-frame pack startup.
- The debug APK passed signature and alignment checks. On a read-only Android API 37 ARM64 emulator at 1080 × 2400, Ready and a swipe produced a short shot and a Player 2 handoff. Android System UI briefly stalled on first boot. The repeat launch and handoff completed. The unsigned release AAB passed bundletool validation.
- Xcode 27.2 built unsigned Debug and Release for ARM64 devices and created an unsigned release archive. Both iPhone and iPad manifests specify portrait. The x86_64 simulator build linked but installation failed on the ARM64-only iOS 27.2 runtime.
- Godot emitted a splash property warning on iOS export and scan-thread and ObjectDB shutdown warnings after Android bundle export. Neither prevented packaging. Physical-device touch, safe areas, resume, performance and signed distribution still need testing. See [mobile builds](MOBILE_BUILDS.md).

## Overdrive · Notebook polish

**12 of 12 passes completed, 11 retained and one reverted.** The baseline was the uncommitted notebook art pass on top of 5dda080. Each numbered change below was replayed separately in Godot 4.7.2 on macOS. Input and match evidence uses synthetic pointer events.

1. **Touch sampling — retained.** Six queued drags yielded one movement sample before and six immediately afterward. Cancel preserved all turns and the 22-shot match replay passed. The table restores the previous input setting on exit.
2. **Touch feedback — retained.** The old tint sat directly under the finger. Side strokes and a release prompt now appear on contact and clear on the first launch frame. The canceled touch still allowed the scoring flick.
3. **Paper shadow — retained.** Three translucent offsets replace the hard gray strip. The shadow compresses on touch and stays on the desk side during a slide. The first window replay timed out after the kick. Rendering selected frames through the same sequence completed the near miss.
4. **Sliding feedback — retained.** A strong release left three short pen strokes behind the triangle. They faded with speed and vanished at rest and at the goal line. The same shot still ended at a touchdown.
5. **Scoring animation — retained.** A 280 ms ink circle writes +6 and +1 beside the two successful shots. The replay verified 7 points, unchanged resting pose and no remaining mark on the next launch.
6. **Arrow across the lip — reverted.** The side label masked the red line on the 3.25-unit miss. Restored the preceding version and verified that the near-miss screenshot matched it byte for byte.
7. **Near-miss tab — retained.** Just short now points at the closest corner from outside the table for gaps up to 14 units. The 3.25-unit miss left both red lines visible and the scoring shot had no miss label.
8. **Turn transitions — retained.** The scorer stays underlined during the result. The card then says whether to keep or pass the phone. The capture loop observed 50 physics ticks to a short-shot handoff and 62 after a score, down from 68 for both. Ready is still required.
9. **Bonus kicks — retained.** The word KICK used to sit behind the paper. The new instruction sits above the table and two guide arrows disappear on launch. The +1 mark cleared the uprights. The 22-shot replay also passed the final field goal.
10. **Fast rematches — retained.** Two draws reached Play again in 38 ticks each instead of 50. The final strip named Player 2 then Player 1 as the next starter. A stray touch before Ready consumed no turn.
11. **Small-screen hierarchy — retained.** At 360 × 640 both score slips fit larger numerals, 15-unit turn labels and explicit Off counts out of three. The heavier Ready text stayed within its original tap target.
12. **Frame pacing — retained.** Retained static desk and page draw commands. Two four-shot trials per build counted 477 page redraws each before and 4 each after. The 95th percentile frame intervals varied from 15.5–61.0 ms before and 12.2–16.8 ms after, with changing window focus. One empty sample was excluded and rerun. This demonstrates reduced script work only.

### Comparison frames

Both columns replay the same inputs at 432 × 780 and 60 simulated FPS. The capture driver rendered selected frames after two full-window comparison attempts timed out. Frame pacing was measured separately with regular rendering.

| Moment | Original | Retained |
|---|---|---|
| Contact | [Before](../screenshots/overdrive/before/touch.png) | [After](../screenshots/overdrive/after/touch.png) |
| Release | [Before](../screenshots/overdrive/before/launch.png) | [After](../screenshots/overdrive/after/launch.png) |
| Slide | [Before](../screenshots/overdrive/before/slide.png) | [After](../screenshots/overdrive/after/slide.png) |
| Touchdown | [Before](../screenshots/overdrive/before/td.png) | [After](../screenshots/overdrive/after/td.png) |
| Extra point | [Before](../screenshots/overdrive/before/posts.png) | [After](../screenshots/overdrive/after/posts.png) |
| Kick good | [Before](../screenshots/overdrive/before/good.png) | [After](../screenshots/overdrive/after/good.png) |
| Handoff | [Before](../screenshots/overdrive/before/handoff.png) | [After](../screenshots/overdrive/after/handoff.png) |
| Near miss | [Before](../screenshots/overdrive/before/near.png) | [After](../screenshots/overdrive/after/near.png) |

Additional checks include the [rejected overlay](../screenshots/overdrive/rejected.png), [tall phone contact](../screenshots/overdrive/after/tall.png), [third Off](../screenshots/overdrive/after/kick.png), [7–6 result](../screenshots/overdrive/after/final.png) and [maximum score](../screenshots/overdrive/after/maximum.png).

### Final verification

The 72 regression checks, 96 movement traces, 8,254 rule paths, 22-shot scene replay and 30/60/120/144 FPS checks passed. The movement CSV matched the baseline byte for byte. Physics, gesture math, tuning, project settings, kick adjudication and match rules were unchanged. A separate 360 × 640 replay completed four matches in 30 shots and verified restoration of input accumulation on exit. The universal macOS build launched.

### Physical-device checks still needed

- Compare short, fast and off-center flicks on iOS and Android at 60 and 120 Hz. Check thumb occlusion, perceived release delay, accidental launches, cancellation and resuming after backgrounding.
- Check the shadow, sliding strokes, kick guides and near-miss pointer on small screens in daylight. Confirm scoreboard legibility, safe areas and whether the ink animation distracts from the overhang.
- Hand the phone between two players. Check whether they know who kicks next and have time to read a result before rematching.
- Profile frame intervals, input overhead, heat and battery use over repeated games on a lower-end phone. The desktop results do not establish mobile performance.

## Notebook art pass

The [asset manifest and screenshots](../README.md) cover 390 × 844, 540 × 960 and 768 × 1024 desktop windows. A centered touchdown exposed an overlap between the tip and the scoring label. The label now clears as the football approaches the far edge. The red boundary stays fixed. A 21–0 scripted match verified double-digit score spacing.

All 14 SVGs loaded. The football texture matched the simulation vertices at five rotations. The gameplay suite passed with the new art. Physical-device readability and touch feedback still need human review.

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
