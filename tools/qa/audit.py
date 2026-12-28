"""Check traceability, produce one per-version view. Never infer a pass from tests or file counts."""
import argparse
from collections import Counter
import csv
from decimal import Decimal
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
BASE=ROOT/'qa'/'验收'
STATUS=['待验证','未通过','通过','不适用']
LOG='记录号 版本 编号 负责人 日期 测试环境 测试场景 前置条件 操作与测试方法 实际结果 证据文件 问题 缺陷号 修复记录 复验依据 复核人 得分 不适用原因 状态'.split()
DEFECT='缺陷号 发现版本 关联编号 责任组 问题 影响 复现与原始证据 返工要求 修复版本 修改记录 回归范围 复验依据 复核人 状态'.split()
# Three-digit gameplay source IDs coexist with the director's G01–G06.
GAMEPLAY={f'G{i:03}':f'G{i:03}' for i in range(1,33)}
GAMEPLAY.update({'G013':'D049','G018':'P032','G019':'X05','G020':'D078','G021':'P137','G022':'D079',
                 'G027':'P017','G028':'P018','G029':'P019','G030':'P020','G031':'P021','G032':'P029'})
EXPANSIONS={'MAP':('连续村庄',7),'HM':('家宅与村庄互动',11),
            'MOV':('跑动与体力',4),'JMP':('高强度惊吓与追逃',4)}
ADDED={f'{prefix}{i:02}' for prefix,(_,count) in EXPANSIONS.items() for i in range(1,count+1)}

def require(check,why):
    if not check: raise ValueError(why)

def read(name,required=()):
    with (BASE/(name+'.csv')).open(encoding='utf-8-sig',newline='') as stream:
        reader=csv.DictReader(stream)
        require(set(required)<=set(reader.fieldnames or []),name+' 缺字段')
        result=[]
        for i,row in enumerate(reader,2):
            require(None not in row and None not in row.values(),f'{name} 第 {i} 行字段数量不符')
            if any(v.strip() for v in row.values()):result.append({k:v.strip() for k,v in row.items()})
        return result

def write(name,rows,cols=None):
    if not cols:cols=list(rows[0])
    dest=BASE/(name+'.csv');tmp=dest.with_suffix('.tmp')
    with tmp.open('w',encoding='utf-8-sig',newline='') as f:
        writer=csv.DictWriter(f,fieldnames=cols,extrasaction='ignore');writer.writeheader();writer.writerows(rows)
    tmp.replace(dest)

def expected_ids():
    core={f'{p}{i:03}' for p,n in [('A',60),('L',80),('D',100),('P',150)] for i in range(1,n+1)}
    core.update(f'O{i}.{j}' for i,n in enumerate([6,8,7,7,6,7,9,6,4],1) for j in range(1,n+1))
    more={'F':12,'X':22,'HA':7,'HL':10,'HD':10,'HP':11,'VP':20,'VD':10,'S':10,'E':9,'B':9,'TA':4,'TL':6,'TD':7,'G':6}
    extra={f'{k}{j:02}' for k,n in more.items() for j in range(1,n+1)}
    return core,core|extra|{f'C{i}{j}' for i in range(1,7) for j in range(8)}|{'C58'}|set(GAMEPLAY)|ADDED

def check_expansions(raw,ref):
    source={r['来源编号']:r for r in raw}
    for prefix,(module,count) in EXPANSIONS.items():
        text=(BASE/(module+'.md')).read_text(encoding='utf-8-sig')
        rows=[[cell.strip() for cell in line.strip('|').split('|')] for line in text.splitlines() if line.startswith('| '+prefix)]
        require([r[0] for r in rows]==[f'{prefix}{i:02}' for i in range(1,count+1)],module+' 复现表缺项、乱序或重复')
        for row in rows:
            require(len(row)==4 and all(row),module+' 复现、判据或取证缺失 '+row[0])
            key,method,criteria,proof=row
            r=source[key]
            require(r['归并编号']==key and key in ref and ref[key]['来源编号']==key,'新增硬项不可挂靠或归并 '+key)
            unit=ref[key]
            require(unit['分类']=='硬项' and unit['模块']==module and not unit['评分下限与满分'] and unit['责任组'],'硬项分类、责任组或计分不符 '+key)
            require(unit['预期结果']==r['原始要求']==criteria and unit['建议取证']==r['原取证说明']==method+'。'+proof,'复现表与台账不符 '+key)

def check_gameplay(raw,ref):
    source={r['来源编号']:r for r in raw}
    text=(BASE/'玩法重构.md').read_text(encoding='utf-8-sig')
    rows=[[cell.strip() for cell in line.strip('|').split('|')] for line in text.splitlines() if line.startswith('| G')]
    require([r[0] for r in rows]==list(GAMEPLAY),'玩法复现表缺项、乱序或重复')
    for row in rows:
        require(len(row)==5 and all(row),'玩法复现、判据或取证字段缺失 '+row[0])
        g,k,method,criteria,proof=row
        r=source[g]
        require(k==GAMEPLAY[g]==r['归并编号'],'玩法重复计数或归并错误 '+g)
        require(r['原始要求']==criteria and r['原取证说明']==method+'。'+proof,'玩法复现表与来源口径不符 '+g)
        if k==g:
            require(ref[k]['分类']=='硬项' and ref[k]['预期结果']==criteria and ref[k]['建议取证']==r['原取证说明'],'玩法硬项变更 '+k)
        require(not ref[k]['评分下限与满分'],'玩法不得另行加分 '+g)

def required_fields(row,fields):
    for k in fields.split():require(row[k] not in ('','—','待验证'),str(row.get('记录号',row.get('缺陷号')))+' 缺 '+k)

def run(version,save=True):
    require(bool(version.strip()),'未提供版本号')
    core,expected=expected_ids()
    raw=read('条款映射');rules=read('有效要求')
    ids={a['来源编号']:a['归并编号'] for a in raw};ref={a['编号']:a for a in rules}
    require(len(raw)==len(ids) and set(ids)==expected,'来源缺项或重复 '+str(expected^set(ids)))
    require(len(ref)==len(rules)==522+sum(g==k for g,k in GAMEPLAY.items())+len(ADDED) and set(ids.values())==set(ref),'归并编号缺项、错挂或重复')
    check_gameplay(raw,ref)
    check_expansions(raw,ref)
    require(len({ids[i] for i in core})==346,'五组主清单归并数量改变，请复核')
    require(all(a['原始要求'] for a in raw),'原始要求不得为空')
    standard=(BASE.parent/'项目最高验收标准.md').read_text(encoding='utf-8-sig')
    appendix=standard.partition('## 归并后的逐项执行表')[2]
    written=[s for s in appendix.splitlines() if s.startswith('| ') and not s.startswith('| 验收编号 ')]
    intended=['| '+a['编号']+' | '+a['来源编号']+' | '+a['预期结果']+' |' for a in rules]
    require(sorted(written)==sorted(intended),'最高验收标准正文与有效要求表不一致')
    for k,a in ref.items():
        require(a['预期结果'] and a['建议取证'] and k in a['来源编号'].split(),'检查要求或取证不完整 '+k)
        require(sorted(a['来源编号'].split())==sorted(i for i,v in ids.items() if v==k),'反向映射不一致 '+k)
    defects=read('缺陷与返工',DEFECT);opened=set();seen=set()
    for d in defects:
        required_fields(d,'缺陷号 发现版本 关联编号 责任组 问题 影响 复现与原始证据 返工要求 状态')
        require(d['缺陷号'] not in seen and set(d['关联编号'].split())<=set(ids),'缺陷编号或对应条款错误 '+d['缺陷号']);seen.add(d['缺陷号'])
        if d['状态']=='复验关闭':required_fields(d,'修复版本 修改记录 回归范围 复验依据 复核人')
        else:opened.add(d['缺陷号'])
    latest={};history=set();log=read('核验记录',LOG)
    for item in log:
        key=item['编号'];state=item['状态'];tag=item['记录号'];build=item['版本']
        required_fields(item,'记录号 编号 版本 日期 负责人')
        require(key in ref and state in STATUS and tag not in history,tag+' 使用归并后编号、唯一记录号和合法状态');history.add(tag)
        cat=ref[key]['分类'];limit=ref[key]['评分下限与满分']
        if key in ADDED:
            require(not item['得分'],tag+' '+ref[key]['模块']+'硬项不能另行计分')
        if state!='待验证':
            required_fields(item,'测试环境 测试场景 前置条件 操作与测试方法 实际结果 证据文件')
        if item['证据文件']:
            for name in item['证据文件'].split('|'):
                path=(ROOT/name.strip()).resolve()
                require(path.is_file() and path.stat().st_size>0,tag+' 证据缺失 '+name)
        if limit and item['得分']:
            low,high=map(Decimal,limit.split('/'))
            value=Decimal(item['得分'])
            require(value.is_finite() and 0<=value<=high,tag+' 得分超出范围')
            if state=='通过':require(value>=low,tag+' 得分未达下限')
        if state=='不适用':
            required_fields(item,'不适用原因 复核人')
            require(key not in GAMEPLAY.values() and key not in ADDED,tag+' 玩法及扩展硬项不能豁免')
            require(cat not in ['总评','逐章评分','章节','性能','真人','否决','阶段'],tag+' 该类要求不能豁免')
        if state=='未通过':
            required_fields(item,'问题 缺陷号');require(item['缺陷号'] in seen,tag+' 缺陷未登记')
            if key in ADDED:
                require(any(d['缺陷号']==item['缺陷号'] and key in d['关联编号'].split() for d in defects),tag+' 缺陷关联编号不符')
        if state=='通过':
            required_fields(item,'复核人')
            if limit:required_fields(item,'得分')
            if item['缺陷号']:required_fields(item,'修复记录 复验依据')
        if build==version:latest[key]=item
    for key,row in ref.items():
        status=latest.get(key,{})
        row.update({f:status.get(f,'') for f in LOG if f!='编号'})
        row['状态']=row['状态'] or '待验证';row['版本']=version
        row['未结缺陷']=' '.join(d['缺陷号'] for d in defects if d['缺陷号'] in opened and key in [ids[i] for i in d['关联编号'].split()])
    for a in raw:
        unit=ref[a['归并编号']]
        a.update({k:unit[k] for k in ['预期结果','版本','状态','记录号','实际结果','证据文件','未结缺陷']})
    def pick(*cats):return [a for a in rules if a['分类'] in cats]
    scale=pick('总评')
    require(len(scale)==10 and len(pick('逐章评分'))==43,'评分项缺失')
    scores=[Decimal(a['得分']) for a in scale if a['得分'] and a['状态'] in ['通过','未通过']]
    total=sum(scores) if len(scores)==10 else None
    lines=['# 《她还在家》当前验收判定','',f'核验版本为 **{version}**。按本版追加记录的最后一次状态统计，不继承旧版通过项。', '',f'原始五组共 {len(core)} 个编号，归入 {len({ids[i] for i in core})} 个核查单元。加入专项、评分、阶段、否决、玩法、村庄、家宅、跑动与惊吓要求后，{len(raw)} 个来源编号映射为 {len(rules)} 个独立核查单元。每个单元只计一次，数量不折算为评分。','','| 分类 | 总数 | '+' | '.join(STATUS)+' |','|---|---:|---:|---:|---:|---:|']
    for cat in list(dict.fromkeys(a['分类'] for a in rules))+['合计']:
        group=rules if cat=='合计' else pick(cat);counts=Counter(a['状态'] for a in group)
        lines.append('| '+' | '.join(map(str,[cat,len(group)]+[counts[s] for s in STATUS]))+' |')
    lines.append('')
    for prefix,(module,count) in EXPANSIONS.items():
        by_status=Counter(ref[f'{prefix}{i:02}']['状态'] for i in range(1,count+1))
        lines.extend([f'[{module}]({module}.md) {count} 项已计入硬项。'+'，'.join(f'{s} {by_status[s]}' for s in STATUS)+'。',''])
    if version=='0.2.2':lines.append('[天亮版证据边界和复核索引](天亮版复核.md)')
    unresolved=[a['编号'] for a in rules if a['状态'] in ['未通过','待验证']]
    grade='待验证' if total is None else next(mark for floor,mark in [(96,'S'),(93,'A'),(90,'B'),(80,'C'),(0,'D')] if total>=floor)
    lines+=['',f'本次综合评级为 {grade}。逐章分数和体验原始评分均独立复核，不能加入总分。']
    verdict='暂不具备正式交付条件' if (unresolved or opened or total is None or total<93 or version=='未指定') else '材料可送独立终审，仍需核实证据、例外和最终授权'
    lines+=['',f'**{verdict}。** 综合得分'+(str(total)+'/100' if total is not None else '待验证')+f'。未关闭缺陷 {len(opened)} 个，含旧版待复核问题。未排除的否决项不能按零触发报告。','','[全部核查单元](验收台账.csv) · [按原编号回查](来源状态.csv) · [真人终审](真人终审.csv) · [评分](评分.csv) · [否决](否决.csv) · [缺陷与返工](缺陷与返工.csv) · [口径](../项目最高验收标准.md)','']
    if save:
        for name,rows in [('验收台账',rules),('来源状态',raw),('真人终审',pick('真人')),('评分',pick('总评','逐章评分')),('否决',pick('否决'))]:write(name,rows)
        (BASE/'当前判定.md').write_text('\n'.join(lines),encoding='utf8')
    print(lines[4],lines[-4]);return verdict

if __name__=='__main__':
    parser=argparse.ArgumentParser();parser.add_argument('--version',default=(BASE/'当前版本.txt').read_text(encoding='utf-8-sig').strip());parser.add_argument('--check',action='store_true')
    args=parser.parse_args();run(args.version,not args.check)
