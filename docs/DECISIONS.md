# Paper Football · Decision log

## Confirmed decisions

- **Product.** Core Breach, LLC will release *Paper Football* free of charge and open source. Launch with practice, local two-player pass-and-play, scorekeeping and restart.
- **Platform.** Godot 4.x, GDScript, 2D, portrait Android and iOS. Desktop supports development and testing.
- **Identity.** A folded notebook-paper triangle, blue ink, pencil sketches and a school lunchroom table.
- **Rotation.** Flicks to either side of the center of mass spin the football in opposite directions. The final orientation affects overhang.
- **Simulation.** Use a custom fixed-step 2D simulation. A single triangle needs predictable stopping and a precise overhang test. The same simulation can run in tests and future shot prediction. Keep the current linked slide and spin behavior as the tuning default.
- **Field goals.** Each player has a separate Off count. A player’s third Off gives the opponent one three-point field goal, mechanically identical to an extra point. A touchdown by either player or a field-goal attempt, made or missed, clears both counts.

## Proposed defaults and open questions

These are reversible starting points for the [game design](GAME_DESIGN.md) and [technical plan](ARCHITECTURE.md). Review each during the indicated [milestone](ROADMAP.md).

| When | Question | Starting choice and reason to reconsider |
|---|---|---|
| 1 | How should a flick set power? | Use release speed over a short sample window. Try swipe distance if players struggle to repeat a shot. |
| 1 | How much spin feels controllable? | Start with a uniform triangle balanced at its centroid. Tune spin and damping until small changes in contact produce readable differences. |
| 2 | How difficult should kicks be? | Try one point after a six-point touchdown. Tune post spacing for both kicks together. |
| 3 | Does a field goal replace a turn? | Try an immediate bonus kick, even after the last regular flick. Only regular flicks earn Offs. Check whether players understand the handoff. |
| 3 | Should players inherit the last resting spot? | Reset each turn to keep distances equal and handoffs simple. Try inherited positions only if players miss the tabletop tactics. |
| 3 | How long should a match last? | With three turns each, a player must go Off on all three without a reset to concede a kick. Compare five turns each before deciding. Allow draws for now. |
| 4 | Which open-source license should we use? | Decide before publishing. Specify how others may reuse the code, artwork and audio, and record third-party terms separately. |

Keep computer opponents, table unlocks and material variants out of the first release. Reconsider them only after observing what brings players back. No accounts, networking, ads or in-app purchases are planned.
