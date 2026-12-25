# Paper Football

**Core Breach, LLC · Working title · Flick prototype · Free and open source**

## Overview

Flick a folded triangle of notebook paper down a lunchroom table. A touchdown needs just enough paper hanging over the far edge to see daylight beneath it. Push a little harder and the whole thing drops.

## Goals

Give a solo player a reason to try one more flick and two friends a quick match on one phone. After a miss, the player should know whether to change aim or power. After a close score, both players should agree it counted.

## Mechanics

Both modes use the same table and flick. The [decision log](DECISIONS.md) distinguishes confirmed rules from prototype choices.

1. **Line up.** The football starts near the bottom of the portrait screen. The far lip stays visible with space beyond it.
2. **Flick.** Swipe from the football in any direction, or start just behind it and swipe through it. Direction sets aim and release speed sets power. Flick through the center of mass for a straight slide without spin. Flick to either side to rotate the paper in opposite directions. A tap cancels.
3. **Read the result.** Wait for both sliding and rotation to stop unless the paper falls. Hold the final view briefly and mark the decisive edge in ink. Show “Short”, “Off” or “Touchdown”.

## Scoring and Offs

- **Touchdown.** Award six points, immediately clear both players’ Off counts and give the scorer one extra-point attempt worth one point.
- **Off.** When a regular flick sends the football off any edge, add one Off to the player who flicked it. Count each player separately. A short shot leaves both counts unchanged.
- **Field goal.** On a player’s third Off, their opponent gets one field-goal attempt worth three points. Clear both counts when the opponent takes the kick, whether it scores or misses. Showing the prompt or canceling a gesture does not reset the counts.
- **Both kicks play identically.** Flick from the same mark toward the same sketched uprights, with the same spin, power and success rule. The center of mass must cross the goal line strictly between the posts. A miss earns zero and preserves points already scored.

**Proposed turn order.** Take the field goal immediately as a bonus, then give the kicker their normal turn if one remains. Kicks never add Offs. Resolve any earned kick before declaring the result, even after the last regular turn.

## Edge cases for regular flicks

| What happens | Call |
|---|---|
| The tip stops exactly flush with the far lip | Short |
| A corner swings past the lip and rotates back | Judge the final position |
| The paper stops across the far lip with its balance point still inside the table | Touchdown |
| The balance point reaches any edge, even at a corner | Off |
| Only a side overhangs and the paper stays balanced | Short |

## Modes and scoring

**Practice.** Show touchdowns per regular flick and extra points made. The extra point also lets players practice the field-goal mechanic. With no opponent, Offs trigger no field goals. One tap resets the paper after a completed turn.

**Pass-and-play.** Alternate regular flicks up-screen from the same mark. Start by testing three regular turns each. Show both scores, Off counts and turns remaining. At each handoff, identify the next player and shot type. Wait for “Ready” before accepting a flick.

Show the winner or a draw when play ends. Confirm a mid-match restart. Restart clears both scores, turns, Off counts and pending kicks, then swaps the starting player.

## Look and feel

Use pale ruled paper, blue ballpoint scores, pencil shading along the fold and a glimpse of worn lunchroom laminate. Keep ruling faint near the far lip. A small shadow under the overhang and a freeze on close calls should let players judge the result before the label appears. Pair the label with a pencil tick or a falling-paper animation so color alone never carries the call.
