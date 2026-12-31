# Paper Football

**Core Breach, LLC · Working title · Flick prototype · Free and open source**

## Overview

Flick a folded triangle of notebook paper down a lunchroom table. A touchdown needs just enough paper hanging over the far edge to see daylight beneath it. Push a little harder and the whole thing drops.

## Goals

Give a solo player a reason to try one more flick and two friends a quick match on one phone. After a miss, the player should know whether to change aim or power. After a close score, both players should agree it counted.

## Mechanics

All modes use the same table and flick. The [decision log](DECISIONS.md) distinguishes confirmed rules from prototype choices.

1. **Line up.** On a fresh play, start near your own edge. On a handoff after a short shot, leave the paper where it stopped. The red boundary shows the current target.
2. **Flick.** Swipe from the football in any direction, or start just behind it and swipe through it. Direction sets aim and release speed sets power. Flick through the center of mass for a straight slide without spin. Flick to either side to rotate the paper in opposite directions. A tap cancels.
3. **Read the result.** Wait for both sliding and rotation to stop unless the paper falls. Hold the final view briefly and mark the decisive edge in ink. Show “Short”, “Off” or “Touchdown”.

## Scoring and Offs

- **Touchdown.** Award six points, immediately clear both players’ Off counts and give the scorer one extra-point attempt worth one point.
- **Off.** When a regular flick sends the football off any edge, add one Off to the player who flicked it. Count each player separately. A short shot leaves both counts unchanged.
- **Field goal.** On a player’s third Off, their opponent gets one field-goal attempt worth three points. Clear both counts when the opponent takes the kick, whether it scores or misses. Setting up the kick or canceling a gesture leaves the counts unchanged.
- **Both kicks play identically.** The narrower uprights appear at a random horizontal position for each attempt. They stay there until the kick resolves, including through canceled gestures or pauses. Flick from the kicker’s own starting mark toward the opposite uprights, with the same spin, power and success rule. The center of mass must cross the goal line strictly between the posts. A miss earns zero and preserves points already scored.

**Turn order.** A touchdown or Off ends the exchange. After a touchdown, the scorer kicks the extra point and the opponent starts the next exchange. After an Off, the opponent starts the next exchange, taking any earned field goal first. Kicks never add Offs. Each kick and each new exchange starts with a fresh placement.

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

**Opening popup.** Offer a new game with a friend or a bot. If a match is unfinished, offer **Continue** first with the opponent and score. Save the opening turn and each resolved shot on this device. Resume at the next playable flick, keeping the resting pose or pending goalposts. Repeat an interrupted shot. A new game replaces the save and a win clears it.

**Pass-and-play.** Keep the phone upright and the table fixed. Player 1 opens toward the top. Player 2 attacks the bottom. Alternate one regular flick each, without a turn limit. A supported stop short of the active goal passes the exact position and angle to the opponent, including stops over the wrong edge. Show both scores and Off counts at each end, facing the player across the table. The scoring edge and kick prompt face the active player. The arrow beside the active player moves automatically after the brief result display. Flick again without a confirmation tap, including on bonus kicks.

**Vs Bot.** The human opens upward. The bot takes the opposite seat, including all earned kicks. Show a single upright scoreboard with You and Bot. Omit the inverted edge and kick instructions. Easy, Medium and Hard change the precision of the bot’s aim and power. Both players use the same friction and scoring rules.

**Settings.** Tap the gear to pause. Choose Low, Normal or High table friction and a target of 1–99 points. Changing the mode or target offers a new match with cleared scores. Difficulty and friction alone take effect on the next launch. Cancel resumes unchanged. Remember confirmed match settings on this device.

**Winning score.** The default target is 42. Finish the earned kick before checking for a winner, even when a touchdown already reached the target. A field goal can also win. Show the final score and offer a rematch. Confirm mid-match restarts. Restart and rematch clear both scores, Off counts and pending kicks, then swap the opener. Players keep their original scoring edges.

## Look and feel

Use pale ruled paper, blue ballpoint scores, pencil shading along the fold and a glimpse of worn lunchroom laminate. Keep ruling faint near the far lip. A small shadow under the overhang and a freeze on close calls should let players judge the result before the label appears. Pair the label with a pencil tick or a falling-paper animation so color alone never carries the call.
