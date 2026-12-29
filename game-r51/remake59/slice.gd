extends "res://remake56/slice.gd"
## Independent R59 only: original introductory memorial, actual kitchen cue
## and physical low lamp wind guard. All R56 routes remain inherited.
const R59_FILE:="r59_first_night.cfg"
const ATMO59=preload("res://remake59/vigil_atmosphere.gd")
const ART59=preload("res://remake59/altar_art.gd")
var r59_atmosphere=ATMO59.new()
var r59_art=ART59.new()
var r59_ready:=false
var r59_attempted:=false
func _init()->void:
 super._init()
 r51_tx.target_filename=R59_FILE
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R59_FILE) or d.dir_exists(R59_FILE):return ""
 return safe.path_join("userdata").path_join(R59_FILE)
func _ready()->void:
 super._ready()
 if not active:return
 if not r59_atmosphere.install(self):stop("R59 original sound gate install failed");return
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active:return
 if not r59_attempted and body.is_on_floor() and not dawn_installed:
  r59_attempted=true
  if not r59_art.install(self):stop("R59 original physical lamp guard refused "+str(r59_art.proof()));return
  r59_ready=true
  record("r59_actual_low_memorial_guard_installed",r59_art.proof())
 if r59_ready:
  r59_atmosphere.tick(dt)
  r59_art.tick(dt,r59_atmosphere.factor)
