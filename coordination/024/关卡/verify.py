"""Apply only in an isolated copy. Use existing imports and private user://."""
import hashlib, os, shutil, subprocess, sys, tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
SRC = ROOT/'game'
GODOT = Path(sys.argv[1]).resolve() if len(sys.argv)>1 else Path.home()/'.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe'

def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()

def run(stage):
    project=stage/'game'
    shutil.copytree(SRC,project,ignore=shutil.ignore_patterns('.godot','*.tmp'))
    shutil.copytree(SRC/'.godot/imported',project/'.godot/imported')
    for file in ('global_script_class_cache.cfg','uid_cache.bin'):
        if (SRC/'.godot'/file).exists(): shutil.copy2(SRC/'.godot'/file,project/'.godot'/file)
    originals={name:sha(project/name) for name in ('main.gd','village.gd','station_detail.gd','repair.gd','hud.gd','collision.gd','stalk_map.gd','night_book.gd')}
    cfg=project/'project.godot'
    text=cfg.read_text(encoding='utf8')
    new='\n'.join('config/custom_user_dir_name="StillHome_Ticket24_'+stage.name+'"' if line.startswith('config/custom_user_dir_name=') else line for line in text.splitlines())
    assert 'StillHome_Ticket24_' in new
    cfg.write_text(new+'\n',encoding='utf8')
    shutil.copy2(HERE/'test_bus_ticket.gd',project)
    if 'bus_ticket.build(self)' not in (project/'village.gd').read_text(encoding='utf8'):
        shutil.copy2(HERE/'bus_ticket.gd',project)
        subprocess.run(['git','apply','--no-index','--whitespace=nowarn','--directory='+stage.relative_to(ROOT).as_posix(),str(HERE/'host.patch.txt')],cwd=ROOT,check=True)
    else:
        originals['bus_ticket.gd']=sha(project/'bus_ticket.gd')
    env=dict(os.environ,APPDATA=str(stage/'user'),LOCALAPPDATA=str(stage/'local'))
    for key in ('APPDATA','LOCALAPPDATA'):Path(env[key]).mkdir()
    args=[str(GODOT),'--headless','--verbose','--quit-after','160','--path',str(project),'--log-file',str(stage/'engine.log'),'--script','res://test_bus_ticket.gd']
    p=subprocess.run(args,env=env,cwd=project,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=120)
    data=p.stdout.decode('utf8',errors='replace').replace('\r','')
    (HERE/'test.log').write_text(data,encoding='utf8')
    print('\n'.join(l for l in data.splitlines() if any(s in l for s in ('Godot Engine','RESULT','FAIL','ERROR','ROUTE','WARNING','at: ')))[:1800])
    if p.returncode or any(s in data for s in ('FAIL','ERROR','WARNING')) or 'RESULT checks=' not in data or 'failed=0' not in data:
        raise SystemExit('Test failed. See test.log')
    hashes=[sha(HERE/f)+'  '+(HERE/f).relative_to(ROOT).as_posix() for f in ('bus_ticket.gd','host.patch.txt','test_bus_ticket.gd','verify.py','test.log')]
    for name,original in originals.items():
        hashes.append(original+'  game/'+name)
        if sha(SRC/name)!=original:print('Source since edited:',name)
    (HERE/'evidence.sha256').write_text('\n'.join(hashes)+'\n',encoding='utf8')

if __name__=='__main__':
    with tempfile.TemporaryDirectory(dir=HERE,prefix='probe_') as folder:run(Path(folder))
