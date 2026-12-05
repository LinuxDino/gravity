# Singularity Snacks 🕳️🍪

*Feed the void. Together.*

A stylized 3D co-op space game. You and up to 3 friends pilot tiny tug ships and feed a black hole: asteroids, moons, planets, stars. The more it eats, the bigger it gets, until it swallows the galaxy.

- Simple, addictive core loop
- Controller-first
- 2–4 player online co-op over Steam
- Proximity voice chat: near the event horizon your voice slows down and drops in pitch (time dilation)
- Made in Godot 4

**Status:** idea and planning. See `docs/ROADMAP.md`.

**Credits:** game direction by Dino (LinuxDino). Built with Claude.

## Dev commands
```bash
tools/test.sh                      # headless tests
tools/screenshot.sh out.png -- --yaw=0.6 --pitch=-0.2 --dist=75   # real-renderer screenshot
tools/export.sh macOS              # build/macos/SingularitySnacks.zip
```
