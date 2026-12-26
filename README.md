# Vesperveil Shaders

A lightweight, atmospheric Minecraft shaderpack tuned for high frame rates and eye-comfortable survival gameplay across the Overworld, Nether, and End

Modified by **LanRhyme**, based on **Super Duper Vanilla** created by **Eldeston** and presented by **FlameRender Studios**

---

## Highlights

### Overworld
- Smooth solar and lunar transitions with adjustable volumetric shafts and soft screen-edge fades
- Camera-based ambient color and fog transitions for 54 Overworld biomes on Minecraft 1.21.4 and newer
- Fine warm and cool stars, a faint Milky Way and deep midnight skies with crisp 90-degree square Sun and Moon
- Organic 4-octave smooth value-noise water and downhill waterfall flow with per-octave Nyquist anti-Moire filtering and clean depth absorption
- Desaturated silver rain streaks and matte wet stone with localized rippled puddles
- Handheld dynamic light for torches, lanterns, and emissive items

### Nether
- Smooth 5-biome atmospheric fog and ambient palettes across Nether Wastes, Warped Forest, Crimson Forest, Soul Sand Valley, and Basalt Deltas
- Rational-power auto exposure and soft Uchimura filmic tonemapping that keep Nether Fortresses and Bastion Remnants clearly readable while calming bright lava lakes
- Restrained warm bloomy haze and smooth lava shading without harsh red blowout

### The End
- Drifting blue and teal nebulae with golden ridges, dark dust lanes and clustered stars
- A black hole 10° above the southern horizon with a faint rim, a secondary lensed arc and rotating dust inspired by LanRhyme’s homepage
- A white hole 25° above the northern horizon bends nearby stars and gas around a circular core, with independent controls for distortion and speed
- A luminous knot falls into the black hole every 20 seconds, followed three seconds later by a pulse in the north
- Nebula speed controls independent layers of drifting gas and dust, while Linked pulse controls the paired event
- Choose Ocean gold, Glacial silver or Jade aurora in End sky and adjust the elevation or disk quality independently
- Self-contained 3D spherical parallax End Portal and glowing amethyst Nether Portal

### Materials and Performance
- Integrated PBR gives obsidian a dark, rough surface with sharper reflections on light facets
- Selective emissive ores with stone and netherrack rejection, adjustable via the `Emissive Ores` slider
- Rendering optimizations
  - Bloom passes cropped to active tile bounds (~90% fewer shaded pixels) with exact 3-tap bilinear Gaussian filtering
  - Per-frame auto exposure, TAA reprojection matrices, and radial godray projection hoisted to vertex shaders
  - Early-outs for clear-weather environment PBR, rough-surface GGX area-light solver, out-of-range terrain shadows, non-waving block vertices, and distant SSAO blur
  - Hardware Early-Z restored on solid shadow rendering and automatic skipping of unused passes

---

## Requirements

- Minecraft Java Edition with **Iris Shaders** (tested on Minecraft 1.21.11 + Iris 1.10.8 + Sodium)
- OpenGL 3.3+ compatible GPU

---

## Installation

1. Download the release archive (`Vesperveil-Shaders-v*.zip`) or build it locally with `./package.sh`
2. Place the `.zip` file into `.minecraft/shaderpacks/`
3. Open **Video Settings -> Shader Packs** in Minecraft and select **Vesperveil Shaders**

Default settings are pre-tuned to the recommended `Medium (Default)` balance (`shadowMapResolution = 512`, `shadowDistance = 96.0`, cloud height `300.0`)

---

## Credits and License

**Vesperveil Shaders** is a modified version of **Super Duper Vanilla** (`v1.3.8`) by **Eldeston** (**FlameRender Studios**)

- Original project: [Super Duper Vanilla](https://github.com/Eldeston/Super-Duper-Vanilla)
- Original author: **Eldeston** / **FlameRender Studios**
- Additional upstream shader credits preserved in source comments (Capt Tatsu, Belmu, Jessie, Null, Emin, LVutner, DrDesten)

This project is distributed under the **FlameRender (C) Studios License** (`v1.6`) in accordance with section 1.4 of the original license — see [LICENSE](LICENSE) for full terms
