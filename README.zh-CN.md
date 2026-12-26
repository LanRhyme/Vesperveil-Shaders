# ![Vesperveil Shaders 暮霭光影 — 主世界河畔，夕阳穿过树梢](docs/cover.jpg)

<p align="center">
  <a href="README.md">English</a> · <strong>简体中文</strong>　 |　 <a href="https://github.com/LanRhyme/Vesperveil-Shaders/releases/download/v1.0.1/Vesperveil-Shaders-v1.0.1.zip"><strong>下载 v1.0.1 光影包</strong></a> · <a href="#安装">安装指南</a> · <a href="LICENSE">许可证</a>
</p>

**Vesperveil Shaders 暮霭光影** 是一款适合日常生存的轻量光影，适用于 Minecraft Java 版的 Iris 和 OptiFine，主打柔和的光照、清澈的浅水和随时间变化的夜空

**LanRhyme** 基于 [Super Duper Vanilla](https://github.com/Eldeston/Super-Duper-Vanilla) 修改开发，原作者为 **FlameRender Studios** 的 **Eldeston**

## 安装

同一份 ZIP 可用于下列实测组合，主世界、下界和末地均已验证，显卡需支持 OpenGL **3.3** 或更高版本

| 加载器 | 实测 Minecraft Java 版本 |
| --- | --- |
| [Iris](https://irisshaders.dev/) + Sodium | 1.16.5、1.21.1、1.21.5、1.21.11、26.1.2、26.2 |
| [OptiFine](https://optifine.net/) | 1.8.9 HD U M6 pre2、1.12.2 HD U G5、1.16.5 HD U G8 |

1.16.5 及更早版本使用基础下界配色，主世界 54 个群系的光照过渡需要 Minecraft 1.21.4 或更高版本

1) 进入 **选项 → 视频设置**，在 Iris 中打开 **光影包**，在 OptiFine 中打开 **光影**
2) 打开光影包文件夹，根据下载的文件类型按下表安装
3) 在光影列表中选择名称以 **Vesperveil** 开头的文件夹或 ZIP 并应用

| 下载的文件 | 放入 `shaderpacks/` 的内容 |
| --- | --- |
| [暮霭光影 v1.0.1](https://github.com/LanRhyme/Vesperveil-Shaders/releases/download/v1.0.1/Vesperveil-Shaders-v1.0.1.zip) | 将 ZIP 原样放入 `shaderpacks/`，无需解压 |
| [GitHub 源码 ZIP](https://github.com/LanRhyme/Vesperveil-Shaders/archive/refs/heads/main.zip) | 解压一次，复制直接包含 `shaders/` 和 `LICENSE` 的整个文件夹 |

<details>
<summary>从本地源码打包</summary>

准备好 Bash 和 Python 3，在项目根目录运行

```bash
./package.sh local
```

生成的 `dist/Vesperveil-Shaders-local.zip` 包含光影、双语说明、预览图和许可证

</details>

## 三个维度的光影

- **主世界** — 体积光随日照渐变，入夜后能看见细密的星点和淡淡的银河，Minecraft 1.21.4 及以上版本支持 54 个生物群系间的雾色与环境光过渡
- **水面与雨景** — 低头能看清浅滩的河床，平视时岸边倒影随波纹起伏，阳光在波峰上闪动，雨后石面留下零散水洼
- **下界** — 在实测的 1.21 和 26 系列版本中，五个生物群系各有独立的雾色和光照，站在熔岩湖旁也能分辨要塞墙面的细节
- **末地** — 面向南方，看一道亮斑沿吸积盘旋入黑洞，再转向北方，等白洞发出回应的脉冲

![白洞与三种星云配色，从左到右为深海鎏金、冰川银蓝、翡翠极光](docs/end-palettes.jpg)

*末地深空 → 星云配色* · 从左到右为深海鎏金、冰川银蓝、翡翠极光

封面「林间夕照」是启用暮霭光影后在主世界拍摄的游戏截图 · 末地配色对比图采用超高预设离屏渲染

## 性能预设

建议从 **中（默认）** 开始，如果在森林或水边遇到掉帧，可以先降低一档预设

| 预设 | 阴影 | 主要效果 |
| --- | --- | --- |
| 非常低 | 关闭 | 简化云层，关闭泛光和屏幕空间反射 |
| 低 | 512 像素 · 64 格 | 开启阴影、泛光和屏幕空间反射 |
| 中（默认） | 512 像素 · 96 格 | 体积云、体积光、环境光遮蔽和时间抗锯齿 |
| 高 | 1024 像素 · 128 格 | 提高云层和反射的采样数 |
| 超高 | 2048 像素 · 160 格 | 开启粗糙反射，末地天空细节最丰富 |

## 常用调节

| 光影设置页面 | 调节建议 |
| --- | --- |
| 水面与反射 | **波纹间距** 默认 `1.50`，喜欢密一些可以调回 `1.00`，倒影强弱单独调 **水面反射** |
| 生物群系 | 调高 **群系过渡时间**，让跨群系时的色调变化更柔和 |
| 体积光与雾气 | 调低 **放射光强度**，减弱穿过树叶的光芒 |
| 快速设置 | 分别调节 **矿石发光**、**下界门流光** 和 **末地门星尘** |
| 附魔装备 | 在 **快速设置** 里调节 **附魔光效强度**，**暗处附魔亮度** 决定无光时保留的流光比例，默认为 `0.03` |
| 末地深空 | 按喜好调节 **黑洞仰角** 和 **白洞扭曲强度** |

## AI 辅助开发声明

LanRhyme 负责视觉方向与游戏内效果评估，开发过程中使用 OpenAI Codex 等 AI 工具辅助编写和审查 GLSL 代码、开展渲染测试及整理文档

## 致谢与许可证

项目基于 **Super Duper Vanilla v1.3.8** 修改 · 原作版权归 Eldeston 所有，Copyright (C) 2023 Eldeston

沿用 [FlameRender (C) Studios License v1.6](LICENSE)，修改版的再分发条款见第 1.4 节

着色器源码中还保留了对 Capt Tatsu、Belmu、Jessie、Null、Emin、LVutner 和 DrDesten 等贡献者的署名
