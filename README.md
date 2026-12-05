# Singularity Snacks 🕳️🍪

*Feed the void. Together.*

A first-person co-op space game. Stranded on a planet, you and up to 3 friends build a black hole, feed it the planet, build a ship, wrap the hole in a Dyson sphere and feed it the galaxy, until it blows up the universe.

- Start on foot, end up automating a galaxy
- The black hole evaporates, so you have to keep feeding it
- Controller-first, first-person
- 2–4 player online co-op over Steam, solo works too
- Proximity voice chat: near the event horizon your voice slows down and drops in pitch (time dilation)
- Main story 4–6 hours, then endless mode
- Made in Godot 4

**Status:** M0 setup, M1 black hole visuals and M2 co-op/voice build done (M2 waiting for a Steam playtest). See `docs/ROADMAP.md`.

**Credits:** game direction by Dino (LinuxDino). Built with Claude.

## Dev commands
```bash
tools/test.sh                      # headless tests
tools/screenshot.sh out.png -- --yaw=0.6 --pitch=-0.2 --dist=75   # real-renderer screenshot
tools/net_smoke.sh                 # 2 game instances over LAN: players + voice sync
tools/export.sh macOS              # build/macos/SingularitySnacks.zip
```
