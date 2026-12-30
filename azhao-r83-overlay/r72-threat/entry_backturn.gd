extends "entry.gd"
## New physical paper backturn candidate only; original R71 sound/story/collision owners stay.
const R72_BACKTURN=preload("art/paper_figure_backturn.gd")
var r72_backturn_ready:=false
var r72_backturn_proof:Dictionary={}
func r72_refuse(candidate,old,reason:String)->void:
 if candidate and is_instance_valid(candidate.figure):
  candidate.figure.hide()
  if not candidate.figure.is_queued_for_deletion():candidate.figure.queue_free()
 if old and is_instance_valid(old.figure):old.figure.show()
 r72_backturn_proof={"ready":false,"reason":reason,"original_paper_retained":true}
 record("r72_candidate_backturn_refused",r72_backturn_proof)
func _ready()->void:
 super._ready()
 if not active or not r69_art_ready or not paper_ready or not r53_art:return
 var old=paper
 var sign0:=r69_collider_signature()
 if sign0.is_empty() or not old or not is_instance_valid(old.figure) or r53_art.paper!=old or r53_art.gate_attempted:return
 var source:=shadow_form.global_transform
 var prior:float=old.progress
 var candidate=R72_BACKTURN.new()
 if not candidate.install(self,shadow_form):r72_refuse(candidate,old,"actual new angular paper backturn source refused");return
 if source!=shadow_form.global_transform or sign0!=r69_collider_signature():r72_refuse(candidate,old,"original body and collision changed");return
 if not candidate.restore_pose(prior):r72_refuse(candidate,old,"original saved pose birth frame restore refused");return
 if absf(candidate.progress-prior)>.0001:r72_refuse(candidate,old,"actual prior progress changed");return
 paper=candidate;r53_art.paper=candidate;old.figure.hide();old.figure.queue_free()
 r72_backturn_ready=true
 r72_backturn_proof={"ready":true,"original_root_and_collision_unchanged":true,"prior_actual_progress":prior,"same_native_clock":true,"geometry":candidate.proof(),"sound_source_stays_real_anchor":r70_foley.source.global_position if r70_foley.ready else Vector3.INF,"old_art_pointer_rebound":r53_art.paper==paper,"no_new_light_or_enemy":true}
 record("r72_actual_backturn_paper_installed",r72_backturn_proof)
