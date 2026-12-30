extends "runtime/slice_runtime.gd"
## Independent R68: only previously verified production runtime and art leaves.
## Old scene/build/save remain untouched. Optional cues stay causal.
const R68_ART=preload("art/r68_art.gd")
var r68_art=R68_ART.new()
func _ready()->void:
 super._ready()
 if active:r68_art.install(self)
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if active:r68_art.tick(self)
func begin_actual_dawn(restored_day:bool=false)->bool:
 var good:=super.begin_actual_dawn(restored_day)
 if good:r68_art.after_dawn(self)
 return good
