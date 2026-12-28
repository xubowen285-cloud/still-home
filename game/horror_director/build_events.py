"""Build the director catalogue with Python 3, no external packages.

Default checks the committed JSON against the authoring data. --write rebuilds it.
The runtime reads only events.json, never a live design document or audio bank.
Source codes D01–D30 refer to the exploratory page page_36fcf62853c481918c23060cfe82fbcf.
Cnnn and Xnn correspond to audio/design/cues.json. H and HD are local bindings.
Numbers in story.duration are estimates for pacing, never clocks driving story input.
"""
from collections import Counter
from pathlib import Path
import argparse
import json
import re

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / 'game/horror_director/events.json'
AUDIO = json.loads((ROOT / 'audio/design/cues.json').read_text('utf-8'))['events']
DB = {}


def add(code, name, room, stages, level, purpose, requires, trigger, target, visibility,
        duration, effect, models, animation, audio, light, flow, finish, interrupt,
        fallback, restore, test, source, mode, *, priority, weight=0, cooldown=0, limit=1):
    assert code not in DB, code
    status = {'ambient': '首章候选，待实机与盲测验收',
              'proposal': '提案锁定，待剧情与资源确认',
              'story': '仅由主程序发起，待联调验收' if stages == '1' else '剧情保留，待对应章节接入'}
    DB[code] = dict(id=code, name=name, room=room, stages=stages.split(), level=level,
                    purpose=purpose, requires=requires.split(), trigger=trigger,
                    target=target, visibility=visibility, weight=weight, priority=priority,
                    cooldown=cooldown, limit=limit, exclusive=[], models=models.split(),
                    animation=animation.split(), audio=audio.split(), light=light.split(),
                    flow=flow, finish=finish, interrupt=interrupt, fallback=fallback,
                    restore=restore, test=test, status=status[mode], duration=duration,
                    effect=effect, mode=mode, source=source)


def ambient(code, name, room, target, trigger, effect, visibility, level, duration,
            priority, weight, cooldown, purpose, flow, test, models='', animation='',
            audio='', light='', *, interrupt='', finish='', fallback='', restore='', requires=''):
    add(code, name, room, '1', level, purpose, requires or 'seen:' + target, trigger, target,
        visibility, duration, effect, models, animation, audio, light, flow,
        finish or '强度包络归零，释放本次事件占用的声光通道',
        interrupt or '离区、场景卸载、主线抢占或依赖失效时撤销临时调制',
        fallback or '保留当前环境，不补播，不更改线索',
        restore or '记录已触发次数和冷却，按存档恢复导演，不在入场时重新触发',
        test, '首章可选调度 · game/main.gd', 'ambient', priority=priority,
        weight=weight, cooldown=cooldown)


ambient('HD01', '回身听院子', 'yard', 'gate', 'turned', 'yard_lull', 'any', 1, 4.8,
        18, 5, 75, '再次寻找院门时，先注意到自己走路的声音',
        '院外声床缓缓退远，保留灶火、自己的步子和已经落板的刀声，再恢复原有响度。',
        '进院回头，原地转圈后再出院。检查院声只退一次，步声和刀声不断拍。',
        models='C03_Gate-1 C03_Gate1', audio='yard')
ambient('HD02', '压水井边的西灶', 'yard', 'well', 'focus:well', 'fire_near', 'focus', 1, 5.2,
        18, 4, 85, '让熟悉的童年物件把注意力引向另一个房间',
        '在井边停看时，让西侧灶火从院声里透出来，声源仍在灶膛，不在井里加水声。',
        '先从墙后对准井，再到井台前凝视。绕井转头，核对火声定位及音量回落。',
        models='F_井泵_铁铸筒 F_柴灶_土坯与炉门', audio='yard fire')
ambient('HD03', '遗像两边的烛光', 'hall', 'portrait', 'focus:portrait', 'candle_breathe', 'focus', 1, 4.6,
        24, 5, 110, '让玩家主动确认遗像有没有动过',
        '供桌双烛的明暗缓慢错开再回合，留住原本的火苗变化。相框、照片和切菜声均不动。',
        '用普通和拉近视野观察，再鞠躬。逐帧查照片纹理不换、蜡烛不熄、无提示音。',
        models='H_Framed_memorial H_Red_candle_1', light='lamps')
ambient('HD04', '竹椅偏了一个角度', 'hall', 'chair', 'revisit', 'chair_turn', 'hidden', 2, 1.2,
        34, 3, 180, '只有记住了椅背朝向的人，才有机会怀疑上次离开时的记忆',
        '再次进堂屋后，确认旧姿态、变化范围与新姿态均在安全区，原地小幅偏转竹椅。角度只提交一次。',
        '首访看清椅背，离开后倒退入屋，再正向重进。查余光、投影、可见反射、手电、读档和累计转角。',
        models='H_Mended_bamboo_chair', finish='提交新朝向，之后不自动回正',
        interrupt='提交前任一观察渠道未排除、快速转身或离场均放弃，提交后不在镜头下回滚',
        fallback='整次回访不变也可以，不用提示音暗示椅子',
        restore='保存竹椅相对初始姿态的状态，再载入按原始基准还原一次，禁止累加')
ambient('HD05', '老电视上的凉光', 'hall', 'tv', 'repeated_turn', 'tv_glint', 'any', 1, 3.8,
        24, 3, 120, '让反复回头检查的人再看一眼暗屏里的旧划痕',
        '电视柜一侧冷色反光自然衰减后恢复，不给关机的电视加节目、轮廓或电流声。',
        '先确认关机划痕，来回检查。观察黑玻璃、柜顶和邻墙，不应出现开机画面或光源跳变。',
        models='H_CRT_television', light='hall_tv_fill')
ambient('HD06', '门槛外的一口余火', 'yard', 'grandma', 'hesitant', 'fire_dip', 'any', 1, 4.2,
        19, 4, 95, '徘徊时削弱灶房的温暖感，使规律的刀声变得清楚',
        '同步压低柴火的亮度与火声，保留厨房主灯。进屋时让出正式端菜演出。',
        '在门口进退后直接跨进屋，核对亮度和火声恢复，刀声仍跟动作。',
        models='F_柴灶_土坯与炉门', audio='fire', light='flame', requires='seen:grandma near_kitchen cooking')
ambient('HD07', '低头时她侧耳', 'yard', 'grandma', 'looking_down', 'grandma_listen', 'any', 1, 2.4,
        30, 4, 130, '让走近的人错过动作的起点，只捕捉到她重新低头的尾声',
        '灶房近处有可察觉的来人动静，奶奶只略侧耳再回到手边，抢先抬眼也能看到连续过渡。',
        '门前走近后低头，再立刻抬头或进屋。查头颈连续、没有提前问候、远处低头不响应。',
        models='grandma.glb', animation='grandma_listen', requires='seen:grandma near_kitchen cooking heard_step',
        finish='恢复案板前的自然姿势，或由主程序接手端菜',
        interrupt='正式问候、演员不在灶台、离开现场或已停刀时让出演员',
        fallback='只保留正常切菜动作，不凭空添加她听见的台词')
ambient('HD08', '退一步慢一拍', 'yard', 'grandma', 'retreat', 'grandma_pause', 'any', 2, 1.6,
        30, 3, 150, '玩家后退时让熟悉的刀声多空出一拍，仍可解释为家常停顿',
        '仅在近处有退步动静时请求下一次落刀后短顿。刀未触板不加声，随后沿原节拍继续。',
        '退步后立刻冲入灶房，核对问候抢占、砧板音不双播、主线停刀后不复起。',
        models='grandma.glb F_菜刀 F_榆木砧板', animation='grandma_pause', audio='chop',
        requires='seen:grandma near_kitchen cooking heard_step',
        finish='一拍余白结束，或由正式端菜接管', interrupt='未落刀就发起问候则丢弃请求，演员离开或卸载时清理',
        fallback='无可用落刀触点时原节拍继续', restore='保存已消费记录，不能重发上一刀或复活已结束的切菜')


# Cues own signal names. Only identifiers and required resources come from the bank.
# Direction, intended perception, continuation and adverse tests are authored here.
def mark(code, name, room, level, target, requires, seconds, purpose, flow, finish, test,
         models='', animation='', light='', *, visibility='any', audio=None, stages='',
         trigger='', proposal=False, interrupt='', fallback='', restore='', source='', limit=1):
    cue = AUDIO.get(code, {})
    if not stages:
        stages = code[1]
    if not trigger:
        trigger = cue['signal']
    if audio is None:
        audio = ' '.join(cue.get('assets', []) + cue.get('lines', []))
    if not source:
        source = 'game/main.gd' if code[0] == 'H' else 'audio/design/cues.json · ' + code
    if cue.get('source') == '提案':
        proposal = True
    mode = 'proposal' if proposal else 'story'
    assert level < 5 or not proposal
    add(code, name, room, stages, level, purpose, requires, trigger, target, visibility,
        seconds, trigger.replace('.', '_'), models, animation, audio, light, flow, finish,
        interrupt or ('失去前提或关键演出开始时撤销提案，恢复原有家务' if proposal else '卸载或剧情回退时释放本段临时资源，暂停冻结进度'),
        fallback or ('跳过本段，不占用后续必经线索' if proposal else '由主线保留当前交互和字幕，缺少关键资源时报告阻塞，不代替玩家操作'),
        restore or ('仅保存实际完成标记，已错过的支线不在下一间屋补演' if proposal else '按主线最近有效检查点恢复，同一完成标记不重复演出'),
        test, source, mode, priority=45 if proposal else 70 + 5 * level, limit=limit)


mark('H103', '父亲的报丧消息', 'road', 1, 'phone', '', 5, '先让玩家自己读到死讯',
     '开场展示主程序的手机消息，允许关闭后回看。', '关闭消息后进入探索',
     '立即关掉再打开，确认正文仍在，初次引导不重复。', trigger='phone.message', audio='buzz',
     restore='保留是否已读与原消息，不补震动')
mark('H101', '亲手推门', 'road', 1, 'gate', '', 1.39, '把院里和村路之间的距离交给玩家确认',
     '按下交互后两扇错时开启，木门声从门轴处传出。', '双扇完成再开放通行',
     '开门时连按、倒走及暂停，确认只响一次并在终态切换碰撞。',
     'C03_Gate-1 C03_Gate1', 'gate_open', trigger='gate.motion', audio='gate',
     restore='门的开度与碰撞同档还原，半开状态不得提前放行')
mark('C101', '屋里一直有人忙活', 'yard', 1, 'gate', 'gate_open', 3, '建立从院门传来的生活声基线',
     '首次入院时保留已有院风、火声和厨房落刀的空间距离。', '初次入院登记完成',
     '分别直奔灶房和绕至堂屋，听两路的背景是否连续。', 'F_柴灶_土坯与炉门', audio='yard fire')
mark('C102', '落刀的习惯', '*', 1, 'board', 'gate_open', .4, '让玩家自己辨认不完全规则的案板节拍',
     '仅标记刀与案板真实接触，不插入第二套定时刀声，正式收刀后本轮完结。', '当次落刀自然收尾',
     '盯住刀口，再背向隔墙，核对每次落板恰好一路声音。', 'F_菜刀 F_榆木砧板', 'chop',
     audio='chop', interrupt='演员接到问候或停刀状态后不补下一刀',
     restore='首个触点只登记一次，连续落刀由演员时钟独立管理，不受目录次数限制')
mark('C103', '堂屋里的那张脸', 'hall', 2, 'portrait', '', 3.2, '让遗像与隔屋的家务在同一时刻成立',
     '记录主程序第一次认定见过遗像的时刻，原声照常，保留原有字幕分支。', '看过标记落盘',
     '不进堂屋直接去厨房，问候后仍有死讯提醒。', 'H_Framed_memorial', fallback='保留父亲消息和未见遗像的原分支')
mark('H102', '香还没烧完', 'hall', 2, 'portrait', '', 2.97, '借一次自愿行礼，让玩家留意谁曾经来过',
     '主程序续香并鞠躬，导演只记录，不给相机追加运动。', '主程序结束鞠躬',
     '跳过行礼进厨房，再回来检查香炉仍可见。', 'H_Tripod_incense_burner', 'bow', trigger='altar.bow', audio='incense')
mark('C104', '从砧板到饭碗', 'kitchen', 3, 'grandma', '', 2.63, '让灶边熟悉的背影自己转过来',
     '正式问候接管演员，落刀、放下刀、端菜和转身连续进行，不重复 greet。', '演员发出开口信号',
     '贴近背身通过后退回院子，转身从原位继续且只演一次。', 'grandma.glb F_菜刀', 'greet',
     audio='bowl', interrupt='走出门不打断，卸载回退才结束', fallback='转身故障由主线恢复问候检查点，不能传送人物')
mark('C105', '回来啦，饿不饿', '*', 3, 'grandma', 'greeted', 8.4, '把关心和报丧放在同一段记忆里',
     '跟随演员开口帧，从灶边说完问候。保留看过与未看过遗像的两条原字幕。', '主程序允许外拨',
     '背向听完整句，确认静音也有字幕且返回灶房不再问。', 'grandma.glb', 'speak',
     audio='grandma', interrupt='转头或离屋不打断对白，暂停冻结', restore='未说完回主线句首检查点，已说完不重启切菜')
mark('C106', '从院里拨出去', 'yard', 2, 'phone', 'greeted', 3, '让玩家主动选择何时给父亲打电话',
     '首次外拨通知一次，逐次记录拨号和取消。Tab 撤销未接通的拨号，清除旧会话，暂停其他可选反应。', '取消后可重拨，接通才交给下一段',
     '连续取消三次后接通，重复按键、走回屋内，确认只有一次接通。', light='phone', audio='dial', restore='检查点回到拨号前，旧会话失效，等待玩家重拨')
mark('C107', '父亲先问她看见没有', '*', 3, 'phone', 'greeted', 12, '把玩家刚才站的位置变成自己想确认的事',
     '两路接通后均有主角发问 V17 和回答「没有。」V27（S06）的字幕，父亲两句沿用主程序语音。通话时不插入动态事件。', '主程序确认通话结束',
     '两条路线均测试边走边接听，核对主角两句字幕和两段父亲语音，不加来电铃。', audio='connect father father2 hangup',
     source='game/main.gd · make_call', restore='暂停后继续当前通话，读取检查点则回到拨号前，不拼接半句')
mark('C108', '挂断以后', '*', 2, 'board', 'greeted', 13, '把是否回望留给玩家',
     '挂断声归上一段，奶奶仍端着碗。灶房保持安静，不恢复切菜，不要求回头。', '主程序按自由回望或等待结束首章',
     '回望与不回望各走一遍。核对没有案板单响，转场可正常完成。', 'F_榆木砧板', audio='',
     source='game/main.gd · make_call', restore='只恢复主线收尾标记，不能补发单响')
ambient('HD09', '风把窗缝推宽了', 'hall', 'window', 'recheck', 'window_ease', 'focus', 2, 3.2,
        26, 4, 120, '第二次看窗时让人开始在意风从哪里进来',
        '只调堂屋右窗左扇，沿已有合页连续松开四度，停在新开度。西灶房那扇窗不受影响。',
        '先看堂屋窗再检查，转头后读档。核对合页不平移、开度不累加、玩家关过的窗不自动重开。',
        models='A05_Window1_Left', animation='window_ease', finish='达到新开度，交还窗扇控制',
        interrupt='主线或玩家接管窗扇、离场或卸载，不能在可见时把窗弹回关闭状态',
        fallback='窗已由玩家关好或没有对应合页时不动，不伪造开窗声',
        restore='保存变化后的开度状态，按原合页基准恢复，主线已指定的门窗状态优先')
ambient('HD10', '另一头的木榫', 'hall', 'beam', 'lingering', 'beam_tick', 'any', 1, 2,
        16, 3, 95, '停留很久时，让听者分清头顶与棺盖之间的距离',
        '从东西梁中挑离玩家更远的一处，干木轻响一次，留出自然余音，不附带任何物件位移。',
        '在棺旁和电视旁分别久留，核对声源在对面上方。缺少外部音频时必须静默且不占用演出。',
        audio='wood_tick', requires='seen:coffin', finish='单次拟音播毕，释放临时声源',
        restore='已发出的单响读档不补，保留冷却与次数')


def exclude(*codes):
    for code in codes:
        DB[code]['exclusive'] = sorted(set(DB[code]['exclusive']).union(codes) - {code})


exclude('HD01', 'HD02', 'HD06')
exclude('HD03', 'H102')
exclude('HD04', 'HD05')
exclude('HD07', 'HD08', 'C104', 'C105')
exclude('HD09', 'HD10')
for item in list(DB.values()):
    if item['mode'] == 'ambient':
        for call_id in ['C106', 'C107', 'C108']:
            exclude(item['id'], call_id)


# The D identifiers are variant references, not second copies of their story cues.
# A proposal never starts automatically even when its dramatic preconditions hold.
def variant(num, room, name, level, target, requires, seconds, purpose, flow, finish,
            test, models, animation, light='', **options):
    code = f'D{num:02}'
    stage = 1 + sum(num > end for end in [4, 11, 16, 21, 28])
    mark(code, name, room, level, target, requires, seconds, purpose, flow, finish,
         test, models, animation, light, stages=options.pop('stages', str(stage)),
         proposal=True, source='六章与动态试探 · ' + code + ' / audio/design/cues.json', **options)


variant(1, 'hall', '隔墙的咳嗽', 2, 'portrait', 'cooking seen:portrait chop_pattern_known', 2,
        '让死讯和活人的换气同时成立', '在已有刀隙里由厨房传出两声轻咳，遗像不动。', '刀再次落板或正式端菜',
        '直奔厨房时不应补咳，隔墙听方向应远离相框。', 'grandma.glb', 'cough',
        interrupt='实际停刀、提前问候或厨房无人时取消')
variant(2, 'kitchen', '腾出放包的位置', 1, 'grandma', 'greeted actor_space_clear', 3,
        '先建立晚辈熟悉的笑容', '沿问候的实际步幅避让，左眼先弯，语尾自然换气。', '重心落稳',
        '贴着灶台堵住落脚点，检查她只转身，不挤人。', 'grandma.glb', 'smile step_aside',
        fallback='只走原本的厨房问候，绝不重复台词')
variant(3, 'yard', '厨房窗上那一块雾', 3, 'kitchen_window', 'calling actor_at_window', 3,
        '让父亲的问话促成一次自愿的回望', '窗下只动窗闩，亮处只擦玻璃，依据问话时的真实视路选一项。', '手离开玻璃或窗闩',
        '在窗下和院中分别拨号，回头时核对手、玻璃反射和音源一致。', 'grandma.glb B02_Window_Left', 'wipe latch',
        fallback='演员没走到窗口就完整保留原通话，不能推断她看到拨号', restore='保存本会话的演法及消费位，通话重入不补另一路')
variant(4, 'yard', '旱厕门下的拖鞋', 2, 'privy', 'answered laundry_in_yard path_clear', 7,
        '用照料而非攻击打破独处感', '她从晾衣处走过来，拖鞋挡住门下的光，蹲身把纸放下后离开。', '纸落地，离开门口',
        '途中开门以及一直堵门各一次，确认她能在路径中被看见。', 'grandma.glb privy_door paper_roll', 'walk kneel set_down', 'yard_door_spill',
        restore='纸落地才保留物件，沿真实位置恢复演员，不重复生成')
variant(5, 'hall', '嘴角的米粒', 3, 'grandma', 'meal_started first_bite', 6,
        '把玩家自己的咀嚼变成检验依据', '看碗时她转碗露出没动过的锅巴；看嘴时等玩家吞咽才动下巴，喉头不动。', '夹一次菜，结束模仿',
        '换位、停筷、只看碗各走一次，核对喉部与吞咽声归属。', 'grandma.glb rice_bowl rice_grain', 'rotate_bowl mimic_chew',
        fallback='玩家没有吞咽就保留吃饭动作，不能替玩家制造吞咽')
variant(6, 'bedroom', '第二次拉铜环', 3, 'cabinet', 'cabinet_locked ring_heard', 9,
        '让可听见的响动产生后果', '初次响动只隔屋应声。第二次确实听见才放下手中的活，沿可行路径走向柜门。', '到门外或失去声路',
        '关门改变传声，再提前走出去，查她仍在路上且不知翻了哪张照片。', 'glass_cabinet brass_ring grandma.glb', 'put_down walk',
        restore='分开记柜环尝试次数和听见次数，只有后者影响试探')
variant(7, 'hall', '洗脸镜里的第二次对视', 3, 'mirror', 'seen:mirror second_reflected_view mirror_valid', 5,
        '让借镜观察也会被发现', '换位置再借镜看她，她看向镜中玩家的眼睛；转成直视时只看到她重新折抹布。', '视路断开后放下抹布',
        '移动到镜面边界后直视，再关闭反射画质，核对无虚假对视。', 'mirror cloth grandma.glb', 'fold_cloth mirror_gaze',
        fallback='没有可靠镜面画面时不触发，保留日常擦桌')
variant(8, 'hall', '桌上敲碗，桌下托腕', 3, 'wrist', 'sticks_dropped reach_down', 3.5,
        '低头时让上下两处接触可以同时核对', '托腕的一手在桌下，另一手仍在桌上敲碗，脚上的拖鞋左右穿反。', '起身时立即停敲',
        '只弯腰一半就抬头，确认手部跟随动作且敲碗位置不随镜头下降。', 'grandma.glb bowl slippers', 'support_wrist tap_bowl')
variant(9, 'kitchen', '碗满了她还在接水', 3, 'basin', 'washing twice_behind water_running', 7,
        '让玩家从少掉的碗声察觉她停下了', '水漫过碗沿却再无碰瓷声。持续观察且水面反射有效才让她借倒影询问。', '倒掉水，接续原来没洗完的碗',
        '提前离开时只闻溢水，回头核对水面和本人头部的朝向。', 'basin bowl grandma.glb', 'fill_overflow reflect_gaze pour_out',
        interrupt='离开后取消问话，关水后即时切断溢流', restore='保存已洗到哪只碗，恢复水位和阀门状态，不倒灌台词')
variant(10, '*', '她把路让开', 2, 'grandma', 'actor_sees_player path_contested', 4,
        '把堵路行为转化为可以拒绝的照料', '正面堵门时她轻掸肩侧，连续后退时推宽门缝；任一演法都先保证出口。', '她侧让后恢复家务',
        '横向堵门十秒后退开，验证没有穿墙、位移玩家或重复伸手。', 'grandma.glb hinged_door', 'dust_shoulder yield',
        fallback='间距或退路不足时原地等待，不接触玩家')
variant(11, 'hall', '关不掉的倒影', 3, 'tv', 'tv_powered actor_at_chair clock_beat', 4,
        '黑玻璃恢复画面时，人物仍在身后', '屏幕自然变暗映出她捏着暖壶塞的手；亮起后她在实际站位拔塞。', '瓶塞完全拔出',
        '立刻转身、始终看屏幕、关闭反射各试一次，核对演员只有一个。', 'H_CRT_television H_Thermos_0 grandma.glb', 'pull_cork', 'tv_frame',
        fallback='演员未到或反射不可用时只保留正常节目')
variant(12, '*', '记得你关过的窗', 2, 'ritual_window', 'oil_task window_state_known', 6,
        '让一次普通家务留下可核对的记录', '窗关着时等她真正从井边走到窗外才擦掉掌印；开窗时只在井边提醒。', '擦完或说完其一',
        '提前取油再续灯，与正常取油分路核对，关好的窗仍关着。', 'ritual_window F_井泵_铁铸筒 grandma.glb', 'pump walk wipe',
        restore='提前取油标记、开度和擦痕独立存档，不能重复领油')
variant(13, 'yard', '毛巾上的眉尾', 2, 'towel', 'face_washed actor_left_basin', 3,
        '让提前调查的人稍后能对照耳根的妆', '在已擦过脸的湿毛巾上保留眉尾与唇线的粉印，不加解释音。', '检查结束，粉印保留',
        '洗脸前后近看并回访，确认痕迹来自实际擦拭，不在镜头里突然切换。', 'towel washbasin', 'wipe_face', visibility='focus',
        restore='按已擦脸状态恢复湿度和印记，和是否看过分别记录')
variant(14, 'hall', '她已经回到饭桌', 4, 'coffin', 'lid_open scar_seen actor_at_table', 3.5,
        '背对饭桌时听见真实的人声', '最后一段棺盖由玩家拉开。奶奶真正回桌后才清嗓，保留原环境响度。', '一次清嗓自然结束',
        '最快路线开棺并盯住回程，核对放盆、脚步和桌边声源时序。', 'H_Coffin_lid grandma.glb table', 'walk sit clear_throat',
        fallback='她没到就等真实路径，错过时机则保留主线问话，不补惊吓')
variant(15, 'hall', '她低头，眼睛还在上面', 3, 'grandma', 'coffin_checked actor_at_table key_offer_allowed', 8,
        '让确认两把钥匙的玩家撞见她也在确认自己', '按实际视线展示解钥匙或先听钥匙响。低头时目光稍留，锁环响才落眼，接主线问话与分支。', '钥匙留在可取位置',
        '已拉环与未拉环分别远站、伸手，检查分支互斥和问话不重复。', 'grandma.glb keyring', 'unhook_keys gaze_hold offer',
        restore='只记主线指定分支和钥匙实际位置，离开不丢物')
variant(16, 'hall', '隔壁锁上的那一串', 2, 'coffin', 'cabinet_unlocked seen:corpse_keys actor_at_cabinet', 2,
        '让玩家复查面前的钥匙为何没有动', '复查遗体时，只有实际抵达玻璃柜的奶奶能拨响留在锁上的另一串。', '金属余音衰减',
        '一路盯住奶奶再回头看棺内，若她没到柜前应安静。', 'keyring glass_cabinet H_Coffin_body', 'touch_key',
        stages='3 4', restore='保留两串各自位置，已发出的锁响不重放')
variant(17, 'hall', '生日录像的补焊处', 2, 'tv', 'vhs_playing birthday_frame', 7,
        '提前留下可以暂停核对的腕部特征', '生日段展示父亲提到的银镯接缝，切进卧室时保留同一位置的空腕。', '媒体越过卧室切点',
        '未取到合照也能倒回辨认银镯，检查对白只在电视内。', 'H_CRT_television bracelet', 'tape_birthday', 'tv_frame',
        restore='在带内按时间码复现相同帧和声音，不消费现实台词')
variant(18, 'hall', '第三只手从下面来', 4, 'tv', 'vhs_playing quilt_rhythm', 8,
        '让玩家靠自己数清画面里的手', '保留上方双手，先听木板上的镯响，再见第三只手托腕。眼睛先转，拍完两下头才跟上。', '孩子翻身，她摸空',
        '逐帧倒带查看三只手和转头顺序，确认现实演员未重演。', 'H_CRT_television bed bracelet', 'tape_hand tape_eye_lead', 'tv_frame',
        interrupt='媒体暂停冻结带内声画，退出停止设备预约', restore='保存媒体帧号和镯声变体，倒带复现同一次接触')
variant(19, '*', '按了暂停，她还在说', 3, 'grandma', 'vhs_turn_frame actor_at_door', 3.6,
        '让暂停键成为区分屋内和录像的办法', '在记录好的现实位置接话，声音跟随口部。暂停录像以后仍说完这一句。', '现实台词结束',
        '半句暂停、游戏暂停、倒带重放各试一次，现实声只响一次。', 'grandma.glb H_CRT_television', 'reply',
        restore='保持现实已发声标记，不能随带内时间回退')
variant(20, '*', '床腿碰住那颗弹珠', 3, 'underbed', 'vhs_complete tv_dark scratch_played seen:marble', 4,
        '用先前看过的物件验证声源来自真实卧室', '从原先卡住的位置连续滚到床腿，保留抓痕和停止后的弹珠。', '弹珠停稳',
        '提前守在床底和隔屋靠近两路检查，球不穿腿，未见过原物时只保留主线抓响。', 'bed marble', 'marble_roll',
        restore='保存球的落点与是否滚过，不在回访时反向复位')
variant(21, 'road', '村口的蚊帐', 3, 'net', 'dinner_finished route_link_authorized net_touched', 5,
        '让离家尝试与童年的卧室建立联系', '只在剧情批准的空间连接生效时，让挑起路边轻纱的手与床帐动作连续。', '布放下，保留返回通道',
        '录像前后走两次，查门仍能开，未看完录像不能开始装睡。', 'road_link mosquito_net', 'lift_net', 'road_lamp',
        stages='3 4', fallback='没有正式空间切换授权就保留原有村路，绝不挪动玩家', restore='只存已放行的空间连接，不重放揭开动作')
variant(22, 'bedroom', '门缝先暗了', 3, 'bedroom_door', 'bed_active actor_on_route', 9,
        '让眼睛和耳朵提供同一条路线的不同线索', '看门时让人影真实挡住透光；闭眼时她先在门口脱鞋，再光脚踩到松板。', '床垫开始受力',
        '在行走中途睁眼，核对鞋的位置、阴影和床沿受力。', 'slippers grandma.glb bed', 'walk remove_slippers sit', 'door_spill',
        restore='记录鞋是否在脚上、路径进度和床载荷，不能穿着两双鞋')
variant(23, 'bedroom', '晚半拍的呼吸', 3, 'grandma', 'actor_seated player_breath_event', 6,
        '停一下就能发现另一个呼吸也在等', '若主动短暂屏气，她在恢复时迟半拍跟上；自然呼吸时只模仿实际发生过的一次吞咽。', '声源随身体退离',
        '全程不屏气和快速点按屏气，确认没有自动失败、虚构吞咽或亲历感判定。', 'grandma.glb', 'listen mimic',
        restore='存本轮选定动作，不能把之前按住的键当成新的回应')
variant(24, 'bedroom', '枕边两只眼睛', 4, 'grandma', 'quilt_stopped actor_weight_on_pillow', 7,
        '让一直闭眼和悄悄看的人都能验证异常', '视路完整且主动移眼才分视，追视后才识破。闭眼则先是腕边镯响，再从口部模仿。全程保留人貌。', '退离枕头后交还护手段落',
        '测试全睁、眼缝、全闭及中途切换，查枕套受力、单一声源、无强转。', 'grandma.glb pillow bracelet', 'lean gaze_split mouth_imitation', 'moon_net',
        restore='这一轮仅一个消费位，切换眼缝不发第二套演法')
variant(25, 'bedroom', '鞋走了，床没有弹起来', 3, 'slippers', 'real_exit_observed repeated_early_roll actor_seated', 4,
        '让上次奏效的判断出现一个可听辨的反例', '鞋已穿回才拨远。床仍下陷且不发松床声；抢翻时改成俯身听呼吸。', '重新留出一次调整姿势的机会',
        '测试先脱鞋、抢翻和持续静止，分别检查鞋位和床的载荷曲线。', 'grandma.glb slippers bed', 'slide_slippers lean',
        restore='保存鞋位、床载荷与试探标记，不用假退开推进主线')
variant(26, 'bedroom', '床板下的劝告', 4, 'underbed', 'pillow_released below_voice_approved', 6,
        '让听起来像帮助的话也需要核对方位', '只在获准的床下声线发出后分路。看床沿则上方手压布，闭眼则板下划响到枕角时停止。', '等玩家主动调呼吸或视线',
        '先看床沿再闭眼及相反顺序各一次，不允许字幕泄露答案或自动选择。', 'bed sheet pillow', 'press_sheet press_pillow',
        fallback='声线或因果未批准时保持静默，正常进入护手段')
variant(27, 'bedroom', '勾指的手和遮住手的袖口', 3, 'wrist', 'practice_allowed actor_seated', 5,
        '在最后选择前给一次安全练习', '右手来勾指，左手拉袖挡住。翻身后摸空再撤重，失手只调整下一次姿势。', '主线确认一次有效练习',
        '连续失手再正常操作，验证有重新练习机会且两条结局都仍可达。', 'grandma.glb sleeve sheet', 'hook shield release',
        restore='保存练习完成状态，绝不写入最终回应')
variant(28, 'bedroom', '天亮前拍空的最后一下', 3, 'quilt', 'decision_hide hide_tail_approved', 4,
        '让玩家回忆刚才选择收回的手', '只在主线已锁定收手且批准此尾声时，拍被动作在天亮时落空。', '让出掀帐交互',
        '回握存档不允许出现，收手存档不应同时有另一套退场表演。', 'quilt grandma.glb', 'pat_miss', 'dawn',
        audio='quilt', restore='只依赖已提交的收手分支，不能重选或覆盖结局')
variant(29, 'car', '塑料袋停在半空', 3, 'breakfast', 'decision_hold parked sleeve_recognized', 3,
        '不看手也听得见父亲迟疑', '卷袖习惯复现时父亲的另一只手停下，塑料袋的声音由真实形变决定。', '静止后只剩怠速',
        '面对车窗完成卷袖，核对袋声停止时刻，收手线不得借用。', 'father breakfast_bag sleeve', 'reach freeze_hand',
        restore='保留停车动作进度，不能再播第一次认出时的反应')
variant(30, 'car', '慢半拍的小动作', 3, 'father', 'drive_resumed final_line_complete gesture_recorded', 2,
        '让观察父亲的玩家自己发现重复', '只沿用主线确认的手部小动作，父亲稍后做一遍。保留车声和自由视线。', '随原结尾自然结束',
        '一直看窗外时不能追播、提示或拉镜头。', 'father steering_wheel', 'echo_gesture',
        fallback='没有可复用动作时按主线收尾，绝不编造新台词')


mark('X01', '只能推开一指宽', 'hall', 2, 'coffin', 'table_blocks_lid', 2,
     '让封闭来自一张吃饭的桌子', '玩家推动时盖沿碰桌，汤勺轻碰桌上瓷碗。只有听见且仍在切菜的奶奶才停一拍。',
     '达到实际阻挡点', '反复推到极限，确认不穿桌、不露出遗体、不重复让她停刀。',
     'H_Coffin_lid table spoon bowl', 'slide_until_blocked', stages='1 2',
     restore='保留实际缝宽和首次听见标记，移桌前不能跨越物理限位')
mark('X02', '独自搬不动满桌饭菜', 'hall', 1, 'table', 'table_loaded alone', 2,
     '先体验同一张桌子的重量', '独自尝试时桌脚仅蹭地，汤面晃动后平复。', '松手后不再出力',
     '快速重复拉动，检查不能累计漂移、绕开后续合力搬桌。', 'table soup_bowl', 'try_pull', stages='1 2')
mark('X05', '床板底的浅痕', 'bedroom', 1, 'underbed', 'before_tape', 4,
     '让后来响起的抓挠有一块可以认出的木板', '蹲下检查时仅保留板底浅痕和靠墙的弹珠，不响镯、不滚动。', '起身或离开视野',
     '用窄视野检查只看见板底的情况，切勿同时记作看见弹珠。', 'bed marble', 'crouch',
     stages='1 2 3 4', visibility='visible', restore='分别记录板底和弹珠是否实际看清')
mark('C202', '袖子折两道再刮平', 'hall', 2, 'wrist', 'meal_started', 4,
     '给天亮时的细节留一次正常参照', '她替玩家卷袖。两道折痕后指甲刮平，衣料触点和具体布样一并记录。', '手松开',
     '在第二折中途读档，检查布样不换，车内只能回用同一组。', 'sleeve grandma.glb', 'roll_sleeve',
     restore='保存已完成动作、节律与选中样本，不能修改最终选择')
mark('C203', '晚饭时的两下轻点', 'hall', 2, 'palm', 'sleeve_rolled', 3,
     '让最终动作在普通家常接触中有过练习', '只随掌心真实接触发两声，记下间奏，松开后回餐桌。', '双触结束',
     '在第二触前后按住，复查床边仍需独立的新操作。', 'palm sleeve', 'double_touch')
mark('C205', '碗递到了眼前', 'hall', 3, 'bowl', 'repeated_positions actor_sees_player', 5,
     '玩家换位观察时，她借递碗拉近距离', '先停下手中的事，再在够得着的位置递碗，接过或顺手帮忙后退开。', '交接完成或主动让开',
     '只扫视一次、连续换位和不接碗各试一次，出口始终可通行。', 'grandma.glb bowl', 'offer_bowl yield')
mark('C206', '俯身时手腕停住', 'hall', 3, 'wrist', 'sticks_dropped reach_down', 3,
     '建立第一次主动托腕的触感', '筷子先落地，俯身后手才接住腕部，袖子摩擦声在触点停住。', '收手恢复活动',
     '提前看她、只看脚下、动作中取消，核对没有第二只手穿桌。', 'chopsticks sleeve grandma.glb', 'support_wrist')
mark('C208', '两人一起挪桌', 'hall', 1, 'table', 'meal_almost_done actor_at_table', 8,
     '让下一次可以开棺有可见原因', '双人同时抬起，餐具和桌面同步移动，落稳后把碰撞让出。', '主线确认桌子已经移开',
     '搬到一半松手并读档，验证不能靠音效提前解锁。', 'table bowls grandma.glb', 'carry_table',
     restore='存桌位与碰撞终态，半程回双人搬运检查点')
mark('C302', '亲手把盖子推到尽头', 'hall', 3, 'coffin', 'table_moved wake_allowed', 7,
     '让玩家决定何时看清遗体', '推多少走多少，木声跟着滑移，先看见手背再露出脸，绝不自动拉完。', '到达限位或松手',
     '拉一半退出、倒走、松手再推，核对摩擦声停止、遮挡按实物更新。', 'H_Coffin_lid', 'slide_lid',
     restore='保存精确位移、遮挡、已看清的部分，不能以开盖替代认出烫伤')
mark('C303', '手背上同一道旧烫伤', 'hall', 4, 'scar', 'lid_open scar_confirmed', 4,
     '让刚才还在厨房做饭的手和棺内那只手联系起来', '必须由剧情确认看清后才记录，保留衣料和院风的原响度。', '确认后保留回桌入口',
     '只见轮廓就走、贴近看清、提前回头三路测试，不用声音代替发现。', 'corpse scar', visibility='visible',
     fallback='未看清时保留可返回的棺内视野和原线索')
mark('C304', '最后一筷停住了', '*', 3, 'grandma', 'coffin_checked actor_at_table', 6,
     '让擅自调查有一句只问一次的回应', '从饭桌真实位置停筷问话，留一拍再继续吃。即使绕行也等主线正式通知。', '一句结束，恢复用餐',
     '绕开桌子走向别屋再返回，确认字幕记录在、同一句不重播。', 'grandma.glb table', 'pause_chopsticks speak resume_meal')
mark('C402', '暂停后屋里还有声音', 'hall', 2, 'tv', 'tape_inserted', 6,
     '先分清播放器、电视壳和房间三种声音', '带轮、时间码和电视节目同步，倒带撤掉尚未发生的媒体触点。', '停止或退出设备',
     '在转头帧前来回拖动，检查没有带外应答或重复预约。', 'H_CRT_television vhs_player', 'transport', 'tv_frame',
     restore='保存带号、帧号、暂停状态，现实事件另存')
mark('C403', '孩子翻身收了手', 'hall', 4, 'tv', 'vhs_wrist_frame', 9,
     '给最后回应提供可重看的动作依据', '录像里的双手留在被面，先响银镯再由床底托腕，保留孩子收手的完整过程。', '带内关键帧完成',
     '倒带、逐帧、静音各检一次，核对动作信息完整。', 'H_CRT_television bracelet', 'wrist_sequence', 'tv_frame',
     restore='按媒体时钟回放，实景接话次数独立计算')
mark('C404', '真人接上了录像', '*', 3, 'grandma', 'vhs_turn_frame actor_in_room', 4,
     '把注意力从电视引回身边', '第一次完整到达转头帧才从真人位置接话；暂停录像不打断现实声音。', '句末交还环境声',
     '一进入转头帧就暂停，再回放三次，确认现实声音只有一次。', 'grandma.glb', 'speak',
     restore='未完句由主线检查点重建，已说完保留一次性标记')
mark('C405', '黑屏后的指甲声', '*', 3, 'underbed', 'vhs_complete tv_dark reply_done', 4,
     '让童年卧室成为玩家主动寻找的声源', '从同一块真实床板底面沿纹理划过，隔室听按实际路径衰减。', '一次划响结束',
     '分别在电视旁和卧室门边听取，声音不从屏幕或头顶发出。', 'bed', 'scratch_underbed')
mark('C501', '读完父亲的短信再上床', 'bedroom', 2, 'bed', 'vhs_complete message_read player_lies_down', 5,
     '留出主动确认自己准备好了的时机', '手机保持静音，主动躺下才出现被面受力、衣物和近身换气。', '床面承重稳定',
     '看完录像未读短信及先摸床两路都能继续探索。', 'bed phone sheet', 'lie_down',
     fallback='保持自由探索和消息回看，不能由导演把玩家送上床')
mark('C504', '先听到床板松开', 'bedroom', 2, 'bed', 'actor_stands bed_unloaded', 5,
     '给后续的假离开建立真实参照', '床架先卸重、床垫回弹，随后才有离开的脚步。', '退开后留下安静间隔',
     '只移动鞋子时不触发，检查停顿间没有补脚声。', 'bed grandma.glb', 'stand walk_away')
mark('C506', '她把袖子一点点卷回去', 'bedroom', 3, 'wrist', 'sleeve_hidden practice_allowed', 5,
     '让上一次已经安全的手重新需要保护', '袖口从指尖向回滑，跟着手指动作分段停住，平复呼吸后可再次护手。', '完成下一次实际动作',
     '中途暂停、失败再试，确认没有倒放音频和强制结局。', 'sleeve grandma.glb', 'unroll_sleeve')
mark('C508', '枕旁辨认试探', 'bedroom', 4, 'grandma', 'quilt_stopped test_selected', 7,
     '让偷看和闭眼都有有效信息', '主线只选一支。持续追视才识破，闭眼则先听腕边金属再辨听枕旁模仿。', '退开并交还练习',
     '在两路之间多次切换，确认只消费一种，始终不动镜头。', 'pillow bracelet grandma.glb', 'test_breath',
     restore='保存本轮已选演法和触点，不在读档后追加另一支')
mark('C509', '掌心的最后两下', 'bedroom', 5, 'palm', 'practice_complete final_round', 4,
     '等玩家主动复现曾经练过的动作', '双触后只等新按住的翻身或勾指，完成前松开可反悔。第一次快勾住又撤回时她左手藏指，静默数秒，右手卷袖再递小指，两路仍可选。偷看和闭眼独立。', '主线确认有效收手或回握',
     '连按、早按、松开后不动十分钟都不落选。近勾后反悔两次，左右手动作只演一次，闭眼也可完成任一回应。', 'palm sleeve grandma.glb', 'double_touch wait cover_left unroll_right offer',
     source='剧情总稿 · 最后一次回应、她也在挣扎', restore='未回应档保留已演反悔，重建输入释放边界，已确认档由主线锁定分支')
mark('C511', '她换个姿势继续等', 'bedroom', 2, 'palm', 'awaiting_answer pose_change', 3,
     '让迟迟没有操作的人仍看得懂握手邀请', '被角随换姿轻动一次，再次伸手，掌心不重敲。', '仍在等回应',
     '静止十分钟后再操作，确认不循环提醒，仍可选两路。', 'sheet grandma.glb', 'adjust_offer')
mark('C512', '主动翻身，把手收回来', 'bedroom', 5, 'wrist', 'decision_hide', 6,
     '保留收手线完整的触感与离开过程', '只接收主线已确认的收手结果。手入被，床沿升起，拖鞋停在门外。', '交给天亮时的主动掀帐',
     '读取已回握存档，此项必须永远不出现。', 'bed sleeve slippers', 'hide_hand stand',
     restore='保留主线收手决定，所有回握线预约失效')
mark('C513', '主动勾住小指', 'bedroom', 5, 'palm', 'decision_hold', 5,
     '让回应仍有晚饭时的亲切感', '主线已确认回握才合掌，轻轻擦过衣料，留出安心的停顿。', '床底视角由主线建立',
     '只有主动勾指才可进入，确认床底视角前无揭晓声。', 'palm sleeve', 'hold_hand',
     restore='保留主线回握决定，清除所有收手线预约')
mark('C601', '自己掀开蚊帐', 'bedroom', 2, 'net', 'decision_hide dawn', 5,
     '用可以自行站起的身体确认生还', '玩家掀帐，下床，晨声从窗外逐渐进入。', '恢复行走',
     '一直不掀帐，确认门外没有另一个自己应声。', 'mosquito_net bed', 'lift_net stand', 'dawn')
mark('C602', '上面有人用我的声音回答', 'bedroom', 5, 'bed', 'decision_hold underbed_view dawn', 7,
     '在床下用真实上下方位揭晓身份替换', '父亲在院中先喊，床边上方才有主角本人的应答。', '两句依次结束',
     '收手档不得听见第二个声音，回握档先看清床底方位再听回答。', 'bed father replacement', 'call answer', 'dawn',
     restore='保留回握确认和听者所在位置，不能把回答带入收手线')
mark('C603', '床单换到了自己手里', 'bedroom', 5, 'sheet', 'decision_hold answer_complete', 8,
     '让替换后的第一件事仍要玩家亲手做', '袖口遮眼时延续同一段布料摩擦，原呼吸移到床下。由玩家主动放下床单。', '床单真实落下',
     '切换瞬间暂停与恢复，检查始终只有一个监听器且不能替玩家放下。', 'sheet sleeve replacement', 'cover_eye release_sheet',
     restore='主线恢复视角所属和监听位置，不重新播放切换起点')
mark('C605', '平常的一段车程', 'car', 1, 'car', 'in_car', 150,
     '在认出细节前给足普通生活的时间', '车声跟车速，村口晨鸟退去，留出自由看窗外的路程。', '实际靠边停车',
     '一路看侧窗再转向父亲，确认无自动回正和预告音。', 'car father', 'drive', 'morning',
     restore='按车辆位置和速度恢复发动机状态，不提前进入停车分支')
mark('C606', '普通的卷袖动作', 'car', 2, 'sleeve', 'decision_hide parked', 4,
     '用正常动作给收手线留一个差别', '按主线确认的收手演法接早饭，不复用奶奶的折袖节律。', '交接完成',
     '比较两线，收手线不能发生父亲认出回握习惯的停顿。', 'sleeve breakfast_bag', 'normal_sleeve')
mark('C607', '父亲递出的另一只手', 'car', 5, 'father', 'decision_hold parked sleeve_memory', 7,
     '用晚饭时已经记住的动作让父亲认出变化', '从驾驶座一侧复现同一布样的两折一刮，父亲递手到一半停住。', '袋声停，留怠速',
     '核对晚饭布样和本段引用一致，转头看窗外不能追播。', 'father sleeve breakfast_bag', 'repeat_sleeve pause_reach',
     restore='记停车段完成位置，不允许回到另一线')
mark('C608', '父亲的最后一句话', 'car', 5, 'father', 'parking_beat_complete drive_resumed', 10,
     '留下两条路线共有的最后一个疑问', '主线负责问答和正式原句，父亲重新起步后回答，落字只剩行车声。', '沿用正式片尾',
     '两线各走一次，检查声音方位、台词顺序和最后自由视角。', 'car father', 'speak drive',
     restore='从主线句首检查点恢复，不因导演随机种子改变结局')

# Contact alternates consume the same action. Branch-dependent entries are
# protected by both the main script and semantic mutual exclusion here.
for pair in ('D01 C104', 'D02 C105', 'D08 C206', 'D18 C403', 'D19 C404',
             'D24 C508', 'D30 C608', 'D15 C304', 'D20 C405',
             'D25 C504', 'D27 C506', 'D29 C607', 'D28 C512'):
    exclude(*pair.split())
for hide in ['C512', 'C601', 'C606', 'D28']:
    for hold in ['C513', 'C602', 'C603', 'C607', 'D29']:
        exclude(hide, hold)


def build():
    data = sorted(DB.values(), key=lambda e: (e['stages'][0], e['mode'], e['id']))
    assert len(set(row['name'] for row in data)) == len(data)
    assert sum(e['mode'] != 'story' for e in data) >= 40
    assert {e['level'] for e in data} == set(range(1, 6))
    assert {s for e in data for s in e['stages']} == set('123456')
    for e in data:
        code = e['id']
        assert re.fullmatch(r'[A-Z][A-Z0-9_]+', code), code
        assert re.fullmatch(r'[a-z][a-z0-9_]+', e['effect']), code
        assert e['visibility'] in {'focus', 'any', 'hidden', 'visible'} and e['room'], code
        assert e['duration'] > 0 and e['limit'] >= 1 and e['cooldown'] >= 0, code
        assert e['stages'] and set(e['stages']) <= set('123456'), code
        assert 1 <= e['level'] <= 5 and (e['level'] < 5 or e['mode'] == 'story'), code
        assert e['mode'] == 'ambient' or e['weight'] == 0, code
        assert all(isinstance(s, str) for k in ['audio', 'light', 'animation', 'models', 'requires'] for s in e[k]), code
        assert all(not isinstance(s, str) or s.strip() for s in e.values()), code
        assert all(code in DB[x]['exclusive'] and code != x for x in e['exclusive']), code
        if e['mode'] == 'ambient':
            assert e['stages'] == ['1'] and e['weight'] > 0 and e['level'] < 3, code
            assert any(s.startswith('seen:') for s in e['requires']), code
    text = json.dumps(data, ensure_ascii=False, indent=2) + '\n'
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--write', action='store_true', help='replace JSON from this source')
    if parser.parse_args().write:
        with OUTPUT.open('w', encoding='utf-8', newline='\n') as out:
            out.write(text)
    if json.loads(OUTPUT.read_text('utf-8')) != data:
        raise SystemExit('JSON differs from authoring source. Review local changes before --write.')
    print(f'{len(data)} records:', dict(Counter(row['mode'] for row in data)))


if __name__ == '__main__':
    build()
