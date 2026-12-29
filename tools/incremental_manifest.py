#!/usr/bin/env python3
"""Incremental release closure from an immutable, previously verified Git manifest.
Default is a candidate audit only. Missing source sidecars are explicit; strict
release refuses them. No checkout, import, staging, save access or asset writes.
"""
import argparse, hashlib, json, pathlib, re, subprocess, sys
P=pathlib.Path
GROUPS=("resources","license_provenance","source_import_metadata")
TEXT={".gd",".tscn",".tres",".gdshader"}
RAW={".gltf",".glb",".png",".jpg",".jpeg",".hdr",".exr",".ogg",".wav",".otf",".ttf",".json",".bin",".res",".scn"}
IMPORTABLE=RAW-{".json",".bin",".res",".scn"}
BLOCK={"qa","userdata","cache","runtime","logs","tmp","captures","backup"}
def sha(data):return hashlib.sha256(data).hexdigest()
def js(x):return json.dumps(x,sort_keys=True,separators=(",",":")).encode()
def emit(p,d):
 with p.open("x",encoding="utf8",newline="\n") as f:json.dump(d,f,ensure_ascii=False,indent=2);f.write("\n")
def safe_rel(rel):
 p=P(rel)
 if not rel or "\\" in rel or ":" in rel or rel.startswith("/") or p.is_absolute() or any(x in (".","..","") or x.startswith(".") or x.lower() in BLOCK or x.lower().startswith(("qa-","qa_","test-","test_","portable-")) for x in rel.split("/")) or p.suffix.lower() in {".cfg",".exe",".zip",".log",".tmp",".pyc",".mp4",".pck",".key"}:raise ValueError("forbidden input "+rel)
 return rel
def exact_file(game,rel):
 safe_rel(rel);p=game/rel
 if not p.is_file() or p.is_symlink() or p.resolve().is_relative_to(game.resolve()) is False:raise ValueError("missing/nonlocal "+rel)
 for base in p.parents:
  if base==game.parent:break
  if base.is_symlink() or (hasattr(base,"is_junction") and base.is_junction()):raise ValueError("symlink/junction "+rel)
 return p
def sig(p):
 h=hashlib.sha256()
 with p.open("rb") as f:
  for b in iter(lambda:f.read(1<<20),b""):h.update(b)
 return {"bytes":p.stat().st_size,"sha256":h.hexdigest()}
def contract(d):return sha(js({k:d[k] for k in ["entry","project_config",*GROUPS]}))
def git(root,*args):return subprocess.check_output(["git","-C",str(root),*args])
def paths(root,*args):return set(x.decode("utf8") for x in git(root,*args).split(b"\0") if x)
def classify(rel,prefix,old,policy):
 if rel in old["license_provenance"]:raise ValueError("immutable prior license changed "+rel)
 if rel in old["resources"]:
  if rel not in policy["allowed_prior_changes"]:raise ValueError("unapproved prior source delta "+rel)
  return "resources"
 if rel in old["source_import_metadata"]:
  if rel not in policy["allowed_prior_changes"]:raise ValueError("unapproved prior metadata delta "+rel)
  return "source_import_metadata"
 if not rel.startswith(prefix+"/"):raise ValueError("new outside version namespace "+rel)
 suffix=P(rel).suffix.lower()
 if suffix in {".uid",".import"}:return "source_import_metadata"
 if rel in set(policy.get("new_license_files",[])) and suffix in {".md",".txt",".json"}:return "license_provenance"
 if suffix in TEXT or suffix==".md":return "resources"
 if rel in policy.get("new_asset_licenses",{}) and suffix in RAW:return "resources"
 raise ValueError("new source not on allowlist "+rel)
LIT=re.compile(r'res://([^"\'\s<>]+?\.(?:gdshader|gd|tscn|tres|gltf|glb|png|jpe?g|hdr|exr|ogg|wav|otf|ttf|json|bin|res|scn))(?=["\'\s<>,;)]|$)',re.I)
def check_refs(text,known,policy,rel):
 names=set()
 for raw in LIT.findall(text):
  safe_rel(raw)
  if raw not in known:raise ValueError("unclosed literal "+rel+" -> "+raw)
  names.add(raw)
 # Resource URI prefixes must be declared explicitly, including all dynamic
 # resolved target names. Existing inherited scripts retain signed base scope.
 for m in re.finditer(r'["\']res://([^"\'\r\n]+)["\']',text):
  raw=m.group(1)
  if raw in known or raw=="project.godot":continue
  if raw not in policy.get("dynamic_prefixes",{}):raise ValueError("unreviewed dynamic URI "+rel+" -> "+raw)
  for dep in policy["dynamic_prefixes"][raw]:
   if dep not in known or not dep.startswith(raw):raise ValueError("unclosed dynamic URI "+raw+" -> "+dep)
   names.add(dep)
 return names
def build(root,game,base,manifest,version,policy,out,verify,strict):
 prefix="remake"+version.removeprefix("R").lower()
 raw=git(root,"show",base+":"+manifest)
 old=json.loads(raw)
 if old["schema"]!=1 or old["source_contract_sha256"]!=contract(old):raise ValueError("bad signed base contract")
 actual_base=git(root,"rev-parse",base).decode().strip()
 if git(root,"merge-base","--is-ancestor",actual_base,"HEAD")!="".encode():raise ValueError("bad ancestry")
 doc=json.loads(raw)
 known_old=set().union(*(set(old[g]) for g in GROUPS))
 if len(known_old)!=sum(len(old[g]) for g in GROUPS):raise ValueError("duplicate base paths")
 relgame=game.relative_to(root).as_posix()
 changed=paths(root,"diff","--name-only","-z",actual_base,"--",relgame)
 changed|=paths(root,"ls-files","--others","--exclude-standard","-z","--",relgame)
 changed={x.removeprefix(relgame+"/") for x in changed}
 current_project=exact_file(game,"project.godot");project_sig=sig(current_project);project_transition=False
 if project_sig!=old["project_config"]:
  old_bytes=git(root,"show",actual_base+":"+relgame+"/project.godot")
  if {"bytes":len(old_bytes),"sha256":sha(old_bytes)}!=old["project_config"]:raise ValueError("signed base project config mismatch")
  old_entry=old["entry"];match=re.fullmatch(r"res://remake([0-9]+[a-z]*)/slice.tscn",old_entry)
  if not match:raise ValueError("unsupported exact old project entry")
  pairs=[(f'run/main_scene="{old_entry}"'.encode(),f'run/main_scene="res://{prefix}/slice.tscn"'.encode()),(f'config/custom_user_dir_name="StillHome/R{match.group(1)}"'.encode(),f'config/custom_user_dir_name="StillHome/{version}"'.encode())]
  exact=old_bytes
  for before,after in pairs:
   if exact.count(before)!=1:raise ValueError("project transition expected exactly one old entry/profile")
   exact=exact.replace(before,after,1)
  if current_project.read_bytes()!=exact:raise ValueError("project config changed outside exact entry and portable profile")
  doc["project_config"]=project_sig;project_transition=True
 changed.discard("project.godot")
 delta=[]
 for rel in sorted(changed):
  p=exact_file(game,rel)
  group=classify(rel,prefix,old,policy);row=sig(p)
  if row["bytes"]>=100*2**20:raise ValueError("GitHub per-file limit "+rel)
  prior=doc[group].get(rel)
  doc[group][rel]=row
  if prior!=row:delta.append({"path":rel,"group":group,"before":prior,"after":row})
 known=set().union(*(set(doc[g]) for g in GROUPS))
 for g in GROUPS:
  for rel in doc[g]:safe_rel(rel)
  doc[g]=dict(sorted(doc[g].items()))
 for rel,license_path in policy.get("new_asset_licenses",{}).items():
  if rel not in doc["resources"] or license_path not in doc["license_provenance"]:raise ValueError("new asset missing license "+rel)
 # Explicit dynamic closure targets must themselves exist and be signed.
 refs={}
 for item in delta:
  rel=item["path"]
  if P(rel).suffix.lower() in TEXT:
   refs[rel]=sorted(check_refs(exact_file(game,rel).read_text(encoding="utf-8-sig"),known,policy,rel))
  if P(rel).suffix.lower()==".gltf":
   gltf=json.loads(exact_file(game,rel).read_text(encoding="utf8"))
   from urllib.parse import unquote
   for obj in gltf.get("images",[])+gltf.get("buffers",[]):
    uri=obj.get("uri","")
    if not uri or uri.startswith("data:"):continue
    dep=(P(rel).parent/unquote(uri)).as_posix()
    if dep not in known:raise ValueError("unclosed GLTF external "+dep)
 # Sidecars must be actual engine-generated metadata, never fabricated.
 missing=[]
 for item in delta:
  rel=item["path"];ext=P(rel).suffix.lower()
  side=rel+(".uid" if ext in {".gd",".gdshader"} else ".import")
  if ext in {".gd",".gdshader"} or ext in IMPORTABLE:
   if side not in doc["source_import_metadata"]:missing.append(side)
 for item in delta:
  rel=item["path"]
  if item["group"]=="source_import_metadata":
   target=rel.rsplit(".",1)[0]
   if target not in doc["resources"]:raise ValueError("orphan import metadata "+rel)
   if rel.endswith(".uid") and not re.fullmatch(r"uid://[a-z0-9]+\s*",exact_file(game,rel).read_text(encoding="utf8")):raise ValueError("invalid native UID "+rel)
 if strict and missing:raise ValueError("actual native metadata pending: "+", ".join(missing))
 doc.update(scope=f"Still Home project-only collaborative {version} first-night candidate; no QA/cache/save/runtime",base_commit=actual_base,entry=f"res://{prefix}/slice.tscn",original_delta_manifest_sha256=sha(raw))
 if doc["entry"][6:] not in doc["resources"]:raise ValueError("entry not in closure")
 doc["source_contract_sha256"]=contract(doc)
 if verify:
  for group in GROUPS:
   for rel,expected in doc[group].items():
    if sig(exact_file(game,rel))!=expected:raise ValueError("whole closure mismatch "+rel)
 if out.exists() or out.with_suffix(".receipt.json").exists():raise ValueError("output exists")
 if strict and not verify:raise ValueError("release requires --verify-all")
 report={"base_commit":actual_base,"base_manifest_sha256":sha(raw),"base_source_contract":old["source_contract_sha256"],"actual_entry":doc["entry"],"exact_project_entry_profile_transition":project_transition,"actual_project_config":doc["project_config"],"delta_files":delta,"changed_bytes":sum(x["after"]["bytes"] for x in delta),"previous_bytes_of_changed":sum((x["before"] or {}).get("bytes",0) for x in delta),"resource_count":len(doc["resources"]),"provenance_count":len(doc["license_provenance"]),"metadata_count":len(doc["source_import_metadata"]),"prior_unchanged_entries_not_rehashed":len(known_old-set(x["path"] for x in delta)) if not verify else 0,"whole_closure_verified":verify,"pending_actual_native_metadata":missing,"strict_release":strict,"direct_dynamic_refs":refs,"scope":"Manifest audit only; no import/play/QA or release smoke. Unchanged trusted base dynamic closure retained, new literal/prefix references checked."}
 # Only emit after every gate. Strict is required before production manifest installation.
 emit(out,doc);emit(out.with_suffix(".receipt.json"),report);return report
def main():
 p=argparse.ArgumentParser()
 p.add_argument("--repo",type=P,required=True);p.add_argument("--base",required=True);p.add_argument("--base-manifest",required=True);p.add_argument("--version",required=True);p.add_argument("--policy",type=P,required=True);p.add_argument("--out",type=P,required=True);p.add_argument("--verify-all",action="store_true");p.add_argument("--release",action="store_true")
 a=p.parse_args();root=a.repo.resolve(strict=True);game=root/"game-r51"
 if not re.fullmatch(r"R[0-9]+[a-z]?",a.version):raise ValueError("bad version")
 policy=json.loads(a.policy.read_text(encoding="utf-8-sig"));out=a.out.resolve()
 if not out.parent.is_dir() or not out.is_relative_to(root/"portable-r51"):raise ValueError("output must be independent portable QA staging")
 result=build(root,game,a.base,a.base_manifest,a.version,policy,out,a.verify_all,a.release)
 print(json.dumps(result,ensure_ascii=False))
if __name__=="__main__":
 try:main()
 except (ValueError,OSError, subprocess.CalledProcessError) as e:print("REFUSED:",e,file=sys.stderr);raise SystemExit(2)
