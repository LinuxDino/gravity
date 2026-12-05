# Research Summary (2026-12-05)

5 research agents compared Godot 4.7, Unity 6 and Unreal 5.8 for this game.

| | Godot 4.7 | Unity 6 | Unreal 5.8 |
|---|---|---|---|
| Claude builds it | Best: all text, CLI builds, no license | OK: license even in CI, AI tools still beta | Worst: binary Blueprints/assets |
| Clean space look | Yes: bloom, particles, MIT black hole shader | Yes: URP + VFX Graph | Best FX, overkill |
| Steam co-op | GodotSteam, free | Proven (R.E.P.O., PEAK, Moon Sweepers) | Built-in, free |
| Proximity voice | Steam Voice, free, least proven | Dissonance (~$120), proven | Fiddly or a paid plugin |
| Cost | Free forever | Free under $200K | Free under $1M, then 5% |
| Hardware | Light | Medium | Heavy (32 GB RAM rec.) |

## Key findings
- **Godot 4.7** (June 2026): HDR output, AreaLight3D. 4.6: better glow, tunable AgX, reworked SSR. 4.5: stencil buffer, SMAA, shader baker.
- Good-looking Godot 3D games: PVKK (Dome Keeper devs), Road to Vostok (moved from Unity to Godot).
- Black hole shaders for Godot exist: "Black Hole Extended" (MIT), with lensing, accretion disk, redshift and Doppler beaming.
- AI agents + Godot: developers report that Claude Code builds whole Godot games from the CLI. Engine screenshots help the AI fix bugs. Human playtesting still finds things tests miss.
- Unity's official MCP is open beta, needs a running editor and Unity Cloud. A Claude Code test showed lighting, material and scale errors.
- Unreal MCP is experimental and runs inside the editor. Blueprints are binary.
- GodotSteam: SteamMultiplayerPeer for P2P; SteamVoice node in GodotSteamKit (May 2026). The expressobits steam-multiplayer-peer was paused in Dec 2025, so use GodotSteam's.
- Co-op hits: Moon Sweepers (Unity, 2-person studio), R.E.P.O. (Unity, Photon PUN + Photon Voice), PEAK (Unity 6, Photon), Lethal Company (Unity, NGO + Dissonance, unconfirmed), Schedule I (Unity, FishNet). RV There Yet? (Unreal).
- Unity: 6.3 LTS current, 6.7 LTS due end of 2026. URP gets the focus, HDRP is feature-frozen. Personal is free up to $200K. Runtime fee cancelled.
- Vivox: free up to 5K PCU, no hard cap. Dissonance: one-time price, Steam P2P support.
- Unreal: 5.8 current, UE6 Early Access targeted for the end of 2027. 5% royalty above $1M.

## Sources
- https://godotengine.org/releases/4.5/
- https://godotengine.org/releases/4.6/
- https://digitalproduction.com/2026/06/23/godot-4-7-turns-up-hdr/
- https://godotengine.org/showcase
- https://godotshaders.com/shader/black-hole-extended/
- https://dev.to/abagames/godot-is-well-suited-for-game-development-with-ai-coding-agents-2lcm
- https://thebrandonwu.substack.com/p/building-a-visual-novel-with-claude
- https://mcpservers.org/servers/Coding-Solo/godot-mcp
- https://unity.com/blog/unity-ai-mcp-how-to-get-started
- https://dev.classmethod.jp/en/articles/unity-mcp-tps-game-claude-code-modification/
- https://dev.epicgames.com/documentation/unreal-engine/unreal-mcp-in-unreal-editor
- https://godotsteam.pages.dev/blog/2026/05/14/speaking-of-voice-and-godotsteamkit/
- https://godotsteam.pages.dev/tutorials/godotsteamkit/voice/
- https://github.com/expressobits/steam-multiplayer-peer
- https://assetstore.unity.com/packages/tools/audio/dissonance-voice-chat-70078
- https://unity.com/products/vivox
- https://unity.com/products/pricing-updates
- https://unity.com/topics/render-pipelines-strategy-for-2026
- https://blog.photonengine.com/r-e-p-o-multiplayer-success-powered-by-photon/
- https://landfall.se/peak-faq
- https://moonsweepersgame.com/about/
- https://www.unrealengine.com/en-US/license
- https://www.unrealengine.com/news/the-road-to-ue-6
- https://dev.epicgames.com/documentation/unreal-engine/hardware-and-software-specifications-for-unreal-engine
- https://dev.epicgames.com/documentation/en-us/unreal-engine/voice-chat-with-epic-online-services
