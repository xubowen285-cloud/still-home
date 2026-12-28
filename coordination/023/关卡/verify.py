"""Run the actual patched chapter in a disposable game tree, with private user://."""
from pathlib import Path
import os, shutil, subprocess, sys, tempfile, hashlib

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
GODOT = Path(sys.argv[1]) if len(sys.argv)>1 else Path.home()/'.cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe'

def sha(file):
    return hashlib.sha256(file.read_bytes()).hexdigest()

def run(stage):
    proj = stage/'game'
    src = ROOT/'game'
    # Copy the import outputs too. No editor, links, --import or --path game.
    shutil.copytree(src, proj, ignore=shutil.ignore_patterns('.godot', '*.tmp'))
    shutil.copytree(src/'.godot/imported', proj/'.godot/imported')
    for name in ('uid_cache.bin', 'global_script_class_cache.cfg'):
        if (src/'.godot'/name).is_file(): shutil.copy2(src/'.godot'/name,proj/'.godot'/name)
    cfg=proj/'project.godot'
    cfg.write_text('\n'.join('config/custom_user_dir_name="StillHome_Tape23_'+stage.name+'"' if line.startswith('config/custom_user_dir_name=') else line for line in cfg.read_text(encoding='utf-8').splitlines())+'\n', encoding='utf-8')
    suites = ['test_tape']
    if (proj/'house_memory.gd').is_file() and 'memory_chain' in (proj/'main.gd').read_text(encoding='utf-8'):
        suites.append('test_memory')
    for suite in suites: shutil.copy2(HERE/(suite+'.gd'), proj)
    before = sha(proj/'tape.gd')
    if 'puzzle.tick(dt)' not in (proj/'tape.gd').read_text(encoding='utf-8'):
        shutil.copy2(HERE/'tape_puzzle.gd',proj)
        subprocess.run(['git','apply','--no-index','--whitespace=nowarn','--directory='+stage.relative_to(ROOT).as_posix(),str(HERE/'host.patch.txt')],cwd=ROOT,check=True)
        assert before!=sha(proj/'tape.gd') and before==sha(src/'tape.gd')
    else:
        print('Using merged host and module')
        if sha(proj/'tape_puzzle.gd')!=sha(HERE/'tape_puzzle.gd'):
            print('Testing the integrator’s revised game/tape_puzzle.gd')
    env=dict(os.environ, APPDATA=str(stage/'user'), LOCALAPPDATA=str(stage/'local'))
    for key in ('APPDATA','LOCALAPPDATA'): Path(env[key]).mkdir()
    failures = []
    for suite in suites:
        args=[str(GODOT),'--headless','--quit-after','100','--path',str(proj),'--log-file',str(stage/'engine.log'),'--script',f'res://{suite}.gd']
        p=subprocess.run(args,env=env,cwd=proj,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=120)
        data=p.stdout.decode('utf-8',errors='replace').replace('\r','')
        logfile = 'test.log' if suite=='test_tape' else 'memory.log'
        (HERE/logfile).write_text(data,encoding='utf-8')
        print(suite,'\n'.join(l for l in data.splitlines() if any(s in l for s in ('Godot Engine','RESULT','FAIL','ERROR','PASS','WARNING','at: ')))[:2000])
        if p.returncode or any(s in data for s in ('FAIL','ERROR','WARNING')) or 'RESULT checks=' not in data or 'failed=0' not in data:
            failures.append(logfile)
    if failures: raise SystemExit('Test failed. See '+', '.join(failures))
    evidence=[HERE/f for f in ('tape_puzzle.gd','host.patch.txt','test_tape.gd','verify.py','test.log')]+[src/f for f in ('tape.gd','tape_film.gd','child_actor.gd','main.gd','collision.gd','stalk_map.gd','grandma.gd','stalk_pose.gd')]
    if 'test_memory' in suites:
        evidence += [HERE/'test_memory.gd',HERE/'memory.log',src/'house_memory.gd',src/'secret_call.gd',src/'sleep.gd',src/'supper.gd']
    if (src/'tape_puzzle.gd').exists(): evidence.append(src/'tape_puzzle.gd')
    for f in evidence:
        if f.parent==src and f.name!='tape.gd': assert sha(f)==sha(proj/f.name), 'Source changed while running: '+f.name
    assert before==sha(src/'tape.gd')
    (HERE/'evidence.sha256').write_text(''.join(sha(f)+'  '+f.relative_to(ROOT).as_posix()+'\n' for f in evidence),encoding='utf-8')

if __name__=='__main__':
    with tempfile.TemporaryDirectory(dir=HERE,prefix='verify_') as temp:
        run(Path(temp))
