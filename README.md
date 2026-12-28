# 她还在家 · Still Home

末班车刚走。堂屋里摆着奶奶的遗像，灶房里却有人问你，饿不饿。

一款使用 **Godot 4.5.1** 开发的原创中式第一人称心理恐怖游戏。当前是 **0.2.4 中文字幕开发版**，包括《回家》《陪她吃饭》《守灵》《旧录像》《装睡》《天亮》六章和两种结局。玩家可以探索村庄、避开奶奶的视线，选择给父亲打电话的地点和时机。含追逐、突发惊吓及丧葬题材。

![末班车站与村口，开发版实机画面](docs/village.jpg)

本分支新增六处巷尾院落、末班车票推理、西巷晾被和商店回访。建议从第一章开始，在车站看终点时刻，再到候车棚内对照线路。沿途探索可跳过。

## 在另一台电脑上运行

安装 Git 和 Godot 4.5.1 标准版。克隆到较短的路径，首次导入纹理和模型需要一些时间。运行游戏不需要 Blender、Python 或 Git LFS。

```sh
git clone --branch feature/night-road-024 https://github.com/xubowen285-cloud/still-home.git
cd still-home
godot --headless --path game --import
godot --path game
```

如果命令行找不到 `godot`，直接打开 Godot 项目管理器，导入 **`game/project.godot`**，等首次导入完成后按 **F5**。引擎和导出模板需自行安装。Windows 导出请安装与编辑器同版本的模板，再从“项目 → 导出 → Windows Desktop”选择输出位置。

| 操作 | 按键 |
| --- | --- |
| 移动、奔跑 | WASD、按住 Shift |
| 观察、细看 | 移动鼠标、右键 |
| 互动 | E 或鼠标左键 |
| 对照车票 | T 翻面、左右方向键移动、回车核对、E 收起 |
| 短信、线索、暂停 | Tab、H、Esc |

蹲伏、掩门、挂断和分章操作以画面内提示为准。**公开版没有角色语音**，保留了字幕和原对白时长。环境声和拟音仍会播放。

## 参与协作

有写入权限的成员从 `main` 新建分支，其他成员先 Fork。提交前先同步主分支。请在 Pull Request 中列出修改范围、复现步骤和实测结果。改动二进制模型或同一场景前，先在 Issue 中认领文件，避免覆盖他人的工作。

```sh
git switch main
git pull --ff-only
git switch -c feature/village-detail
```

| 目录 | 用途 |
| --- | --- |
| [game](game) | 可运行的 Godot 工程，含脚本、场景、贴图、模型、声音与导出配置 |
| [art](art) | Blender 母版、原始贴图、网格与生成脚本。运行时模型位于 `game/assets` |
| [audio](audio) | 程序拟音、环境母带、车辆声音与对白设计。公开版替代音轨可用 `python tools/audio/public_audio.py .` 重建 |
| [story](story) · [coordination](coordination) | 剧情、分工、交接记录和待合入的制作内容。`024` 目录不代表当前运行版已启用的功能 |
| [qa](qa) · [tools](tools) | 验收标准、历史台账、制作工具与测试脚本。见[复测说明](docs/testing.md) |

本仓库保留可协作的源码及素材。内部试音、私人记录、机器配置、缓存、历史构建包和大体积取证录像不随仓库发布。部分历史交接资料会引用内部文件或本机工具路径，请以本页的公开版启动流程为准。整村扩建和真人终审仍在进行中。

![村内小卖部，开发版实机画面](docs/storefront.jpg)

## 许可

原创程序代码采用 [MIT 许可](LICENSE)。**原创剧情、美术和音频等内容保留版权，允许本项目协作开发**。第三方材料沿用各自许可，详见[授权范围](ASSETS.md)与[来源记录](notices)。
