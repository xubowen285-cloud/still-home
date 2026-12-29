extends RefCounted
## A caller routes all existing save writers to staging_path, then commits
## the complete inherited ConfigFile plus its own new fields in one same-dir
## rename. Never deletes the prior destination to force a rename. Root must
## be the explicit absolute, existing portable game folder; no user://.
var final_path:=""
var staging_path:=""
var failure_reason:=""
var _serial:=0
func safe_root(root:String)->String:
 var normalized:=root.replace("\\","/")
 if normalized.is_empty() or normalized.contains("://") or not normalized.is_absolute_path():return ""
 if normalized.split("/").has("..") or normalized.split("/").has("."):return ""
 normalized=normalized.simplify_path().trim_suffix("/")
 if normalized.get_file().is_empty() or normalized.get_file().ends_with(":"):return ""
 var parent:=DirAccess.open(normalized.get_base_dir());var directory:=DirAccess.open(normalized)
 if not parent or not directory or parent.is_link(normalized.get_file()) or directory.is_link("userdata"):return ""
 if not directory.dir_exists("userdata") or not DirAccess.open(normalized.path_join("userdata")):return ""
 return normalized
func safe_basename(name:String)->bool:
 if name.is_empty() or name.get_file()!=name or not name.ends_with(".cfg"):return false
 for c in ["/","\\",":",".."]:
  if name.contains(c):return false
 for i in name.length():
  if name.unicode_at(i)<32:return false
 return name.length()<100
func begin(root:String,filename:String)->bool:
 if not staging_path.is_empty():return false
 failure_reason=""
 final_path=""
 var safe:=safe_root(root)
 if safe.is_empty() or not safe_basename(filename):failure_reason="not a direct absolute portable userdata path";return false
 var directory:=safe.path_join("userdata");var d:=DirAccess.open(directory)
 if not d or d.is_link(filename) or d.dir_exists(filename):failure_reason="destination is a link or directory";return false
 _serial+=1
 var tmp_name:="."+filename+".stage-%s-%s-%s.tmp"%[OS.get_process_id(),Time.get_ticks_usec(),_serial]
 if d.file_exists(tmp_name) or d.dir_exists(tmp_name) or d.is_link(tmp_name):failure_reason="unique stage already exists";return false
 final_path=directory.path_join(filename);staging_path=directory.path_join(tmp_name)
 return true
func abort()->bool:
 if staging_path.is_empty():return true
 var own:=staging_path;staging_path=""
 var d:=DirAccess.open(own.get_base_dir());var name:=own.get_file()
 if not d:return false
 if d.is_link(name):return d.remove(name)==OK
 if d.dir_exists(name):return false
 if d.file_exists(name):return d.remove(name)==OK
 return true
func reject(reason:String)->bool:
 failure_reason=reason;abort();return false
func commit(section:String,values:Dictionary,required:Array)->bool:
 if staging_path.is_empty() or final_path.is_empty():failure_reason="no active staged checkpoint";return false
 var d:=DirAccess.open(final_path.get_base_dir())
 if not d or staging_path.get_base_dir()!=final_path.get_base_dir() or d.is_link(staging_path.get_file()) or d.is_link(final_path.get_file()) or d.dir_exists(final_path.get_file()) or not d.file_exists(staging_path.get_file()):return reject("staged or destination path unavailable")
 if section.is_empty():return reject("empty checkpoint section")
 var cfg:=ConfigFile.new()
 if cfg.load(staging_path)!=OK:return reject("staged inherited record could not be read")
 for key in required:
  if not cfg.has_section(str(key)):return reject("incomplete inherited section "+str(key))
 for key in values:
  if not key is String:return reject("invalid checkpoint key")
  cfg.set_value(section,key,values[key])
 if cfg.save(staging_path)!=OK:return reject("staged record could not be written")
 var verify:=ConfigFile.new()
 if verify.load(staging_path)!=OK:return reject("staged record did not reopen")
 for key in required:
  if not verify.has_section(str(key)):return reject("incomplete reopened inherited section "+str(key))
 for key in values:
  if not verify.has_section_key(section,key) or verify.get_value(section,key)!=values[key]:return reject("staged extra field did not reopen "+key)
 # Both paths have the same verified userdata parent. Rename is the only
 # operation that can replace the old file; no pre-delete fallback.
 if d.is_link(staging_path.get_file()) or d.is_link(final_path.get_file()) or d.rename(staging_path.get_file(),final_path.get_file())!=OK:return reject("same-directory final replacement refused")
 staging_path="";failure_reason="";return true
