# Design Brief: UI, HUD and JUNK-01 (Dec 2026)

This brief covers the UI/HUD redesign and the JUNK-01 ship rebuild. Other games are used as **direction only**. Don't copy any game's layout, icons, characters or art.
Pixel values are for the project's **1920x1080 reference viewport** (`project.godot`). Screenshots in `screenshots/` are 1280x720, so multiply what you measure there by **1.5**.

## 1. What's wrong now (from the screenshots)
- **No hierarchy.** Every button is the same chunky yellow (Kenney texture), and they fight the orange title and orange panel rims. Nothing tells you which action is primary (`menu.png`, `customizer.png`).
- **Everything shouts in orange.** Every panel has a 3 px orange border, so the accent means nothing.
- **Bars and slider tracks look like bones.** They are stretched textures with rounded knobs on the ends (`m3_hud.png`, `settings.png`).
- **The objective tracker has two unlabelled yellow bars**, and its text is a wall of stats (`m4_machines.png`).
- **Prompts are plain sentences that list both devices**, for example "Move: left stick / WASD ...", two lines across the screen (`m5_pilot.png`).
- **Resource bar overlaps the objective panel** at 6 resources (`m5_ship.png`), and its icons are inconsistent clip-art.
- **Settings tabs and the IP field are engine defaults.** The settings panel is mostly empty grey.
- **Ship:** a capsule with boxes stuck on it, in 4 unrelated colours. No silhouette, no "front", wings at random angles.

## 2. Visual direction
**"Snack Corp Field Kit."** The universe is a beautiful, scary documentary (black, deep violet, the hot glow of the disk). Everything Snack Corp made is a **cheerful, rounded, slightly cheap piece of corporate kit** sitting on top of it: dark smoked-glass panels, one confident orange, friendly rounded type for headlines, and crisp instrument type for numbers. The UI should feel like a well-made toy's packaging crossed with a cockpit instrument panel. It is quiet by default and loud only when something matters. The jokes live in the **copy** (snack names, corporate memos, the hole's moods), not in messy visuals.

### Pillars
1. **Space is the hero.** The UI is dark, translucent and compact, and never covers the black hole. The disk glow is the brightest thing on screen; the UI is never brighter.
2. **One accent, used with intent.** Snack Orange means "you can act on this / this is the thing". Cyan means tech and tractor beams, violet means the black hole. All other chrome is neutral.
3. **Toy shapes, instrument data.** Rounded pills and soft corners for containers. Monospaced-feeling numbers and small caps labels for data.
4. **Context over clutter.** Show controls only when they apply, show only the active device's glyphs, and fade idle HUD elements.
5. **Everything bounces a little.** Short, springy motion. The UI feels alive, like the bobble-heads, but never slow.

References that shaped this (direction only): Astroneer's minimal, mostly in-world UI and big simple shapes; Hardspace: Shipbreaker's corporate in-world framing (we keep the satire, not the drab look); Lethal Company's restraint (show very little); Outer Wilds' cobbled-together but lovable ship.

## 3. Color palette

| Token | Hex | Use |
|---|---|---|
| `space_bg` | `#07060F` | Menu backdrop fallback, letterbox |
| `glass` | `#14111F` @ 86% alpha | All panels (HUD + menus) |
| `glass_raised` | `#1E1A2E` @ 92% | Cards, inputs, hovered rows, tab strip |
| `glass_sunken` | `#0B0914` @ 70% | Bar tracks, slider tracks, wells |
| `stroke` | `#FFFFFF` @ 10% (≈ `#2C2940` solid) | Default 2 px panel border (StyleBoxFlat widths are integers) |
| `stroke_strong` | `#FFFFFF` @ 22% | Card borders, dividers on hover |
| `snack_orange` (primary) | `#FF7A1A` | Primary buttons, focus ring, active tab, objective title icon, crosshair hit |
| `snack_orange_hi` | `#FFA04D` | Primary hover, highlights on orange |
| `snack_orange_lo` | `#C2520A` | Primary pressed, orange shadows |
| `ink` | `#1A0F05` | Text on orange (contrast 7.2:1) |
| `tech_cyan` (secondary) | `#4CD3FF` | Tractor beam, ship systems, energy, info toasts |
| `hole_violet` | `#B79CFF` | Black hole mass, horizon, hunger meter, hole icon |
| `good` | `#5EE27A` | Success, +resources, fed, ready |
| `bad` | `#FF5A5F` | Danger, starving, can't afford, spaghettification |
| `warn` | `#FFC23D` | Warnings, low fuel, hole getting hungry |
| `text_1` | `#F5F0E6` | Primary text (warm white) |
| `text_2` | `#A9A3BF` | Secondary text, labels, units |
| `text_3` | `#6E6888` | Disabled, hints (don't use for anything you must read) |

**Resource colors.** Always shown with an icon, never with color alone. Icons are drawn as one consistent set: 2 px rounded outline, single fill, 24 px grid.

| Resource | Hex | Resource | Hex |
|---|---|---|---|
| rock | `#C2B6AE` | plate | `#E6C38A` |
| metal | `#9FB8D6` | circuit | `#9BE564` |
| crystal | `#6FF2D6` | thruster | `#FF9B6A` |
| ice (later) | `#CFF4FF` | exotic (later) | `#FF5FD2` |

Metal is no longer orange. Orange is reserved for the accent.

**Rules**
- At most **one orange element per panel** at rest: the primary button or the active tab, not both. Panel borders are neutral `stroke`. Orange borders only appear on focus or on the active objective.
- Semantic colors (`good`/`bad`/`warn`) appear only for state. Never use them for decoration.
- Text always sits on `glass`, never directly on the world. If a label must float (crosshair prompt, world labels), give it a 4 px dark outline at 70% alpha plus a soft drop shadow.
- **Contrast (measured)**: `glass` composited over the pale planet surface is ≈`#2B2732`. On that, `text_1` = 12.9:1, `text_2` = 6.0:1, `snack_orange` = 5.6:1, `tech_cyan` = 8.4:1, `bad` = 4.8:1, `warn` = 9.1:1, `hole_violet` = 6.4:1. `text_1` on orange is only 2.3:1, so **always use `ink` on orange**.
- The orange accretion disk sits right next to orange UI. That's fine, because orange UI is always on a dark glass plate. Never put bare orange text over the world.
- **Glow:** emissive UI is limited to small things (the crosshair hit flash, the hole meter's fill, the active objective dot), up to about 1.3x brightness so bloom catches it lightly. Panels never glow.

## 4. Typography

**Display: Fredoka** (variable: `wght` 300–700, `wdth` 75–125). Rounded and friendly, like toy packaging. Use it for titles, panel headers and big numbers.
- TTF: https://raw.githubusercontent.com/google/fonts/main/ofl/fredoka/Fredoka%5Bwdth,wght%5D.ttf
- OFL: https://raw.githubusercontent.com/google/fonts/main/ofl/fredoka/OFL.txt

**UI: Space Grotesk** (variable: `wght` 300–700; has `tnum`, `zero`, `case` and `ss01`–`ss05`). A quirky technical grotesk that reads as "corporate sci-fi". Use it for body text, buttons, labels and numbers.
- TTF: https://raw.githubusercontent.com/google/fonts/main/ofl/spacegrotesk/SpaceGrotesk%5Bwght%5D.ttf
- OFL: https://raw.githubusercontent.com/google/fonts/main/ofl/spacegrotesk/OFL.txt

All four URLs returned HTTP 200 (Dec 5 2026). Axes and features were checked with fontTools.

**Why replace Lilita One + Nunito?** Both are rounded "friendly" faces, so they never contrast, and the UI reads as one mushy voice. Fredoka keeps the goofy toy side. Space Grotesk adds the crisp "instrument / corporate memo" side, and its tabular figures stop numbers jiggling. Lilita One may stay for the **logo wordmark only** if Dino likes it.
Optional third face for tiny readouts, not needed: Chakra Petch SemiBold (OFL; TTF and OFL URLs both resolved): https://raw.githubusercontent.com/google/fonts/main/ofl/chakrapetch/ChakraPetch-SemiBold.ttf.

**Type scale** (px at 1080p)

| Token | Font / weight | Size | Tracking | Use |
|---|---|---|---|---|
| `logo` | Fredoka 700, wdth 110 | 112 | -1% | Main menu wordmark (can add a 2-stop orange gradient + `ink` outline 6 px) |
| `display` | Fredoka 600 | 72 | -1% | Big moments: "BLACK HOLE CREATED!", act titles |
| `h1` | Fredoka 600 | 44 | 0 | Menu screen titles (Settings, Customize) |
| `h2` | Fredoka 600 | 28 | 0 | Panel headers, objective title |
| `body` | Space Grotesk 500 | 20 | 0 | Descriptions, objective text |
| `button` | Space Grotesk 700 | 20 | +4%, **ALL CAPS** | Buttons, tabs |
| `label` | Space Grotesk 600 | 16 | +8%, **ALL CAPS** | Section labels, stat names, units |
| `data` | Space Grotesk 600, `tnum` | 20 / 28 | 0 | Resource counts, mass, timers |
| `small` | Space Grotesk 500 | 14 | +2% | Footers, tooltips' secondary line |

- Use caps only for `button`/`label`, never for sentences. Sentences use sentence case, and humor copy too ("Content. Pops in 37:34 without food.").
- Line height 1.3 for body, 1.1 for display.
- Godot: use `FontVariation` with `variation_opentype` for `wght`/`wdth`, and `opentype_features = {tnum:1}` for data. Try MSDF for Fredoka (large sizes, 3D labels). Variable Google fonts can have overlapping contours, so fall back to oversampling if glyphs show artifacts.

## 5. Component spec

Godot note: `StyleBoxFlat` has no backdrop blur. **Fallback (default):** `glass` at 86% alpha plus shadow. **Optional quality setting:** a `ColorRect` behind each panel with a shader that samples `hint_screen_texture, filter_linear_mipmap` with `textureLod(..., 2.5)`, which gives a cheap blur. Ship the fallback first.

### Panels
| Property | HUD panel | Menu panel | Card |
|---|---|---|---|
| bg | `glass` | `glass` | `glass_raised` |
| corner radius | 16 | 24 | 14 |
| border | 2 px `stroke` | 2 px `stroke` | 2 px `stroke_strong` |
| content margin | 16 / 14 (h/v) | 32 | 16 |
| shadow | `#000` 45%, size 16, offset (0, 6) | same, size 24 | 30%, size 10 |
| top highlight | 1 px `#FFFFFF` 6% line inside top edge (a "glass lip" made from a second StyleBoxFlat with only the top border) | same | same |

Header row: a 28 px icon chip (circle, `glass_raised`, colored glyph), then the `h2` title. Gap 12 px, divider 1 px `stroke` below.

### Buttons (height 56 menu / 44 compact; radius 14; icon 24 px + 10 px gap + label)
| State | Primary | Secondary | Ghost |
|---|---|---|---|
| normal | fill `snack_orange`, text `ink`, bottom "lip" 4 px `snack_orange_lo` | fill `glass_raised`, border `stroke_strong`, text `text_1` | no fill, text `text_2` |
| hover / focus | fill `snack_orange_hi`, scale 1.04, lip 5 px | border `snack_orange`, text `text_1`, scale 1.03 | text `text_1`, underline 2 px orange |
| pressed | fill `snack_orange_lo`, lip 0, content offset +3 px y, scale 0.97 | fill `glass_sunken` | text `snack_orange` |
| disabled | fill `#3A3548`, text `text_3`, no lip | border 6%, text `text_3` | text `text_3` |
| focus ring (controller) | 3 px `snack_orange` outline, 4 px gap, radius +4, slow pulse of alpha 0.6–1.0 at 1.2 s | same | same |

- Only **one primary button per screen**. The others are secondary or ghost.
- Controller-selected buttons also show the confirm-glyph chip on their right edge.
- Replace the `< >` arrow buttons with a **stepper row**: label at left, value centred, small chevrons ‹ › at the edges. The whole row is one focusable item; d-pad left/right changes the value.

### Progress bars
- Height 10 (HUD) / 14 (menus), radius = height/2. Track `glass_sunken` with 1 px inner `stroke`. Fill uses the semantic color, with a 1 px lighter top line and a moving shimmer (a 40 px wide 15% white band, sweeping every 2.5 s, only while the value is changing).
- **Always labelled**: `label` text left ("DENSITY"), `data` value right ("62%"), bar below.
- **Threshold ticks:** 2 px marks, for example the goal of 60% planet eaten.
- **Delta ghost:** when the value drops, a `bad` 40%-alpha segment lingers 0.4 s, then shrinks.
- Use `StyleBoxFlat` for these. Delete the stretched Kenney textures.

### Tabs
A pill strip on `glass_sunken`, radius 12, height 44. The active tab is an orange pill with `ink` text (`button` style). Inactive tabs are `text_2`, and hover gives `glass_raised`. The selection slides between tabs (160 ms, ease-out-back). LB/RB glyph chips sit at the strip's ends.

### Sliders
Track 6 px, radius 3, `glass_sunken`. The fill is `snack_orange`. The grabber is a 22 px circle in `text_1` with a 2 px `ink` ring; on hover/focus it grows to 26 px with an orange 6 px halo at 35%. The value is shown at the right as `data` ("80%"). Row height 52.

### Toggles
A pill 48x26: off = `glass_sunken` with a `text_3` knob, on = `snack_orange` track with a white knob. The knob slides in 140 ms with ease-out-back.

### Tooltips
`glass_raised`, radius 10, padding 12/10, max width 360. Title in `body` 600 and a description in `small` `text_2`. Fade + 6 px rise in over 120 ms after a 350 ms delay; on controller, show immediately for the focused item.

### Button-prompt chips
- **Controller:** a 30 px circle on `#F5F0E6`, glyph letter in `ink`, Space Grotesk 700, 16 px. Triggers and bumpers use a 30x24 rounded rect ("RT", "LB"). Sticks use a ring with a dot.
- **Keyboard:** a rounded-square keycap: fill `glass_raised`, 2 px `stroke_strong`, 3 px bottom lip, label `text_1`. Min width 30, and it widens for "SHIFT" / "SPACE". Mouse buttons get a small mouse icon with the button half filled.
- Show **only the active device's glyph** (swap on last input). Don't use the official platform face-button colors; our chips stay neutral.
- Prompt = chip + `label` text ("MINE"). Hold actions get a radial fill ring around the chip.

### Notification toasts
Stack top-centre under the resource bar, max 3, width 420. Each is a `glass` card, radius 14, with a 4 px left bar in the semantic color, a 24 px icon, a title in `body` 600 and an optional one-line `small`. In: slide down 12 px + fade, 180 ms ease-out-back. Hold 3.5 s, then out over 220 ms ease-in. Repeated identical toasts merge with a counter ("+12 rock ×3"). Corporate memos from Snack Corp get a tiny logo chip and an orange bar.

### Objective tracker (top-right)
Width 400. Header: a pulsing 8 px orange dot, the act label in `label` (`text_2`, for example "ACT 1 · THE FORGE"), then the `h2` title. Body: at most **2 lines** of `body`. Then 1–2 **labelled** bars (see Progress bars). Hole stats live in the hole status widget, not here.
- **Hole status widget** (directly under the tracker, or top-centre-right when there's a hole): a violet ring gauge, 64 px, filled by hunger; centre shows the mood emoji-glyph; `data` "1.19 M" with `label` "MASS"; a countdown to pop that turns `warn` under 5:00 and `bad` with a pulse under 1:00.
- Completing a step: the bar fills to 100%, flashes `good`, a check stamps in (scale 1.4 → 1.0, 250 ms, back-out), then the next objective slides up.

### Resource bar (top-centre)
A pill, height 44, radius 22, `glass`. Each item is a 24 px icon plus `data` 20 px count with a min width of 3 tabular digits; gap 20. Show only **unlocked and nonzero-ever** resources, up to 8; if there are more, collapse into "+3". On gain, the count does a pop (scale 1.15, 150 ms) and a `good` "+5" floats up 16 px and fades (600 ms). Can't-afford events flash the count `bad` twice. Its max width must never reach the objective tracker; it centres in the space between the left and right columns.

### Crosshair
A 4 px centre dot in `text_1` at 85% with a 1 px dark outline. Only the context changes it:
- On a mineable surface: 4 short 6 px ticks appear around the dot (radius 12).
- On an interactable: a 26 px circle, with the prompt chip + label 28 px below.
- On a tractor target: cyan ring.

Hit or mining feedback: the ticks kick outward 4 px for 80 ms. No orange plus-sign at rest.

### Build menu: bottom card bar (not radial)
- **Why not radial:** the build list will grow past 8 items and each card must show its costs. A radial menu is for quick picks; keep it for **ping / emotes**.
- Opens from the bottom: a strip of **cards 168x200**, radius 14, gap 12, max 7 visible. LB/RB switch categories (pill tabs above the strip: MINING · FEEDING · LOGISTICS · SHIP); d-pad or stick moves between cards.
- **Card contents:** a 96 px icon or turntable thumbnail on a radial gradient, the name in `body` 600, then cost rows (icon + count, `bad` if short).
- **Selected card:** lifts 10 px, scales 1.06, gets an orange 2 px border and shows a description tooltip above.
- The world behind gets darkened 25% at the bottom third only.

### Pause menu
- Left column, 520 px wide, full height: `glass` panel with an 80 px margin from the left edge. Title "PAUSED" in `h1`, a list of 56 px secondary buttons (Resume = primary), and the session info (lobby code, players with colored dots) at the bottom.
- The right side shows the world blurred and dimmed 40%.
- In co-op the game keeps running; say so in the panel: "The universe doesn't pause. Neither does the hole."

### Main menu (with the live black hole on the right)
- The black hole sits at about **x = 1300, y = 520** (right-of-centre third), framed; the camera drifts slowly, orbiting about 2°/s.
- **Left column** (x 120–640, vertically centred), with no box around it:
  1. Logo, 112 px.
  2. Tagline in `body` `text_2`.
  3. 48 px gap.
  4. Primary button "PLAY", 420x60. Below it, secondary buttons "HOST CO-OP", "JOIN", "CUSTOMIZE", "SETTINGS"; ghost button "QUIT". 12 px gaps.
- A soft left-side gradient (`space_bg` 85% → 0% across 900 px) keeps the text readable without a box.
- **Join:** opens a small panel with the IP field, styled like an input: `glass_sunken`, radius 12, 2 px orange border on focus.
- **Status line** (Steam missing etc.): a small `warn` chip under the buttons.
- **Footer:** bottom-left in `small` `text_3`; build version bottom-right.

### Customizer / Settings
- **Customizer:** the avatar on a 3D turntable at left, standing on a lit disc; a stepper list at right; emote buttons as secondary icon buttons; "DONE" primary.
- **Settings:** tabs at top; rows of label + control on a 2-column grid, left-aligned labels, controls at a fixed x; no empty grey well. "DONE"/"BACK" as a bottom-right action bar with glyph chips.

### Motion rules
| What | Duration | Easing (Godot Tween) |
|---|---|---|
| Hover/focus scale (1.03–1.06) | 120 ms | `TRANS_BACK, EASE_OUT` |
| Press | 70 ms down / 140 ms up | `TRANS_QUAD` / `TRANS_BACK, EASE_OUT` |
| Panel open | 220 ms: fade + scale 0.96 → 1 + 12 px rise | `TRANS_BACK, EASE_OUT` (overshoot ~1.2) |
| Panel close | 150 ms | `TRANS_QUAD, EASE_IN` |
| Screen change | 250 ms cross-fade, staggered children 30 ms each | `TRANS_CUBIC, EASE_OUT` |
| Bar value | 300 ms | `TRANS_CUBIC, EASE_OUT` |
| Big moment title | 600 ms: scale 1.4 → 1 + fade, hold 1.8 s | `TRANS_ELASTIC` (subtle) |

- Never block input on an animation.
- Add a "Reduce motion" setting that drops scales and bounces and keeps only fades.
- Idle HUD (resources unchanged for 8 s) fades to 55% alpha; it comes back on change or on the build key.

## 6. HUD layout map (1920x1080)
- **Safe area:** 64 px horizontal and 48 px vertical margins (about 3.3% / 4.4%). Everything except world-space labels sits inside. Add a UI scale setting (80–130%).

```
x:64                         960                          1856
y:48 ┌ Player chip ──────┐ ┌ Resource pill (centered)┐ ┌ Objective tracker 400w ┐
     │ ● Snacker  ×0.96  │ │ ◆165 ▲106 ✦40 ...      │ │ ACT 1 · THE FORGE      │
     └───────────────────┘ └────────────────────────┘ │ Build a black hole     │
     Co-op roster (below,   Toasts (stack under pill) │ DENSITY ▓▓▓░░ 62%      │
     y 112: colored dots +                            └────────────────────────┘
     names + voice icons)                             Hole widget (y ~300, 64px ring)

                              ·  crosshair (960,540)
                              [Y] INTERACT  (y 588)

     Tool chip bottom-left     Context prompts (bottom-center,        Ship/jetpack fuel
     (y 1032 baseline):        y 960, max 3 chips in a row)           bottom-right: 240w
     icon + tool name +        e.g. [RT] MINE  [LT] CARRY             labelled bar (cyan)
     LB/RB chips               Build card strip replaces prompts      Ping/menu hint:
                               when open (y 820–1020)                 [≡] MENU small text_3
```

- **Player chip:** top-left, height 40, avatar color dot + name + time dilation `×0.96`. That last value appears only when it's ≠ 1.00 ±0.02, and it turns violet.
- **Jetpack fuel bar:** moved from bottom-centre to bottom-right, labelled. In the ship it becomes **hull / boost** bars.
- **Pilot mode:** replace the two-line control sentence with a **compact control card** bottom-left (5 chips + labels, 2 columns). It is shown for 10 s after boarding, then collapses to "[SELECT] CONTROLS". Hold Select to show it again.
- **Passenger mode:** shows only "[RT] TRACTOR · [Y] LEAVE SEAT".

## 7. JUNK-01 rebuild spec

**Goal:** one readable silhouette, the **"flying lunchbox with a bubble nose"**. A fat, friendly bean body, a big bubble canopy up front, two chunky engine pods on short stub wings, one dorsal fin, and squat landing legs. It must read from 200 m as "small cute tug", front clearly marked by the canopy, back by the glowing nozzles.

**Convention (unchanged):** ship-local, **−Z = nose, +Z = tail, +Y = up**, origin at the hull's centre. Overall dimensions:
- length 10.55 m (rounded nose tip −5.25 to nozzle exits +5.3);
- span 8.0 m (wing tips) / 7.1 m (nacelles);
- height 5.35 m from foot pads (y −2.95) to fin tip (y +2.4) with legs down.

### Hull loft: superellipse rings
`|x/(w/2)|^n + |(y−cy)/(h/2)|^n = 1`. Use 24 verts per ring, smooth normals; **cap both ends with a center vertex** (nose cap pushed 0.25 m forward for a rounded tip; the tail cap is a flat plate, recessed 0.1 m, for the main thruster).

| # | z (m) | width w | height h | center y | n (roundness) | Notes |
|---|---|---|---|---|---|---|
| 0 | −5.00 | 0.70 | 0.55 | −0.40 | 2.0 | Nose tip (cap) |
| 1 | −4.40 | 2.00 | 1.60 | −0.45 | 2.2 | "Snout", bumper stripe here |
| 2 | −3.40 | 3.00 | 2.60 | −0.25 | 2.4 | Inside canopy well (cut above y 0.35) |
| 3 | −2.00 | 3.50 | 3.20 | −0.10 | 2.6 | Pilot shoulder (cut above y 0.35, \|x\|<1.1) |
| 4 | −0.50 | 3.70 | 3.40 | 0.00 | 2.8 | Max section, side door |
| 5 | 1.00 | 3.60 | 3.20 | 0.00 | 2.8 | Rear seat, wing root |
| 6 | 2.40 | 3.20 | 2.70 | 0.10 | 2.6 | Fin root |
| 7 | 3.60 | 2.60 | 2.10 | 0.15 | 2.4 | Tail taper |
| 8 | 4.50 | 1.90 | 1.50 | 0.15 | 2.2 | Tail plate (cap), main thruster |

**Seats (keep the current `SEATS`; they fit).** Player origin is at the feet, with the camera at +1.65.
- **Pilot** (0, −0.85, −2.45): eye at y 0.80. **Cockpit opening:** the hull is cut away for z −4.25…−1.25, |x| < 1.1, above a **sill at y 0.35**; the canopy closes it, so the pilot sees over the sill. The nose top (ring 1, y +0.35) sits below eye level, so the snout reads as a "hood" in first person.
- **Passengers** (±0.8, −1.3, −0.4) and (0, −1.3, 1.0): the cabin spans y −1.7…+1.7 and half-width 1.85. Players are r 0.45, which leaves 0.6 m to the walls.
- **Interior:** floor deck at y −1.30, pilot platform at y −0.85 (a step), inner walls 0.12 m inside the hull, dash at (0, −0.05, −3.62) tilted 30°, top below the sill.

**Canopy:** a separate bubble (an ellipsoid loft or a scaled sphere) centred at (0, 0.55, −2.75):
- width 2.4, length 3.0 (z −4.25…−1.25), top at y 1.95;
- glass: tint `#7FD8FF`, 25% alpha, fresnel rim, roughness 0.05;
- frame: a 0.12 m thick hoop ring at its rear edge and one centre spine, in trim color. This is the "face" of the ship.

**Engine nacelles (×2):** lofted pods centred at (±2.85, −0.35) (inner edge x ≈ 2.17, about 0.35 m clear of the hull, so the stub wing is visible), z +0.4…+4.9.
- Radius 0.45 front → 0.68 widest (z 3.0) → 0.55 at the nozzle.
- Nozzle bell z 4.9…5.3, inner glow disc `tech_cyan` emissive ×4, plus a heat ring that shifts toward orange when boosting.
- Intake at the front: a dark ring + grille.

**Main thruster:** a smaller bell on the tail plate at (0, 0.15, 4.6…5.0).

**Wings:** stub wings at y −0.45 join the hull to the nacelles.
- Root chord 2.4 (z 0.2…2.6), tip chord 1.4, thickness 0.22, slight anhedral −6°. They extend past the nacelles to x ±4.0 with rounded tips and a nav light: port red `#FF4D4D`, starboard green `#5EE27A`.

**Dorsal fin:** z 2.2…4.4, swept back, top at y 2.4, rounded, thickness 0.18; carries the "J-01" number decal and a blinking white beacon.

**Landing legs (×4, squat and chunky):**
- Front pair at (±1.4, −1.6, −2.8), rear pair under the nacelles at (±2.85, −0.9, 3.2).
- Each is a 0.18 m strut with a knee bend and an oversized round foot pad (r 0.45, h 0.12) at y −2.95.
- Legs fold up (rotate) when flying.

**Belly:** a 1.6 m diameter **tractor-beam emitter dish** at (0, −1.75, 0.6), with a recessed cyan ring.

**Colors (2 + trim):**
- **Body: "Snack Corp cream"** `#EDE6D6` (roughness 0.45). This keeps the light, toy look against black space.
- **Second color: Snack Orange** `#FF7A1A` (roughness 0.35) on the snout (rings 0–1.5), the nacelle front cowls, the fin and the wing tips. It reads like the colored "caps" on a toy.
- **Trim / mechanical:** graphite `#2E2B38` (metallic 0.6, roughness 0.4) for the canopy frame, nozzles, legs, grilles and the belly band (a 0.25 m wide dark band along the waterline, y ≈ −0.9, which visually lowers the center of mass).

**Panel lines and decals** (shader- or texture-free: thin dark inset rings or a triplanar line shader):
- 3 circumferential lines (z −1.2, 1.7, 3.2) and 1 waterline.
- Decals as `Decal` or `Label3D`: the "SNACK CORP" logo on both flanks at z −0.5; "JUNK-01" stencil on the fin; hazard chevrons (orange/graphite) around the door and under the canopy; "NO STEP" on the wings; a cheeky "LOWEST BIDDER" plate by the door.

**Emissive:** engine glows, nav lights, the fin beacon (1 Hz), the cyan tractor ring, 3 real see-through portholes per side (r 0.25, z −0.5…1.0, y 0.4: passenger eye height is ≈0.35) with warm `#FFD7A0` emissive rims. Keep the total bright area small so the hole stays the brightest thing.

### Scrappy → sleek (driven by existing upgrades `ship_thrust` 0–5 and `tractor` 0–5)
- **"Junkness" J** = 1 − (ship_thrust + tractor) / 10. At J = 1 (level 0) the ship looks like:
  - **Mismatched nacelles:** the port one is a smaller, recolored (`#9FB8D6` primer blue) "spare" with a strapped-on cowl, and the hull has 2–3 primer patches (blue, green).
  - **Rivets and duct tape:** rivet dots along the panel lines and one duct-taped X on the snout.
  - **Antenna and dish:** a bent antenna and a satellite dish bolted to the top.
  - **Wobbly engines:** a slight idle wobble on the nacelles, and a sputtering exhaust (flicker noise on the glow).
  - **A "dent":** vertex offset on ring 3, port side.
- **Upgrading.** `ship_thrust` is the engines:
  - L1: both nacelles match.
  - L2: cowls painted orange.
  - L3: nozzle rings + afterburner glow.
  - L4: longer nacelles (+0.4 m) with swept intakes.
  - L5: a cyan trail ribbon.

  `tractor` is the belly dish (bigger ring, glowing segments) plus patch removal and a clean paint finish.
- **Higher overall levels:**
  - Hull n goes up 0.3 at max (crisper), the waterline band gets a gloss coat, the decals get cleaner.
  - At L10 total the antenna is replaced by a sleek sensor fin.
- **Keep the silhouette constant:** upgrades change the details, not the identity.

### Dependent constants to update with the rebuild
- `ship.gd` exhaust particles (line ~176): (±2.85, −0.35, 5.3) and the main (0, 0.15, 5.0). Make them level-dependent: L4 lengthens the nacelles to z 5.7.
- `EXIT_OFFSET`: (3.4, −1.0, −1.2). That's starboard, ahead of the wing root (z 0.2) and the nacelle front (z 0.4).
- `ship.tscn` collision:
  - Hull: replace the capsule (r 1.7, h 7) with a capsule of r 1.75, h 10.0, axis along Z (rotate 90° about X), or a convex hull of rings 0–8.
  - Wings box: 8.0 x 0.4 x 2.4 at (0, −0.45, 1.4).
  - Nacelles: 2 capsules r 0.68, h 4.9, at x ±2.85.
  - Legs: a box 6.2 x 1.4 x 6.4 at (0, −2.25, 0.2).
- `ship_model.gd`:
  - Move the "SNACK CORP / JUNK-01" Label3D to the flank at x ≈ 1.86, z −0.5 (the hull surface at ring 4).
  - Dash and its buttons at z −3.62.
- Launch pad assembly order (`build(parent, fraction)`): legs → belly + hull rings → nacelles → wings → fin → canopy → decals → lights. The canopy appearing late makes a nice "it has a face now" beat.

## 8. Five most important changes (priority order)
1. **Rebuild the theme in `tools/build_theme.gd`** with StyleBoxFlat tokens from this brief, and drop the stretched Kenney textures. Button hierarchy: one primary orange button per screen, neutral panel borders.
2. **Swap fonts to Fredoka + Space Grotesk**, with the type scale, caps labels and tabular numbers.
3. **Device-aware glyph chips** replace all "RT / LMB" sentences; add the compact pilot control card.
4. **HUD re-layout:** a labelled objective tracker (max 2 lines plus labelled bars), a separate violet hole widget, a resource pill that can't collide with the tracker, a toast stack, and a minimal context crosshair.
5. **Build card bar + motion rules:** a bottom card strip with costs (radial only for ping/emotes), and springy 120–250 ms tweens on every panel and button.

Ship: rebuild JUNK-01 as one lofted superellipse hull (§7).

## 9. References (read via web-search summaries; some hosts were blocked for direct fetch)
- Unity: "Video game UX and UI basics" (https://unity.com/blog/video-game-ui-ux-basics): the 4 UI types (diegetic, non-diegetic, spatial, meta).
- Toptal: "Level Up: A Guide to Game UI" (https://www.toptal.com/designers/gui/game-ui): balance immersion with readability and accessibility.
- York University study (https://www.yorku.ca/mack/ec2018.html): HUD works best for health/status, spatial/diegetic displays for ammo and navigation. This is why the fuel bar stays a HUD element and the tractor target is in-world.
- Game Developer: "An analysis of Astroneer's UI system" (https://www.gamedeveloper.com/business/an-analysis-of-astroneer-s-ui-system) and Annie van der Meer: "Astronattering: diegetic UI and Astroneer" (https://www.annievandermeer.com/post/astronattering-diegetic-ui-and-astroneer): minimal flat UI, prompts kept tiny, big shapes and bright colors.
- Unreal Engine: "Inspired Space: Inside the development of Astroneer" (https://www.unrealengine.com/en-US/developer-interviews/inspired-space-inside-the-development-of-astroneer): "curved geometric, broad vibrant colors" and no-frills shapes, which speed up iteration.
- GDC: "Go behind the fully diegetic UI of Hardspace: Shipbreaker" (https://www.gdconf.com/news/go-behind-fully-diegetic-ui-hardspace-shipbreaker-gdc-2021): a mostly diegetic UI that blends several styles. The developer's Xbox Wire post (https://news.xbox.com/en-us/?p=186009) describes the helmet HUD modelled on fighter-jet displays. A Rock Paper Shotgun piece quotes the team saying the UI is deliberately "not slick". We take the corporate satire, not the drabness.
- Indie Klem: "What's behind the interface of Lethal Company" (https://indieklem.substack.com/p/11-whats-behind-the-interface-of): the HUD stays tiny and restrained, which is why ours fades when idle.
- Fonts In Use: Lethal Company (https://fontsinuse.com/uses/68901/lethal-company-video-game): its single terminal font gives a strong identity. We get ours from two contrasting faces instead.
- 80.lv: "Dissecting the art style of Outer Wilds" (https://80.lv/articles/dissecting-the-art-style-of-outer-wilds) and Mobius: "Our new style" (https://www.mobiusdigitalgames.com/blog/our-new-style): hard-edged, readable shapes. Community posts (Steam discussions) praise the ship's cobbled-together DIY look, which shaped the JUNK level-0 look.
- Wikipedia: Development of No Man's Sky (https://en.wikipedia.org/wiki/Development_of_No_Man%27s_Sky): the game's art draws on Chris Foss and optimistic 70s/80s SF cover art, which suggests bold color blocking on simple masses.
- Creative Bloq: "How to design a spaceship" (https://www.creativebloq.com/sci-fi/video-game-spaceship-design-21619331): every ship needs a distinctive silhouette, and its shape should signal its role.
- Polycount thread (https://polycount.com/discussion/comment/2400504): lock the silhouette before adding detail.
- Alioth wiki: "Low-poly aesthetics" (https://wiki.alioth.net/index.php/Low-poly_aesthetics): basic primitives with simple lighting make strong silhouettes.
- Endless Sky: "Designing ship sprites" (https://endless-sky.github.io/2016/09/08/designing-ship-sprites.html): rim or back light to separate a ship from space. Add a rim term to the hull shader.
- Kenney Space Kit (https://kenney.nl/assets/space-kit): CC0 low-poly kit; its chunky proportions and flat colors are the right level of detail (use as a proportion reference, not as assets).
- Microsoft Fluent "Timing and easing" (https://learn.microsoft.com/en-us/windows/apps/design/motion/timing-and-easing) and Material "Duration & easing" (https://m1.material.io/motion/duration-easing.html): 83/167/250 ms tiers, transitions over 400 ms feel slow, ease-out for things entering.
- Game UI Database (https://www.gameuidatabase.com): browse its HUD, inventory and pause-menu filters for further direction (not browsed for this brief).
