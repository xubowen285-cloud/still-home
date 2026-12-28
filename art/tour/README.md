# 《回老家》镜头预览

独立的 Godot 4.5.1 项目。运行时读取 `art/models/homestead.glb` 和可选的 `art/models/grandma.glb`，使用内置 `GLTFDocument` 转换场景。奶奶在最后一个镜头出现。工程不会写入游戏项目，也不改动源模型。电脑需要能运行 Vulkan Forward+，并能在命令行调用 `ffmpeg` 和 `ffprobe`。

## 从仓库根目录运行

```powershell
& ./art/tour/run.ps1 -Mode check
& ./art/tour/run.ps1 -Mode preview
& ./art/tour/run.ps1 -Mode sample -Only 'stove,kettle,crt,return'
& ./art/tour/run.ps1 -Mode benchmark
& ./art/tour/run.ps1 -Mode record
```

通过 `-Godot '完整路径'` 可指定其他位置的 Godot 控制台程序。`-SkipActor` 关闭结尾的奶奶模型，已贴入电视画面的内容保持不变。

| 模式 | 用途与输出 |
|---|---|
| `check` | 根据 `art/models/collision.json` 对所有录制帧进行相机中心到碰撞盒的距离检查，输出 `art/qa/tour/route.json`。此项只覆盖登记过的碰撞盒。 |
| `preview` | 960×540，从每段起点、中点、终点采样，输出到 `art/qa/tour/`。并排缩略图 `sheet-*.jpg` 每行对应一段。 |
| `sample` | 1920×1080 抽样，支持用 `-Only` 指定 `route.gd` 里的镜头名。 |
| `benchmark` | 先依次预热所有镜头，再按实际时钟走完整条 96 秒路线。输出 `performance.json` 和逐帧时间 `frametimes.csv`。 |
| `record` | 输出 2,304 张 JPG 到 `$HOME/.cache/huijia-3d/frames/`，自动压制并核验 `art/previews/tour.mp4`，覆盖同名旧文件。 |
| `encode` | 复用当前 2,304 帧重新压制视频。可通过 `-Video` 指定其他输出路径。 |

## 镜头和测试条件

`route.gd` 每行按顺序记录镜头名称、时段、摄影机起止点、注视点起止位置和镜头焦距。坐标沿用 Blender，单位米，Z 轴向上，北向为正 Y。`tour.gd` 在运行时转换成 Godot 坐标。24 个镜头各持续 4 秒，24 fps，每个镜头从头到尾独立缓入缓出。白天从屋外进入院落和灶房，黄昏经过晾晒架与水泵，深夜重返堂屋。

录制采用固定步长逐帧渲染和读回，帧率由输出格式决定。跑分采用独立 1920×1080 `SubViewport` 实时渲染，关闭垂直同步，不读回图像。起始模型加载、预热和最终写入报告的耗时均排除。两种模式共用灯光、材质、几何体、镜头路线和抗锯齿参数。运行日志保存在 `art/qa/tour/`。

`average_fps` 为实际提交帧数除以墙钟秒数。`one_percent_low_fps` 是最慢 1% 帧的平均耗时换算成的帧率。`p95_ms`、`p99_ms` 为帧耗时的对应分位数。结果适用于这条离屏镜头路线，不含游戏逻辑、物理、交互、视频编码及显示器显示成本。
