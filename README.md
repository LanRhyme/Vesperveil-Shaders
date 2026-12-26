# ![Vesperveil Shaders — Sunset through the trees beside an Overworld river](docs/cover.jpg)

<p align="center">
  <strong>English</strong> · <a href="README.zh-CN.md">简体中文</a>　 |　 <a href="https://github.com/LanRhyme/Vesperveil-Shaders/releases/download/v1.0.1/Vesperveil-Shaders-v1.0.1.zip"><strong>Download v1.0.1 ZIP</strong></a> · <a href="#installation">Installation</a> · <a href="LICENSE">License</a>
</p>

**Vesperveil Shaders** is a lightweight shader pack for Minecraft Java Edition with Iris or OptiFine, built for survival play with soft light, clear shallows and a changing night sky

Modified by **LanRhyme** from [Super Duper Vanilla](https://github.com/Eldeston/Super-Duper-Vanilla) by **Eldeston** of **FlameRender Studios**

## Installation

The same ZIP was tested in the Overworld, Nether and End with the combinations below · Requires OpenGL **3.3** or newer

| Loader | Tested Minecraft Java versions |
| --- | --- |
| [Iris](https://irisshaders.dev/) + Sodium | 1.16.5, 1.21.1, 1.21.5, 1.21.11, 26.1.2, 26.2 |
| [OptiFine](https://optifine.net/) | 1.8.9 HD U M6 pre2, 1.12.2 HD U G5, 1.16.5 HD U G8 |

Minecraft 1.16.5 and earlier use a single Nether palette · Overworld lighting transitions across 54 biomes require Minecraft 1.21.4 or newer

1) Open **Options → Video Settings** and choose **Shader Packs** in Iris or **Shaders** in OptiFine
2) Open the shader pack folder and choose the matching installation method below
3) Select the **Vesperveil** folder or ZIP in the pack list and apply the change

| Download | What goes in `shaderpacks/` |
| --- | --- |
| [Vesperveil Shaders v1.0.1](https://github.com/LanRhyme/Vesperveil-Shaders/releases/download/v1.0.1/Vesperveil-Shaders-v1.0.1.zip) | Place the ZIP directly in `shaderpacks/` without extracting it |
| [Source ZIP from GitHub](https://github.com/LanRhyme/Vesperveil-Shaders/archive/refs/heads/main.zip) | Extract once and copy the folder that directly contains `shaders/` and `LICENSE` |

<details>
<summary>Build a ZIP from a local checkout</summary>

Run from the repository root with Bash and Python 3

```bash
./package.sh local
```

The resulting `dist/Vesperveil-Shaders-local.zip` includes the shaders, both guides, preview images and license

</details>

## Visual highlights

- **Overworld** — Light shafts fade with the sun, fog and ambient color blend across 54 biomes on Minecraft 1.21.4 and newer, and stars appear against a faint Milky Way
- **Water and rain** — Look down to see the riverbed or across the surface to catch reflections of the banks, with small glints on wave crests and scattered puddles on wet stone
- **Nether** — On the tested 1.21 and 26 releases, each of the five biomes has its own fog and lighting, with exposure tuned to keep fortress walls visible beside lava lakes
- **The End** — Face south to watch a bright knot spiral into the black hole, then turn north to catch the answering pulse from the white hole

![The white hole against the Ocean gold, Glacial silver and Jade aurora nebulae](docs/end-palettes.jpg)

*End sky → Nebula palette* · Ocean gold, Glacial silver and Jade aurora from left to right

The cover shows an Overworld sunset captured in game with Vesperveil · The End sky comparison was rendered offscreen with the Ultra profile

## Performance profiles

Start with **Medium** and try **Low** if the frame rate drops in forests or near water

| Profile | Shadows | Main changes |
| --- | --- | --- |
| Potato | Off | Simple clouds, no bloom or screen space reflections |
| Low | 512 px · 64 blocks | Adds shadows, bloom and screen space reflections |
| Medium · Default | 512 px · 96 blocks | Volumetric clouds and lighting, ambient occlusion and temporal anti-aliasing |
| High | 1024 px · 128 blocks | More samples for clouds and reflections |
| Ultra | 2048 px · 160 blocks | Rough reflections and the most detailed End sky |

## Fine tuning

| Shader pack settings | Try this |
| --- | --- |
| Water & reflections | Keep **Ripple spacing** at `1.50` for broad waves or return to `1.00` for tighter ripples, then adjust **Water reflection** independently |
| Biomes | Increase **Biome blend time** for gentler transitions at biome borders |
| Light shafts & fog | Lower **Radial rays** to soften sunlight through trees |
| Quick settings | Adjust **Emissive Ores**, **Nether portal shimmer** and **End portal dust** separately |
| Enchanted gear | In **Quick settings**, use **Enchantment glint strength** for overall brightness and **Glint in darkness** for the fraction retained without light, set to `0.03` by default |
| End sky | Set **Black hole elevation** and **White hole distortion** to taste |

## AI-assisted development

LanRhyme sets the visual direction and evaluates the results in game, using AI tools including OpenAI Codex to help write and review GLSL, test rendering and prepare documentation

## Credits and license

Based on **Super Duper Vanilla v1.3.8** · Copyright (C) 2023 Eldeston

Distributed under the [FlameRender (C) Studios License v1.6](LICENSE) · See section 1.4 for redistribution of modified versions

Additional credits in the shader sources include Capt Tatsu, Belmu, Jessie, Null, Emin, LVutner and DrDesten
