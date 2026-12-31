# Paper Football · Technical plan

**Proposed for the first prototype.** Use Godot 4.x with typed GDScript and one 2D play scene. The local baseline is 4.7.2. Target portrait Android and iOS. Support a resizable desktop window and mouse for development.

## Component responsibilities

| Part | Responsibility |
|---|---|
| Input | Track one pointer. Map timestamped samples to table coordinates. Emit a contact point and impulse together, or cancel. |
| Simulation | Advance position and angle at a fixed step. Apply sliding friction and angular damping. Report motion, rest or loss of support. |
| Rules | Judge a regular flick or a kick. Return one outcome without touching the scene or score. |
| Session | Track possession, both scores, each player’s Off count and any pending kick. Apply each outcome once. |
| View | Draw the table and paper from simulation coordinates. Show the session state, animate an outcome and relay UI actions. |

The current prototype runs [Football](../scripts/football.gd) at 120 physics ticks per second. It takes a table-space contact point, a launch vector and elapsed time. It has no dependency on pointer events or rendering. The [match scene](../scenes/match.tscn) embeds the practice table and adds the scoreboard and match controls. Practice and bot matches use a 432 × 812 layout. Two-player matches use 432 × 888 to fit a second copy of the [scoreboard](../scenes/scoreboard.tscn) above the controls, rotated 180° for Player 2. Both boards read the same session. They anchor to opposite ends of the safe area while the table stays fixed.

## Tuning

Edit [football_tuning.tres](../resources/football_tuning.tres) in the Godot Inspector. One unit is 1/376 of the table width. Input uses the inverse table transform before measuring velocity. Rendering, hit detection and scoring share the same triangle.

| Control | Default | Meaning |
|---|---|---|
| Post spacing | 88 | Distance between upright centers for both kicks, with a 24-unit minimum margin at each sideline |
| Minimum swipe distance | 8 | Ignore shorter movements, in table units |
| Minimum / maximum flick speed | 125 / 1350 | Reject slower launches and cap faster ones, in units/s |
| Flick sensitivity | 25 | Multiply the square root of adjusted gesture speed by this value |
| Light gain | 0.30 | Scale small movements and blend to full gain at 500 units/s |
| Strong compression | 0.50 | Halve the local sensitivity to speed changes at 1080 units/s, fading out at ±300 units/s |
| Release grace | 18 ms | Discount idle time between drag and lift, fading to zero for a 100 ms pause |
| Linear deceleration | 760 | Speed lost per second, in units/s² |
| Minimum stopping velocity | 1 | Stop translation at this speed in units/s |
| Spin sensitivity | 0.00012 | Scale the signed cross product of contact offset and launch velocity |
| Maximum angular velocity | 18 | Limit rotation in either direction, in rad/s |
| Angular deceleration | 0 | Zero keeps spin proportional to slide speed. Positive values brake rotation independently in rad/s² |
| Football size | 104 × 54 | Width and height around the centroid, in table units |

The response curve uses only swipe speed. It applies the same gain at every starting position and angle. The bare resource class keeps the original settings for [baseline replays](PLAYTEST.md). The game loads the tuned resource above.

## Match transitions

[MatchSession](../scripts/match_session.gd) owns the rules without a scene or UI dependency. The scene automatically advances the internal handoff to Ready when it prepares the ball. A valid flick starts flight. A result leads to another handoff or completion. Restart confirmation suspends the current phase and pauses motion. Cancel resumes the phase with any unfinished gesture discarded. Restart swaps the opener and returns to handoff.

The table reports accepted launches and results through signals. [Kick](../scripts/kick.gd) tests both bonus shots at depth 84 from the active edge with a shared 88-unit opening. At setup, sample the left upright uniformly from x = 24 through 264. Keep the resulting target for rendering, aim indicators and the swept crossing test. Redraws and canceled gestures do not resample it. Player 2 uses depth 568 − y for touchdown and kick tests. Input, position and angle always stay in table coordinates. The view freezes the first crossing. Results stay visible for 0.40 seconds after a miss, 0.50 seconds after a score or 0.30 seconds at match end. Input stays disabled during this hold. The next human shot requires a fresh press.

The [opening card](../scripts/start_menu.gd) blocks table input and bot turns until the player chooses a new game or **Continue**. [MatchSave](../scripts/match_save.gd) writes one versioned checkpoint via a temporary file renamed to `user://match.json`. Capture the opening handoff and each resolved shot before the result hold. Sample pending posts then so the display and saved kick agree. Save the rules, opener, active player, scores, Off counts, previous result and any resting pose or pending kick. A settings change during flight updates the options on the last checkpoint. Resume through the normal handoff. A win deletes the checkpoint. Invalid data hides Continue and newer versions remain untouched.

The [settings card](../scripts/settings.gd) pauses physics and the bot timer and cancels unfinished gestures. On an opponent change, **Apply** or **New match**, [Preferences](../scripts/preferences.gd) writes the mode, difficulty, friction index and target to a temporary file, retains the last valid copy as a backup and renames the new file to `user://settings.json`. Startup validates the version and values before the first handoff. Invalid files fall back to the backup or defaults. A newer file stays untouched. Low and High friction scale the configured deceleration by 0.75 and 1.25. A changed value uses a copy of the resource so an active flight keeps its original friction.

The [bot](../scripts/bot.gd) waits 0.75 seconds after handoff. It aims a center hit using the inherited triangle’s leading corner or the current opening between posts. It estimates launch speed from stopping distance and friction, with difficulty-dependent error in distance or kick aim. The table sends both human and bot launches through the same simulation, result signals and session rules.

The table requests individual input samples while active and restores the previous setting on exit. A separate page layer retains static drawing commands during motion. Ink animations and the 14-unit near-miss cue are presentation only.

Track the next regular turn separately from the kicker. Accept a launch only when ready. Each regular flick sets the opponent as the next regular player. There is no turn budget. Follow the [scoring rules](GAME_DESIGN.md) in this order.

1. On a touchdown, award six and clear both Off counts immediately. Queue an extra point for the scorer.
2. On an Off, increment only the shooter’s count. At three, queue a field goal for the opponent. A short shot changes neither count. Re-arm the stationary football in place with the new target. Only a fresh exchange or kick uses the shooter’s starting pose.
3. On a valid field-goal launch, clear both counts, even if the kick later misses. A canceled swipe leaves the kick pending. Award one for a successful extra point or three for a successful field goal.
4. Neither kick consumes a regular turn or creates an Off. After the kick, end the match if the kicker has reached the session target (default 42). Otherwise resume regular play. Restart discards pending shots and resets all counters.

## Shot resolution

Use one table rectangle in logical units. Scale it uniformly into the safe area and invert that transform for input. Reserve space above the far lip. A longer screen must never lengthen the shot.

Model the paper as a uniform triangle with its center of mass at the centroid. Use the first contact on the paper, including where a swipe from behind enters it. The impulse drives translation. Its signed turning effect is the 2D cross product of the center-to-contact offset and impulse. A line through the center produces zero spin. Mirrored offsets on parallel flicks reverse spin.

For regular flicks, a centroid on or outside the table immediately counts as an Off. Otherwise wait for both linear and angular speeds to settle. Rotate the vertices about the centroid for drawing and scoring. A touchdown requires overhang and a positive length of overlap with the far lip. Treat near-equality as contact using one small tolerance in table units.

Both kicks use one setup, simulation and crossing test. Place the goal line before the far lip. Intersect each step’s centroid path with the line to catch fast kicks. Score only a first crossing strictly between the posts. Rest or exit before crossing is a miss.

## Technical risks and checks

| Risk | First check |
|---|---|
| Touch sampling changes power or spin | Replay centered and mirrored flicks at different sample rates. Compare distance and angle on two phones. |
| A rotating corner scores too early | Test flush, just over, spin back, exact balance and fall cases. Compare the final frame with the call. |
| A second finger, mouse emulation or resume fires twice | Track the initiating pointer, cancel unfinished gestures on focus loss and require a new press after resume or handoff. |
| A kick changes the wrong turn or score | Test both players at two Offs, then a touchdown or third Off. Cover canceled, missed and made kicks, restart and a kick that decides the winner. |

Run rule and session checks headlessly with explicit failure exits. Use rendered captures for layout and edge calls, then real phones for flick feel. See the [milestones](ROADMAP.md) for acceptance criteria.
