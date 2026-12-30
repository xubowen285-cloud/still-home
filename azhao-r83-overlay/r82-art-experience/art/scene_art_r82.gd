extends "../../r81-paper-experience/art/scene_art_paper.gd"
const GLASS82=preload("../../r82-south-glass/art/south_glass_cross_aperture.gd")
const SKIN82=preload("../../r82-south-glass/art/neutral_paper_surface.gd")
var glass82=GLASS82.new()
var skin82=SKIN82.new()
var r82_report:Dictionary={"ready":false,"attempted":false}
func refine_night()->bool:
 if not super.refine_night():return false
 r82_report.attempted=true
 if not game.has_method("r81_paper_proof") or not bool(game.r81_paper_proof().get("ready",false)):return true
 if not glass82.install(game,preview):
  r82_report.reason="actual unique east source or south receiver rejected; proved R81 remains"
  r82_report.glass=glass82.proof();return true
 var base_dir:=String(paper.get_script().resource_path).get_base_dir()
 if not skin82.install(paper,base_dir.path_join("face_single_paper.png")):
  glass82.rollback();r82_report.reason="actual single sheet material rejected; proved R81 restored"
  r82_report.glass=glass82.proof();return true
 r82_report={"ready":true,"attempted":true,"actual_real_glass":glass82.proof(),"actual_single_sheet":skin82.proof(),"same_scene_owners_and_original_optics":true}
 game.record("r82_actual_cross_aperture_and_neutral_paper_installed",r82_report)
 return true
func restore_refinement(day_has_taken_over:bool=false)->void:
 if r82_report.ready:
  var skin_ok:bool=skin82.rollback()
  var glass_ok:bool=glass82.rollback()
  r82_report.daylight_actual_owner_release={"actual_skin_restored":skin_ok,"actual_original_glass_masks_restored":glass_ok}
  r82_report.ready=false
  game.record("r82_actual_refinement_released_at_day",r82_report)
 super.restore_refinement(day_has_taken_over)
func actual_r82_optics_proof()->Dictionary:return r82_report.duplicate(true)
