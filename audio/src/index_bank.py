from pathlib import Path
import json
root=Path(__file__).resolve().parents[1]
bank={}
for f in sorted((root/'masters').glob('*/*.wav')):
    bank.setdefault(f.stem.rsplit('_',1)[0],[]).append(f.relative_to(root).as_posix())
(root/'bank.json').write_text(json.dumps(bank,indent=2),encoding='utf8')
print(len(bank),sum(map(len,bank.values())))
