# 开发版复测

从仓库根目录执行。先导入资源，再逐条运行。测试使用固定帧步，适合定位逻辑回归，不用于计算真实性能或判断恐怖程度。

```sh
godot --headless --path game --import
godot --headless --path game --fixed-fps 30 -- --night-test --book --low
godot --headless --path game --fixed-fps 30 -- --walk-test --quiet --mark --village --ticket --linen --revisit --full --long --low
godot --headless --path game --fixed-fps 30 -- --walk-test --escape --full --short --low
godot --headless --path game --fixed-fps 30 -- --walk-test --caught --low
```

| 用例 | 通过时应看到的记录 |
| --- | --- |
| 车票推理、西巷折返、商店二访 | `PASS TICKET`、`PASS WEST`、`PASS SHOP` |
| 存档、历史和重开 | `PASS BOOK` |
| 经村路进入，避开视线，重拨并完成长路线 | `PASS SECRET route=quiet seen=false` 和 `PASS NIGHT outcome=false` |
| 暴露后逃脱，完成另一结局 | `PASS SECRET route=escape seen=true` 和 `PASS NIGHT outcome=true` |
| 被抓重试，继续进入第二章 | `PASS SECRET route=caught`，其中 `retries=1`、`disk=2` |

同时检查退出码为零，且无脚本错误、缺失文件或 `FAIL`。如提交问题，请附上提交号、平台、引擎版本、操作步骤及脱敏后的错误行。请勿上传带本机账户路径的完整日志或任何登录凭据。

[项目验收标准](../qa/项目最高验收标准.md) 与 [历史验收记录](../qa/验收) 包含其他版本的记录。历史截图、取证文件和私有素材不全，不能据旧记录认定当前版本通过真人体验、性能或发行验收。

### 制作资源

- Blender 母版位于 `art/models` 和 `art/src/radio`。保留相对目录结构，以便读取外部贴图。`art/models` 下的童年场景、老宅、主角和奶奶 GLB 也复用相邻目录中的贴图。需要单独传模型时，请在 Blender 中重新导出带内嵌贴图的 GLB。
- 音频重建工具分为两类。`tools/audio/public_audio.py` 只依赖 Python 标准库，运行会覆盖 `game` 中对应的公开音轨。`audio/src` 的环境声制作脚本使用 NumPy 和 SciPy。历史试音脚本依赖未公开原声，运行游戏无需执行它们。
- `art/tour`、`audio/godot` 和各组的测试小工程为制作辅助资料。它们依赖各自的制作环境，首次试玩请选择 `game/project.godot`。

车票逻辑可单独运行 1,000 组随机操作。测试把角色放到线路图前，检查误按、暂停、收票重开和纠正票戳。全篇随机压力与真人体验仍需另测。

    godot --headless --path game --fixed-fps 30 --script ../tools/qa/ticket_sequences.gd -- --low
