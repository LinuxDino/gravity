# Roadmap — Singularity Snacks

Each milestone ends with a **macOS build** Dino plays, plus a short checklist of what to test.
The vision changed on 2026-12-05 (planet start, first person, Dyson sphere). See `GAME_DESIGN.md`.

## M0 — Setup ✅
- [x] Godot 4.7 project, folder layout, `.gitignore`, export presets (macOS first)
- [x] Headless test runner + screenshot script
- [x] GitHub repo (LinuxDino/gravity)

## M1 — Black hole visual test ✅ (waiting for Dino's approval)
- [x] Black hole: lensing shader + photon ring
- [x] Accretion disk with Doppler beaming + glow
- [x] Procedural starfield
- [x] Some asteroids spiraling in with particle trails
- [x] Simple orbit camera with controller
- [ ] Physics accuracy pass from `BLACK_HOLE_PHYSICS.md` (after Dino's first look)
- **Gate:** Dino approves the look.

## M2 — Co-op + voice test ("does multiplayer work?") — built, waiting for Steam playtest
- [x] GodotSteam integrated (GDExtension 4.24, app ID 480)
- [x] Host/join through a Steam lobby + invite (code done; needs a real Steam test by Dino)
- [x] 2 first-person players walk on a small round planet (gravity toward its center), synced (verified over LAN with 2 instances)
- [x] Placeholder funny avatar (bobble-head helmet, player color, name tag, glowing visor when talking)
- [x] Proximity voice: Steam Voice path + LAN mic path (LAN path verified with a test tone)
- [x] Time-dilation pitch near a test black hole (playback rate = (speaker/listener dilation)^1.5)
- **Gate:** voice is clear and synced. If not → switch to the Unity fallback now.

## M3 — Planet prototype ("is destroying a planet fun?") — built, waiting for playtest
- [x] First-person controller on a sphere: walk, jump, jetpack (with flame + sound)
- [x] Destructible layered planet (crust / mantle / deep core): cube-sphere tiles, option B from `TECH_DECISIONS.md`
- [x] Snack-o-Matic multi-tool: mining beam, tractor grab/carry, throw (beams visible to everyone)
- [x] Compressor core: feed it, density meter, silly quips, **collapse into a black hole**
- [x] Hole above the planet: gravity pull, Hawking-style evaporation, feeding, pop + refund, spaghettification
- [x] Basic sounds (Kenney CC0 + procedural), music, camera shake
- [x] UI pass: Kenney theme, fonts, HUD objective panel, crosshair, menu with live black hole
- **Gate:** the first 30 minutes (Acts 0–1) are fun solo, more fun with a friend.

## M4 — Eat the Planet (Act 2) — built, waiting for playtest
- [x] Resources by layer (rock / metal / crystal), shared team inventory, pocket rocks (Y / E)
- [x] Build mode (ghost preview, build bar) + automation tier 1: Auto-Miner (self-digging shaft), Rock Magnet (instead of conveyors: easier on a sphere and co-op friendly), Snack Cannon (launcher)
- [x] The planet visibly gets eaten: tidal stripping that grows with the hole, planetquake at 30%, goal at 60%, gravity weakens
- [x] Hole stability: evaporation, starving, popping, rebuilding; growth diminishes with size; mass cap while over the planet
- [x] Save/load (JSON), autosave, "Continue saved planet"
- **Gate:** eating a whole planet with friends feels great.

## M5 — Liftoff (Act 3) — built, waiting for playtest
- [x] Manufacturing chain: Fabricator crafts plates, circuits, thrusters (whatever the ship still needs)
- [x] Launch Pad assembles the goofy JUNK-01 in stages; fly it in co-op (pilot + 3 passengers, authority hand-off, stabiliser)
- [x] Asteroid belt (orbiting physics bodies) and a heavy moon: ship tractor beam, tow, fling, co-op pulling power
- [x] Team upgrades (mining, jetpack, ship thrusters, tractor) from the pause menu
- [x] Avatar customizer v1: suit color, visor tint, helmet shape, 5 silly hats, wave + dance emotes (synced)

## M6 — Dyson Sphere (Act 4) — built, waiting for playtest
- [x] Energy system: accretion rate (feed faster = brighter disk), Accretion Collectors, Dyson panels
- [x] Dyson Uplink launches panels onto three gyroscope rings around the hole; output tied to the feeding rate; goal 24 panels
- [x] Energy powers automation: miners, cannons and fabricators run 2× while the team has energy

## M7 — Galaxy + Ending (Acts 5–6) — built, waiting for playtest
- [x] Automation tier 2: Drone Bay (drones tow asteroids/rocks into the hole). Mass drivers / slingshot rings parked in IDEAS.md
- [x] "Multiple systems" as Snack Corp deliveries: planetoids, burning stars, rogue black holes (merger + gravitational-wave shockwave)
- [x] Galaxy-fed meter → overload countdown → Big Bang ending + credits
- [x] New Universe+: the next universe keeps upgrades (+1) and starting resources
- **Gate:** a full run takes 4–6 hours and the pacing holds.

## M8 — Polish & Steam — in progress
- [x] Menus, settings (volumes, sensitivity, invert Y, FOV, fullscreen, quality presets), rebinding
- [x] Customizer v2: hats unlocked by milestones (first black hole, 60% planet, Dyson sphere)
- [x] Music (2 CC0 ambient tracks) + SFX pass (Kenney CC0 + procedural footsteps/landing)
- [x] Black hole shader physics pass (temperature profile, beaming, lensing fade)
- [ ] Steam app ID, achievements, store page, trailer capture (needs a real app ID)
- [x] Windows + Linux export presets (`tools/export.sh all`)
- [ ] macOS signing/notarization (needs Dino's Apple Developer account)
- [ ] Playtests with friends → balance the pacing (all numbers in `scripts/gameplay/balance.gd`)

## M9 — Factory & progression (Dino's playtest batch, Dec 2026) — in progress
Requested by Dino after the look pass ("looks way better, but continue"). Overrides the
"one milestone at a time" rule for this batch.
- [x] Space feels full: decorative asteroid belt + overhead debris ring + far field (MultiMesh, no physics); 44 catchable asteroids
- [x] Bigger JUNK-01 (1.45x) with a first-person interior: cockpit deck, dash with live screens, stick/throttle, 3 passenger seats, windows, airlock
- [x] Ore deposits: copper (outcrop mounds + underground) and gold (deep, a few outcrops); ore chunks pocket as copper/gold
- [x] Workbench: hand-crafting panel (wire, plates, circuits, thrusters, Research Data)
- [x] Conveyors: two-click chained placement, snapping to belts/cannon hoppers/miners/compressor, raise/lower, ramps, intake funnel
- [x] Skill tree (4 branches, 14 skills, all with real effects), Research Data from milestones + gold
- [x] Achievements (17), local per player, Steam hook ready for a real app ID
- [ ] Dino playtest: belt placement feel on controller, ore balance, skill costs
