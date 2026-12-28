from faster_whisper import WhisperModel
from pathlib import Path
import json
base=Path(__file__).resolve().parents[1]
model=WhisperModel('base',device='cpu',compute_type='int8',local_files_only=True,cpu_threads=5)
notes={}
for f in sorted((base/'masters'/'takes').glob('vo*.wav')):
 parts,_=model.transcribe(str(f),language='zh',beam_size=5,condition_on_previous_text=False,temperature=0)
 notes[f.stem]=''.join(p.text for p in parts);print(f.stem,notes[f.stem],flush=True)
(base/'qa'/'check_lines.json').write_text(json.dumps(notes,indent=2,ensure_ascii=False),encoding='utf8')
