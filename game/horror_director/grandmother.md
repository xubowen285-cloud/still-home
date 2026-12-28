# 奶奶的行为接口

首章的转身、台词、刀具和端碗由 `grandma.gd` 与 `main.gd` 控制。`grandmother.gd` 只接管院门内可错过的两次细节和问候结束后的目光停顿。它不读取玩家个人设备，不触发问候，不判定玩家选择。

## 首章接线

1. 在 `cast.bind_kitchen(house)` 之后执行 `grandma.bind(cast)`。卸载时执行 `grandma.bind(null)`，释放头颈修改器及临时节拍。保留原有的 `chop`、`speak` 连接。
2. 玩家移动和视线采样后，物理帧内先调用 `grandma.tick(dt, frame)`。输入 `stage`、`room`、`player_position` 或 `position`、`busy`、`paused`。游戏暂停时同时冻结场景树和演员。桥接层以 `grandma_heard` 单帧通知灶房真正可闻的落步，或在 `facts` 中提供 `heard_step`。未接触点时才按首章水平脚程超过 0.61 m 估计，剔除载入跳变，不把低头本身当作声音。
3. 导演先核对 `seen:grandma`、`near_kitchen`、`cooking`、`heard_step` 和触发动作，再调用 `can_begin(effect)`、`begin(effect, duration, variant)`。`variant` 可传种子选出的 0 或 1，省略则交替。两项均要求演员未接到转身请求、剧情空闲、水平距离不超过 3.4 m。角色被其他演出占用时返回 `false`，不排队补演。
4. 结束或中断时调用 `end()`。本帧有正在下落的菜刀时保留原始触点。角色主动问候的优先级最高。头颈回落最多约 0.46 秒，主线无需等候。

| 编号 | 触发动作 | 执行和退出 |
| --- | --- | --- |
| HD07 `grandma_listen` | 门口走近后低头 | 等刀刃落板再侧耳。头颈按四比六分配偏转，缓入、停留、回正。玩家提前抬头可见全过程。 |
| HD08 `grandma_pause` | 已见她切菜，退步 | 只在刀刃落板的平段延长 0.44 或 0.62 秒，呼吸和眨眼继续。刀声仍由下一次真实落板发出。 |

`state` 反映 `cooking`、`at_rest`、`listening`、`turning`、`speaking`、`holding_bowl` 等阶段。演员原脚本以每拍最后 355 ms 控刀。若动作负责人改动起刀时间、`BEATS` 或骨骼命名，应先复测落板、问候抢占和头颈偏转。问候开始后禁止切菜回放。原台词结束且 `turn > 5.6`，仅剩转身占用 `C104` 或无占用时，颈部可短暂保持原注视点。对白、电话或其他演出均会撤去补偿。

## 后章接口与存档

`frame.grandma_state` 接收主线确认的生活动作，如第二章递碗、洗碗，第三章离席、问话，第四章静候，第五章坐下、观察等。可用值见 `STORY_STATES`。未知指令回到 `story`，不推断身份和结局。实际后章演员、动作资源、门洞和床边触点尚需对应场景提供。

`request_walk(body, route, speed)` 只接受第二至五章批准的水平路线、具有碰撞形体的 `CharacterBody3D`、世界坐标 `PackedVector3Array` 和正数速度。仅在无其他演出且没有动作指令时允许。每个物理帧检查前方碰撞和脚下支撑，按不超过 0.96 m/s 移动，低帧率时单步最多消耗 0.1 秒。距路点 4 cm 内到达。堵路时停在原地，连续 2 秒后 `walk_finished("blocked")` 交回主线，不推玩家、不跳到终点。主线可让她等候或另给路线。`arrived` 后才能执行到达动作，`preempted`、`stage_changed`、`cancelled`、`missing_body`、`unbound`、`reload` 均表示未抵达。脚步声由正式动作的足底触点发出。

`dump()` 的字典可写入 JSON。先恢复主线、演员和世界，再调用 `restore(data)`。已落下的刀不重放，已完成的问候不回退。如果存档在可选侧耳过程中且当前仍正常切菜，可恢复剩余侧耳时间。正在移动的路线取消，按 `walking` 标记由主线从真实存档位置重新求路。控制器不保存或覆盖剧情选择、角色变换、台词句号和动画时间轴。

## 回归

从仓库根目录运行下列命令。结果写入 `game/horror_director/verification/grandma_rows.json`。测试载入真实老宅、奶奶、刀具和案板 WAV，另用实体碰撞场验证移动及堵路。无窗口测试仅校验骨骼姿态、事件帧和物理结果。声卡延迟、演员自然度和后章实景需单独验收。

```powershell
& "$HOME/.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe" --headless --path game --script res://horror_director/tests/grandmother_test.gd 2>&1 |
    Set-Content -LiteralPath game/horror_director/verification/grandma.log -Encoding utf8
```

### 0.1.1 校准

`voice_origin()` 按需创建挂在 `head` 上的 `Marker3D`。在演员就绪且挂入树后绑定，缺少骨骼或网格时返回空值。锚点使用本版静止嘴唇中央 2,408 个顶点的位置均值，跟随头骨，未逐帧驱动唇形。它自身不播放声音。接入示例见[主脑交接](../../coordination/表演节奏安排.md)，两种播放方式的区别见[问候定位对照](verification/voice_follow.md)。

`request_walk()` 由后章宿主提供可行路线与独立碰撞体。堵路累计按未暂停的实际步长计算，移动步长另作限制。连续阻挡满 2 秒时原地交还，短堵可续走。实测见[院内路径与堵路](verification/walk_obstacle.md)。首章不要给切菜演员下达行走指令。

演员的水平转速限制为 1.48 rad/s。回归在转身后另测最终视线角与目标角的差。`BOARD` 给声音定位，菜刀的动作锚点在其上 2.3 mm。每次落刀用实际刀具网格最低顶点向下求砧板三角面交点，记录两者的垂向距离。8 个触点的实测间隙约 0.300 mm。声卡输出和主观同步另验。
