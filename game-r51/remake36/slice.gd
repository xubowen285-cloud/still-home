extends "res://remake35b/slice.gd"
## Visible courtyard/village depth only. Real first-night story, night event,
## player collision, corrected physical stone saddle and father retained.
const VILLAGE_EXTERIOR=preload("res://remake36/dawn_exterior.gd")
const SOFT_DAWN=preload("res://remake36/daylight.gd")
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r36_first_night.cfg")
func _ready()->void:
 day_art=SOFT_DAWN.new()
 super._ready()
 if not active or not day_ready:return
 # R35b chooses its own exterior at _ready, but installation is deferred.
 # Replace it only now, before the first actual prefetch/physics tick.
 if scene_assets_installed:stop("R36 original assembly already started");return
 day_world=VILLAGE_EXTERIOR.new()
 # Extend before the first physics tick. Same bounded sequential prefetch
 # queue; no second competing thread or synchronous large source load.
 if dawn_prefetch.index!=0 or dawn_prefetch.inflight:
  stop("R36 unexpected already active prefetch");return
 for p in ["res://remake36/eave/eave.gltf","res://remake36/village/village.gltf"]:
  if not ResourceLoader.exists(p) or dawn_prefetch.paths.has(p):
   stop("R36 exact additional native source not available");return
  dawn_prefetch.paths.append(p)
