# Core Breach — Paper Football

## Project

A mobile-first paper football game inspired by the
traditional tabletop game played with a folded piece
of notebook paper.

## Technology

- Godot 4.x
- GDScript
- 2D gameplay
- Portrait orientation
- Android and iOS
- Desktop support for development and testing
- Git version control

## Skill Routing

### Production and project management

Use Codex Game Studios for:

- Project initialization
- Game design documentation
- Milestone planning
- Architecture reviews
- Development stage detection
- Quality gates
- Release readiness
- Specialist consultation

Use studio-router for these tasks.

### Engineering

For gameplay and game-development implementation tasks,
load the router skill from
gamedev-skills/awesome-gamedev-agent-skills first.

Follow its applicable specialist skills.

Use game-loop for iterative gameplay development when
explicitly requested.

### Engine and assets

Use Godogen's engine-guide for:

- Engine initialization
- Engine-specific troubleshooting
- Screenshot capture
- Gameplay recording
- Visual verification

Use Godogen's asset-gen for asset production.

### Routing conflicts

Explicit user instructions take precedence.

Choose one primary workflow for each task.

Do not repeatedly invoke competing router skills.

Do not restart project planning during an implementation
task unless a genuine design blocker exists.

## Architecture

- Prefer simple, maintainable solutions.
- Use statically typed GDScript where practical.
- Favor composition over deep inheritance.
- Keep gameplay rules independent of presentation.
- Separate input handling from football simulation.
- Keep tunable gameplay values configurable.
- Avoid unnecessary global state.
- Avoid premature abstractions.
- Do not introduce third-party dependencies without approval.

## Development Process

- Work in small, independently testable increments.
- Read existing design decisions before implementation.
- Preserve working functionality.
- Keep changes within the requested milestone.
- Run relevant tests after changes.
- Verify that the project launches successfully.
- Capture screenshots for visual changes when possible.
- Report tests that could not be performed.
- Never claim to have playtested something without
  executing it.

## Google Play releases

Follow `docs/MOBILE_BUILDS.md` for every Play release.
Build with `tools/mobile.py android-bundle --smoke` using
the headless launcher. Direct editor exports skip symbol packaging.
Sign that exact AAB and run `python3 tools/play_symbols.py <signed.aab>`
before upload. After Play processes the upload, confirm native
debug symbols under Downloads → Assets for that version code.

## Game Feel

The primary design goal is satisfying, predictable,
skill-based flicking.

Prioritize:

1. Responsive controls.
2. Predictable movement.
3. Clear visual feedback.
4. Fast retries.
5. Consistent behavior across devices.

## Asset Policy

- Use placeholder geometry during prototyping.
- Prefer procedural assets where practical.
- Maintain visual consistency.
- No paid API calls without explicit approval.
- Record the source and license of external assets.

## Scope Restrictions

Do not introduce the following unless explicitly requested:

- Multiplayer networking
- Account systems
- Analytics
- Advertisements
- In-app purchases
- Backend services
- Cloud saves
- Additional game modes

## Documentation

Maintain concise project documentation in docs/.

- GAME_DESIGN.md
- ARCHITECTURE.md
- ROADMAP.md
- DECISIONS.md
- PLAYTEST.md

Update documentation when relevant decisions change.
Avoid creating redundant planning documents.

## Completion Criteria

A feature is complete when:

- It is implemented.
- The project launches.
- Relevant automated tests pass.
- Existing functionality remains intact.
- Known limitations are documented.
- It is available for human playtesting.
