# Game Design — Singularity Snacks

## Pitch
"Stranded on a planet, you and your friends build a black hole, feed it the planet, then the galaxy, until it blows up the universe."

A first-person co-op survival-factory game. You start on foot and end up running a galaxy-wide feeding machine around a black hole wrapped in a Dyson sphere.

## Pillars
1. **Build it, feed it, keep it alive.** The black hole is your project, your power plant and your pet. It needs you all the time.
2. **Scale.** You start with a hand tool on one planet and finish with automation that eats stars.
3. **Destruction feels good.** Planets crumble, chunks fly, the hole grows and everything glows.
4. **Friends.** Co-op with proximity voice is part of the game, not an extra.
5. **Real astro, made fun.** Real black hole physics drives the gameplay (see `BLACK_HOLE_PHYSICS.md`).

## Format
- **2–4 player online co-op** (Steam). Solo also works.
- **First-person.** Controller-first, keyboard and mouse also work.
- **Main story: 4–6 hours.** Groups finish it in 2–3 evenings. Sessions of 15–60 min with saves.
- **After the ending:** endless mode / New Universe+ (start over with bonuses).

## The run (acts and target times)

| Act | Name | What happens | Target time |
|---|---|---|---|
| 0 | **Stranded** | A ship flies past and drops you on a small planet with a drop pod and basic tools. Tutorial: walk, mine, carry, build. | 0:00–0:10 |
| 1 | **The Forge** | Build a **compressor core**. Mine the planet and feed the core. A density meter fills. At the threshold the core collapses: **first black hole**. | 0:10–0:35 |
| 2 | **Eat the Planet** | The new hole is tiny and evaporates fast, so feed it constantly. Set up miners, ray guns, launch rails and rockets to send the planet up into it. The planet crumbles layer by layer (crust → mantle → core). | 0:35–1:30 |
| 3 | **Liftoff** | Build your first ship from manufactured parts. Leave the dying planet. Catch asteroids and moons, tow and throw them in. Upgrade the ship and tools. | 1:30–2:30 |
| 4 | **Dyson Sphere** | Build a Dyson swarm/shell around the hole. It harvests energy from the accretion disk. Energy now powers everything: factories, drones, launchers. Feeding more = more energy. | 2:30–3:45 |
| 5 | **Galaxy** | Automate across systems: drone fleets, mass drivers, slingshot rings. Feed planets, stars and other black holes (mergers!). | 3:45–5:15 |
| 6 | **Overload** | The hole becomes unstable. Final push to feed the galaxy core. It explodes: Big Bang ending. Then New Universe+. | 5:15–6:00 |

The first black hole must happen in the first ~30 minutes. That's the hook.

## Core loops
- **Minute to minute:** mine → carry/throw/launch → feed → watch the hole react.
- **Session:** build automation so feeding runs without you, then go do the next thing.
- **Run:** grow the hole up the scale ladder, unlock new tech by reaching mass milestones.

## Key mechanics

### The black hole
- **Creating it:** real black holes form when mass is squeezed inside its Schwarzschild radius (Earth would have to fit in a 9 mm marble). In game: the compressor core crushes material; when density passes the threshold it collapses.
- **Shrinking (Hawking evaporation):** real physics: small holes radiate faster and die faster. In game the hole loses mass all the time, fast when small, slow when big. Early it's fragile, later it's stable. A natural difficulty curve.
- **If it starves:** it shrinks and output drops. If it fully evaporates, it pops in a bright flash and you must rebuild a core (big setback, not game over).
- **Growing:** mass → bigger horizon → stronger gravity → bigger lensing, brighter disk. Feeding faster makes the disk hotter and gives more energy.
- **Gravity:** pulls loose objects, debris and players. Fly or walk too close and you get spaghettified (funny, visible), then respawn. Friends can pull you out.

### Getting material to the hole
Progression of feeding methods, from hands-on to automated:
1. Throw by hand (gravity gun / tractor beam)
2. Carts and conveyors to the core
3. Ray guns / launch beams that lift chunks into orbit
4. Launch rails and rockets
5. Ships towing asteroids and moons
6. Drones, mass drivers, slingshot rings (galaxy scale)

### Destroying the planet
- The planet is made of layers: crust, mantle, core. Each layer has different resources.
- Mining and launching visibly removes the planet. It shrinks, cracks and eventually breaks apart.
- When the planet is almost gone you must already have your ship. That's the Act 2 → 3 pressure.

### Resources and manufacturing
- **Raw:** rock (feed mass), metal, ice, crystals, exotic matter (deep core, late game).
- **Manufactured:** plates, circuits, thrusters, panels, Dyson segments.
- Everything can either be fed to the hole (mass) or used to build (progress). That choice is the core tension.
- **Energy:** early from solar/fuel; after the hole from accretion collectors; later from the Dyson sphere.

### Ores, crafting and conveyors (Acts 1–3)
- **Ore deposits:** copper sits near the surface (green patina mounds you can spot from afar), gold is deeper (a few glinting outcrops hint it exists). Drilling inside a deposit spits ore chunks instead of plain rock.
- **Workbench:** walk up and press Interact. Hand-crafts wire (copper), plates, wired circuits, thrusters and **Research Data** (gold + crystal). The Fabricator keeps auto-crafting ship parts; the Workbench is the manual, player-driven side.
- **Conveyors:** click a start, then an end; placement chains. Ends snap to other belts, cannon hoppers, miners and the compressor. Raise/lower (R/F, D-pad) makes ramps. Rocks ride along and drop into whatever the belt feeds. Loose rocks near a belt's start get sucked on (miner output, thrown rocks).

### Skill tree and achievements
- **Skill tree (team-wide):** Mining (Mining Beam, Prospector, Big Bore, Turbo Miners), Mobility (Jetpack, Moon Boots, Ship Thrusters, Tractor), Industry (Greased Belts, Overclock, Mega Magnets), Science (Lab Rat, Hole Whisperer, Snack Science). Costs mix materials and **Research Data**.
- **Research Data:** milestones pay it out (hole born, quake, ship, planet eaten, Dyson sphere, mergers) and gold turns into it at the Workbench. The tree carries over into the next universe.
- **Achievements (per player):** 17 badges from "Snack Attack" to "The Big Bang", saved locally; Steam achievements once there's a real app ID.

### Ship (Act 3+)
- Co-op ship (~15 m) with a real interior: the pilot sits on a raised deck under the bubble canopy with a dash (speed, hole distance, altitude/crew screens), stick and throttle; three passengers ride in the cabin behind.
- Upgrades: thrust, tractor beam strength, cargo, shielding against tidal forces.
- Big objects need several players pulling together.

### Dyson sphere (Act 4+)
- Built from segments around the hole. Each segment adds energy output.
- Energy unlocks and powers automation. Output depends on how much the hole is eating.

### Proximity voice (signature feature)
- 3D positional voices: far is quiet, close is loud.
- **Time dilation:** the closer a speaker is to the event horizon, the slower and lower their voice sounds (pitch = speaker dilation / listener dilation, exaggerated so it's audible).
- Optional light radio static at long range or through the ship's comms.

## Scale ladder
pebbles → planet rock → asteroids → moons → planets → stars → black hole mergers → galaxy core.
Each step changes the hole's size, disk brightness, lensing strength and the music.

## Controls (controller-first, first-person)
- Left stick: move · Right stick: look
- A: jump / jetpack · B: crouch
- RT: use tool (mine / beam) · LT: secondary (throw / aim)
- RB / LB: switch tool / machine · Y: interact (pocket, board, workbench)
- D-pad up: build menu · D-pad left/right: emotes, or lower/raise a conveyor while building
- Start: pause (skill tree, achievements, settings)
- Keyboard + mouse: WASD, mouse look, LMB/RMB tools, E interact, Tab build menu, R/F raise/lower conveyors.

## Tone and humor
- **A bit silly.** The universe is pretty and the physics is real, but the people in it are goofy. Silly snack names, the hole reacting to what it eats, funny deaths (spaghettification, getting yeeted into orbit), playful UI text.
- Not a joke game: the black hole itself stays beautiful and a bit scary.

## Avatars and customizer
- Funny, chunky, readable characters in space suits, like the goofy co-op crews in Moon Sweepers or Gamble With Your Friends (our own designs, procedural, no copied art).
- Big expressive helmets/visors, wobbly animations, ragdoll when hit or spaghettified.
- **Customizer:** body shape, suit color, helmet/visor style, hats and silly accessories, emotes. Unlock more cosmetics by feeding milestones.
- Friends must be easy to tell apart at a distance (player color + silhouette).

## Art direction
- Clean stylized 3D, dark space, strong glow. "Pretty science documentary meets toy."
- Black hole: gravitational lensing, bright accretion disk with Doppler beaming, photon ring (done in M1).
- Planets: stylized, readable layers, satisfying crumble.
- All procedural or shader-made where possible.

## Ending
The hole eats the galaxy and becomes unstable. Real big black holes don't explode, so this is the sci-fi part: an overload triggers a **Big Bang**. Credits roll over the new universe. Then **New Universe+**: start a new run with permanent bonuses (endless mode).

## Decided (2026-12-05)
- **Ship:** starts as a goofy junk-heap ship, gets sleeker as you upgrade it.
- **Story:** Snack Corp, a silly mega-corp, drops you as cheap contractors: "Build us a black hole." They want the energy.
- **Starving:** a setback, never game over. The hole pops; rebuild the core.

## Open questions (Dino decides)
- Does each player have their own role, or is everyone equal?
