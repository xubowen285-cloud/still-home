extends "res://remake31/slice.gd"
## Same independent candidate, fixing exact native source-bound measurement.
const TRUE_SPOON=preload("res://remake31b/spoon_exact.gd")
var accessibility_status:Label
var accessibility_status_left:=0.
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r31b_first_night.cfg")
func _ready()->void:
 spoon=TRUE_SPOON.new()
 super._ready()
 if not active:return
 accessibility_status=label(.11,.15,17);accessibility_status.text=""
func _unhandled_input(event:InputEvent)->void:
 if not qa and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_H:
  if set_reduced_flicker(not reduced_flicker):
   accessibility_status.text="Reduced flicker: ON" if reduced_flicker else "Reduced flicker: OFF"
   accessibility_status_left=2.
  else:
   accessibility_status.text="Unable to save local setting";accessibility_status_left=4.
  return
 super._unhandled_input(event)
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active or not accessibility_status:return
 accessibility_status_left=maxf(0.,accessibility_status_left-dt)
 if accessibility_status_left==0.:accessibility_status.text=""
