# 《回老家》人物制作与重建

## 劳作服版与坐标

交付版以 `art/交付版` 为根目录。打开 `models/people.blend` 后，从大纲视图切换 `grandma` 与 `hero` 两个集合。场景采用米制，Z 轴向上，角色面向 −Y。为了便于并排查看，两副骨架分别沿 X 轴偏移 −0.47 m 和 +0.47 m。导出的 `models/grandma.glb` 与 `models/hero.glb` 都以脚底为原点，按 glTF 约定切换为 Y 轴向上。导入 Godot 后面向 +Z。

每人 49 根形变骨，两只手各有 15 根指骨，右手从 `finger1-1.R` 至 `finger5-3.R`，左手后缀为 `.L`。GLB 保存自然垂手的站姿，表情与动画由游戏驱动。奶奶的夹棉外套改为暗灰蓝低圆领，配暗色树脂扣、合身袖口、磨旧灰褐棉布围裙、斜口贴袋、肩带和背后布结。`Grandma_Silver_Bangle` 跟随右前臂，可按名称单独隐藏。`textures/portrait.png` 由穿这套衣服的同一模型渲染，灰度 2050 × 2870，画幅 5 比 7。

游戏通过 `grandma_face_neck` 和 `grandma_eyelashes` 添加表情。改动皮肤或单位时须复查上睑 1.4244 至 1.439 m、下睑 1.416 至 1.427 m、下唇 1.363 至 1.365 m 的高度范围。`facial_masks.py` 按 `game/grandma.gd` 的 `_morphs` 复制顶点位移，抬起下眼睑，张口时下颌最多下移 6.5 mm，微笑时分别驱动嘴角和面颊。回读图用于检查几何变形。游戏内口腔着色、视线与音频时序须在引擎中确认。

## 重建交付版

以下命令从项目根目录运行。环境为 Python 3.11、bpy 4.5.3、NumPy 1.26、SciPy 和 Pillow。保留交付版的 `src/people/data` 和 `textures/people`。脚本路径相对于其自身位置解析。`--edition` 只允许在名为 `交付版` 的独立目录中运行，命令会覆盖这个目录下的同名模型、渲染图和测试报告。

```powershell
$py = "$HOME/.cache/huijia-3d/env/Scripts/python.exe"
$src = "art/交付版/src/people"
& $py -X utf8 "$src/work.py" --edition --hero
& $py -X utf8 "$src/verify_work.py" --edition --hd
& $py -X utf8 "$src/verify.py" --h --hd --cpu
& $py -X utf8 "$src/facial_masks.py" --cpu
& $py -X utf8 "$src/check_work.py" --edition
```

`work.py`、`verify_work.py` 固定使用 CPU。`work.py --edition` 默认重建奶奶 GLB、双人 Blender 源文件、灰度遗像和全身预览，已有的青年 GLB 会保留。加 `--hero` 可同时重建青年 GLB 和全身预览。`--quick` 只导出奶奶 GLB 和小图。`verify_work.py` 会回读 GLB，检查骨数、指骨、权重总和、贴图尺寸与包围范围，渲染正面、侧面、背面、面部、手部、转头、弯腰、抬手、握拳与低头，记录部分网格的三角形交叠数量。领口与颈根、围裙上下片在缝合处正常搭接。围裙跟随腰背骨骼，未用实时布料解算，跑动、坐姿和大幅跨步需要另行测试。`check_work.py` 回读双人源文件，核验嵌入贴图、骨骼名及网格数量。

## 在开发目录中保留旧版

开发目录 `art` 内保留原始夹袄版本。以下命令输出 `models/grandma_work.glb`、`models/grandma_work.blend`、`textures/portrait_work.png`、`previews/grandma_work.png`、`previews/work/` 与 `qa/people/work/`。使用 `check_work.py` 时需要已有 `models/hero.glb`。请勿直接运行 `build.py` 的主入口来制作劳作服，它负责旧款盘扣夹袄。

```powershell
$py = "$HOME/.cache/huijia-3d/env/Scripts/python.exe"
$src = "art/src/people"
& $py -X utf8 "$src/work.py"
& $py -X utf8 "$src/verify_work.py" --hd
& $py -X utf8 "$src/facial_masks.py" --cpu --work
& $py -X utf8 "$src/check_work.py"
```

## 贴图与基础网格

`work_maps.py` 可独立重建 2048 × 2048 的 `work_indigo` 和 `work_apron` 色彩、切线空间法线与 ORM 六张贴图，包含织纹、浆洗褪色、暗色小花、烟垢与磨痕。`work.py` 通过夹袄局部截面的切线计算肩带贴合方向，单独建立袖口、肩带、围裙、贴袋、腰结与压线。`elder.py` 仍负责脸部、头发、肢体、布鞋和骨架姿态。

`base.py` 读取网格、形变与蒙皮并压缩辅助骨。`elder.py` 控制奶奶面部、体态、手势和原版衣物。`calico.py` 可再生成棉布、碎花图案、滚边及鞋面。`surfaces.py clothes` 生成青年裤装、夹克和鞋面泥点。`surfaces.py skin` 使用已裁切的外露皮肤 UV 岛生成手纹、色斑和皮肤底材。`project_skin.py` 读取 `art/qa/people/head_uv.npz`、`hero_uv.npz` 与本目录两张原创人物参考，按地标对齐并把颜色、微法线和粗糙度烘焙到 UV，处理青年时加 `--hero`。保留的 NPZ 是完成唇沿和眼角微调前的投影基准，再投射时优先复用。拓扑或 UV 变化后可调用 `elder.export_uv(True)` 和 `elder.export_uv(False)` 重算。金属度和粗糙度分别使用 ORM 蓝、绿通道。

## 来源与许可

`data/SOURCES.json` 逐项给出 MakeHuman Community 基础资产的原始路径、哈希、仓库版本及系统资产包地址。上游授权见 `data/LICENSE.md` 模型素材段与 `data/LICENSE.ASSETS.md` 中的 CC0 1.0。基础网格、亚裔形变、关节和权重、眼球底模来自官方仓库。青年的短发、眼睫、服装底模、鞋底模以及皮肤底材取自官方 CC0 系统包。只保留已用的脸、颈和手部皮肤图层，完整底图未随附。

两张原创虚构面部参考由本项目使用图像生成工具制作。奶奶的面部体积、骨架比例、发髻、上睫毛、服装及布鞋重新制作，青年的基础服装重新适配与染色。所有游戏用网格和材质已嵌入 GLB，Blender 工程也已打包。源网格、贴图及脚本可供后续修改。人物为近景高精度版本，未附分级细节网格。
