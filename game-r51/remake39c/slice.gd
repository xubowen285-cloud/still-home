extends "res://remake39b/slice.gd"
## One bounded art correction from actual native R39b pictures: the lamp
## was on the paper's back/side, illuminating an empty wall; exact old
## sky radiance and camera exposure are preserved. No added assets/lights.
const PAPER_C=preload("res://remake39c/paper_figure.gd")
const OIL_C=preload("res://remake39c/bedside_oil_c.gd")
var actual_visible_sky_factor:=.24
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r39c_first_night.cfg")
func _ready()->void:
 paper=PAPER_C.new();bedside_oil=OIL_C.new()
 super._ready()
 if not active or not paper_ready:return
 # Existing validated sky shader separates actual visible backdrop from old
 # cubemap radiance/IBL. Slightly darken only the visible night gray sky.
 if art_b_ready and not dawn_installed:
  if not art_b.sky.set_visible_factor(.19):stop("R39c original isolated visible sky unavailable");return
  actual_visible_sky_factor=.19
 record("r39c_actual_local_paper_and_wick_correction_ready",{"paper":paper.proof(),"actual_bedside_lamp":bedside_oil.proof(),"visible_sky_factor":actual_visible_sky_factor,"actual_IBL_unchanged":true,"camera_exposure_untouched":true,"no_new_top_lamp_or_face_fill":true})
func begin_actual_dawn(restored_day:bool=false)->bool:
 var ok:=super.begin_actual_dawn(restored_day)
 if ok and art_b_ready:
  art_b.sky.set_visible_factor(.24);actual_visible_sky_factor=.24
 return ok
