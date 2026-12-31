extends "../r80-bed-experience/entry.gd"
## Independent visual R81. Original paper root, body collision and real hidden
## observation/pose lifecycle are untouched. Same actual R53 optics as the proved
## local R80b images, tested signed paper geometry/material selected at startup.
const R81_FILE:="r81_first_night.cfg"
const R81_PAPER=preload("../r80b-paper-single-skin/art/paper_figure_single_skin.gd")
var r81_art:Dictionary={"ready":false}
func _init()->void:
 super._init();r51_tx.target_filename=R81_FILE
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R81_FILE) or d.dir_exists(R81_FILE):return ""
 return safe.path_join("userdata").path_join(R81_FILE)
func r53_art_path()->String:
 return String(get_script().resource_path).get_base_dir().path_join("art/scene_art_paper.gd")
func r81_paper_proof()->Dictionary:return r81_art.duplicate(true)
func r81_refuse(candidate,old,reason:String)->void:
 if candidate and is_instance_valid(candidate.figure):
  candidate.figure.hide()
  if not candidate.figure.is_queued_for_deletion():candidate.figure.queue_free()
 if old and is_instance_valid(old.figure):old.figure.show()
 r81_art={"ready":false,"original_R72_retained":true,"reason":reason};record("r81_actual_reference_paper_refused_original_retained",r81_art)
func _ready()->void:
 super._ready()
 if not active or not r72_backturn_ready or not paper_ready or not r53_art or r53_art.gate_attempted:return
 var old=paper;var source:=shadow_form.global_transform;var signature:=r69_collider_signature();var prior:float=old.progress
 if signature.is_empty() or not old or not is_instance_valid(old.figure) or r53_art.paper!=old:return
 var c=R81_PAPER.new()
 if not c.install(self,shadow_form):r81_refuse(c,old,"real round paper source/sweep refused");return
 if source!=shadow_form.global_transform or signature!=r69_collider_signature() or not c.restore_pose(prior) or absf(c.progress-prior)>.0001:r81_refuse(c,old,"original paper root/actual collision or saved pose changed");return
 paper=c;r53_art.paper=c;old.figure.hide();old.figure.queue_free()
 r81_art={"ready":true,"original_R72_root_and_collision_unchanged":true,"actual_prior_progress":prior,"same_paper_native_clock":true,"actual_reference_geometry":c.proof(),"old_art_pointer_rebound":r53_art.paper==paper,"same_paper_spatial_audio_anchor":r70_foley.source.global_position if r70_foley.ready else Vector3.INF,"no_new_light_actor_or_camera":true,"actual_optics_adapter_source":r53_art_path()}
 record("r81_actual_real_reference_paper_installed",r81_art)
