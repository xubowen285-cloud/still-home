"""Read-only review of the eight existing engine images. Prints evidence, creates no images."""
from pathlib import Path
from hashlib import sha256
import csv
from PIL import Image

root = Path(__file__).resolve().parents[2]

def q(hist, percentile):
    cutoff = sum(hist) * percentile / 100
    running = 0
    for value, count in enumerate(hist):
        running += count
        if running >= cutoff:
            return value

for name in ('lane', 'door', 'yard', 'west', 'altar', 'knife', 'soup', 'face'):
    p = root / 'qa' / '老宅' / f'b_{name}_s.jpg'
    with Image.open(p) as im:
        hist = im.convert('L').histogram()
        count = sum(hist)
        print(f'| {name} | {im.width} × {im.height} | {q(hist,1)} | {q(hist,50)} | {q(hist,95)} | {100*sum(hist[:5])/count:.3f}% | {100*sum(hist[250:])/count:.3f}% | {sha256(p.read_bytes()).hexdigest()[:12]} |')

report = Path(__file__).with_name('复核.md')
if report.is_file():
    with open(root/'qa'/'验收'/'来源状态.csv', encoding='utf-8-sig') as f:
        ids = {r['来源编号']:r['归并编号'] for r in csv.DictReader(f) if r['来源编号'].startswith('L0')}
    rows = [list(map(str.strip,line.strip('|').split('|'))) for line in report.read_text(encoding='utf-8-sig').splitlines() if line.startswith('| L0')]
    assert list(ids)==[r[0] for r in rows] and len(rows)==80
    assert all(len(r)==5 and r[1]==ids[r[0]] and r[3] in ('通过','未通过','待验证') and r[4] for r in rows)
    print('来源映射逐项一致，共',len(rows),'项。')
