from pathlib import Path
import shutil, json
root = Path(__file__).resolve().parents[1]
src, dest = root/'audio/godot', root/'game/mix'
(dest/'generated').mkdir(parents=True, exist_ok=True)
for script in ['home_audio.gd','chapter_one.gd']:
    shutil.copy2(src/script,dest/script)
manifest = json.loads((src/'generated/manifest.json').read_text(encoding='utf-8-sig'))
keys = 'wind fire dog insect wood_tick step_cement step_path step_wood step_soil gate chop incense bowl pump window tape radio_key coffin tv sleeve'.split()
manifest['clips'] = {k:manifest['clips'][k] for k in keys}
for names in manifest['clips'].values():
    for name in names:
        shutil.copy2(src/'generated'/name,dest/'generated'/name)
(dest/'generated/manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2),encoding='utf8')
shutil.copy2(src/'generated/wood_tick_01.wav',root/'game/audio/wood_tick_01.wav')
print(len(keys),sum(map(len,manifest['clips'].values())))
