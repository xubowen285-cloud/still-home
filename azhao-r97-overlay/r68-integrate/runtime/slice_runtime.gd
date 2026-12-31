extends "res://remake61/slice.gd"
## Independent runtime-only integration reference, not a complete R68 art release.
const R68_RUNTIME=preload("closed_door_breath.gd")
const R68_FILE:="r68_first_night.cfg"
var r62_pressure=R68_RUNTIME.new()
func _init()->void:
 super._init()
 r51_tx.target_filename=R68_FILE
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R68_FILE) or d.dir_exists(R68_FILE):return ""
 return safe.path_join("userdata").path_join(R68_FILE)
func _physics_process(dt:float)->void:
 if active:r62_pressure.before_native_tick(self)
 super._physics_process(dt)
 if active:r62_pressure.tick(self)