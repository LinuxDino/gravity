# Playtest checklist (for Dino)

Build: `tools/export.sh all` (or grab the macOS zip from a build). Host with Steam running, or use Host LAN / Join LAN.
Dev shortcuts (command line, after `--`): `--dev-hole`, `--dev-machines`, `--dev-ship`, `--dev-pilot`, `--dev-dyson`, `--dev-galaxy` jump to later acts.

## Act 0-1: Stranded + The Forge (target: first black hole in ~25-35 min)
- [ ] Walking, jumping, jetpack on the round planet feel OK on the controller?
- [ ] Mining (RT) and grabbing (hold LT) and throwing (RT while holding) feel good?
- [ ] Is it clear what to do? (objective panel top right)
- [ ] How long until the collapse? Too fast / too slow?
- [ ] Does the collapse moment feel big enough?

## Act 2: Eat the Planet
- [ ] Is keeping the tiny hole alive stressful in a fun way? (it pops if starved)
- [ ] Build mode (D-pad up): Auto-Miner, Rock Magnet, Snack Cannon. Easy to place?
- [ ] Does watching the planet get torn apart feel satisfying? (planetquake at 30%)

## Act 3: Liftoff
- [ ] Fabricator + Launch Pad: is the part grind OK?
- [ ] Flying JUNK-01: controls OK? Tractor + fling asteroids, pull the moon together
- [ ] Customizer + hats + emotes: funny?

## Act 4-6: Dyson sphere, galaxy, Big Bang
- [ ] Dyson Uplink panels: is 24 panels a good goal?
- [ ] Drone Bay + Delivery Beacon: stars, planetoids, black hole merger shockwave
- [ ] Overload countdown + Big Bang ending: does it land?
- [ ] Total length: closer to 4-6 h? Where did it drag?

## Co-op + voice
- [ ] Invite via Steam works, voice is clear, time dilation near the hole is audible
- [ ] Anything out of sync between players?

Tell Claude the times and the "meh" moments; balance lives in `scripts/gameplay/balance.gd`.
