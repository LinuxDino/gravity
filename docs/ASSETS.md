# Free Assets — Singularity Snacks

Sourced Dec 2026 for UI, icons, fonts, SFX and music. Art stays procedural.
License rule: **CC0 first**, CC-BY ok (credit below), SIL OFL / Apache 2.0 ok for fonts. No NC, no "personal use only", no store or ripped assets.

## Verification status (read first)

The research sandbox could reach **raw.githubusercontent.com**, but **kenney.nl, opengameart.org and game-icons.net were blocked** by its network allow-list. So:

- **Verified here (HTTP 200, file downloaded):** all Google Fonts URLs and all game-icons SVG URLs on raw.githubusercontent.com. License files were read from the same repos.
- **Kenney direct zips:** the URLs come from two public GitHub projects that copied them from the kenney.nl pages. One lists them as "verified 2026-09-21" (open-game-sfx-index). The other is newer (Crosshair Pack timestamp is Aug 2026). They could **not** be HEAD-checked from here. Kenney zip URLs contain a hash that changes when a pack is updated. If one returns 404, scrape the current link from the pack page (snippet below).
- **OpenGameArt music:** the license and file names come from search results of the OGA pages, not from a direct fetch. Direct file URLs follow OGA's fixed pattern `https://opengameart.org/sites/default/files/<filename>`. Confirm them with the scrape snippet once `opengameart.org` is allowed.

Scrape the current direct link from a page (works for kenney.nl and opengameart.org):

```sh
# Kenney: prints the current zip URL for a pack
curl -sL https://kenney.nl/assets/ui-pack | grep -oE 'https://kenney\.nl/media/pages/assets/[^"]+\.zip' | sort -u
# OpenGameArt: prints every downloadable file on a page
curl -sL https://opengameart.org/content/space-echo | grep -oE 'https://opengameart\.org/sites/default/files/[^"]+' | sort -u
```

## Summary table

| # | Category | Pick | Author | License | Direct URL | Status |
|---|----------|------|--------|---------|------------|--------|
| 1 | UI kit (top) | UI Pack – Sci-Fi | Kenney | CC0 | https://kenney.nl/media/pages/assets/ui-pack-sci-fi/b67c2acd31-1724181109/kenney_ui-pack-space-expansion.zip | from GitHub issue, not HEAD-checked |
| 1 | UI kit | UI Pack (2024 remake) | Kenney | CC0 | scrape from https://kenney.nl/assets/ui-pack | no hash URL found |
| 1 | Crosshairs | Crosshair Pack | Kenney | CC0 | https://kenney.nl/media/pages/assets/crosshair-pack/5ef74bd405-1785950072/kenney_crosshair-pack.zip | from GitHub issue |
| 1 | Cursors | Cursor Pack | Kenney | CC0 | scrape from https://kenney.nl/assets/cursor-pack | no hash URL found |
| 2 | Icons (top) | game-icons.net (individual SVGs) | Lorc, Delapouite, Sbed + others | CC-BY 3.0 | `https://raw.githubusercontent.com/game-icons/icons/master/<author>/<name>.svg` | **verified 200** |
| 2 | Icons | Game Icons | Kenney | CC0 | https://kenney.nl/media/pages/assets/game-icons/1ebf9c14af-1677661579/kenney_game-icons.zip | from GitHub issue |
| 3 | Title font (top) | Lilita One | Juan Montoreano | SIL OFL 1.1 | https://raw.githubusercontent.com/google/fonts/main/ofl/lilitaone/LilitaOne-Regular.ttf | **verified 200** |
| 3 | Title font alt | Fredoka (variable) | Milena Brandão, Hafontia | SIL OFL 1.1 | https://raw.githubusercontent.com/google/fonts/main/ofl/fredoka/Fredoka%5Bwdth,wght%5D.ttf | **verified 200** |
| 3 | UI font (top) | Nunito (variable) | Vernon Adams, Cyreal, Jacques Le Bailly | SIL OFL 1.1 | https://raw.githubusercontent.com/google/fonts/main/ofl/nunito/Nunito%5Bwght%5D.ttf | **verified 200** |
| 3 | UI font alt | Atkinson Hyperlegible Next | Braille Institute et al. | SIL OFL 1.1 | https://raw.githubusercontent.com/google/fonts/main/ofl/atkinsonhyperlegiblenext/AtkinsonHyperlegibleNext%5Bwght%5D.ttf | **verified 200** |
| 3 | Fonts bundle | Kenney Fonts | Kenney | CC0 | https://kenney.nl/media/pages/assets/kenney-fonts/8d5435c213-1677661710/kenney_kenney-fonts.zip | from GitHub issue |
| 4 | SFX sci-fi (top) | Sci-Fi Sounds | Kenney | CC0 | https://kenney.nl/media/pages/assets/sci-fi-sounds/6b296f9ecf-1677589334/kenney_sci-fi-sounds.zip | third-party verified 2026-09-21 |
| 4 | SFX UI | Interface Sounds | Kenney | CC0 | https://kenney.nl/media/pages/assets/interface-sounds/fa43c1dd4d-1677589452/kenney_interface-sounds.zip | third-party verified 2026-09-21 |
| 4 | SFX impacts/footsteps | Impact Sounds | Kenney | CC0 | https://kenney.nl/media/pages/assets/impact-sounds/87b4ddecda-1677589768/kenney_impact-sounds.zip | third-party verified 2026-09-21 |
| 4 | SFX bleeps/power | Digital Audio | Kenney | CC0 | https://kenney.nl/media/pages/assets/digital-audio/216eac4753-1677590265/kenney_digital-audio.zip | third-party verified 2026-09-21 |
| 4 | SFX UI extra | UI Audio | Kenney | CC0 | https://kenney.nl/media/pages/assets/ui-audio/490d233f68-1677590494/kenney_ui-audio.zip | third-party verified 2026-09-21 |
| 5 | Music jingles | Music Jingles | Kenney | CC0 | https://kenney.nl/media/pages/assets/music-jingles/f37e530b9e-1677590399/kenney_music-jingles.zip | third-party verified 2026-09-21 |
| 5 | Music ambient (top) | Cosmic Navigation | Synth-thetic | CC0 | https://opengameart.org/sites/default/files/cosmic_navigation_loop.flac | URL built from OGA pattern + listed filename |
| 5 | Music ambient | Space Echo | Centurion_of_war | CC0 | https://opengameart.org/sites/default/files/space_echo.ogg | URL built from OGA pattern + listed filename |
| 5 | Music ambient | Galactic Temple | yd | CC0 | scrape from https://opengameart.org/content/galactic-temple (zip, ~1.1 MB, OGG + LMMS source) | filename unknown |

## Details per category

### 1. UI kit (menus, HUD, crosshairs, cursors)

**UI Pack – Sci-Fi (Kenney)** — top pick
- Page: https://kenney.nl/assets/ui-pack-sci-fi (the page shows License: Creative Commons CC0)
- License proof: Kenney page + https://creativecommons.org/publicdomain/zero/1.0/
- Direct: https://kenney.nl/media/pages/assets/ui-pack-sci-fi/b67c2acd31-1724181109/kenney_ui-pack-space-expansion.zip (the file is still named "space-expansion"; the 2.0 remake came out 20 Aug 2024)
- Size: ~1–2 MB (130 files: PNG + SVG). The old 2014 version on OGA was 768 KB.
- Use: HUD frames, panels, bars (density meter, energy, oxygen), buttons, sliders and checkboxes in sci-fi style. Tint with glow in a Godot `StyleBoxTexture` / `NinePatchRect`.
- Host: kenney.nl

**UI Pack (Kenney, 2024 remake)** — for friendly, rounded menus
- Page: https://kenney.nl/assets/ui-pack (CC0). 400+ sprites in 5 colors, PNG in two sizes + SVG.
- Direct: hash not found; scrape it (snippet above). The file is `kenney_ui-pack.zip`, ~1.1 MB (per the itch.io mirror).
- Use: the chunky, toy-like "Snack Corp" main menu, customizer and settings (buttons, sliders, checkboxes, tabs). It fits the silly tone better than the sci-fi kit. Use the sci-fi kit for in-world HUD and this one for front-end menus.
- Host: kenney.nl

**Crosshair Pack (Kenney)**
- Page: https://kenney.nl/assets/crosshair-pack (CC0). 200+ crosshairs.
- Direct: https://kenney.nl/media/pages/assets/crosshair-pack/5ef74bd405-1785950072/kenney_crosshair-pack.zip
- Size: ~1–2 MB
- Use: first-person reticle per tool (mining laser, grabber, build).
- Host: kenney.nl

**Cursor Pack (Kenney)**
- Page: https://kenney.nl/assets/cursor-pack (CC0). 150–180 cursors, PNG + SVG.
- Direct: scrape it; the file is `kenney_cursor-pack.zip`, ~0.73 MB.
- Use: mouse cursor in menus and the build menu (keyboard + mouse mode).
- Host: kenney.nl

Also worth a look later: **Kenney Input Prompts** (https://kenney.nl/assets/input-prompts, CC0) has Xbox/PlayStation/Switch/keyboard button glyphs. It fits a controller-first game. Scrape the zip URL the same way.

### 2. Icons (inventory, resources, tools)

**game-icons.net** — top pick (CC-BY 3.0, attribution needed per author)
- Page: https://game-icons.net — repo: https://github.com/game-icons/icons
- License proof: https://raw.githubusercontent.com/game-icons/icons/master/license.txt (read; says CC BY 3.0, except Viscious Speed and Zeromancer which are CC0) and https://creativecommons.org/licenses/by/3.0/
- Format: monochrome SVG (white on black). Recolor or strip the background rect, then import as SVG, or bake to PNG with Godot's SVG importer.
- Get only what we need from raw.githubusercontent.com. **All URLs below verified 200:**

| Need | File (prefix `https://raw.githubusercontent.com/game-icons/icons/master/`) | Author |
|------|------|--------|
| rock | `lorc/rock.svg`, `delapouite/stone-pile.svg`, `lorc/stone-block.svg` | Lorc / Delapouite |
| metal | `lorc/metal-bar.svg`, `lorc/anvil.svg` | Lorc |
| ice | `lorc/ice-cube.svg` | Lorc |
| crystal | `lorc/crystal-growth.svg`, `lorc/crystal-cluster.svg`, `lorc/crystal-bars.svg`, `lorc/emerald.svg` | Lorc |
| energy | `lorc/energise.svg`, `lorc/lightning-arc.svg`, `lorc/lightning-helix.svg` | Lorc |
| black hole | `lorc/vortex.svg`, `lorc/portal.svg` | Lorc |
| ship | `delapouite/spaceship.svg`, `lorc/rocket.svg` | Delapouite / Lorc |
| drone | `delapouite/delivery-drone.svg`, `delapouite/defense-satellite.svg` | Delapouite |
| build | `lorc/hammer-nails.svg`, `delapouite/brick-wall.svg`, `delapouite/crane.svg`, `delapouite/factory.svg`, `lorc/gears.svg` | Lorc / Delapouite |
| wrench | `sbed/wrench.svg`, `lorc/spanner.svg`, `delapouite/monkey-wrench.svg`, `lorc/auto-repair.svg`, `delapouite/toolbox.svg` | Sbed / Lorc / Delapouite |
| mining / tools | `lorc/mining.svg`, `lorc/drill.svg`, `delapouite/drill.svg`, `lorc/laser-blast.svg`, `lorc/magnet.svg`, `delapouite/robot-grab.svg` | Lorc / Delapouite |
| player / space | `delapouite/astronaut-helmet.svg`, `delapouite/mining-helmet.svg`, `lorc/jetpack.svg`, `lorc/ringed-planet.svg`, `lorc/sun.svg` (Dyson), `lorc/cubeforce.svg`, `delapouite/cube.svg` | Delapouite / Lorc |
| snacks (Snack Corp) | `delapouite/chips-bag.svg`, `delapouite/candy-canes.svg` | Delapouite |

- Full set as one zip (optional): https://codeload.github.com/game-icons/icons/zip/refs/heads/master (~30–40 MB, host codeload.github.com; this sandbox blocked it), or the game-icons.net site export (host game-icons.net).
- Size: each SVG ~1–5 KB.

**Kenney Game Icons** — CC0 backup, no credit needed
- Page: https://kenney.nl/assets/game-icons (CC0)
- Direct: https://kenney.nl/media/pages/assets/game-icons/1ebf9c14af-1677661579/kenney_game-icons.zip
- Size: ~1–3 MB
- Use: generic UI buttons (settings, gear, audio, arrows, multiplayer, pause, home). It doesn't cover resources, so use game-icons.net for those.
- Host: kenney.nl

### 3. Fonts

All verified 200 on raw.githubusercontent.com. OFL lets you bundle and embed fonts in a commercial game. Ship the `OFL.txt` with the build (same folder, e.g. `…/ofl/lilitaone/OFL.txt`).

| Font | Role | Direct URL | License file | Size |
|------|------|-----------|--------------|------|
| **Lilita One** (Juan Montoreano) | Chunky playful title / logo font: big, bold, cartoony. Great for "SINGULARITY SNACKS" and silly popups. | https://raw.githubusercontent.com/google/fonts/main/ofl/lilitaone/LilitaOne-Regular.ttf | https://raw.githubusercontent.com/google/fonts/main/ofl/lilitaone/OFL.txt | 28 KB |
| **Fredoka** (Milena Brandão, Hafontia) | Alt display: rounded and bubbly, variable weight 300–700. Can also serve as heavy UI headings. | https://raw.githubusercontent.com/google/fonts/main/ofl/fredoka/Fredoka%5Bwdth,wght%5D.ttf | https://raw.githubusercontent.com/google/fonts/main/ofl/fredoka/OFL.txt | 159 KB |
| **Nunito** (Vernon Adams, Cyreal, J. Le Bailly) | Main UI/body font: rounded terminals match the toy look, very readable, variable 200–1000. | https://raw.githubusercontent.com/google/fonts/main/ofl/nunito/Nunito%5Bwght%5D.ttf | https://raw.githubusercontent.com/google/fonts/main/ofl/nunito/OFL.txt | 277 KB |
| **Atkinson Hyperlegible Next** (Braille Institute et al.) | Alt UI font for maximum legibility (accessibility option, small HUD numbers). | https://raw.githubusercontent.com/google/fonts/main/ofl/atkinsonhyperlegiblenext/AtkinsonHyperlegibleNext%5Bwght%5D.ttf | https://raw.githubusercontent.com/google/fonts/main/ofl/atkinsonhyperlegiblenext/OFL.txt | 115 KB |
| Kenney Fonts (Kenney) | CC0 bundle of game fonts (Kenney Future etc.) for sci-fi readouts. | https://kenney.nl/media/pages/assets/kenney-fonts/8d5435c213-1677661710/kenney_kenney-fonts.zip | page https://kenney.nl/assets/kenney-fonts (CC0) | ~0.5 MB |

Also verified, as an option: **Luckiest Guy** (Astigmatic, **Apache 2.0**, not OFL), a comic-style title font: https://raw.githubusercontent.com/google/fonts/main/apache/luckiestguy/LuckiestGuy-Regular.ttf (73 KB). License: https://raw.githubusercontent.com/google/fonts/main/apache/luckiestguy/LICENSE.txt

Recommended pair: **Lilita One** (titles) + **Nunito** (UI), with an Atkinson toggle in accessibility settings.

### 4. Sound effects (all Kenney, CC0, OGG files)

Source of the direct URLs: https://github.com/Mcamento8/open-game-sfx-index/blob/main/SOURCES.md ("Direct ZIP (verified 2026-09-21)"). The license is on each pack page (Creative Commons CC0).

| Pack | Page | Direct | Files | Use |
|------|------|--------|-------|-----|
| **Sci-Fi Sounds** | https://kenney.nl/assets/sci-fi-sounds | https://kenney.nl/media/pages/assets/sci-fi-sounds/6b296f9ecf-1677589334/kenney_sci-fi-sounds.zip | 70 | lasers (mining beam), force fields, thruster/engine loops (jetpack, ship), low-frequency explosions, rumble, computer noise. The core of our SFX. |
| **Impact Sounds** | https://kenney.nl/assets/impact-sounds | https://kenney.nl/media/pages/assets/impact-sounds/87b4ddecda-1677589768/kenney_impact-sounds.zip | 130 | footsteps (concrete, grass, snow, wood, carpet), metal/plate/glass impacts, punches. Footsteps on rock and ice, placing parts, dropping rocks. |
| **Interface Sounds** | https://kenney.nl/assets/interface-sounds | https://kenney.nl/media/pages/assets/interface-sounds/fa43c1dd4d-1677589452/kenney_interface-sounds.zip | 100 | menu clicks, confirm/back, toggles, errors, scroll, pickups. |
| **Digital Audio** | https://kenney.nl/assets/digital-audio | https://kenney.nl/media/pages/assets/digital-audio/216eac4753-1677590265/kenney_digital-audio.zip | 60 | power-ups, zaps, phasers, tones. Good for unlocks, density-meter milestones and goofy "Snack Corp" bleeps. |
| UI Audio (optional) | https://kenney.nl/assets/ui-audio | https://kenney.nl/media/pages/assets/ui-audio/490d233f68-1677590494/kenney_ui-audio.zip | 50 | more clicks/switches if Interface Sounds isn't enough. |

Sizes: each pack ~1–5 MB (OGG). Jetpack = Sci-Fi Sounds thruster loop, pitched and layered with procedural noise. Black-hole rumble = Sci-Fi Sounds low-frequency explosions, slowed down plus a procedural sub-bass (`AudioStreamGenerator`).

Optional CC0 extra from OpenGameArt: footsteps "Different steps on wood, stone, leaves, gravel and mud" by TinyWorlds. Page https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud, file `[kdd]DifferentSteps_0.zip` (scrape the URL; it has brackets that need URL-encoding).

### 5. Music

**Kenney Music Jingles** (CC0)
- Page: https://kenney.nl/assets/music-jingles
- Direct: https://kenney.nl/media/pages/assets/music-jingles/f37e530b9e-1677590399/kenney_music-jingles.zip (85 short jingles, ~2–4 MB)
- Use: stingers for "core collapsed!", milestone reached, hole popped, Snack Corp announcements. These are jingles, not background music.
- Host: kenney.nl

**Cosmic Navigation — Synth-thetic** (CC0) — top ambient pick
- Page / license proof: https://opengameart.org/content/cosmic-navigation (shows "CC0 / Public Domain")
- Files: `cosmic_navigation.flac` (25 MB) and `cosmic_navigation_loop.flac` (23.4 MB). Ambient synth, 100 BPM, 2:56, loop point at 2:33.
- Direct (OGA pattern, unverified): https://opengameart.org/sites/default/files/cosmic_navigation_loop.flac
- Note: Godot imports WAV/OGG/MP3, not FLAC, so convert with `ffmpeg -i cosmic_navigation_loop.flac -c:a libvorbis -q:a 6 cosmic_navigation_loop.ogg`.
- Use: main exploration/building background music.

**Space Echo — Centurion_of_war** (CC0)
- Page: https://opengameart.org/content/space-echo. A small, slow space-synth ambience loop.
- Direct (OGA pattern, unverified): https://opengameart.org/sites/default/files/space_echo.ogg (~2 MB)
- Use: orbit/ship flight loop, or a quiet layer near the black hole.

**Galactic Temple — yd** (CC0)
- Page: https://opengameart.org/content/galactic-temple. Zip, ~1.1 MB, contains OGG + LMMS source (so we could remix it).
- Direct: scrape it from the page.
- Use: Dyson sphere / late-game ambient. The LMMS source lets us make the music react to hole size.

Other CC0 space-ambient candidates if more tracks are needed: "Exploration Theme" (CleytonKauffman, zip with WAV/OGG/FLAC, ~32 MB) https://opengameart.org/content/exploration-theme · "Outer Space Loop" (wipics) https://opengameart.org/content/outer-space-loop · "Calm Ambient 1/2 (Synthwave)" (The Cynic Project) https://opengameart.org/content/calm-ambient-2-synthwave-15k. Check the license badge on each page before using them. Avoid "Space Background Music" (CC-BY 3.0, fine but needs credit) and "ambient_loop1" (CC-BY-SA 4.0, avoid).

## Attribution text block

Only game-icons.net needs credit; everything else is CC0, OFL or Apache. We still credit Kenney as a courtesy, and the font licenses must be bundled.

```
ICONS
Icons from game-icons.net, licensed under CC BY 3.0
(https://creativecommons.org/licenses/by/3.0/):
  Icons made by Lorc (https://lorcblog.blogspot.com)
  Icons made by Delapouite (https://delapouite.com)
  Icons made by Sbed (https://opengameart.org/content/95-game-icons)
Icons were recolored and resized.

FONTS
Lilita One by Juan Montoreano — SIL Open Font License 1.1
Fredoka by The Fredoka Project Authors (Milena Brandão, Hafontia) — SIL Open Font License 1.1
Nunito by The Nunito Project Authors (Vernon Adams, Cyreal, Jacques Le Bailly) — SIL Open Font License 1.1
Atkinson Hyperlegible Next by Braille Institute of America, Inc. and contributors — SIL Open Font License 1.1
(Luckiest Guy by Astigmatic — Apache License 2.0, if used)

UI, SOUND EFFECTS AND JINGLES
UI packs, crosshairs, cursors, sound effects and jingles by Kenney (www.kenney.nl) — CC0

MUSIC
"Cosmic Navigation" by Synth-thetic — CC0
"Space Echo" by Centurion_of_war — CC0
"Galactic Temple" by yd — CC0
```

Add any other game-icons author (see the folder name in the SVG path) to the ICONS list if we use their icons. Ship each font's `OFL.txt` / `LICENSE.txt` in e.g. `res://assets/fonts/licenses/`.

## Hosts needed (allow-list)

Minimum set:

| Host | For |
|------|-----|
| `kenney.nl` | all Kenney zips (UI, crosshairs, cursors, icons, fonts, SFX, jingles) and the pack pages for scraping current links |
| `raw.githubusercontent.com` | Google Fonts TTF + OFL files, game-icons SVGs + license (already reachable here) |
| `opengameart.org` | ambient music tracks (CC0) and the pages to scrape exact file links |

Optional:
- `codeload.github.com` — the whole game-icons repo as one zip
- `game-icons.net` — the official site export (not needed if we use raw SVGs)
- `www.kenney.nl` — only if a link redirects there (current links use `kenney.nl`)

None of the direct URLs above needs a CDN host. Kenney serves zips from `kenney.nl/media/...` and OGA serves from `opengameart.org/sites/default/files/...`.
