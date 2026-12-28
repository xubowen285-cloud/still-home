# 首章行为与视线接口

`perception.gd` 只读取游戏相机、碰撞世界和宿主已确认的操作。`hesitant`、`recheck` 等是动作条件名，不推断玩家情绪。

## 接入

1. 每个存档创建一个 `RefCounted` 实例。用 `bind_target(id, box)` 注册世界坐标下的紧包围盒。移动后更新。传入空 `AABB()` 可撤销。演员和房屋共享首章的静态碰撞体，演员盒必须包住其圆柱代理，不能排除整栋房屋。
2. 在玩家移动和相机更新后，于物理帧调用 `sample(cam, dt, context)`。`cam` 必须是当前 `Camera3D`。`context.player` 传玩家的碰撞对象，避免身体挡住自己的视线。`sight_mask` 默认第 1 层。`position` 是镜头世界位置，`player_position` 优先用玩家脚点，`movement_direction` 是水平运动单位向量，`direction` 是相机正前方，`speed` 单位为米每秒，`angular_speed` 单位为弧度每秒。
3. 主线可覆盖 `room`、`threshold`，默认由首章空间推导。`room` 立即变化，`visits` 重入需稳定 0.32 秒。`room_time` 表示该次停留秒数。`door_id` 与 `door_open` 先提供初始状态，后续仅在变化时记录。`interactions` 输入为当帧已完成的交互编号数组，输出同名字段为累计次数字典，`history` 保存近 128 条时间与编号。不要把准星悬停当成交互，也不要将上次输出直接作为下一次输入。
4. `stage`、`busy`、`active`、`last_event`、`facts`、`activity`（`tv`、`vhs`、`inspect`）、`found` 由宿主提供，透传给导演。`view_obscured`、`busy` 中的 `phone` 或 `H101` 会打断注视记忆。`paused`、无效或非当前相机、非正或非有限步长冻结计时并撤销所有变更许可。
5. `dump()` 仅含历史与计时，支持 JSON。加载前调用 `valid(data)` 检查字段，`restore(data)` 拒绝损坏快照且不更改原状态。切场景要重新绑定物体，对视线和许可重新取样。

## 如何读输出

| 字段 | 含义 |
| --- | --- |
| `coverage[id]` | 按实际相机投影裁剪到视口的包围矩形面积占比，未扣除遮挡，不能当作像素可见率。 |
| `visible[id]` | 目标包围盒进入画面且存在从眼点到目标前表面的无遮挡采样射线。中央射线外还检查投影交集中心、盒中心及内缩角点。 |
| `focus`、`dwell` | 准星射线命中、屏占比至少 0.012% 的最近无遮挡目标及连续注视秒数。离开立即归零，低帧率时单次最多累积 0.16 秒。 |
| `seen[id]` | 同一目标注视达 0.4 秒记一次，距上次有效注视结束至少 1 秒才另计。 |
| `safe[id]`、`blocked[id]` | 本帧是否允许一次隐藏变化及阻断原因。即使射线完全被挡，处于画面或其外 14% 短边保护带内都拒绝。 |

`flags` 包括俯仰 `looking_down`、`looking_up`，近 1.6 秒水平转角超过约 105° 的 `turned`，8 秒内再次转身的 `repeated_turn`，以及 `approach`、`retreat`、`backward`、`slow`、`fast`。首章室外正常步速约 1.34 m/s，室内约 1.04 m/s，快慢分界 1.22 m/s。门前停留 4 秒或短时间内三次进入门区产生 `hesitant`。原地近静止满 12 秒出现 `idle`，同区满 25 秒出现 `lingering`，再次进入或再次有效检查分别产生 `revisit`、`recheck`。这些标记可持续多帧，由导演按机会去重。

## 隐藏变化的边界

`safe` 只允许同帧提交的变化。不可缓存许可。默认 `indirect_checked` 缺失时全部拒绝。宿主必须确认镜面、玻璃、实时屏幕、墙面与地面投影的可见范围，将可能曝光的目标写入 `indirect`，例如 `{"grandma":["mirror","tv","floor_shadow"]}`。这是间接可见性的输入接口，不读取反射缓冲区。新增实时反射、阴影或监控设备但尚未接好时保持 `indirect_checked=false`。

`sweep[id]` 传覆盖起点、终点、整段运动与投影的世界包围盒，未提供时只检查当前目标盒。打开 `flashlight` 后需传归一化 `flash_dir`、度数半角 `flash_angle`，可选 `flash_origin`，默认取眼点。光锥与目标包围球相交或参数缺失时锁定。改变 FOV、瞬时平移、急转、贴近、步长超过 0.16 秒或间接通道风险都撤销许可，恢复稳定后至少再等 0.4 秒。正常连续动画由动作系统播放。

## 复核范围

`tests/perception_test.gd` 检查感知、恢复和保护分支。`tests/sight_acceptance.gd` 使用首章碰撞、玩家胶囊和相机，输出 `verification/sight_rows.json`。它们都在 Godot 无头模式运行，不验证画面、材质反射或主线体验。`tests/scheduler_test.gd` 独立检查导演规则，`verification/sim.json` 的每组 40 个机会之间使用粗步长，统计只反映输入覆盖和调度约束，不能据此推算玩家实际每分钟经历的事件数。
