from faster_whisper import WhisperModel
from pathlib import Path
import json
base=Path(__file__).resolve().parents[1]
model=WhisperModel('base',device='cpu',compute_type='int8',local_files_only=True,cpu_threads=4)
notes={}
for f in (base/'raw').glob('*.wav'):
 if f.name.startswith(('music-16s','music-13s')):continue
 parts,_=model.transcribe(str(f),language='zh',word_timestamps=True,beam_size=5,condition_on_previous_text=False)
 notes[f.stem]=[ [round(w.start,2),round(w.end,2),w.word] for p in parts for w in p.words ]
 print(f.name,''.join(w[-1] for w in notes[f.stem]))
(base/'qa'/'asr.json').write_text(json.dumps(notes,ensure_ascii=False),encoding='utf8')
