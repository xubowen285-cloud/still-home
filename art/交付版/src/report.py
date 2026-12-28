"""生成本地验收页。例：python -X utf8 src/report.py

默认以脚本上两级目录为交付根目录。可用 --root 指定另一份交付目录，
用 --output 指定试读文件。所有链接相对 HTML，移动时请保留整个目录。
"""
import argparse
import hashlib
import json
import os
import re
from datetime import datetime
from html import escape
from pathlib import Path
from urllib.parse import quote


SCENES = """村口小路 院门 日光下的老宅 院中黄昏 夜院 西灶房 压水井 柴火灶 灶房夜灯 堂屋檐下
供桌与香火 遗像 堂屋全景 棺木 老电视 竹椅 从堂屋回望 院门内侧 院墙一角 村落俯瞰
夜入堂屋 灶房外柴垛 靠墙老柜 晒玉米 二八自行车 搪瓷盆 院角细物 回看南墙 田埂
灶房门边的奶奶 堂屋门槛 电视前的青年 奶奶的眼神 灶灯下的奶奶""".split()
PERIODS = '日暮日暮夜日暮日夜暮夜夜日夜夜暮夜夜日暮夜日暮日日夜日暮日日夜夜夜夜'
LABELS = {'homestead': '老宅与村路', 'grandma': '奶奶', 'hero': '返乡青年'}
STILLS = dict(front='正面', side='侧面', back='背面', face='面部', hand='手部')
POSES = dict(turn='回头', bend='弯腰', lift='抬臂', fist='握拳', nod='低头', blink='闭眼', jaw='张口', smile='微笑')
RUNTIME = dict(chop='切菜', hand='持刀手势', bowl='端碗', reach='伸手',
               spin='转身', blink='闭眼', speak='说话', smile='微笑')
SHOTS = '村落 村道 院门 进院 单车 柴垛 灶房 炉灶 水壶 玉米 压水井 搪瓷盆 院落 门廊 老柜 竹椅 夜院 门槛 供桌 棺木 遗像 回望 电视 回头'.split()


def esc(value):
    return escape(str(value), quote=True)


def num(value, places=0):
    try:
        return f'{float(value):,.{places}f}'
    except (TypeError, ValueError):
        return '—'


def meter(label, value, unit=''):
    return f'<div><small>{esc(label)}</small><strong>{esc(value)}<em>{esc(unit)}</em></strong></div>'


def status(text, good=False):
    return f'<span class="tag{" good" if good else ""}">{esc(text)}</span>'


class Report:
    def __init__(self, root, out):
        self.root, self.out = root.resolve(), out.resolve()
        self.digests = {}
        self.issues = []
        self.audit = self.load('qa/audit.json')
        self.models = self.audit.get('models', {})
        self.props = self.audit.get('props') or {}
        self.perf = self.load('qa/tour/performance.json')
        self.movie = self.load('qa/tour/movie.json')
        self.record = self.load('qa/tour/record.json')
        self.route = self.load('qa/tour/route.json')
        self.blends = self.load('qa/blend_check.json')
        self.cards = []
        self.gallery()

    def load(self, path):
        try:
            obj = json.loads((self.root / path).read_text(encoding='utf-8-sig'))
            if isinstance(obj, dict):
                return obj
            self.issues.append(f'{path} 数据格式异常')
        except FileNotFoundError:
            pass
        except (OSError, ValueError):
            self.issues.append(f'{path} 无法读取')
        return {}

    def exists(self, path):
        p = self.root / path
        return p.is_file() and p.stat().st_size > 0

    def url(self, path):
        return quote(Path(os.path.relpath(self.root / path, self.out.parent)).as_posix(), safe='/')

    def digest(self, path):
        if path not in self.digests:
            if not self.exists(path):
                return ''
            h = hashlib.sha256()
            with (self.root / path).open('rb') as stream:
                for chunk in iter(lambda: stream.read(2 ** 20), b''):
                    h.update(chunk)
            self.digests[path] = h.hexdigest()
        return self.digests[path]

    def same(self, key, sha):
        return bool(sha) and self.digest(f'models/{key}.glb') == sha

    def link(self, path, title):
        if not self.exists(path):
            return ''
        return f'<a class="file" href="{self.url(path)}" target="_blank" rel="noopener">{esc(title)} <span>↗</span></a>'

    def gallery(self):
        shots = {}
        src = self.root / 'src/stage.py'
        if src.exists():
            text = src.read_text(encoding='utf-8-sig')
            for name, light in re.findall(r"""['"](\d\d_\w+)['"]\s*:\s*\(\s*['"](day|dusk|night)['"]""", text):
                shots[int(name[:2])] = (name, dict(day='日', dusk='暮', night='夜')[light])
        folder = self.root / 'previews/scene'
        self.missing = []
        for i, title in enumerate(SCENES, 1):
            key, phase = shots.get(i, ('', PERIODS[i-1]))
            options = sorted(p for p in folder.glob(f'{i:02}_*') if p.suffix.lower() in {'.jpg','.png','.webp','.jpeg'} and p.stat().st_size)
            if not options:
                self.missing.append(f'{i:02}')
                continue
            path = next((p for p in options if p.stem == key), options[0])
            self.cards.append(('场景', phase, f'{i:02}', title, path.relative_to(self.root).as_posix()))
        self.count = len(self.cards)

        def add(group, label, path):
            if self.exists(path):
                self.cards.append((group, '', '', label, path))
        for key in ['grandma','hero']:
            for seq, location in [(STILLS,'previews/people'), (POSES,'qa/people')]:
                for tag, label in seq.items():
                    add(LABELS[key], label, f'{location}/{key}_{tag}.png')
        chapter = self.load('qa/chapter/poses.json')
        self.chap_match = all(self.same(k, chapter.get(k)) for k in ('grandma', 'homestead'))
        for tag, label in RUNTIME.items():
            add('首章动作', label, f'qa/chapter/{tag}.jpg')
        for tag, label in [('childhood','童年回忆'), ('memory_close','回忆特写'), ('radio','收音机')]:
            add('物件与回忆', label, f'previews/{tag}.png')
        for tag, label in [('kitchen','灶房陈设'), ('well','压水井与搪瓷盆')]:
            add('物件与回忆', label, f'qa/farm/{tag}.png')
        self.cover = next((c[-1] for n in ['04','03','02','05','20','11','15'] for c in self.cards if c[2] == n),
                          self.cards[0][-1] if self.cards else '')

    def grid(self):
        tags = ['全部', '场景', '日', '暮', '夜', '奶奶', '返乡青年', '首章动作', '物件与回忆']
        buttons, cards = [], []
        for tag in tags:
            count = sum(tag == '全部' or tag in item[:2] for item in self.cards)
            if count:
                label = {'日':'日间','暮':'黄昏','夜':'夜间'}.get(tag, tag)
                buttons.append(f'<button type="button" data-tag="{tag}" aria-pressed="{str(tag=="全部").lower()}">{label} <b>{count}</b></button>')
        for group, phase, index, name, path in self.cards:
            origin = (f'{index} · '+{'日':'日间','暮':'黄昏','夜':'夜间'}[phase]) if index else group
            url = self.url(path)
            label = esc(origin + '　' + name)
            cards.append(f'''<a class="card" data-group="{group}" data-phase="{phase}" data-label="{label}" href="{url}">
<div><img alt="{label}" loading="lazy" decoding="async" src="{url}"><i>⤢</i></div>
<span><small>{origin}</small>{esc(name)}</span></a>''')
        notice = ''
        if self.missing:
            notice += '<p class="warn">待补场景机位　' + '、'.join(self.missing) + '</p>'
        if not self.chap_match and any(c[0]=='首章动作' for c in self.cards):
            notice += '<p class="warn">首章动作图的模型摘要与当前交付文件未能匹配，仅供参考。</p>'
        elif self.chap_match and self.exists('qa/chapter/driver.jpg'):
            notice += f'<p>首章动作实测的场景与奶奶模型摘要和交付文件一致。　{self.link("qa/chapter/driver.jpg","查看动作合图")}</p>'
        return f'''<section id="gallery"><header><h2><sup>01</sup>老宅与人物</h2>
<p>按光线或人物筛选。点图放大，左右方向键循环翻看。</p></header>
<div class="filters" role="group" aria-label="图片分类">{''.join(buttons)}</div>{notice}
<div class="grid">{''.join(cards)}</div></section>'''

    def numbers(self):
        rows, details, stamps = [], [], []
        for key, title in LABELS.items():
            m = self.models.get(key, {})
            geom, tex, kr, bl = (m.get(k) or {} for k in ['geometry','textures','khronos','blender'])
            coverage = tex.get('material_coverage') or {}
            path = 'models/'+key+'.glb'
            if not self.exists(path):
                flag = '缺文件'
            elif not m:
                flag = '待检测'
            elif not self.same(key, m.get('sha256')):
                flag = '待重测'
                self.issues.append(f'{title} GLB 已变化，表内仍为上次检测记录。')
            elif m.get('errors') or kr.get('errors') or m.get('status') == 'failed':
                flag = '有错误'
            elif m.get('warnings') or kr.get('warnings') or m.get('status') == 'passed_with_warnings':
                flag = '有警告'
            elif m.get('status') == 'passed' and bl.get('fresh_process') and kr.get('errors') == 0:
                flag = '已通过'
            else:
                flag = '待核对'
            stamps.append(flag)
            columns = [geom.get('triangles'), geom.get('mesh_nodes'), geom.get('joint_count'),
                       tex.get('material_count'), tex.get('embedded_images'), coverage.get('base_mr_normal_2k')]
            counts = ''.join(f'<td>{num(v)}</td>' for v in columns)
            rows.append(f'''<tr><th>{title}</th>{counts}<td>{num(kr.get("errors"))} / {num(kr.get("warnings"))}</td>
<td>{status(flag, flag=="已通过")}</td></tr>''')
            dims = bl.get('world_bounds_m_z_up',{}).get('size',[])
            bounds = ' × '.join(num(v,3) for v in dims)+' 米' if dims else '—'
            bad_images = tex.get('missing_or_unreadable')
            issues = '　'.join(esc(v) for v in (m.get('errors') or []) + (m.get('warnings') or []))
            links = self.link(path, '模型') + self.link(f'qa/audit/{key}.blender.json','Blender 回读') + self.link(f'qa/audit/{key}.khronos.json','Khronos 报告')
            details.append(f'''<details><summary>{title}　<span>{bounds}</span></summary>
<p>Blender 回读三角面 {num(bl.get('triangles'))}。未找到或无法解码的图片 {len(bad_images) if isinstance(bad_images,list) else '—'} 张。
使用基础色、法线、金属度与粗糙度三贴图的材质有 {num(coverage.get('base_mr_normal'))} 个，其中含 AO 的有 {num(coverage.get('base_mr_normal_ao'))} 个。
Khronos 另有 {num(kr.get('infos'))} 条信息、{num(kr.get('hints'))} 条提示。</p>
<p class="warn">{issues}</p><code>SHA-256　{esc(self.digest(path) or '—')}</code><div class="links">{links}</div></details>''')
        self.passed = stamps.count('已通过')
        props = self.props
        zones = '　·　'.join(f'{esc(k)} {num(v)}' for k,v in props.get('by_zone',{}).items())
        checked = props.get('unique_verified_types')
        prop_text = f'登记 {num(props.get("registered"))} 类，经核对有 {num(checked)} 类，对应 {num(props.get("unique_verified_nodes"))} 个不同的代表节点。'
        groups = '、'.join(f'{esc(k)} {num(v)} 类' for k,v in props.get('by_group',{}).items())
        blend = []
        for key, name in [('home','老宅'), ('people','人物')]:
            b = self.blends.get(key,{})
            sha = self.digest(f'models/{key}.blend')
            ok = sha and b.get('sha256') == sha
            check = '待回读' if not ok else '缺图 {} 张，未打包 {} 张，异常变换 {} 处'.format(
                len(b.get('missing',[])),len(b.get('unpacked',[])),len(b.get('bad_matrices',[])))
            blend.append(f'{name}工程{check}')
        return f'''<section id="audit"><header><h2><sup>03</sup>模型与道具</h2>{self.link("qa/audit.json","查看检测明细")}</header>
<div class="scroll"><table><thead><tr><th>主模型</th><th>三角面</th><th>网格节点</th><th>骨骼</th><th>材质</th><th>内嵌图片</th><th>2K 三贴图材质</th><th>错误 / 警告</th><th>技术核验</th></tr></thead>
<tbody>{''.join(rows)}</tbody></table></div>
<p>三角面按 GLB 默认场景的实例统计。2K 计数要求基础色、法线和金属度粗糙度贴图的宽高均达到 2,048 像素。
错误与警告来自 Khronos。技术核验还检查贴图解码、关键节点及独立 Blender 进程回读。</p>
{''.join(details)}<p>{'。'.join(blend)}。</p>
<div class="ledger"><h3>道具登记</h3><p>{prop_text}{groups}</p><p>{zones}</p>{self.link("道具清单.csv","按场景查阅道具与节点")}</div></section>'''

    def evidence(self, data):
        if not data:
            return '待记录'
        actor = data.get('grandma', bool(data.get('grandma_sha256')))
        names = ['homestead','grandma'] if actor else ['homestead']
        match = all(self.same(k,data.get(k+'_sha256')) for k in names)
        return ('场景与奶奶' if actor else '仅场景') + ('，摘要一致' if match else '，版本未匹配，仅供参考')

    def film(self):
        video, perf, route = 'previews/tour.mp4', self.perf, self.route
        stream = (self.movie.get('streams') or [{}])[0]
        size = f'{num(stream.get("width")).replace(",","")} × {num(stream.get("height")).replace(",","")}'
        try:
            duration = float(stream.get('duration') or 0)
        except (ValueError, TypeError):
            duration = 0
        verified = (size=='1920 × 1080' and str(stream.get('nb_frames'))=='2304' and
                    stream.get('avg_frame_rate')=='24/1' and abs(duration-96)<.001)
        poster = f' poster="{self.url(self.cover)}"' if self.cover else ''
        if not self.exists(video):
            movie = '<div class="empty">静音录像待生成</div>'
            summary = '计划录制 96 秒，24 个连续镜头。'
        else:
            movie = f'<video aria-label="老宅实机巡览" controls muted playsinline preload="metadata"{poster} src="{self.url(video)}"></video>'
            summary = ('静音　·　96 秒　·　1920 × 1080　·　24 帧/秒　·　2,304 帧' if verified else '录像规格待核对')
            if verified:
                movie += '<div class="cuts" aria-label="跳至镜头">' + ''.join(
                    f'<button data-start="{4*i}"><b>{4*i//60:02}:{4*i%60:02}</b> {name}</button>' for i,name in enumerate(SHOTS)) + '</div>'
        data = ''.join(meter(label, num(perf.get(k),n), u) for label,k,n,u in [
            ('平均帧率','average_fps',2,'fps'), ('最慢 1% 帧率','one_percent_low_fps',2,'fps'),
            ('P95 帧耗时','p95_ms',2,'ms'), ('P99 帧耗时','p99_ms',2,'ms')])
        hardware = '　·　'.join(esc(v) for v in [perf.get('gpu'), perf.get('cpu'), perf.get('driver')] if v)
        res = ' × '.join(str(x) for x in perf.get('resolution',[])) or '—'
        route_note = '镜头路线待核对。'
        if route:
            matching = self.digest('models/collision.json') == route.get('collision_sha256') and bool(route.get('collision_sha256'))
            route_note = f'检查 {num(route.get("frames"))} 帧与 {num(route.get("boxes"))} 个碰撞盒，相机中心最近距离 {num(route.get("min_camera_box_distance_m"),3)} 米。'
            if not matching:
                route_note += '碰撞记录与当前文件未能匹配。'
        return f'''<section id="movie"><header><h2><sup>02</sup>实机巡览</h2>{self.link(video,"单独播放录像")}</header>
<div class="theater">{movie}</div><p>{summary}　录制范围{'为' if self.record else ''}{self.evidence(self.record)}。</p>
<h3>独立路线性能测试</h3><div class="metrics">{data}</div>
<p>测试范围{'为' if perf else ''}{self.evidence(perf)}。Godot {esc(perf.get("godot","—"))}　·　{esc(res)}　·　{num(perf.get("measured_seconds"),2)} 秒<br>{hardware}</p>
<p>录像按固定时间步长逐帧录制。上表单独统计预热后的实时离屏渲染，排除读回、编码、显示和完整游戏逻辑。最慢 1% 帧率由这些帧的平均耗时换算。</p>
<p>上表为最近一轮。前两轮平均为 141.88 和 149.83 FPS，1% low 为 17.06 和 16.07 FPS，均有短时卡顿。第二轮采样发现其他 Godot 进程并发，尚不能确定卡顿原因。<a href="tour/README.md">查看三轮测试条件与结果</a></p>
<p>{route_note}此项只覆盖已登记碰撞盒。</p></section>'''

    def index(self):
        groups = {
            '模型与源工程': [('运行说明.md','打开与重建'),('src/people/README.md','人物源文件说明'),('models/home.blend','老宅工程'),('models/people.blend','人物工程'),
                         *[(f'models/{k}.glb',v) for k,v in LABELS.items()], ('models/childhood.glb','童年场景'),
                         ('models/chunsheng_radio.glb','收音机'), ('models/enamel_mug.glb','搪瓷缸'),
                         ('models/collision.glb','碰撞模型'), ('models/collision.json','碰撞数据')],
            '核查记录': [('验收记录.md','逐项验收'),('qa/audit.json','模型检测'),('道具清单.csv','道具表'),('qa/blend_check.json','工程回读'),
                     ('qa/people/人物检查.md','人物记录'), ('qa/chapter/首章接入对照.md','首章接入'),
                     ('qa/chapter/poses.json','首章动作记录'), ('qa/chapter/driver.jpg','首章动作合图'),
                     ('qa/people/facial_masks.json','表情检查')],
            '录像与测试': [('previews/grandma.mp4','灶房表演'),('qa/chapter/sequence.json','动作采样'),('previews/tour.mp4','静音漫游'), ('qa/tour/movie.json','视频规格'),('qa/tour/record.json','录制记录'),
                        ('qa/tour/pass1/performance.json','首轮性能'),('qa/tour/pass1/frametimes.csv','首轮逐帧'),
                        ('qa/tour/pass2/performance.json','第二轮性能'),('qa/tour/pass2/frametimes.csv','第二轮逐帧'),
                        ('qa/tour/pass2-monitor.csv','第二轮进程'),('qa/tour/pass3-monitor.csv','第三轮进程'),
                        ('qa/tour/route.json','镜头路线'),('qa/tour/performance.json','性能报告'),
                        ('qa/tour/frametimes.csv','逐帧耗时'),('tour/README.md','运行说明')],
        }
        links = ''
        for name, items in groups.items():
            group = ''.join(self.link(path,label) for path,label in items)
            if group:
                links += f'<div><h3>{name}</h3><div class="links">{group}</div></div>'
        warnings = ''.join(f'<p class="warn">{esc(item)}</p>' for item in self.issues)
        return f'''<section id="files"><header><h2><sup>04</sup>交付文件</h2><p>请保留整个目录，离线打开本页。</p></header>
<div class="catalog">{links}</div><div class="ledger"><h3>验收边界</h3>
<p>奶奶穿洗旧的灰蓝色低领家常棉衣，外系旧围裙。碎花旧版保留在上级工作目录，未计入本版模型统计。</p>
<p>已用首章脚本连续检查 8 秒的持刀、转身、端碗和口型。满幅张口时唇内沿有轻微起伏，围裙随骨架变形，未测跑步与坐姿。图廊、巡览和动作短片分别布光。完整关卡仍需复核实际机位下的眉眼、握持与脚步。</p>{warnings}</div></section>'''

    def write(self):
        figures = self.numbers()
        actor = ''
        if self.exists('previews/grandma.mp4'):
            actor = '''<section id="actor"><header><h2>灶房里的奶奶</h2><a href="previews/grandma.mp4">单独播放录像</a></header>
<video controls muted playsinline preload="metadata" aria-label="奶奶在灶房转身端碗" poster="previews/scene/34_grandma_lamp.png" src="previews/grandma.mp4"></video>
<p>8 秒，1920 × 1080，24 帧/秒。在独立场景中用首章脚本驱动切菜、端碗、转身和口型。为检查衣料与面部，单独设置了机位和检查灯光。</p></section>'''
        metrics = ''.join([meter('场景机位', f'{self.count} / 34'),
                           meter('人物静帧与姿势', str(sum(c[0] in ('奶奶','返乡青年') for c in self.cards)), '张'),
                           meter('已核对道具',num(self.props.get('unique_verified_types')),'类'),
                           meter('通过技术核验的主模型',f'{self.passed} / 3')])
        artwork = f'<img class="cover" alt="" src="{self.url(self.cover)}">' if self.cover else ''
        stamp = datetime.now().astimezone().strftime('%Y.%m.%d　%H:%M %z')
        self.out.write_text(f'''<!doctype html><html lang="zh-CN"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>回老家 · 场景与人物验收报告</title><style>{CSS}</style></head>
<body id="top"><nav><div class="wrap"><a class="brand" href="#top">回老家</a>
<a href="#gallery">图廊</a><a href="#movie">巡览</a><a href="#audit">核验</a><a href="#files">文件</a></div></nav>
<div class="hero">{artwork}<div class="wrap"><div class="place">皖北乡村　 /　 2000 年代末　 /　 深秋</div>
<h1>回老家<span>守夜</span></h1><p>场景与人物建模验收报告</p>
<div class="actions"><a href="#actor">▷　灶房表演</a><a href="#movie">▷　实机巡览</a><a href="#gallery">查看图廊　↓</a></div></div></div>
<main class="wrap"><div class="metrics topline">{metrics}</div>
{actor}{self.grid()}{self.film()}{figures}{self.index()}
<footer>报告生成于 {stamp}<a href="#top">回到开头 ↑</a></footer></main>
<dialog aria-label="图像查看器"><div class="bar"><span id="label" aria-live="polite"></span>
<button id="zoom">原尺寸</button><a id="open" target="_blank" rel="noopener">原图 ↗</a>
<button id="close" aria-label="关闭">×</button></div>
<div id="frame"><img alt=""></div><button id="prev" aria-label="上一张">‹</button><button id="next" aria-label="下一张">›</button>
</dialog><script>{JS}</script></body></html>''',encoding='utf-8')
        print(self.out, f'场景 {self.count}/34，图廊共 {len(self.cards)} 张，主模型技术通过 {self.passed}/3', *self.issues)


CSS = """
:root{color-scheme:dark;--bg:#151714;--paper:#eee5cf;--wheat:#dcb37b;--muted:#b2ada0;--edge:#3c3c33;--serif:"Songti SC","STSong","SimSun",serif}
*{box-sizing:border-box}html{scroll-behavior:smooth;scroll-padding-top:74px}
body{margin:0;background:var(--bg);color:var(--paper);font:15px/1.7 "Microsoft YaHei","PingFang SC",sans-serif}
a,button{cursor:pointer;font:inherit;color:inherit;text-decoration:none;border:0;padding:0;background:none}
a:hover,button:hover{color:var(--wheat)}:focus-visible{outline:2px solid #ffe598;outline-offset:3px}
.wrap{width:min(92%,1320px);margin:auto}nav{position:sticky;top:0;z-index:4;background:#141511f7;border-bottom:1px solid var(--edge)}
nav .wrap,header,footer,.bar,.card span{display:flex;align-items:center}
nav .wrap{gap:clamp(15px,3vw,42px);height:60px;font-size:14px;color:#d4ccba}
.brand{margin-right:auto;letter-spacing:.18em;font:bold 21px var(--serif);color:var(--paper)}
.brand:before,.place:before{content:"";display:inline-block;background:#a04430;margin-right:12px;width:6px;height:19px;vertical-align:-2px}
.hero{position:relative;isolation:isolate;background:#34291e;overflow:hidden}
.cover,.hero:after{position:absolute;inset:0;z-index:-2;width:100%;height:100%;object-fit:cover;object-position:56% 53%}
.hero:after{content:"";z-index:-1;background:linear-gradient(90deg,#11130ff5,rgba(18,19,13,.68) 29%,#0f120916 68%),linear-gradient(0deg,#151714 0%,#1114 26%,transparent 62%)}
.hero .wrap{padding:clamp(65px,7.7vw,116px) 0 clamp(60px,7vw,104px)}
.place{font-size:13px;letter-spacing:.16em;color:#f0d49e}.place:before{width:27px;height:1px;background:var(--wheat);vertical-align:4px}
h1,h2,h3{font-family:var(--serif);font-weight:700;margin:0}
h1{display:flex;align-items:center;font-size:clamp(65px,8.2vw,122px);line-height:1.27;margin:18px 0 2px;letter-spacing:.09em;color:#fff1d1;text-shadow:0 3px 24px #0a0907}
h1 span{writing-mode:vertical-rl;background:#8f3223;border:1px solid #d97858;box-shadow:0 0 0 3px #832f22;color:#ffd6a8;padding:6px 4px;font-size:.17em;letter-spacing:.14em;transform:rotate(4deg);text-shadow:none}
.hero p{font-size:clamp(16px,1.5vw,21px);letter-spacing:.2em;margin:0;color:#dfd4bf}.actions{display:flex;gap:15px;margin-top:36px}
.actions a{border:1px solid #b3a588;padding:9px 23px;border-radius:3px;font-size:14px;color:var(--paper);background:#15171485}
.actions a:first-child,.actions a:hover{color:var(--bg);background:var(--wheat);border-color:var(--wheat)}
.metrics{display:grid;grid-template-columns:repeat(4,1fr);padding:24px 0;border-block:1px solid var(--edge);background:#1b1d19}
.topline{background:none;border-top:none;padding:14px 0 27px}
.metrics div{padding-left:clamp(15px,3vw,46px);border-left:1px solid var(--edge)}.metrics div:first-child{border-left:none}
small{font-size:13px;color:var(--muted);letter-spacing:.045em}.metrics strong{display:block;color:var(--paper);font:normal clamp(26px,2.6vw,40px)/1.3 Georgia,serif;font-variant-numeric:tabular-nums}
em{font:normal 14px "Microsoft YaHei",sans-serif;margin-left:10px;color:var(--wheat)}
section{margin:66px 0}header,footer,.card span{justify-content:space-between}header{margin-bottom:23px;gap:14px;flex-wrap:wrap}
h2{font-size:clamp(28px,2.6vw,40px);letter-spacing:.06em;line-height:1.3}
sup{display:inline-block;vertical-align:middle;margin-right:16px;letter-spacing:.02em;color:var(--wheat);font:italic 19px Georgia}
h3{font-size:21px;margin:28px 0 15px}p,.ledger,.warn{font-size:14px;line-height:1.95;color:var(--muted)}
header p,.ledger h3,.catalog h3{margin:0}p:empty{display:none}.warn{color:#f6b581}
.filters,.cuts,.links{display:flex;flex-wrap:wrap;gap:8px}.filters{margin-bottom:22px}
.filters button,.cuts button{border:1px solid var(--edge);border-radius:3px;padding:6px 14px;font-size:14px}
.filters b,.cuts b{font:13px Georgia;color:var(--wheat);margin-left:5px}
.filters button[aria-pressed=true]{background:#e2c18a;color:#241f15;border-color:#e2c18a}
.filters button[aria-pressed=true] b{color:inherit}
.filters button:hover,.cuts button:hover{border-color:var(--wheat)}
.grid{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:20px 14px}
.card{min-width:0}.card div{position:relative;aspect-ratio:16/9;background:#23241e;overflow:hidden;border-radius:3px}
.card img{display:block;width:100%;height:100%;object-fit:cover;transition:transform .3s ease}
.card[data-group="奶奶"] div,.card[data-group="返乡青年"] div{aspect-ratio:4/3;background:#111310}
.card[data-group="奶奶"] img,.card[data-group="返乡青年"] img{object-fit:contain}
.card i{position:absolute;right:8px;bottom:8px;font:18px/28px sans-serif;text-align:center;width:28px;color:#fff;background:#0d100bc9;border-radius:3px;opacity:0}
.card:hover i,.card:focus i{opacity:1}.card[data-group="场景"]:hover img{transform:scale(1.04)}
.card span{padding:10px 1px;border-bottom:1px solid var(--edge);font-size:14px;gap:6px}.card small{color:var(--wheat);font-size:12px}
video,.empty{display:block;width:100%;aspect-ratio:16/9;max-height:78vh;background:#0e0f0d;object-fit:contain}
.empty{display:grid;place-items:center;color:var(--muted);max-height:225px}
.cuts{display:grid;grid-template-columns:repeat(8,1fr);gap:6px;margin-top:10px}
.cuts button{padding:7px 2px;font-size:13px}.cuts b{margin:0 4px 0 0;font-variant-numeric:tabular-nums}
.scroll{overflow-x:auto}table{border-collapse:collapse;font-variant-numeric:tabular-nums;width:100%;text-align:right;white-space:nowrap;font-size:14px}
th,td{padding:14px;border-bottom:1px solid var(--edge)}tr th:first-child{text-align:left}
thead th{font-weight:400;color:var(--wheat);background:#25261f;font-size:13px}
.tag{display:inline-block;padding:2px 10px;color:#f7bc92;background:#422c22;border-radius:3px;font-size:13px}
.good{color:#bfd1ac;background:#263528}
details{border-bottom:1px solid var(--edge);padding:15px 4px}summary{cursor:pointer}summary span{color:var(--muted);font-size:14px}
code{display:block;word-break:break-all;color:#d1c3a3;font-size:13px}
.ledger{border-left:3px solid #9e5b36;background:#20221d;padding:22px 28px;margin-top:24px}
.ledger h3{color:var(--paper)}.ledger p:last-child{margin-bottom:0}
.catalog{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:30px;border-block:1px solid var(--edge);padding:30px 0}
.links{margin-top:14px;gap:8px 18px}.file{font-size:14px;color:#e9cf9d}.file span{color:#b08058}
.file:hover{text-decoration:underline;text-underline-offset:4px}footer{border-top:1px solid var(--edge);padding:28px 0 44px;color:var(--muted);font-size:13px}
body:has(dialog[open]){overflow:hidden}dialog{position:fixed;color:var(--paper);width:100vw;height:100dvh;max-width:none;max-height:none;background:#10110efc;padding:0;border:0;margin:0}
dialog::backdrop{background:#111}.bar{height:62px;padding:0 24px;gap:24px;border-bottom:1px solid var(--edge);font-size:14px}
#label{margin-right:auto}#close{font:32px/1 sans-serif}#prev,#next{position:absolute;top:49%;width:46px;height:66px;border-radius:3px;background:#141611bf;font:42px/1 Georgia}
#prev{left:12px}#next{right:12px}#frame{display:grid;place-items:center;height:calc(100% - 62px);width:100%;overflow:auto}
#frame img{display:block;max-width:100%;max-height:calc(100dvh - 62px);cursor:zoom-in}
#frame.zoom{display:flex;align-items:flex-start}#frame.zoom img{margin:auto;flex-shrink:0;max-width:none;max-height:none;cursor:zoom-out}
@media(max-width:1050px){.grid{grid-template-columns:repeat(3,minmax(0,1fr))}.cuts{grid-template-columns:repeat(6,1fr)}}
@media(max-width:740px){.grid{grid-template-columns:repeat(2,minmax(0,1fr));gap:14px 10px}.filters{gap:6px}.filters button{padding:5px 10px}
.catalog{grid-template-columns:1fr;gap:22px}.metrics{grid-template-columns:repeat(2,1fr);gap:20px 0}.metrics div:nth-child(3){border:none}
.cuts{grid-template-columns:repeat(4,1fr)}.ledger{padding:18px}.card span{display:grid;gap:0}.card small{font-size:11px}section{margin:44px 0}
.bar{padding:0 10px;gap:11px;font-size:13px}.bar>*{white-space:nowrap}#label{white-space:normal;line-height:1.4}
#prev,#next{width:36px;height:52px}#prev{left:0}#next{right:0}
.hero:after{background:linear-gradient(90deg,#14150fdb,#10120940),linear-gradient(0deg,#151714,transparent 60%)}
.hero .wrap{padding:76px 0 56px}.place{letter-spacing:.03em;font-size:12px}.actions a{padding:8px 16px}
nav .wrap{font-size:13px;height:52px}.brand{font-size:18px}.brand:before{height:16px;margin-right:6px}
.cuts{grid-template-columns:repeat(3,1fr)}footer{font-size:12px}th,td{padding:11px}}
@media(max-width:460px){.actions{gap:6px}.actions a{flex:1;text-align:center;white-space:nowrap;font-size:12px;padding:9px 0}}
@media(prefers-reduced-motion:reduce){html{scroll-behavior:auto}.card img{transition:none}}
"""

JS = """
const $=s=>document.querySelector(s), all=s=>Array.from(document.querySelectorAll(s));
const cards=all('.card'), filters=all('[data-tag]'), modal=$('dialog'), img=$('#frame img'), frame=$('#frame');
let position=0, visible=cards, touch=null;
filters.forEach(btn=>btn.addEventListener('click',()=>{
  const tag=btn.dataset.tag;
  filters.forEach(b=>b.setAttribute('aria-pressed',b===btn?'true':'false'));
  cards.forEach(c=>c.hidden=!(tag==='全部'||tag===c.dataset.group||tag===c.dataset.phase));
  visible=cards.filter(c=>!c.hidden);
}));
function zoom(on){
  frame.classList.toggle('zoom',on);
  $('#zoom').textContent=on?'适应窗口':'原尺寸';
  if(on){frame.scrollLeft=(frame.scrollWidth-frame.clientWidth)/2;frame.scrollTop=(frame.scrollHeight-frame.clientHeight)/2}
}
function show(index){
  position=(index+visible.length)%visible.length;
  const card=visible[position];
  zoom(false);img.src=card.href;img.alt=card.dataset.label;$('#open').href=card.href;
  $('#label').textContent=`${position+1} / ${visible.length}　${img.alt}`;
  if(!modal.open)modal.showModal();
}
cards.forEach(c=>c.addEventListener('click',e=>{
  if(!modal.showModal||e.ctrlKey||e.metaKey||e.shiftKey||e.altKey)return;
  e.preventDefault();show(visible.indexOf(c));
}));
$('#close').onclick=()=>modal.close();
$('#prev').onclick=()=>show(position-1);
$('#next').onclick=()=>show(position+1);
$('#zoom').onclick=img.onclick=()=>zoom(!frame.classList.contains('zoom'));
frame.onclick=e=>{if(e.target===frame)modal.close()};
modal.onclose=()=>img.removeAttribute('src');
modal.onkeydown=e=>{
  if(e.key==='ArrowLeft'||e.key==='ArrowRight'){
    e.preventDefault();show(position+(e.key==='ArrowLeft'?-1:1));
  }
};
frame.addEventListener('touchstart',e=>touch=e.touches.length===1?e.touches[0]:null,{passive:true});
frame.addEventListener('touchend',e=>{
  if(!touch||frame.classList.contains('zoom'))return;
  const dx=e.changedTouches[0].clientX-touch.clientX,dy=e.changedTouches[0].clientY-touch.clientY;
  if(Math.abs(dx)>60&&Math.abs(dx)>Math.abs(dy)*1.5)show(position+(dx<0?1:-1));
  touch=null;
},{passive:true});
all('[data-start]').forEach(b=>b.onclick=()=>{
  const player=$('#movie video');player.currentTime=Number(b.dataset.start);
  player.play().catch(()=>player.focus());
});
"""


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--root', type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument('--output', type=Path)
    args = parser.parse_args()
    Report(args.root, args.output or args.root/'验收报告.html').write()
