# Black Hole Physics Reference — Singularity Snacks

Real formulas, numbers and shader notes, for building the game. Everything is
for a **non-rotating (Schwarzschild) black hole** unless it says Kerr.

**Conventions**
- Geometric units: G = c = 1. Then mass M is a length, and r_s = 2M.
- Game and shader units: lengths in units of **r_s** (the horizon radius).
  That's what `black_hole_lensing.gdshader` does (`horizon_radius` = 1 unit inside the shader).
- Constants (SI): G = 6.674e-11 m³ kg⁻¹ s⁻², c = 2.998e8 m/s, ħ = 1.0546e-34 J s,
  k_B = 1.3806e-23 J/K, σ_SB = 5.670e-8 W m⁻² K⁻⁴, M_sun = 1.989e30 kg,
  GM_sun/c² = 1.477 km, GM_sun/c³ = 4.927 µs.
- "Static observer" = someone hovering at a fixed r with rockets. "Distant observer" = at r → ∞.

---

## 1. Key radii

| Quantity | Geometric (G=c=1) | SI | In r_s |
|---|---|---|---|
| Event horizon (Schwarzschild radius) | r_s = 2M | r_s = 2GM/c² | 1 |
| Photon sphere (unstable circular light orbit) | 3M | 3GM/c² | **1.5** |
| Critical impact parameter = apparent shadow radius seen from far away | b_c = 3√3 M | 3√3 GM/c² | **2.598** |
| Marginally bound orbit (E = 1) | 4M | 4GM/c² | 2 |
| ISCO (innermost stable circular orbit) | 6M | 6GM/c² | **3** |

**Meaning.**
- Inside r_s nothing gets out.
- At 1.5 r_s light can circle the hole, but the orbit is unstable. This is where the **photon ring** comes from.
- A light ray from infinity with impact parameter b < b_c falls in. So from far away the black disk (the "shadow") has radius **2.6 r_s**, not 1 r_s. The hole looks 2.6× bigger than its horizon.
- Below 3 r_s gas can't stay on a circular orbit and falls in. That's the inner edge of a thin accretion disk.

**Worked example.** The Sun: r_s = 2·6.674e-11·1.989e30 / (2.998e8)² = **2.95 km**. Photon sphere 4.43 km, shadow radius 7.67 km, ISCO 8.86 km.

**Shadow size for a nearby camera** (Synge 1966). A static camera at radius r_o sees the shadow with angular radius α:

    sin α = (b_c / r_o) · sqrt(1 − r_s / r_o)      (r_o ≥ 1.5 r_s)

| r_o / r_s | 3 | 5 | 10 | 20 | 50 |
|---|---|---|---|---|---|
| α (deg) | 45.0 | 27.7 | 14.3 | 7.27 | 2.95 |

At r_o = 1.5 r_s the shadow covers half the sky (α = 90°). Use this as a unit test for the ray marcher: put the camera at 10 r_s and check that the shadow's edge is at 14.3° from the center.

### Kerr (spinning) briefly
Spin χ = a/M = Jc/(GM²), from 0 to 1. The quantities below are in units of M = r_s/2.

- Horizon: r₊ = M (1 + sqrt(1 − χ²)). It shrinks from 2M to M at χ = 1.
- ISCO (Bardeen, Press & Teukolsky 1972):

      Z1 = 1 + (1−χ²)^(1/3) · [ (1+χ)^(1/3) + (1−χ)^(1/3) ]
      Z2 = sqrt(3χ² + Z1²)
      r_isco = M · ( 3 + Z2 ∓ sqrt((3 − Z1)(3 + Z1 + 2·Z2)) )     (− prograde, + retrograde)

| χ | 0 | 0.5 | 0.9 | 0.998 | 1 |
|---|---|---|---|---|---|
| r₊ / M | 2 | 1.866 | 1.436 | 1.063 | 1 |
| r_isco / M (prograde) | 6 | 4.233 | 2.321 | 1.237 | 1 |
| efficiency η = 1 − sqrt(1 − 2M/(3 r_isco)) | 5.7% | 8.2% | 15.6% | 32.1% | 42.3% |

The retrograde ISCO grows to 9M at χ = 1. With spin the shadow becomes D-shaped and shifted to one side (James et al. 2015). The game can skip Kerr. If we want it later, the cheap version is a `spin` uniform that moves `disk_inner` inward and brightens the disk.

---

## 2. Light bending: the ray-marching equation

### The equation
For light in Schwarzschild spacetime, the exact orbit equation (Binet form, with u = 1/r and φ the orbital angle) is

    d²u/dφ² + u = 3M u² = (3/2) r_s u²

Newtonian mechanics with a central force per unit mass f(r) gives
d²u/dφ² + u = −f / (h² u²), where h = r² dφ/dt = |x × v| is conserved. Choosing

    f(r) = −(3/2) r_s h² / r⁴      →      a = d²x/dλ² = −(3/2) r_s h² x / r⁵

makes the Newtonian particle trace **exactly** the same path as the light ray. λ is just a parameter. It is not physical time.

**Why v must NOT be renormalized.** The equivalence holds only if h stays equal to |x × v| along the whole path, and that is only true if v evolves under this force alone. If you call `normalize(v)` every step while keeping a fixed h, the state stops matching the conserved h and the orbit drifts (wrong shadow size, wrong ring). Scaling v *once at the start* is fine, since it only rescales λ. Note that |v| grows near the hole. That is expected: λ is not arc length. Use `length(v)·dλ` as the distance traveled.

Units: with lengths in r_s the equation becomes `a = -1.5 * h2 * x / pow(r, 5.0)` (r_s = 1). This is what the shader uses.

### Integrator and step size
- **Leapfrog / velocity-Verlet (drift-kick-drift)**: it's symplectic, needs one force evaluation per step, and keeps h and the energy well bounded over many steps. Best choice for the GPU.
- **RK4**: more accurate per step but needs 4 force evaluations. Use it for a CPU reference or golden test.
- **Adaptive step**: dλ ∝ r (e.g. `dt = clamp(r * k, dt_min, dt_max)`), with k ≈ 0.02–0.1. Take smaller steps near the photon sphere and near the disk plane, so you don't skip over a thin disk.
- Stop conditions: r < 1 (captured; 1.0–1.02 is fine), r > R_max moving outward (escaped), or a step budget. Rays with b ≈ b_c wind around many times and use up the budget. Count them as captured or add the ring color there.

```glsl
// leapfrog, units of r_s, h2 = dot(cross(p,v), cross(p,v)) computed once
vec3 ph = p + v * dt * 0.5;
v += -1.5 * h2 * ph / pow(length(ph), 5.0) * dt;
p = ph + v * dt * 0.5;
```

### Weak-field deflection and Einstein ring
For b ≫ r_s:

    Δφ = 4M / b = 4GM / (c² b) = 2 r_s / b      (radians)

Example: light grazing the Sun (b = 6.957e8 m) bends by 2·2954/6.957e8 = 8.49e-6 rad = **1.75″** (the 1919 eclipse value). In game terms, a ray passing at b = 10 r_s bends by 0.2 rad ≈ 11.5°. At 20 r_s it still bends 5.7°. Lensing is a long-range effect.

Einstein ring for a source exactly behind the lens. D_L = observer→lens distance, D_S = observer→source, D_LS = lens→source:

    θ_E = sqrt( 4GM/c² · D_LS / (D_L D_S) ) = sqrt( 2 r_s D_LS / (D_L D_S) )

Example: camera at D_L = 20 r_s, source at infinity (D_LS/D_S → 1): θ_E = sqrt(2·1/20) = 0.316 rad ≈ **18°**. The ring radius at the lens is ≈ 6.3 r_s. This is the weak-field estimate. The ray marcher handles the strong-field case exactly.

---

## 3. Accretion disk

### Orbital speed
- Newtonian Kepler: v = sqrt(GM/r), Ω = sqrt(GM/r³).
- Schwarzschild, circular geodesic: Ω = dφ/dt = sqrt(GM/r³) **exactly** (in the distant observer's time). That's why the shader's `omega ∝ rho^-1.5` swirl is correct.
- Speed **measured by a local static observer** (this is the β used for Doppler):

      β = v/c = sqrt( M / (r − 2M) ) = sqrt( r_s / (2 (r − r_s)) )

| r / r_s | 1.5 | 3 (ISCO) | 4 | 6 | 10 |
|---|---|---|---|---|---|
| β | 1.0 | **0.50** | 0.41 | 0.32 | 0.24 |

The gas at the ISCO moves at half the speed of light. β → 1 at the photon sphere, where only light can orbit.

### Temperature profile (Shakura–Sunyaev / Novikov–Thorne)
For a thin disk with accretion rate Ṁ, the energy radiated per unit area (one face) is

    F(r) = (3 G M Ṁ / (8 π r³)) · (1 − sqrt(r_in / r))         (Newtonian + zero-torque inner edge)
    σ T⁴ = F   →   T(r) = T* · x^(−3/4) · (1 − x^(−1/2))^(1/4),   x = r / r_in,
    T* = (3 G M Ṁ / (8 π σ r_in³))^(1/4)

- Far out: T ∝ r^(−3/4).
- The factor (1 − sqrt(r_in/r)) comes from the zero torque at the ISCO. It sends T to 0 at the inner edge. **The peak is at r = (49/36) r_in = 1.36 r_in ≈ 4.08 r_s**, where T_max = 0.488 T*.
- Novikov–Thorne / Page–Thorne add GR correction factors near the hole. The shape stays close to this formula, with a slightly lower and slightly further-out peak. For a game, the formula above is the right choice.
- Scaling: at fixed Eddington ratio, T_max ∝ M^(−1/4). Small holes have hotter disks (X-rays). Supermassive holes have cooler disks (UV).

Example: a 10 M_sun hole at 10% Eddington (Ṁ ≈ 2.45e15 kg/s with η = 0.057) has T_max ≈ **4.9 million K** (soft X-ray). A 4.3e6 M_sun hole at the same ratio peaks at ~1.9e5 K (UV).

```glsl
// x = rho / disk_inner (>= 1). Returns T / T_peak, normalized so the max is 1.
float disk_temp(float x) {
    return pow(x, -0.75) * pow(max(1.0 - inversesqrt(x), 0.0), 0.25) / 0.488;
}
```

### Blackbody color
Wien peak: λ_max = 2.898e-3 m·K / T. The perceived color goes red (~1500 K) → orange (~3000 K) → white (~6500 K) → blue-white (≥10⁴ K). Above ~4e4 K the visible color saturates at a fixed pale blue (≈ (0.63, 0.73, 1.0) linear) and only the brightness keeps rising. So a "hot" X-ray disk still looks pale blue-white to an eye. For a stylized disk, **map T into a range of about 1500–40000 K** rather than using real Kelvin.

Cheap approach: evaluate Planck at three wavelengths and normalize. This gives the hue only, so apply the brightness separately.

```glsl
vec3 blackbody(float T) {               // T in Kelvin, returns normalized linear RGB
    const vec3 lam = vec3(610e-9, 550e-9, 465e-9);
    vec3 b = 1.0 / (pow(lam, vec3(5.0)) * (exp(1.4388e-2 / (lam * T)) - 1.0));
    return b / max(b.r, max(b.g, b.b));
}
```

### Doppler factor, gravitational redshift, combined g
- Special-relativistic Doppler factor, with θ = the angle between the emitter's velocity and the direction toward the observer, both in the static frame:

      D = 1 / ( γ (1 − β cos θ) ),   γ = 1/sqrt(1 − β²)

- Gravitational redshift from an emitter at r to infinity: sqrt(1 − r_s/r).
- Combined frequency ratio:

      g = ν_obs / ν_emit = sqrt(1 − r_s/r) · D

  Equivalently, for a circular orbit: g = sqrt(1 − 1.5 r_s/r) / (1 + Ω·L_z_photon), using the photon's conserved angular momentum. Both give the same result.
- Example at the ISCO (β = 0.5, γ = 1.155, sqrt(1 − 1/3) = 0.816):
  approaching side (cos θ = 1) g = 0.816 · 1.732 = **1.41**; receding side g = 0.816 · 0.577 = **0.47**; face-on (cos θ = 0) g = 0.816/1.155 = 0.71.

### Beaming: which power of g?
Liouville's theorem says I_ν / ν³ is conserved along a ray. So:
- **Specific intensity** at a fixed observed frequency: I_ν,obs = g³ I_ν,emit(ν/g). Use this when you also shift the spectrum, i.e. you compute color from T_obs = g·T_emit.
- **Bolometric intensity** (all frequencies): I_obs = **g⁴** I_emit. For a blackbody this is the same as T → gT, since σ(gT)⁴ = g⁴σT⁴.
- A brightness ratio of g⁴: approaching side 1.41⁴ ≈ 4.0, receding side 0.47⁴ ≈ 0.05. That's an 80:1 contrast at the ISCO, which is why real disks look one-sided.

For the shader, the cleanest consistent choice: **hue = blackbody(g·T)**, **brightness = g⁴ · T⁴** (or tone-mapped).
`hue(g·T) · g³` is also defensible (specific intensity in one band). Pick one. Don't apply g³ on top of a color ramp that already brightens with T, or the effect gets counted twice. James et al. (2015) left the Doppler and beaming out of the *Interstellar* disk on purpose, because it was "too confusing" for viewers. Keep `doppler_strength` as an art knob.

---

## 4. Time dilation

| Observer | dτ/dt (proper time per distant time) |
|---|---|
| Static (hovering) at r | sqrt(1 − r_s/r) = sqrt(1 − 2GM/(r c²)) |
| Circular geodesic orbit at r | sqrt(1 − 1.5 r_s/r) (only defined for r > 1.5 r_s; stable for r ≥ 3 r_s) |
| Weak field, slow | ≈ 1 − GM/(r c²) − v²/(2c²) |

| r / r_s | 1.05 | 1.1 | 1.5 | 2 | 3 | 5 | 10 |
|---|---|---|---|---|---|---|---|
| hovering | 0.218 | 0.302 | 0.577 | 0.707 | 0.816 | 0.894 | 0.949 |
| orbiting | — (no orbit) | — | 0 (light only) | 0.500 | 0.707 | 0.837 | 0.922 |

Example: a ship hovering at 1.05 r_s experiences 1 s while 4.6 s pass far away. Its voice arrives slowed and lowered by the same factor.

**Between two players.** A signal from speaker A at r_A, received by listener B at r_B (both hovering), has frequency ratio

    pitch = ν_B / ν_A = sqrt(1 − r_s/r_A) / sqrt(1 − r_s/r_B)

So two friends who are both deep in the well sound normal *to each other*. The listener deeper in sounds *higher* (blueshift, pitch > 1). That's real, and it's a nice detail for the game.

### Mapping to voice (`AudioEffectPitchShift.pitch_scale`)
`pitch_scale` changes pitch but not tempo (real dilation slows both). Godot's allowed range is 0.01–16. A grounded but fun mapping:

```gdscript
# r in units of rs (game units / horizon_radius). Hovering formula; floor keeps speech intelligible.
func dilation(r: float) -> float:
    return sqrt(max(1.0 - 1.0 / max(r, 1.0001), 0.0))

func voice_pitch(r_speaker: float, r_listener: float) -> float:
    var p := dilation(r_speaker) / max(dilation(r_listener), 0.05)
    p = pow(p, 1.5)                    # exaggerate a bit: the 0.8 at ISCO becomes 0.74, more audible
    return clamp(p, 0.35, 1.6)         # 0.35 = "frozen" growl, still words
```

- Smooth it (lerp ~10/s) so pitch doesn't wobble.
- At p < 0.5, add a low-pass and some reverb to sell the "near freeze".
- Optional: for a true slowdown, also time-stretch with a ring buffer. It's not needed for the effect to read.
- Note: the factor is already 0.82 at the ISCO and 0.95 at 10 r_s. Without some exaggeration you'd barely hear it until r < 2 r_s. The `pow(…, 1.5)` is a tunable (`dilation_exaggeration`).

---

## 5. Tidal forces and spaghettification

Difference in gravitational acceleration across a body of length L, pointing radially (Newtonian, which is also exact for a radially falling observer in Schwarzschild):

    Δa_stretch ≈ 2 G M L / r³          (geometric: 2 M L / r³)
    Δa_squeeze ≈   G M L / r³          (sideways compression)

The radius where the stretch reaches a lethal level a_max:

    r_tidal = (2 G M L / a_max)^(1/3)
    r_tidal / r_s ∝ M^(−2/3)

So **smaller holes are deadlier**. Example with a human, L = 2 m, a_max = 100 m/s² (~10 g of stretch):
- 10 M_sun hole: r_tidal = 3,760 km = **127 r_s**. You're spaghetti far outside the horizon.
- Sgr A* (4.3e6 M_sun): r_tidal = 2.8e5 km = **0.022 r_s**, well inside the horizon. You cross the horizon without feeling anything.
- Crossover (r_tidal = r_s): M = (c³/2G)·sqrt(L/a_max) ≈ **1.4e4 M_sun** for a human.

At the horizon itself: Δa(r_s) = c⁶ L / (4 G² M²). It falls as 1/M².

**Game mapping.** Real physics says tidal stretch at the horizon *drops* as the hole grows. The game wants spaghettification at every stage. Honest framing: our hole is a "small hole" at every stage, because the ships scale up with it. Use:

```gdscript
# all in rs units; L = ship length / rs; k = tunable
var tidal := k * L / pow(r, 3.0)              # = Δa / (c²/r_s) up to constant
var stretch := 1.0 + clamp(tidal * stretch_gain, 0.0, 4.0)
ship_mesh.scale = Vector3(1.0 / sqrt(stretch), stretch, 1.0 / sqrt(stretch))  # along radial axis, volume-preserving
if tidal > tidal_kill: _get_eaten()
```

Expose `spaghetti_radius` (in r_s, e.g. 2.5) and derive k from it, so designers think in radii, not accelerations. Optional "realism" line in a tooltip: "real stellar-mass holes would shred you 100 horizons away."

---

## 6. Growth, brightness and the scale ladder

### Radius vs. mass
r_s = 2GM/c² is **linear in mass**. Double the mass and the horizon doubles. The shadow, photon ring and ISCO all scale with it. Horizon area ∝ M², density inside r_s ∝ M⁻² (supermassive holes are less dense than water).

### Accretion luminosity and efficiency

    L_acc = η Ṁ c²

- η = 1 − E_isco, where E_isco = sqrt(1 − 2M/(3 r_isco)) is the specific energy of the ISCO orbit.
- Schwarzschild: η = 1 − sqrt(8/9) = **5.72%**.
- Kerr (prograde): up to 32% at χ = 0.998 (Thorne limit) and 42.3% at χ = 1.
- Compare: hydrogen fusion is only 0.7%.

### Eddington limit
The luminosity at which radiation pressure on electrons balances gravity on protons:

    L_Edd = 4π G M m_p c / σ_T = 1.26e31 W · (M / M_sun) ≈ 3.3e4 L_sun · (M / M_sun)
    Ṁ_Edd = L_Edd / (η c²) ≈ 2.5e15 kg/s · (M/M_sun)   (η = 0.057)  ≈ 3.9e-8 M_sun/yr per M_sun

Example: a 10 M_sun hole at the Eddington rate swallows about one Moon mass every ~35 days (2.5e16 kg/s) and shines like 330,000 Suns.
Growth at the Eddington rate is exponential, with e-folding (Salpeter) time = η/(1−η) · σ_T c/(4πG m_p) ≈ **50 Myr** for η = 0.1.

**Game use.**
- `disk_brightness ∝ η · feed_rate` (L_acc), soft-capped by an "Eddington meter" ∝ hole mass. Feeding above the cap is wasted: in reality the excess gets blown away as winds or jets. That's a fun visual (jets/flares) and a real reason for the bonus multiplier to cap.
- Temperature color: T_disk ∝ (Ṁ / M²)^(1/4) at the inner edge (from T* above, with r_in ∝ M). Feeding faster makes it hotter and bluer. Growing heavier at the same feed rate makes it cooler and redder. That gives a natural "keep feeding to stay blue" loop.

### Real objects as black holes

| Object | Mass (kg) | r_s | Hawking T_H |
|---|---|---|---|
| ~10-km asteroid | 1e15 | 1.5e-12 m (≈ a large nucleus) | 1.2e8 K |
| Ceres | 9.4e20 | 1.4 µm | 131 K |
| Moon | 7.34e22 | **0.11 mm** | 1.7 K |
| Earth | 5.97e24 | **8.87 mm** (a marble) | 0.021 K |
| Jupiter | 1.90e27 | 2.82 m | 6.5e-5 K |
| Sun | 1.99e30 | **2.95 km** | 6.2e-8 K |
| 10 M_sun (stellar BH) | 1.99e31 | 29.5 km | 6.2e-9 K |
| Sgr A* (4.3e6 M_sun) | 8.6e36 | 1.27e10 m (0.085 AU) | 1.4e-14 K |
| M87* (6.5e9 M_sun) | 1.3e40 | 1.9e13 m (130 AU) | 9.5e-18 K |

The real mass range from asteroid to Sun is ~10¹⁵, and so is the range of r_s. **The game must compress the scale.** Suggested ladder: game radius ∝ log(M) or M^(1/3). Show the real mass in the HUD ("you have eaten 1.3 Moons"), but grow the visual radius slowly. Each stage ×10–×100 in real mass ≈ ×1.5–×2 in on-screen size.

---

## 7. Hawking radiation

    T_H = ħ c³ / (8π G M k_B) = 6.17e-8 K · (M_sun / M)
    P   = ħ c⁶ / (15360 π G² M²)                         (photons only, rough)
    t_evap = 5120 π G² M³ / (ħ c⁴) ≈ 2.1e67 yr · (M / M_sun)³

- The temperature is **inversely proportional to mass**. A hole gets *hotter and brighter as it shrinks*, and runs away at the end in a final burst.
- Examples: the Sun as a hole would be 62 nK and the Earth 21 mK. A Moon-mass hole (4.5e22 kg) sits exactly at the CMB temperature (2.725 K). Anything heavier absorbs more from the CMB than it emits and grows. A hole of ~1.7e11 kg (simple formula; ~5e11 kg with all particle species) would be finishing evaporation about now.
- Total Hawking power from a solar-mass hole is ~9e-29 W. In practice it emits nothing.

**Honest-but-playful framing.** Real Hawking output *decreases* as the hole grows, which is the opposite of a growing currency. Options:
1. Call the currency "Hawking radiation" but explain it as **"quantum crumbs"**: tiny **micro-holes** (spawned or knocked off when feeding) that are small, so they are hot and glowing, and they pop (evaporate) after a few seconds. Collect them before they go. This is physically consistent: small holes = hot = bright = short-lived.
2. Or tie the currency to the accretion luminosity (real: brighter when fed more) and keep Hawking radiation as a flavor name. Add a codex line: "Real Hawking radiation from a hole this size would be colder than the CMB. Ours is... generous."
3. Late-game twist: an "evaporation" ability that trades mass for a big payout. That matches real physics (losing mass → hotter → more output).

---

## 8. Black hole mergers

- **Final mass**: M_f ≈ 0.95 (M₁ + M₂) for comparable masses. GW150914: 36 + 29 → 62 M_sun, so **3 M_sun ≈ 4.6%** was radiated as gravitational waves, with a peak power of ~3.6e49 W, more than all the stars in the observable universe. Non-spinning equal masses radiate ~4.8%. Aligned high spins can reach ~10%. Unequal masses radiate much less (∝ the symmetric mass ratio η² roughly).
- **Area theorem**: the horizon area never decreases. The final spin of equal non-spinning holes is χ_f ≈ 0.69.
- **Signal**: inspiral "chirp" (frequency and amplitude rising), then merger, then **ringdown**: an exponentially damped sinusoid of the final hole's quasi-normal mode. Schwarzschild ℓ=m=2: M ω = 0.3737 − 0.0890 i, so

      f_ring = 0.3737 c³ / (2π G M) ≈ 12.1 kHz · (M_sun / M)
      τ_damp = G M / (0.0890 c³) ≈ 55 µs · (M / M_sun)

  For 62 M_sun this gives ≈ 195 Hz and τ ≈ 3.4 ms. Spin raises f: GW150914 actually rang at ~250 Hz.
- At GW frequency f, the inspiral orbital frequency is f/2.

**Game use.** Merger shockwave: one expanding ring for the chirp (shorter and shorter interval pulses), then a ringdown wobble of the horizon scale with `exp(−t/τ)·sin(2π f t)`, with f and τ scaled to game time. Set the final mass to 0.95·(M1+M2) and show the "lost 5% as gravitational waves" as a visual pulse that pushes ships outward.

---

## 9. Orbital mechanics for gameplay

| Quantity | Formula | Note |
|---|---|---|
| Escape velocity | v_esc = sqrt(2GM/r) = c·sqrt(r_s/r) | Equals c at r_s. That's a coincidence in Newtonian terms, but it's also the exact speed measured by a static observer in GR. |
| Circular speed | v = sqrt(GM/r) = c·sqrt(r_s/(2r)) | Newtonian. GR local value: see §3. |
| Orbital period | T = 2π sqrt(r³/GM) | Exact in Schwarzschild coordinate time. |
| In r_s units | T = 2π sqrt(2 r³) · (r_s/c) | At ISCO: T = 2π·sqrt(54) ≈ 46.2 r_s/c. For 10 M_sun: 4.5 ms. |

### Paczyński–Wiita pseudo-Newtonian potential

    Φ(r) = − G M / (r − r_s)          a = − G M x̂ / (r − r_s)²

- Circular orbits: Ω² = GM / (r (r − r_s)²), specific angular momentum ℓ² = GM r³/(r − r_s)².
- ℓ(r) has its minimum at **r = 3 r_s**, so the ISCO comes out right. The marginally bound orbit is at 2 r_s (also exact).
- Falling objects plunge more steeply close in, and nothing can orbit inside 3 r_s. That gives a satisfying "point of no return" well outside the horizon, without needing GR.
- Accuracy: about 10–20% for Ω and binding energy near the ISCO. Efficiency 1/16 = 6.25% vs. 5.72% in GR.

```gdscript
# Cheap game gravity (units: world). G_game tunable; rs = horizon_radius.
func gravity_accel(pos: Vector3, hole_pos: Vector3, mass_param: float, rs: float) -> Vector3:
    var d := pos - hole_pos
    var r := max(d.length(), rs * 1.001)
    return -d / r * mass_param / pow(r - rs * pw_strength, 2.0)  # pw_strength 0 = Newton, 1 = Paczyński–Wiita
```

Consistency tip: if `mass_param` (= G·M in game units) and `rs` are both tunable, the "speed of light" of the game is c_game = sqrt(2·mass_param / rs). Keep the ship's top speed below ~0.3 c_game near the hole, so orbits and slingshots still feel possible.

---

## Recommendations for Singularity Snacks

**Use exactly (cheap and they look right):**
- The ray equation `a = -1.5*h²*x/r⁵` with leapfrog and no renormalization (already done). It gives the shadow at 2.598 r_s, the photon ring at 1.5 r_s, and the Einstein ring for free.
- Ratios from r_s: disk inner edge = 3 r_s (ISCO), photon ring 1.5 r_s, everything ∝ mass.
- Keplerian swirl Ω ∝ r^(−3/2) (already done) and β = sqrt(r_s/(2(r − r_s))) for Doppler.
- g = sqrt(1 − r_s/r)·D and color = blackbody(g·T). These make the one-sided disk real.
- Time dilation sqrt(1 − r_s/r), as a speaker/listener *ratio*.
- Final merger mass 0.95·(M₁+M₂).
- Paczyński–Wiita gravity for ships and debris (one line, and the ISCO is "real").

**Fudge on purpose (and expose as tunables):**
- `scale_curve`: real r_s ∝ M, but map on-screen radius ∝ M^(1/3) or log M, and show the real mass in the HUD.
- `lensing_falloff_radius`: real lensing never fades out. The fade only hides the edge of the bounding sphere. Keep the influence radius ≥ 15–20 r_s, so the fade cuts only a few degrees.
- `doppler_strength` (0–1): real beaming is ~80:1 at the ISCO, which may hide half the disk. Default 0.6–0.8.
- `beaming_power` (3 or 4) and `disk_temp_range_K` (e.g. 2000–30000 K) for the color.
- `dilation_exaggeration` (pow 1.0–2.0) and `min_voice_pitch` (≈ 0.35).
- `spaghetti_radius` (in r_s): real physics says big holes don't spaghettify at the horizon. The game keeps a constant ~2–3 r_s danger zone.
- `eddington_cap`: feed-rate soft cap ∝ mass. Overflow becomes jets/flares instead of extra points.
- `efficiency` η: 0.057 → up to 0.42 as an "add spin" upgrade. Spinning it up moves the disk inward, makes it brighter and bluer, and is real Kerr physics.
- Hawking currency: frame it as hot, evaporating micro-holes (small = hot = bright), not as emission from the big hole.

**Unit test ideas** (headless): camera at 10 r_s → shadow edge at 14.3°; ray with b = 2.59 r_s captured, b = 2.61 escapes; ray at b = 100 r_s deflects 0.02 rad within 5%; dilation(3.0) = 0.8165; P-W circular ℓ minimum at 3 r_s.

---

## Sources
- O. James, E. von Tunzelmann, P. Franklin, K. S. Thorne, "Gravitational lensing by spinning black holes in astrophysics, and in the movie *Interstellar*", Class. Quantum Grav. 32, 065001 (2015). https://arxiv.org/abs/1502.03808
- J.-P. Luminet, "Image of a spherical black hole with thin accretion disk", A&A 75, 228 (1979). https://ui.adsabs.harvard.edu/abs/1979A%26A....75..228L
- R. Antonelli (rantonels), "Starless: real-time Schwarzschild raytracing" (source of the a = −(3/2) h² x / r⁵ trick). https://rantonels.github.io/starless/
- J. M. Bardeen, W. H. Press, S. A. Teukolsky, "Rotating black holes: locally nonrotating frames, energy extraction, and scalar synchrotron radiation", ApJ 178, 347 (1972). https://ui.adsabs.harvard.edu/abs/1972ApJ...178..347B
- N. I. Shakura, R. A. Sunyaev, "Black holes in binary systems. Observational appearance", A&A 24, 337 (1973). https://ui.adsabs.harvard.edu/abs/1973A%26A....24..337S
- I. D. Novikov, K. S. Thorne, "Astrophysics of black holes", in *Black Holes (Les Astres Occlus)* (1973); D. N. Page, K. S. Thorne, "Disk-accretion onto a black hole. Time-averaged structure of accretion disk", ApJ 191, 499 (1974). https://ui.adsabs.harvard.edu/abs/1974ApJ...191..499P
- B. Paczyński, P. J. Wiita, "Thick accretion disks and supercritical luminosities", A&A 88, 23 (1980). https://ui.adsabs.harvard.edu/abs/1980A%26A....88...23P
- J. L. Synge, "The escape of photons from gravitationally intense stars", MNRAS 131, 463 (1966). https://ui.adsabs.harvard.edu/abs/1966MNRAS.131..463S
- S. W. Hawking, "Particle creation by black holes", Commun. Math. Phys. 43, 199 (1975). https://doi.org/10.1007/BF02345020 ; D. N. Page, "Particle emission rates from a black hole", Phys. Rev. D 13, 198 (1976). https://doi.org/10.1103/PhysRevD.13.198
- LIGO/Virgo, "Observation of Gravitational Waves from a Binary Black Hole Merger", PRL 116, 061102 (2016). https://arxiv.org/abs/1602.03837
- E. Berti, V. Cardoso, A. O. Starinets, "Quasinormal modes of black holes and black branes", CQG 26, 163001 (2009) (QNM frequencies). https://arxiv.org/abs/0905.2975
- G. B. Rybicki, A. P. Lightman, *Radiative Processes in Astrophysics* (I_ν/ν³ invariance, Eddington limit); S. Carroll, *Spacetime and Geometry*, ch. 5 (Schwarzschild geodesics, photon orbit equation). Lecture notes: https://arxiv.org/abs/gr-qc/9712019
- Godot docs, AudioEffectPitchShift. https://docs.godotengine.org/en/stable/classes/class_audioeffectpitchshift.html

---

## Shader changes after this review (2026-12-05)
- Disk temperature now uses the Novikov–Thorne profile with the inner-edge factor (`disk_temperature()`): zero at the ISCO, peak at about 4.1 r_s.
- `disk_color()` is brightness-normalized; intensity is `g^4 · T^2.5` (bolometric beaming, no double counting of g).
- Lensing fade starts at 0.7 R (was 0.55 R) and the influence sphere is 16 r_s (was 14 r_s), so outer deflection and Einstein arcs are closer to real.
- Still a stylized choice: the analytic photon-ring glow and the visible-band color ramp.
