"""Read Godot's opt-in trace. Raw rows stay untouched. Fixed-step runs never receive FPS results."""
import argparse
import csv
import json
import math
from collections import Counter
from pathlib import Path


def rates(samples):
    slow = sorted(samples, reverse=True)
    n = len(slow)
    if n < 1 or slow[-1] <= 0:
        raise ValueError('invalid intervals')
    def mean_fps(count):
        return 1_000_000 * count / sum(slow[:count])
    return dict(fps=mean_fps(n), low1=mean_fps(math.ceil(n * .01)),
                low01=mean_fps(math.ceil(n * .001)), worst_ms=slow[0] / 1000,
                over_100_ms=sum(x > 100_000 for x in slow))


def inspect(source):
    by_chapter, presets, sizes, modes = Counter(), Counter(), Counter(), Counter()
    prev, excluded, readings, crosses = None, [], [], []
    valid, previous, start, vram, audio, raw, seq = [], None, None, [], [], 0, []
    with source.open(encoding='utf-8-sig', newline='') as stream:
        header = csv.reader(stream)
        info = dict(zip(next(header), next(header)))
        for data in csv.DictReader(stream):
            if None in data or None in data.values():
                raise ValueError('truncated or malformed trace')
            if int(data['frame']) != raw:
                raise ValueError('nonconsecutive frame index')
            raw += 1
            t, dt = int(data['us']), int(data['interval_us'])
            if previous is not None and (dt <= 0 or t - previous != dt):
                raise ValueError('clock mismatch')
            mode, chapter = data['mode'], int(data['chapter'])
            status = 'game' if mode=='play' else mode
            if data['focus']!='1':status='focus_out'
            modes[status]+=1
            if status!=prev:
                if start is not None:excluded.append([start, t, prev])
                start = t if status!='game' else None
            if status=='game':
                if not seq or seq[-1]!=chapter:seq.append(chapter)
                if prev=='game':
                    valid.append(dt)
                    by_chapter[chapter]+=1
                    if data['cross']=='1':crosses.append(dt)
                sizes[tuple(data[k] for k in ('out_w','out_h','inner_w','inner_h','scale'))]+=1
                presets[data['preset']]+=1
                vram.append(int(data['vram_bytes']))
                audio.append(int(data['active_voices']))
                if not readings or t-readings[-1][0]>=1_000_000:
                    readings.append([t,chapter,vram[-1],audio[-1]])
            previous,prev=t,status
    if start is not None:excluded.append([start, previous, prev])
    result = dict(meta=info, frames=raw, modes=modes, chapters=seq, intervals_by_chapter=by_chapter,
                  intervals=len(valid), transitions_included=len(crosses), excluded_us=excluded,
                  presets=presets, sizes={'/'.join(k):v for k,v in sizes.items()},
                  native1080=set(sizes)=={('1920','1080','1920','1080','1.0000')},
                  peak_vram_bytes=max(vram, default=None), peak_voices=max(audio, default=None),
                  sample_us_chapter_vram_voices=readings, formal_approval=False)
    if info.get('declared_clock')=='wall' and valid:
        result['diagnostic_only']=rates(valid)
    else:result['no_fps_reason']='固定步长、时钟未声明或无连续游玩帧，禁止计算正式成绩。'
    return result


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('trace',type=Path)
    parser.add_argument('--json',type=Path)
    args=parser.parse_args()
    result=inspect(args.trace)
    if args.json:args.json.write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf-8')
    result.pop('sample_us_chapter_vram_voices')
    print(json.dumps(result,ensure_ascii=False))
