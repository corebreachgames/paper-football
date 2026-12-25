# Paper Football · Technical plan

**Proposed for the first prototype.** Use Godot 4.x with typed GDScript and one 2D play scene. The local baseline is 4.7.2. Target portrait Android and iOS. Support a resizable desktop window and mouse for development.

## Component responsibilities

| Part | Responsibility |
|---|---|
| Input | Track one pointer. Map timestamped samples to table coordinates. Emit a contact point and impulse together, or cancel. |
| Simulation | Advance position and angle at a fixed step. Apply sliding friction and angular damping. Report motion, rest or loss of support. |
| Rules | Judge a regular flick or a kick. Return one outcome without touching the scene or score. |
| Session | Track regular turns, both scores, each player’s Off count and any pending kick. Apply each outcome once. |
| View | Draw the table and paper from simulation coordinates. Show the session state, animate an outcome and relay UI actions. |

Keep simulation and rules callable without a display. One scene-local controller owns the session. Store impulse limits, friction, spin response, damping, rest thresholds, table dimensions and post spacing in a tuning resource.

## Match transitions

Track the next regular turn separately from the kicker. Accept a launch only when ready. Each regular flick consumes one turn. Follow the [scoring rules](GAME_DESIGN.md) in this order.

1. On a touchdown, award six and clear both Off counts immediately. Queue an extra point for the scorer.
2. On an Off, increment only the shooter’s count. At three, queue a field goal for the opponent. A short shot changes neither count.
3. On a valid field-goal launch, clear both counts, even if the kick later misses. A canceled swipe leaves the kick pending. Award one for a successful extra point or three for a successful field goal.
4. Neither kick consumes a regular turn or creates an Off. Resolve the kick before resuming regular play or ending the match. Restart discards pending shots and resets all counters.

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
| A kick changes the wrong turn or score | Test both players at two Offs, then a touchdown or third Off. Cover canceled, missed and made kicks, restart and the last turn. |

Run rule and session checks headlessly with explicit failure exits. Use rendered captures for layout and edge calls, then real phones for flick feel. See the [milestones](ROADMAP.md) for acceptance criteria.
