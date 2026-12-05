# Roadmap — Singularity Snacks

Each milestone ends with a **macOS build** Dino plays, plus a short checklist of what to test.

## M0 — Setup
- [x] Godot 4.7 project, folder layout, `.gitignore`, export presets (macOS first)
- [x] Headless test runner + screenshot script
- [x] GitHub repo (LinuxDino/gravity)

## M1 — Visual test ("does it look good?")
- [x] Black hole: lensing shader + photon ring
- [x] Accretion disk with Doppler beaming + glow
- [x] Procedural starfield
- [x] Some asteroids spiraling in with particle trails
- [x] Simple orbit camera with controller (needs Dino's controller test)
- **Gate:** Dino approves the look. If not → tune, or reconsider the engine.

## M2 — Co-op + voice test ("does multiplayer work?")
- [ ] GodotSteam integrated (app ID 480)
- [ ] Host/join through a Steam lobby + invite
- [ ] 2 ships fly around, synced
- [ ] Proximity voice with Steam Voice
- [ ] Time-dilation pitch shift near the black hole
- **Gate:** voice is clear and synced. If not → switch to the Unity fallback now.

## M3 — Core loop ("is it fun?")
- [ ] Ship controls feel good on the controller
- [ ] Tractor beam: grab, tow, throw
- [ ] Gravity pull + orbits
- [ ] Hole grows with mass, event horizon expands
- [ ] Hawking radiation pickup (currency)
- [ ] Spaghettification + respawn
- [ ] Basic sounds
- **Gate:** 10 minutes solo is fun. 10 minutes with a friend is more fun.

## M4 — Progression
- [ ] Scale stages 1–4 (pebbles → planets)
- [ ] Upgrade menu (beam strength, thrust, capacity)
- [ ] Multi-player towing for big objects
- [ ] Save/load

## M5 — Automation
- [ ] Tractor drones, mass drivers, slingshot rings, mining rigs
- [ ] Stages 5–7 (stars, black hole merge, galaxy core)

## M6 — Polish & Steam
- [ ] Menus, settings, quality presets, rebinding
- [ ] Music + full SFX pass
- [ ] Steam app ID, achievements, store page, trailer capture
- [ ] macOS signing/notarization, Windows + Linux builds
- [ ] Playtest with friends → balance
