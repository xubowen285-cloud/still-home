extends "res://remake35/staged_prefetch.gd"
## Only defer an unstarted original queue. No altered paths, fake refs or cancel.
var host_ref:WeakRef
var released:=false
var release_frame:=-1
var release_reason:=""
var release_stage:=""
func bind_host(host:Node)->bool:
 if host_ref or not is_instance_valid(host):return false
 host_ref=weakref(host);return true
func eligible_reason(host)->String:
 if not is_instance_valid(host) or host.threat.failed:return ""
 if host.day_enabled or host.dawn_installed:return "actual_existing_dawn"
 var rest=host.rest_attempt
 if rest.survived and rest.phase=="passed":return "actual_rest_passed"
 if host.bedside.active and rest.near_sequence>0 and rest.phase in ["retreat","release"]:return "actual_rest_"+rest.phase
 return ""
func poll()->bool:
 if not released:
  # Preserve a genuinely running/finished/failed original request even if
  # a player subsequently leaves. Never begin on a false late-stage marker.
  var h=host_ref.get_ref() if host_ref else null
  var reason:="actual_original_request_already_started" if inflight or index>0 or ready or not error.is_empty() else eligible_reason(h)
  if reason.is_empty():return false
  released=true;release_frame=Engine.get_physics_frames();release_reason=reason
  release_stage=str(h.get("stage")) if h and "stage" in h else ""
 return super.poll()
func proof()->Dictionary:
 var p:=super.proof()
 p.merge({"actual_deferred":not released,"actual_release_frame":release_frame,"actual_release_reason":release_reason,"actual_release_stage":release_stage,"actual_no_fake_ready_or_cancel":true})
 return p
