# Game Design — Singularity Snacks

## Pitch
"You and your friends feed a black hole until it eats the galaxy."

## Inspiration
- **Moon Sweepers** (Oct 2026, co-op, clean the Moon starting with a toothbrush): huge success from a silly one-line idea + satisfying progression + automation + friends.
- "Eat things and grow": Katamari Damacy, Hole.io, Donut County.
- Co-op proximity-voice hits: R.E.P.O., Lethal Company, PEAK.

## Pillars
1. **Satisfying:** stuff falls in, the hole grows, everything glows. Every throw feels good.
2. **Scale:** you start feeding it pebbles and end up feeding it stars.
3. **Friends:** it's more fun together, and voice chat is part of the game.
4. **Real astro, made fun:** real black hole physics as gameplay (lensing, time dilation, spaghettification, Hawking radiation).

## Core loop
1. Fly your tug ship (controller, 6DOF-light: simple, not a flight sim).
2. Grab objects with a tractor beam.
3. Throw or tow them into the black hole.
4. The hole gains mass and grows → the event horizon expands → bigger objects come within reach.
5. Collect **Hawking radiation** (currency) given off by the hole.
6. Spend it on upgrades and automation.
7. Repeat on a bigger scale.

## Scale ladder (stages)
1. **Dust & Pebbles:** tutorial, a tiny hole
2. **Asteroid Belt**
3. **Moons**
4. **Planets:** need several players to tow
5. **Stars:** dangerous, hot
6. **Other black holes:** merging (gravitational wave shockwave!)
7. **Galaxy core:** the ending / prestige

Each stage visibly changes the scene: the hole's size, disk brightness, lensing strength and music.

## Mechanics
- **Tractor beam:** grab, tow, throw. Bigger objects need upgraded beams or more players pulling together.
- **Gravity:** everything near the hole gets pulled. Throwing well uses orbits and slingshots.
- **Spaghettification:** fly too close and your ship gets stretched (funny, visible), then eaten. Respawn after a short delay. Friends can pull you out with a tow line if they're fast.
- **Hawking radiation:** glowing particles from the hole. Fly through them to collect.
- **Automation (mid/late game):** tractor drones, mass drivers that fire asteroids in, gravity-slingshot rings, asteroid mining rigs. From hands-on to running a cosmic conveyor belt.
- **Accretion disk:** shows how much the hole is eating. Feed faster → brighter, hotter disk → bonus multiplier.

## Proximity voice (signature feature)
- Voices are 3D positional: far away is quiet, close is loud.
- **Time dilation:** the closer a speaker is to the event horizon, the slower and lower their voice sounds to others. At the edge it almost freezes.
- Optional: a light radio-static filter at long range.

## Controls (controller-first)
- Left stick: move · Right stick: look
- Triggers: thrust up/down or boost
- RB: tractor beam grab/release · RT (hold): throw charge
- LB: ping a spot for friends
- Keyboard and mouse should also work, but the controller is the main focus.

## Art direction
- Clean stylized 3D, dark space, strong glow. Think "pretty science documentary meets toy."
- Black hole: gravitational lensing, bright accretion disk with Doppler beaming (one side brighter), photon ring.
- Ships: small, cute, readable, with a color per player.
- All procedural or shader-made where possible.

## Session feel
- Short sessions are fine (15–30 min), with progress saved.
- Solo is playable; co-op is better.

## Open questions (Dino decides)
- Ship style: cute toy or sleek sci-fi?
- Humor level: silly (snacks, a hungry hole with a face?) or calm and pretty?
- Single endless world or stage-based runs with prestige?
