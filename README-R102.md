# 《她还在家》R102 · 统一可玩协作候选

Windows x64 完整克隆该独立分支：

```sh
git clone --branch azhao/r102-playable https://github.com/xubowen285-cloud/still-home.git
cd still-home
```

双击 **Start-R102.cmd**。首次启动自动获取固定官方 Godot 4.5.1（校验 ZIP 与两个 exe），并导入原项目素材，默认 Forward+。可能需数分钟和充足内存。此前同字节 R97 原游戏树完整冷导通过；若同 checkout 已有匹配 R101/R97/R90/R89/R83 官方导入标记和实际原缓存，校验复用，避免二次导入。中断后可续用有效缓存，不必清空。已有官方引擎可执行 `tools/launch-r102-source.ps1 -EnginePath <引擎目录>`。

本版游戏内独立目录 `portable-r102-source/`，原两槽 `userdata/r89_first_night.cfg`、`userdata/r90_second_night.cfg`，保留原档，不自动读取/迁移其他候选用户数据。原 `game-r51/` 素材不改；无公网私有 PCK 或引擎文件、QA、用户档、导入缓存提交。

- R98：设置页鼠标灵敏度50–200%，标题和暂停内即时调整、持久化；原父短信与历史真实完整内容，自适应左侧文字，非全屏提示。原交互/剧情不变。
- R99：仅在原真实装睡/近步/退步并保持物理情境时克制压低原hush环境声，危险/暂停/离开/黎明即时恢复。只在原真实警告呼吸开始后 native playback cursor 确认0.25s 才开始原0.55s实际反应窗口；不追加音轨、不强制危险、未触发不算通过。
- R101：原门内外低灯、原衣料及阴影、原地砖/顶灯真实调整。原模型、真实声音位置、门碰撞、故事与原两结局不变。

## 真实验收

- 统一 R102 独立本机 PCK Startup：25.558秒、exit0；真实标题/暂停鼠标150%→125%、完整原父短信、原floor/ceiling以及R99真实warning/listener安装共同通过。
- 唯一同一全新无seed、无reload、无R恢复Q：137/137、216.509秒 exit0，实际行走46.153m；原真实饭桌→录像实际漏看/重播→三证→父短信→床边Q→黎明→父亲车段→quiet_withdrawal/finished终档复读。R99真实装睡近序56/实际1.617m/退序58/3.302m，415 native physics ticks，原hush listener−4dB+独有实际AudioEffectAmplify−8dB=−12dB，黎明恢复。自然Q此次无warning；不冒称原警告公平窗在完整场中触发。QA长途直接queue_free仍有一条ObjectDB退出提示，非崩溃；正常GUI无警告。
- E 真合法续档：从本次上述新局真实落盘的床前档（没有任何决定/接触状态）独立连续验收 57/57、100.827秒 exit0；22.675m实际行走。原7.934mm误差经2次真实move_and_slide对位，真接触序6→7、原小指实际接触与姿态撤回、衣纹所有权归还、黎明、父亲衣袖两次实际观测6→18mm、原问答、F下车、`unquiet_contact/finished`终档实际复读，Q结局none，不声称替换身份。R99装睡真实483 ticks、−12dB，黎明恢复。E日志无错误/警告。
- E原路线自然触发真实警告（非人工强制）：p164 原呼吸、真实1.652m距离、3/3 torso射线及真实source capsule clear，p179实际原breath_01.wav native cursor=.280s、onset确认、此时response_age=0、原grace=.55s/真实seq1。实际172 warned ticks；p336主动退开至2.8546m、原`r38_actual_retreat_breaks_contact`，未被抓、继续完成E终档。Q自然无warning、E真实正例均如实保留。不表示两条都从全新开始无缝通关。
- R102独立全新Git工作树真实无缓存起始，原game-r51树完全同R101/R97；此次只复制原已验468个官方导入缓存及3个原生元数据（692,618,631B），逐文件SHA，非硬链、不含用户档。真实 `Start-R102.cmd --headless-smoke` 异工作目录 63.478秒 exit0，own峰2.113GB、host最低9.668GB、真缓存复用且原字节未改，原全部109源不改、零诊断，实际R98鼠标/短信+R101 art+R99 owner通过。这是warm启动而非新的冷导；原同字节R97早先实际独立冷导154.97秒通过。
- 这是原生 CPU Dummy 官方运行及真实输入/实体物理证据，不是新的GPU视频或玩家主观恐怖达标。R101已交的720p原生静态A/B/闭门图不是R102自然录像；整体美术距顶级恐怖质量仍有差距。

## 资产许可

原MIT程序与原剧情/美术/音频的项目合作范围沿 [原许可](LICENSE) / [资产范围](game-r51/RELEASE-ASSET-SCOPE.md) / [R101来源](README-R101.md)。R99只使用原授权音频及监听者处理，无外部音、无额外素材。R101同一CC0地砖派生保持原出处，不嵌入外部光影参考照片。
