# CLAUDE.md — Singularity Snacks

Read this first. It's the project brief for Claude Code.

## What this is
**Singularity Snacks** is a stylized 3D co-op space game. You and up to 3 friends fly small tug ships and feed a black hole: grab asteroids, moons, planets and stars, throw them in, and watch it grow until it eats the galaxy. It should be simple and addictive, played with a controller, with proximity voice chat.

- Owner / director / playtester: **Dino** (GitHub: LinuxDino)
- Builder: **Claude** writes nearly all code, shaders and procedural assets
- Target platform: **macOS (Apple Silicon)** first, then Windows and Linux. Steam release.

## Read these docs
- `docs/GAME_DESIGN.md`: core loop, mechanics, progression, feel
- `docs/TECH_DECISIONS.md`: engine choice and why, networking, voice, rendering
- `docs/ROADMAP.md`: milestones in order. **Work milestone by milestone.**
- `docs/RESEARCH.md`: research summary and sources (Dec 2026)

## Hard decisions (don't re-open without asking Dino)
- Engine: **Godot 4.7** (latest stable 4.x). GDScript, not C#.
- Networking: **GodotSteam** with SteamMultiplayerPeer (Steam P2P, lobbies, invites). No dedicated servers.
- Voice: **Steam Voice via GodotSteam**, played per player through `AudioStreamPlayer3D` with its own bus and `AudioEffectPitchShift` (time-dilation effect).
- **Fallback:** if voice or co-op fails in Milestone 2, switch to Unity 6 LTS + FishNet + Dissonance. Decide in Milestone 2, never later.
- Art: **procedural and shader-driven**, no store-bought art. Sound: CC0 packs plus procedural audio.
- Players: 2–4 co-op. Solo must also work.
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
scenes/        main, black_hole, ship, asteroid, ui
scripts/       gameplay, networking, voice, progression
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
