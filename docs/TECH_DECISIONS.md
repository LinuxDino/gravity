# Tech Decisions — Singularity Snacks

Decided 2026-12-05 after a 5-angle research pass (see `RESEARCH.md`).

## Engine: Godot 4.7
**Why**
- **AI-driven development:** scenes, resources, scripts and shaders are plain text, so Claude can read, write and diff all of it. Unity's YAML/GUID files and Unreal's binary Blueprints are much harder for an AI agent.
- **Headless CLI:** import, run tests and export with no editor GUI and no license login. Works in a Linux cloud workspace.
- **Visuals are enough:** Forward+ renderer, HDR glow (4.6 improved it), AgX tonemapping, GPU particles, volumetric fog, compositor effects, HDR output (4.7). A stylized space scene is mostly emissive + bloom + shaders, which Godot handles well.
- MIT-licensed black hole shaders already exist (e.g. "Black Hole Extended" on godotshaders.com) as a starting point.
- Free, open source, light on hardware.

**Accepted weaknesses**
- No photorealistic GI like Unreal's Lumen (not needed).
- Smaller asset store (we go procedural anyway).
- No official console export (third-party porters later, if ever).
- Transparent sorting is per object, so watch layered glow.

## Networking: GodotSteam + SteamMultiplayerPeer
- Steam P2P via Steam lobbies and invites. No servers to run or pay for.
- Host-authoritative: the host simulates the black hole and physics; clients send input and get state.
- Needs the GodotSteam editor build (precompiled) or a module compile.
- Testing uses Steam app ID 480 (Spacewar).

## Voice: Steam Voice via GodotSteam
- Capture and encode with the Steam Voice API (GodotSteamKit has a SteamVoice node, May 2026). Send packets over our own networking.
- Playback: one `AudioStreamPlayer3D` per remote player, on its own audio bus.
- Time dilation: `AudioEffectPitchShift` (and maybe a low-pass filter) on each player's bus, driven by that player's distance to the event horizon.
- **Risk:** least battle-tested voice path of the 3 engines. That's why it gets tested in Milestone 2.

## Fallback: Unity 6 LTS + FishNet + Dissonance
Use only if Milestone 2 shows Godot voice/co-op can't work well.
- Every recent co-op hit checked (Moon Sweepers, R.E.P.O., PEAK, Lethal Company) is Unity.
- URP + VFX Graph would handle the visuals.
- Dissonance is a one-time asset purchase with Steam P2P support.
- Downsides: license activation needed even for CI builds, YAML/GUID scenes are harder for the AI, the official AI/MCP tools are still beta.

## Why not Unreal 5
Best effects, but: binary Blueprints and assets (hard for the AI), heavy hardware (32 GB RAM recommended), proximity voice is fiddly or needs a paid plugin, weaker Linux workflow. Overkill for this game.

## Rendering plan
- Black hole: full-screen or sphere-mesh ray-marched lensing shader + photon ring.
- Accretion disk: thick volumetric-looking disk, additive blend, Doppler beaming, temperature-based color.
- Starfield: procedural sky shader (gets lensed).
- Glow: WorldEnvironment glow + AgX tonemapping.
- Particles: GPU particles with attractors for matter spiraling in.
- Quality presets (Low/Med/High) mainly scale the lensing ray-march steps.

## macOS notes
- Dino plays on a Mac (Apple Silicon). Export a macOS universal build for every milestone.
- Distribution to others later needs an Apple Developer account, code signing and notarization.
- Controller: test the Godot input map with Dino's controller early (Milestone 1).

## Tooling
- GDScript with static typing on.
- Tests: a small custom headless runner (`tests/run_tests.gd`), or GUT if it gets bigger.
- Headless screenshots for visual checks.
- GitHub repo under LinuxDino. CI later: export macOS/Windows/Linux builds on tag.

## New for the planet-start design (2026-12-05)
Decided:
- **First-person player:** `CharacterBody3D` with `up_direction` set each frame to point away from the planet center (spherical gravity). Later the same controller works in zero-g/ship gravity.
- **Gravity:** one gravity system for everything: planet gravity near planets, Paczyński–Wiita gravity near the black hole (Φ = −GM/(r − r_s), see `BLACK_HOLE_PHYSICS.md`).
- **Hole evaporation:** game-tuned Hawking loss, dM/dt = −k / M² (clamped), so small holes are fragile and big ones stable.
- **Networking:** unchanged (host-authoritative). The host owns planet destruction and the hole; clients get chunk-removal events, not full meshes.

To decide in M3 (prototype both if needed):
- **Destructible planet:**
  - A) Voxel sphere + marching cubes in chunks (most freedom, heavier, needs a C++/GDExtension or a careful GDScript/compute-shader mesher).
  - B) Layered shell of pre-cut chunks (crust/mantle/core pieces that break off as rigid bodies; cheaper, very "throwable", less free-form digging).
  - Leaning B for M3 (fits the "throw it into the hole" loop and is easy to sync), A only if digging feels too limited.
- **Large scale:** floating-origin or per-system scenes once we leave the planet (M5).

## M2 implementation notes (2026-12-05)
- **GodotSteam:** the GDExtension plugin (v4.24-gde, `addons/godotsteam/`) instead of the custom editor build. Works with stock Godot 4.7 and stock export templates. Moved to Codeberg (codeberg.org/godotsteam).
- **Transports:** `Net` autoload: Steam (lobby + `SteamMultiplayerPeer`), ENet (LAN/localhost, also used for automated two-instance tests: `tools/net_smoke.sh`), or offline (solo).
- **Replication:** `MultiplayerSpawner` with a custom spawn function on the host; each player owns its body (`MultiplayerSynchronizer`, 30 Hz). Clients load the world before connecting.
- **Voice:** Steam path sends Steam's Opus packets over our RPCs (unreliable ordered, channel 2). LAN path sends 16 kHz PCM. Playback is an `AudioStreamGenerator` on an `AudioStreamPlayer3D` on the avatar's head.
- **Time dilation:** changed from `AudioEffectPitchShift` to the player's `pitch_scale` (slows speed AND pitch together, like real time dilation). Audio that arrives faster than it plays is dropped so latency can't build up. No per-player bus needed.

## M3 implementation notes
- **Destructible planet = option B:** 3 layers × 6 cube faces × 16×16 tiles (4,608 prisms). Each tile has its own convex shape owner on one StaticBody3D; meshes are rebuilt per layer-face (18 MeshInstances) when a tile breaks. Host owns tile HP; removals are reliable RPCs; late joiners get the removed list.
- **Rocks:** RigidBody3D on the host (custom gravity via `Gravity.at`), kinematic followers on clients (MultiplayerSynchronizer, 20 Hz). Spawned by a MultiplayerSpawner with a custom spawn function. Capped by `Balance.MAX_ROCKS`.
- **Tool requests:** clients send `request_mine/grab/release/throw` RPCs to the host; the host validates distance.
- **Tuning:** everything lives in `scripts/gameplay/balance.gd`.
- **UI:** `ui/theme.tres` is generated by `tools/build_theme.gd` from the Kenney UI pack and fonts. Regenerate after changing it.
