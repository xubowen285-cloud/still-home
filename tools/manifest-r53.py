#!/usr/bin/env python3
"""Small incremental manifest for Still Home R53 candidate; no QA/cache/save.
Reuses the exact audited R51 closure. Final --verify-all independently reads all
source/provenance/metadata hashes once; fast stage only rehashes changed files.
"""
import argparse, hashlib, json, pathlib, subprocess, re
ROOT=pathlib.Path(__file__).resolve().parents[1]
GAME=ROOT/'game-r51'; BASE='0560cc3baeae3f759e67bc0a9e7c11aab11371a0'
p=argparse.ArgumentParser();p.add_argument('--verify-all',action='store_true');args=p.parse_args()
def sig(path):
 h=hashlib.sha256()
 with path.open('rb') as f:
  for chunk in iter(lambda:f.read(1<<20),b''):h.update(chunk)
 return {'bytes':path.stat().st_size,'sha256':h.hexdigest()}
def git(*argv):return subprocess.check_output(['git','-C',str(ROOT),*argv]).decode('utf-8',errors='strict')
base=ROOT/'RELEASE-MANIFEST.json'; old=json.loads(base.read_text(encoding='utf-8-sig')); doc=json.loads(json.dumps(old)); doc['scope']='Still Home project-only collaborative R53 first-night candidate; independent portable profile, no QA/cache/save/runtime';doc['base_commit']=BASE;doc['entry']='res://remake53/slice.tscn';doc['project_config']=sig(GAME/'project.godot')
changed=set(git('-c','core.quotepath=false','diff','--name-only',BASE,'--','game-r51').splitlines());changed.update(git('-c','core.quotepath=false','ls-files','--others','--exclude-standard','--','game-r51/remake52','game-r51/remake53').splitlines())
for path in sorted(changed):
 rel=path.removeprefix('game-r51/'); f=GAME/rel
 if rel=='project.godot':continue
 if not f.is_file():raise SystemExit('R53 may not silently remove audited source '+rel)
 if f.is_symlink() or GAME.resolve() not in f.resolve().parents:raise SystemExit('invalid external/symlink source '+rel)
 if rel in doc['resources']:group='resources'
 elif rel in doc['license_provenance']:group='license_provenance'
 elif rel in doc['source_import_metadata']:group='source_import_metadata'
 elif rel.startswith(('remake52/','remake53/')) and f.suffix in ('.gd','.tscn','.md'):group='resources'
 elif rel.startswith(('remake52/','remake53/')) and f.suffix in ('.uid','.import'):group='source_import_metadata'
 else:raise SystemExit('New source not on R53 production allowlist '+rel)
 if f.stat().st_size>=100*2**20:raise SystemExit('GitHub per-file limit: '+rel)
 doc[group][rel]=sig(f)
all_names=set(doc['resources'])|set(doc['license_provenance'])|set(doc['source_import_metadata'])
# Direct literal resource paths from changed production scripts must resolve to
# the audited closure. Variable-based paths retain original already-audited
# imports; static check deliberately does not pretend to resolve all dynamic paths.
for path in sorted(changed):
 f=ROOT/path
 if f.suffix!='.gd':continue
 for rel in re.findall(r'res://([^\"\'\s]+\.(?:gd|tscn|gltf|glb|png|jpg|hdr|ogg|wav|otf|json|tres|bin))',f.read_text(encoding='utf-8-sig')):
  if rel not in all_names and rel!='project.godot':raise SystemExit('missing literal resource closure: '+rel)
for group in ['resources','license_provenance','source_import_metadata']:
 doc[group]=dict(sorted(doc[group].items()))
 if args.verify_all:
  for rel,expected in doc[group].items():
   if sig(GAME/rel)!=expected:raise SystemExit('exact source mismatch '+rel)
contract=json.dumps({k:doc[k] for k in ['entry','project_config','resources','license_provenance','source_import_metadata']},sort_keys=True,separators=(',',':')).encode();doc['source_contract_sha256']=hashlib.sha256(contract).hexdigest();doc['original_delta_manifest_sha256']=sig(base)['sha256']
out=ROOT/'RELEASE-MANIFEST-R53.json';out.write_text(json.dumps(doc,ensure_ascii=False,indent=2)+'\n',encoding='utf-8');print(json.dumps({'source_resources':len(doc['resources']),'source_metadata':len(doc['source_import_metadata']),'license_provenance':len(doc['license_provenance']),'source_bytes':sum(x['bytes'] for x in doc['resources'].values()),'changed':len(changed),'manifest_sha':sig(out)['sha256'],'full_rehash':args.verify_all},ensure_ascii=False))
