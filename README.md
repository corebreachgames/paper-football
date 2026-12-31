# Paper Football

Run `godot --path .` for the local match or `godot --path . res://scenes/table.tscn` for the single-flick table. See the [playtest notes](docs/PLAYTEST.md) for controls and tests.

Use `tools/mobile.py android-debug` or `tools/mobile.py ios-debug` on macOS. See [mobile builds](docs/MOBILE_BUILDS.md) for setup, device testing, signing and TestFlight preparation.

Choose **New game with a friend** for two players on one device or **New game with a bot** for solo play. **Continue** shows the opponent and score of the last unfinished match. The game saves locally after each shot. If the app closes mid-flick, retry that shot. Starting a new game replaces the saved match.

Against the bot, you flick upward and the bot handles every downward shot. Tap the gear to switch opponents, choose Easy, Medium or Hard, change table friction, or set a target of 1–99 points. Defaults are Medium difficulty, Normal friction and 42 points. Confirmed settings stay on this device.

In **2 Players**, Player 1 aims up and Player 2 aims down. Keep the table fixed. The arrow switches automatically after each result. After each short shot, the other player flicks from where the football stopped. Read the scores from either end. Play to the selected target with unlimited flicks and finish any earned kick before declaring the winner.

[Opening](screenshots/first-to-42/390x844/opening.png) · [Player 2](screenshots/first-to-42/390x844/inherit.png) · [Touchdown](screenshots/first-to-42/390x844/bottom.png) · [Extra point](screenshots/first-to-42/390x844/extra.png) · [Field goal](screenshots/first-to-42/390x844/kick.png) · [Final score](screenshots/first-to-42/390x844/final.png)

## Asset manifest

The first art pass uses blue ballpoint ink, ruled stationery and a warm school desk. Sizes below are logical display pixels on the 432 × 780 design canvas, except for the app icon, which lists its source dimensions. Each SVG is a separate, text-free source. The game draws all labels and values live.

| Name | Description | Size | Path | Cost |
|---|---|---|---|---|
| Football | Folded, ruled paper with a blue star on the flap | 104 × 54 | [football.svg](assets/art/football.svg) | $0 |
| App icon | Folded football with orange streaks on navy ruled paper | 1254 × 1254 | [speeding_paper_football.png](assets/icons/speeding_paper_football.png) | $0 |
| Notebook | Ruled paper, red margin and pencil details | 376 × 568 | [notebook.svg](assets/art/notebook.svg) | $0 |
| Scoring boundary | Red double stroke along the far lip | 376 × 24 | [boundary.svg](assets/art/boundary.svg) | $0 |
| Field markings | Sideline ticks, midfield sketch and play arrows | 376 × 568 | [field.svg](assets/art/field.svg) | $0 |
| Scoreboard | Taped paper score slip and ink circle, reused for each player | 182 × 72 | [score_slip.svg](assets/art/score_slip.svg) | $0 |
| Possession mark | Earlier scoreboard underline, currently unused | 108 × 9 | [underline.svg](assets/art/underline.svg) | $0 |
| Goalposts | Shared target for extra points and field goals | 160 × 92 | [posts.svg](assets/art/posts.svg) | $0 |
| Restart | Ink return arrow for restart and practice reset | 24 × 24 | [restart.svg](assets/icons/restart.svg) | $0 |
| Pause | Pause bars for the existing restart confirmation | 24 × 24 | [pause.svg](assets/icons/pause.svg) | $0 |
| Settings | Gear for match settings | 24 × 24 | [settings.svg](assets/icons/settings.svg) | $0 |
| Desk | Maple laminate behind the paper | 540 × 1080, cover viewport | [desk.svg](assets/art/desk.svg) | $0 |
| Flick cue | Upward pen strokes above the launch mark | 40 × 34 | [flick.svg](assets/art/flick.svg) | $0 |
| Handoff | Index card for restart confirmation and results | 320 × 211 | [card.svg](assets/art/card.svg) | $0 |
| Status | Paper strip behind the live shot label | 200 × 48 in match, 376 × 48 in practice | [status.svg](assets/art/status.svg) | $0 |

The in-game SVGs are original project work. The project owner supplied the app icon as `Speeding Paper Football.png`. Its license is unspecified. The project license is pending selection.

The football's source vertices are (52, 0), (104, 54) and (0, 54). Its centroid is (52, 36). The renderer maps the texture onto the simulation vertices. The active scoring edge is at y = 0 or 568. Both kick types place the uprights 88 units apart at a random horizontal position, 84 units from the active edge. The football’s center must cross strictly between them.

## Earlier notebook art pass screenshots

| Godot window | Regular flick | Handoff | Touchdown | Kick | Restart confirmation | Practice |
|---|---|---|---|---|---|---|
| 390 × 844 | [View](screenshots/notebook/390x844/flick.png) | [View](screenshots/notebook/390x844/handoff.png) | [View](screenshots/notebook/390x844/touchdown.png) | [View](screenshots/notebook/390x844/kick.png) | [View](screenshots/notebook/390x844/pause.png) | [View](screenshots/notebook/390x844/practice.png) |
| 540 × 960 | [View](screenshots/notebook/540x960/flick.png) | [View](screenshots/notebook/540x960/handoff.png) | [View](screenshots/notebook/540x960/touchdown.png) | [View](screenshots/notebook/540x960/kick.png) | [View](screenshots/notebook/540x960/pause.png) | [View](screenshots/notebook/540x960/practice.png) |
| 768 × 1024 | [View](screenshots/notebook/768x1024/flick.png) | [View](screenshots/notebook/768x1024/handoff.png) | [View](screenshots/notebook/768x1024/touchdown.png) | [View](screenshots/notebook/768x1024/kick.png) | [View](screenshots/notebook/768x1024/pause.png) | [View](screenshots/notebook/768x1024/practice.png) |

The [21–0 result](screenshots/notebook/540x960/final.png) shows the double-digit scoreboard and rematch card.
