extends "../r70-atmos/entry.gd"
## R71 calibrated spatial Foley; optional physically validated visual recipe.
const R71_FILE:="r71_first_night.cfg"
const R71_CAL=preload("../r70-atmos/runtime/paper_foley_calibrated.gd")
const R71_LIGHTING_ENABLED:=false
var r71_visual
var r71_visual_status:Dictionary={"included":false,"state":"not promoted"}
func _init()->void:
 super._init()
 r51_tx.target_filename=R71_FILE
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R71_FILE) or d.dir_exists(R71_FILE):return ""
 return safe.path_join("userdata").path_join(R71_FILE)
func _ready()->void:
 r70_foley=R71_CAL.new()
 super._ready()
 if not active or not R71_LIGHTING_ENABLED:return
 var visual_script:=load(String(get_script().resource_path).get_base_dir().get_base_dir().path_join("r70-atmos/art/lighting_art.gd")) as Script
 if not visual_script:return
 r71_visual=visual_script.new()
 var installed:bool=r71_visual.install(self)
 r71_visual_status={"included":true,"bound":installed,"state":"waiting for actual optics" if installed else "binding refused"}
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if active and r71_visual:
  r71_visual.tick(self)
  if r71_visual.attempted:r71_visual_status={"included":true,"ready":r71_visual.ready,"proof":r71_visual.proof()}
