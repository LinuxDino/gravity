# CLAUDE.md — Singularity Snacks

Read this first. It's the project brief for Claude Code.

## What this is
**Singularity Snacks** is a first-person co-op survival-factory game. A ship drops you and up to 3 friends on a planet. You build a compressor core, feed it until it collapses into a black hole, then feed it the whole planet. You build a ship, catch asteroids and moons, wrap the hole in a Dyson sphere for energy, automate feeding across the galaxy, and finally overload it into a Big Bang. The hole evaporates over time, so it always needs feeding. Main story 4–6 hours, then endless mode. Controller-first, proximity voice chat.

- Owner / director / playtester: **Dino** (GitHub: LinuxDino)
- Builder: **Claude** writes nearly all code, shaders and procedural assets
- Target platform: **macOS (Apple Silicon)** first, then Windows and Linux. Steam release.

## Read these docs
- `docs/GAME_DESIGN.md`: core loop, mechanics, progression, feel
- `docs/TECH_DECISIONS.md`: engine choice and why, networking, voice, rendering
- `docs/ROADMAP.md`: milestones in order. **Work milestone by milestone.**
- `docs/RESEARCH.md`: research summary and sources (Dec 2026)
- `docs/BLACK_HOLE_PHYSICS.md`: real black hole formulas and how the game uses them

## Hard decisions (don't re-open without asking Dino)
- Engine: **Godot 4.7** (latest stable 4.x). GDScript, not C#.
- Networking: **GodotSteam** with SteamMultiplayerPeer (Steam P2P, lobbies, invites). No dedicated servers.
- Voice: **Steam Voice via GodotSteam**, played per player through `AudioStreamPlayer3D` with its own bus and `AudioEffectPitchShift` (time-dilation effect).
- **Fallback:** if voice or co-op fails in Milestone 2, switch to Unity 6 LTS + FishNet + Dissonance. Decide in Milestone 2, never later.
- Art: **procedural and shader-driven**, no store-bought art. Sound: CC0 packs plus procedural audio.
- Players: 2–4 co-op. Solo must also work.
- Camera: **first-person**.
- Steam testing uses app ID **480** (Spacewar) until there's a real app ID.

## How to work
- Keep everything text: `.tscn`, `.tres`, `.gd`, `.gdshader`. Avoid binary resources when a text form exists.
- Small commits, clear messages. One milestone = one branch, then merge.
- After every feature:
  1. Run headless tests: `godot --headless --path . -s res://tests/run_tests.gd`
  2. Take a headless screenshot when visuals changed and look at it.
  3. Export a macOS build for Dino when a milestone is playable.
- Dino tests on a Mac with a controller. **Fun is decided by Dino's playtests, not by tests.** Ask for feedback at the end of each milestone with a short checklist of what to try.
- Explain things to Dino briefly and directly. He prefers short, action-oriented messages.
- Don't add features outside the current milestone. Write ideas to `docs/IDEAS.md` instead.

## Project layout (planned)
```
project.godot
scenes/        main, black_hole, planet, player, ship, asteroid, ui
scripts/       core, gameplay, player, planet, building, networking, voice, progression
shaders/       black_hole_lensing, accretion_disk, starfield, glow
audio/         sfx, music, buses
tests/         run_tests.gd + test_*.gd
docs/          design + tech docs
export_presets.cfg
```

## Known pitfalls (from research)
- Layered transparent glow (disk + particles) can sort wrong. Prefer additive blending and test from many angles.
- A flat accretion disk disappears edge-on. Give it thickness or a volumetric look.
- The ray-marched lensing shader can get expensive. Keep a quality setting.
- Sandboxes can block Godot's user-data dirs. Set `XDG_DATA_HOME` / `XDG_CONFIG_HOME` to project-local folders when running headless.
- macOS builds for other people need code signing and notarization later. Local testing doesn't.
