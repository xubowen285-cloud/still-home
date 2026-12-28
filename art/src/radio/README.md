# 堂屋柜面道具

在 Blender 5.3 中打开 `../../previews/radio_table.blend`，鼠标移进视图按空格，可看 5 秒无声机械演示。按 F12 渲染。该文件沿用 `hall.py` 的柜子与暖水瓶，隐藏原简模 `H_Radio`，不改动主场景文件。

| 道具 | 源文件 | 游戏模型（相对 art/models） | 宽 × 深 × 高，毫米 | 三角面 |
|---|---|---|---|---|
| 春声 CS-802 | `chunsheng.blend` | `chunsheng_radio.glb` | 338.875 × 112.905 × 237 | 19,834 |
| 红牡丹搪瓷缸 | `tea/enamel_mug.blend` | `enamel_mug.glb` | 119.26 × 92 × 92.95 | 7,420 |

两个 GLB 各内嵌一张 2048 × 2048 贴图，米制，底面原点。Blender 中上方为 +Z、正面为 −Y，GLB 转为 +Y 向上、+Z 朝前。磁带的“回家”和“98. 7. 15”是道具美术设定，可在 `printwork.py` 调整。

## 放进堂屋

在 `hall.cupboard()` 已完成的场景副本中执行 `place.py`，或调用其中的 `place()`。它在柜面放置 `Radio_CS802` 和 `Enamel_Mug`，保留并隐藏 `H_Radio`。导出全场时只导出可见对象，避免旧收音机重叠。若游戏代码按名称查找原物件，需将引用改到 `Radio_CS802`。正式游戏场景尚未修改。

GLB 保留可操作节点，演示动画仅保存在 `radio_table.blend`。在原始 glTF 坐标下，`Key_Play` 沿局部 Y 下移 0.004 米，`Reel_L` 和 `Reel_R` 绕各自局部 Z 轴转动。`Tape` 带动两个轮子。音量和调谐旋钮 `Volume`、`Tune` 绕 X 轴转动。其余按键以 `Key_` 开头。操纵杯子时移动 `Enamel_Mug` 根节点即可。

## 复建与检查

从项目根目录运行。源图生成依赖本机 Windows 字体和现有 Python 环境中的 Pillow、NumPy、bpy 4.5.3。直接打开成品无需这些依赖。复建会写回相应生成文件。

```powershell
$py = "$HOME\.cache\huijia-3d\env\Scripts\python.exe"
$blender = 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe'
& $py art\src\radio\printwork.py
& $py art\src\radio\build.py
& $py art\src\radio\tea\build_mug.py
& $py art\src\radio\preview.py --prepare
& $blender -b --factory-startup --python-exit-code 1 --python art\src\radio\preview.py
& $blender -b --factory-startup --python-exit-code 1 --python art\src\radio\verify.py
```

`verify.py` 重开三个工程，检查贴图打包、GLB 回读、面数、柜面接触、与暖水瓶的网格相交情况，以及按键与带轮运动。
