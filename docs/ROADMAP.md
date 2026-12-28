# Paper Football · Solo roadmap

**Current stage — playable alpha.** The [current game](PLAYTEST.md) supports pass-and-play and bot matches with configurable scores and friction, plus a separate single-flick table. Practice counters, practice kicks, physical phone testing and human feedback are still pending. The [decision log](DECISIONS.md) lists the questions each milestone should resolve.

## 1. Prove the flick

Build one portrait table with placeholder geometry, off-center rotation, an edge call and immediate reset. Test on desktop and a phone before drawing final art.

**Move on when** a player can vary distance, flick through the center without spin and deliberately spin the paper both ways. Check that a corner rotating back onto the table cannot score early. Keep retries to one tap.

## 2. Finish practice

Build the shared kick as an extra point, add practice counters and a short first-flick hint. Try different post widths. Compare the same gestures on Android and iOS.

**Move on when** a player can complete ten turns without coaching, including a touchdown and bonus. Check that misses, canceled touches and interruptions leave the counters correct.

## 3. Finish pass-and-play

Verify unlimited alternating flicks, inherited ball position and angle, opposite scoring edges and first-to-42 matches on phones. Record match length, field-goal opportunities and whether players ask for a rematch.

**Move on when** both players can finish unaided and explain who kicks next. Automate these checks.

- Replay an identical kick as an extra point and a field goal. A make awards one or three respectively. Both misses award zero.
- At two Offs each, a touchdown clears both counts before the extra point. A third Off instead awards the opponent one field goal. Canceling preserves the counts. Taking the kick clears both, even on a miss.
- Cover a winning field goal, the extra point after reaching 42, a long exchange and a restart with a kick pending.

## 4. Prepare a free, open-source release

Apply the notebook art and feedback to the single table. Check small and tall screens, safe areas, backgrounding and resume. Choose the source license and document how to build from a clean checkout.

**Release when** all modes pass on physical Android and iOS devices, signed builds are tested and the public source builds from the instructions. Include asset credits and redistribution terms. Keep signing keys and credentials private. Distribute the game free of charge.

For every playable milestone, launch the build, run relevant automated checks, capture visual changes and record actual observations in `docs/PLAYTEST.md` starting with the first session. Defer unlockable tables and different materials until the core game earns repeat play.
