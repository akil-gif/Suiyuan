# 雪线 · 燧原城  |  制作与素材来源

本项目将三维模型、骨架动作、材质和场景装配用于 Windows 实时游戏与离线灯光研究。

- [Godot Engine](https://godotengine.org/license/) 的运行时和第三方声明见 Godot-LICENSE.txt、Godot-COPYRIGHT.txt，开发目录中位于 licenses。
- [Blender](https://www.blender.org/about/license/) 与 Cycles 用于模型制作与离线渲染。Windows 可玩包不含 Blender。
- [Poly Haven](https://polyhaven.com/license) 提供 CC0 表面扫描。包括积雪、旧沥青、混凝土、砖、锈蚀金属、木料、羊毛、皮革等。开发目录 tools 内保留下载清单和元数据。
- [MakeHuman Community](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) 的系统资源作为部分角色基础网格、皮肤、头发和服装的原料。重新整形、绑定、裁剪及转换后使用。
- [CMU Graphics Lab Motion Capture Database](https://mocap.cs.cmu.edu/) 的部分动作经重定向和编辑后使用。The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217.
- Noto Sans SC、Ma Shan Zheng 中文字形子集随可玩版提供，参见 notosanssc-OFL.txt 和 mashanzheng-OFL.txt。
- 街坊对白使用 [sherpa-onnx](https://k2-fsa.github.io/sherpa/onnx/tts/all/Chinese-English/kokoro-multi-lang-v1_1.html) 和 [Kokoro 中文语音模型](https://huggingface.co/hexgrad/Kokoro-82M-v1.1-zh) 在本地合成。可玩版只打包已生成的语音片段，合成程序和模型权重保留在开发环境。
- 创作参考包括用户提供的场景图和用内置 ImageGen 工具进行的遮挡补全。离线几何研究使用 [Depth Anything V2](https://github.com/DepthAnything/Depth-Anything-V2) Small 与 [Depth Anything 3](https://github.com/ByteDance-Seed/Depth-Anything-3) Base。独立光学对照用到 [Mitsuba](https://www.mitsuba-renderer.org/)。这些工具与模型权重不随可玩包分发。
