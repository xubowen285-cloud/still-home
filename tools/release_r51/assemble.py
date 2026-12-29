"""Assemble only exact verified R51 source and provenance into an independent release project."""
import argparse, pathlib, json, hashlib, shutil, re
P=pathlib.Path
def sha(f):
 with f.open("rb") as h:return hashlib.file_digest(h,"sha256").hexdigest()
def safe(root,key):
 p=root/key
 if not p.resolve().is_relative_to(root.resolve()) or not p.is_file() or p.is_symlink():raise ValueError(key)
 return p
LICENSES="""LICENSE-StillHome-MIT.txt
THIRD_PARTY_R12.txt
remake6/font/LICENSE-Noto.txt
remake19/font/LICENSE-Noto.txt
remake19/ritual/ASSETS-original.md
remake19/ritual/manifest.json
remake19/ritual/README-ritual.md
remake19/ritual/source_proof.json
remake20/audio/create_pressure.py
remake20/font/LICENSE-Noto.txt
remake22/bedroom/BED_LICENSE_AND_PROVENANCE.json
remake22/create_presence_form.py
remake22/font/LICENSE-Noto.txt
remake22/presence_form_source.json
remake25/LICENSE-original-tree-MIT.txt
remake26/bedside_shoes/SHOES_PROVENANCE.json
remake27/closet_matte/PROVENANCE.json
remake28/font/LICENSE-Noto.txt
remake28/font/PROVENANCE.json
remake28/meal_actor/SOURCE_MANIFEST.json
remake28b/font/LICENSE-Noto.txt
remake28b/font/PROVENANCE.json
remake28b/SOURCE_MANIFEST.json
remake29/audio/PROVENANCE.json
remake29/closet/PROVENANCE.json
remake29/font/LICENSE-Noto.txt
remake29/font/PROVENANCE.json
remake30/crt/PROVENANCE.json
remake30/font/LICENSE-Noto.txt
remake30/font/PROVENANCE.json
remake30/SOURCE_MANIFEST.json
remake31c/font/LICENSE-Noto.txt
remake31c/font/PROVENANCE.json
remake33/audio/PROVENANCE.json
remake33/east_ground/PROVENANCE.json
remake33/font/LICENSE-Noto.txt
remake33/font/PROVENANCE.json
remake34/font/LICENSE-Noto.txt
remake34/font/PROVENANCE.json
remake35/audio/PROVENANCE.json
remake35/exterior/PROVENANCE.json
remake35/font/LICENSE-Noto.txt
remake35/font/PROVENANCE-final.json
remake35/gate/PROVENANCE.json
remake36/eave/PROVENANCE.json
remake36/village/PROVENANCE.json
remake37/audio/PROVENANCE.json
remake38/audio/PROVENANCE.json
remake39b/PROVENANCE.json
remake47/audio/PROVENANCE.json
remake47/font/LICENSE-Noto.txt
remake47/font/PROVENANCE.json
remake48/font/LICENSE-Noto.txt
remake48/font/PROVENANCE.json""".splitlines()
a=argparse.ArgumentParser();a.add_argument('--source',type=P,required=True);a.add_argument('--closure',type=P,required=True);a.add_argument('--manifest',type=P,required=True);a.add_argument('--release',type=P,required=True);args=a.parse_args()
s=args.source.resolve(strict=True);r=args.release.resolve(strict=True);out=r/'game-r51'
assert sha(args.closure)=='319d61d96d09bd156af3e841a9bb6410c23137920c7c6ecc5f6c85e34defee05'
assert sha(args.manifest)=='e69c5814a35c98e37784a905dfa50c6d5216f1f3b97775ae83503d3f973998aa'
c=json.loads(args.closure.read_text(encoding='utf8'));m=json.loads(args.manifest.read_text(encoding='utf8'))
resources={**c['base_required'],**c['importer_derived_exact_source_bytes'],**m['new_source']}
assert len(resources)==435 and len(LICENSES)==54 and not set(LICENSES)&set(resources)
assert not c['actual_missing_or_mismatch_required'] and not c['native_unchecked_binary_res']
for k,row in resources.items():
 p=safe(s,k);assert p.stat().st_size==row['bytes'] and sha(p)==row['sha256'],k
 assert p.stat().st_size<100*1024*1024
for k in LICENSES:safe(s,k)
def copy(k,row=None):
 p=safe(s,k);q=out/k;q.parent.mkdir(parents=True,exist_ok=True)
 if q.exists():
  digest=sha(q);assert digest==sha(p) and (not row or digest==row['sha256']),k
  return {'bytes':q.stat().st_size,'sha256':digest}
 shutil.copyfile(p,q)
 digest=sha(q)
 if row:assert digest==row['sha256']
 else:assert digest==sha(p)
 return {'bytes':q.stat().st_size,'sha256':digest}
proof={k:copy(k,row) for k,row in resources.items()}
notices={k:copy(k) for k in LICENSES}
# Retain actual importer configuration as source metadata (never .godot cache).
# Source-side metadata is tracked but Godot may regenerate platform cache paths.
metadata={}
for k in resources:
 for suffix in ('.import','.uid'):
  key=k+suffix;p=s/key
  if not p.is_file():continue
  text=p.read_text(encoding='utf-8-sig')
  if suffix=='.import':
   assert 'source_file="res://'+k+'"' in text,key
   assert not re.search(r'((?<![A-Za-z0-9_])[A-Za-z]:[\\/]|/workspace/|/home/agent/)',text),key
  else:assert re.fullmatch(r'\s*uid://[a-z0-9]+\s*',text),key
  metadata[key]=copy(key)
conf=s/'project.godot'
assert sha(conf)=='7c6e72c0c6da170235cc28ef7d8a4bc5347697a35dd63b71f35a4a65b1ba855b'
text=conf.read_text(encoding='utf8').replace('run/main_scene="res://remake12/slice.tscn"','run/main_scene="res://remake51/slice.tscn"').replace('config/custom_user_dir_name="StillHome/R12"','config/custom_user_dir_name="StillHome/R51"')
assert 'res://remake51/slice.tscn' in text and 'StillHome/R51' in text
(out/'project.godot').write_text(text,encoding='utf8',newline='\n')
config={'bytes':(out/'project.godot').stat().st_size,'sha256':sha(out/'project.godot')}
manifest={'schema':1,'scope':'Still Home project-only collaborative R51 candidate; independent runnable source, no QA data or Godot caches','base_commit':'759324e6b6ff71e88332e3630655dec57a0aa446','entry':'res://remake51/slice.tscn','engine':'4.5.1.stable.official.f62fdbde1','source_contract_sha256':sha(args.closure),'original_delta_manifest_sha256':sha(args.manifest),'project_config':config,'resources':proof,'license_provenance':notices,'source_import_metadata':metadata}
(r/'RELEASE-MANIFEST.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n',encoding='utf8')
print(json.dumps({'raw':len(proof),'licenses':len(notices),'metadata':len(metadata),'bytes':sum(x['bytes']for group in (proof,notices,metadata)for x in group.values()),'max_raw':max(x['bytes']for x in proof.values()),'config':config,'manifest_sha256':sha(r/'RELEASE-MANIFEST.json')}))

