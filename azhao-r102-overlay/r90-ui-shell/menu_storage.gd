extends RefCounted
## Only the two explicitly named real game-local save files can be selected.
## No write/deletion of either checkpoint belongs to the menu.
const SLOTS:=["r89_first_night.cfg","r90_second_night.cfg"]
const SETTINGS:="r90_shell.cfg"
const ACCESS:="r31_accessibility.cfg"
func userdata(root:String)->String:
 var clean:=root.replace("\\","/").simplify_path()
 if not clean.is_absolute_path() or not DirAccess.dir_exists_absolute(clean):return ""
 var d:=DirAccess.open(clean)
 if not d or d.is_link("userdata") or not d.dir_exists("userdata"):return ""
 return clean.path_join("userdata")
func checked(root:String,name_:String)->String:
 if not name_ in SLOTS and name_!=SETTINGS and name_!=ACCESS:return ""
 var u:=userdata(root)
 var d:=DirAccess.open(u) if not u.is_empty() else null
 if not d or d.is_link(name_) or d.dir_exists(name_):return ""
 return u.path_join(name_)
func slot_path(root:String,name_:String)->String:
 return checked(root,name_) if name_ in SLOTS else ""
func slot_state(root:String)->Dictionary:
 if userdata(root).is_empty():return {}
 var rows:Array=[]
 var latest:=""
 var latest_stamp:int=-1
 var empty:=""
 for i in SLOTS.size():
  var name_:String=SLOTS[i]
  var p:=slot_path(root,name_)
  var row:Dictionary={"slot":i+1,"name":name_,"status":"blocked","modified":0}
  if not p.is_empty():
   if not FileAccess.file_exists(p):
    row.status="empty"
    if empty.is_empty():empty=name_
   else:
    var f:=ConfigFile.new()
    if f.load(p)==OK and f.has_section_key("progress","stage") and f.get_value("progress","stage","") is String and not String(f.get_value("progress","stage","")).strip_edges().is_empty():
     row.status="checkpoint"
     row.modified=int(FileAccess.get_modified_time(p))
     if latest.is_empty() or int(row.modified)>latest_stamp:latest=name_;latest_stamp=int(row.modified)
    else:row.status="invalid"
  rows.append(row)
 return {"slots":rows,"continue":latest,"new":empty}
func settings(root:String)->Dictionary:
 var values:Dictionary={"volume":100,"low_pending":false,"low_value":false,"mouse_percent":100,"valid":true}
 var p:=checked(root,SETTINGS)
 if p.is_empty():values.valid=false;return values
 if not FileAccess.file_exists(p):return values
 var f:=ConfigFile.new()
 if f.load(p)!=OK:values.valid=false;return values
 var v:Variant=f.get_value("audio","master_percent",100)
 if not v is int and not v is float:values.valid=false;return values
 var mouse:Variant=f.get_value("controls","mouse_percent",100)
 if (not mouse is int and not mouse is float) or not is_finite(float(mouse)) or float(mouse)<50. or float(mouse)>200.:values.valid=false;return values
 values.mouse_percent=roundi(float(mouse))
 values.volume=clampi(roundi(float(v)),0,100)
 values.low_pending=bool(f.get_value("access","pending_low",false))
 values.low_value=bool(f.get_value("access","low",false))
 return values
func write_settings(root:String,values:Dictionary)->bool:
 var p:=checked(root,SETTINGS)
 if p.is_empty():return false
 if FileAccess.file_exists(p) and not settings(root).valid:return false
 var f:=ConfigFile.new()
 if FileAccess.file_exists(p) and f.load(p)!=OK:return false
 f.set_value("controls","mouse_percent",clampi(int(values.get("mouse_percent",100)),50,200))
 f.set_value("audio","master_percent",clampi(int(values.get("volume",100)),0,100))
 f.set_value("access","pending_low",bool(values.get("low_pending",false)))
 f.set_value("access","low",bool(values.get("low_value",false)))
 return f.save(p)==OK
func read_original_low(root:String)->bool:
 var p:=checked(root,ACCESS);var f:=ConfigFile.new()
 return not p.is_empty() and f.load(p)==OK and bool(f.get_value("presentation","reduced_flicker",false))
