"""Verify real runs, trace parity and local files. No simulation of player opinions."""
from pathlib import Path
import json, csv, re, hashlib, subprocess as sp
P=Path(__file__).resolve().parent; D=P/'results'
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def read(case):return json.loads((D/(case+'.json')).read_text(encoding='utf8'))
def subset(case,kind):return [v for v in data[case]['events'] if v['kind']==kind]
manifest=read('inputs-lookback');data={};records=[]
assert manifest['bank']==81 and set(manifest['runs'])=={'logic-12','logic-60','detour-30','baseline','visual','lookback'}
for name in ['wake_escape.gd','宿主接入.patch','tests/test_wake.gd']:
    assert sha(P.parent/name)==manifest['source'][name],name
for case in manifest['runs']:
    raw=read(case);data[case]=raw
    log=(D/(case+'.log')).read_text(encoding='utf8')
    assert f"PASS {case} checks={raw['checks']}" in log and not re.search(r'^(ERROR|SCRIPT ERROR|FAIL)',log,re.M)
    assert all(v['slot']>=0 for v in subset(case,'sound'))
    if case in ('baseline','visual','lookback'):
        video=D/(case+'.mp4')
        streams=json.loads(sp.check_output(['ffprobe','-v','error','-show_streams','-of','json',str(video)]))['streams']
        v,a=streams
        assert v['codec_name']=='h264' and v['r_frame_rate']=='20/1' and a['channels']==2 and abs(float(v['duration'])-float(a['duration']))<.12
        report=(D/(case+'_decode.log')).read_text(encoding='utf8')
        peak=float(re.search(r'max_volume: ([0-9.-]+) dB',report)[1]);assert -65<peak<=0
        print(case, v['width'],v['height'],v['duration'],a['sample_rate'],peak,'warnings',log.count('WARNING:'))
        actions={r['action']:r['seconds'] for r in raw['actions']}
        print(actions)
        for action in raw['actions']:
            records.append([case,action['seconds'],'check / '+action['action'],'',action['at'],'',action['step']])
        for row in raw['events']:
            if row['kind'] not in ['phase','sound','WAK023','exposed','withheld','reply_contact','meal_contact','sight','step']:continue
            t=round(actions['scar']+row['t'],3)
            detail=row.get('clip',row.get('tip',row.get('clear',row.get('heard',''))))
            records.append([case,t,row['kind'],row['phase'],row['feet'],row.get('at',''),detail])
        print('branch',[(r[1],r[2]) for r in records if r[0]==case and r[2] in ['WAK023','withheld','reply_contact']])
        if case!='baseline':assert 'CHAPTER 4 ' in log
assert all(data[c]['actions'][:2]==data['baseline']['actions'][:2] for c in ['visual','lookback'])
assert data['visual']['actions'][:5]==data['lookback']['actions'][:5]
assert len(subset('visual','reply_contact'))==2 and not subset('visual','withheld')
assert len(subset('lookback','withheld'))==1 and not subset('lookback','reply_contact')
assert len(subset('visual','WAK023'))==len(subset('lookback','WAK023'))==1
assert [(s['t'],s['feet']) for s in subset('visual','step')]==[(s['t'],s['feet']) for s in subset('lookback','step')]
for c in ['logic-60','logic-12']:
    assert len(subset(c,'withheld'))==1 and len(subset(c,'reply_contact'))==2
    assert len([e for e in subset(c,'phase') if e['phase']=='caught'])==2
assert any(r['blocked'] and not r['heard'] and r['phase']=='watch' for r in subset('detour-30','step'))
with (D/'时间点.csv').open('w',encoding='utf-8-sig',newline='') as f:
    w=csv.writer(f);w.writerow(['录像','相对秒','动作或信号','阶段','脚底坐标','声源坐标','片段名或读数']);w.writerows(sorted(records,key=lambda r:(r[0],r[1])))
with (D/'证据摘要.csv').open('w',encoding='utf-8-sig',newline='') as f:
    w=csv.writer(f);w.writerow(['文件','字节','SHA256'])
    for p in sorted(D.rglob('*')):
        if p.is_file() and p.name!='证据摘要.csv':w.writerow([p.relative_to(D).as_posix(),p.stat().st_size,sha(p)])
print('OK',len(records),'rows',sum(r['checks'] for r in data.values()),'assertions',manifest['live_drift'])

