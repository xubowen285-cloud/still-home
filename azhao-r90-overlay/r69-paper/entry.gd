extends "../r68-integrate/entry.gd"
## R69 transient paper-only art and attention over the verified R68 entry.
## Preserve original tree, body collider, actual lamp, original clock and saves.
const R69_FILE:="r69_first_night.cfg"
const R69_PAPER=preload("art/paper_figure.gd")
const R69_ATTENTION=preload("runtime/attention_window.gd")
var r69_attention=R69_ATTENTION.new()
var r69_art_ready:=false
var r69_art_proof:Dictionary={}
func _init()->void:
 super._init()
 r51_tx.target_filename=R69_FILE
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R69_FILE) or d.dir_exists(R69_FILE):return ""
 return safe.path_join("userdata").path_join(R69_FILE)
func r69_collider_signature()->Array:
 var a:Array=[]
 if not is_instance_valid(shadow_form):return a
 for n in shadow_form.get_children():
  if n is CollisionShape3D:
   a.append([n.get_instance_id(),n.shape.get_instance_id() if n.shape else 0,n.global_transform,n.disabled])
 return a
func r69_refuse(candidate,old,reason:String)->void:
 if candidate and is_instance_valid(candidate.figure):
  candidate.figure.hide()
  if not candidate.figure.is_queued_for_deletion():candidate.figure.queue_free()
 if old and is_instance_valid(old.figure):old.figure.show()
 r69_art_proof={"ready":false,"reason":reason,"original_paper_retained":true}
 record("r69_candidate_art_rejected_original_retained",r69_art_proof)
func _ready()->void:
 super._ready()
 if not active or not paper_ready or not is_instance_valid(shadow_form) or not r53_art:return
 var old=paper
 var sign0:=r69_collider_signature()
 if sign0.is_empty() or not old or not is_instance_valid(old.figure) or r53_art.paper!=old:return
 var source:=shadow_form.global_transform
 var prior:float=old.progress
 var candidate=R69_PAPER.new()
 if not candidate.install(self,shadow_form):r69_refuse(candidate,old,"actual new paper source/swept envelope refused");return
 if source!=shadow_form.global_transform or sign0!=r69_collider_signature():r69_refuse(candidate,old,"original collider changed");return
 if prior>0. and not candidate.restore_pose(prior):r69_refuse(candidate,old,"actual saved pose restore refused");return
 if absf(candidate.progress-prior)>.0001:r69_refuse(candidate,old,"saved pose progress changed");return
 paper=candidate;r53_art.paper=candidate
 old.figure.hide();old.figure.queue_free()
 r69_art_ready=true
 r69_art_proof={"ready":true,"original_root_and_collision_unchanged":true,"old_pose_progress":prior,"same_actual_clock":true,"actual_candidate":candidate.proof(),"old_r53_art_paper_pointer_rebound":r53_art.paper==paper,"no_new_light_or_character":true}
 record("r69_actual_reference_based_paper_installed",r69_art_proof)
func paper_motion_near_lamp(actual_local_proximity:bool)->bool:
 if not r69_art_ready or stage not in R53_EARLY_STAGES:return super.paper_motion_near_lamp(actual_local_proximity)
 if not r69_attention.sample_game(self):return false
 return super.paper_motion_near_lamp(actual_local_proximity)
