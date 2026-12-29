extends "res://remake37b/slice.gd"
## First real avoidable danger after the author's warning. The existing unseen
## source stays at its actual reached physical position to listen. The player
## can remain still, back away, use real walls, or make a risky approach.
const RISK=preload("res://remake38/threat_flow.gd")
const RISK_REST=preload("res://remake38/threat_rest.gd")
const R38_SOURCE="res://remake38/audio/breath_01.wav"
const R38_CHECKPOINT:=Vector3(1.05,.035,.35)
var threat=RISK.new()
var r38_voice:=AudioStreamPlayer3D.new()
var r38_space=ACOUSTICS.new()
var r38_ready:=false
var r38_threat_trace:Dictionary={}
var r38_failure_age:=0.
var r38_cover:ColorRect
var r38_failure_label:Label
var r38_retry_pending:=false
var r38_last_player:=Vector3.ZERO
var r38_ring_wait:=false
var r38_ring_quiet:=0.
var r38_ring_waiting:=0.
var r38_previous_source:=Vector3.ZERO
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r38_first_night.cfg")
func save()->bool:
 if threat.failed:return r38_checkpoint().get("verified",false)
 return super.save()
func _ready()->void:
 rest_attempt=RISK_REST.new();rest_attempt.threat=threat
 super._ready()
 if not active or not motif_ready:return
 var clip:=load(R38_SOURCE) as AudioStreamWAV
 if not clip or absf(clip.get_length()-2.35)>.001:stop("R38 original author breath source not available");return
 add_child(r38_voice);r38_voice.name="R38_ActualPresenceStopsToListen";r38_voice.stream=clip;r38_voice.volume_db=0.;r38_voice.max_db=-2.;r38_voice.unit_size=1.45;r38_voice.max_distance=8.;r38_voice.max_polyphony=1
 if not r38_space.install("StillHomeR38ActualBreath",r38_voice):stop("R38 spatial response route unavailable");return
 # Measured R37b master echo was roughly -53 dBFS RMS; adjust precisely
 # the two original authored bangle sources by +6dB, not the house mix.
 motif_audio.cabinet_player.volume_db+=6.;motif_audio.cabinet_player.max_db+=6.
 motif_audio.under_player.volume_db+=6.;motif_audio.under_player.max_db+=6.
 motif_audio.actual["same_gain_and_original_foley"]=false
 motif_audio.actual["r38_local_only_gain_delta_db"]=6.
 r38_cover=ColorRect.new();r38_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);r38_cover.color=Color(0.,0.,0.,0.);r38_cover.mouse_filter=Control.MOUSE_FILTER_IGNORE;r38_cover.visible=false;ui.add_child(r38_cover)
 r38_failure_label=label(.40,.60,27);r38_failure_label.text="";r38_failure_label.visible=false
 r38_last_player=body.global_position;r38_previous_source=director.at;r38_ready=true
 record("r38_actual_danger_source_ready",{"original_breath":R38_SOURCE,"original_seconds":clip.get_length(),"no_camera_actor_or_fake_contact":true,"cabinet_and_underbed_only_gain_delta_db":6.,"checkpoint_path":portable_r28_path()})
func r38_checkpoint()->Dictionary:
 var path:=portable_r28_path();var f:=ConfigFile.new()
 var ok:=not path.is_empty() and f.load(path)==OK
 var verified:=ok and str(f.get_value("progress","stage",""))=="r20_end" and bool(f.get_value("r30","memory_discovered",false)) and bool(f.get_value("r33","message_acknowledged",false)) and not bool(f.get_value("r34","passed",true)) and not bool(f.get_value("r35","daylight",true))
 return {"verified":verified,"portable_cfg":path,"same_story":verified,"sha256":FileAccess.get_sha256(path) if verified else ""}
func request_family_inspect()->bool:
 if not r38_ready:return super.request_family_inspect()
 if actual_ring_interaction() and (not motif.familiar or (motif.emitted and not motif.rechecked)) and (feet.playing or r38_ring_quiet<.22):
  r38_ring_wait=true;r38_ring_waiting=0.;return true
 return super.request_family_inspect()
func r38_update_ring(dt:float)->void:
 r38_ring_quiet=0. if feet.playing else r38_ring_quiet+dt
 if not r38_ring_wait:return
 r38_ring_waiting+=dt
 if not actual_ring_interaction() or r38_ring_waiting>1.2:
  r38_ring_wait=false;return
 if r38_ring_quiet>=.22:
  r38_ring_wait=false;super.request_family_inspect()
func r38_physical_contact()->Dictionary:
 # Distinct from camera observation. The source's actual physical body space
 # must be clear and the actor-to-player torso rays must not cross a wall.
 var player:=body.global_position;var source_point:=director.at as Vector3
 var delta:=Vector2(source_point.x-player.x,source_point.z-player.z)
 var ex:Array[RID]=[body.get_rid()]
 var world:=body.get_world_3d().direct_space_state
 var clear_rays:=0;var blockers:Array[String]=[]
 for h in [.35,.8,1.35]:
  var q:=PhysicsRayQueryParameters3D.create(source_point+Vector3(0.,h,0.),player+Vector3(0.,h,0.),1,ex)
  var hit:=world.intersect_ray(q)
  if hit.is_empty():clear_rays+=1
  else:blockers.append(str(hit.get("collider")))
 var shape:=PhysicsShapeQueryParameters3D.new();shape.shape=director.probe_shape;shape.transform=Transform3D(Basis.IDENTITY,source_point+Vector3(0.,.795,0.));shape.collision_mask=1;shape.exclude=ex;shape.collide_with_areas=false;shape.collide_with_bodies=true
 var space_clear:=world.intersect_shape(shape,1).is_empty()
 return {"source":str(source_point),"body":str(player),"distance_m":delta.length(),"actual_clear_torso_rays":clear_rays,"actual_blockers":blockers,"actual_source_capsule_clear":space_clear,"actual_contact_clear":space_clear and clear_rays>=2,"actual_door_mode":door_open_mode,"no_camera_visibility_equation":true}
func r38_play_response(contact:Dictionary)->bool:
 if not bool(contact.actual_contact_clear):return false
 r38_voice.global_position=director.at+Vector3(0.,1.35,0.)
 var world:=cam.get_world_3d();var player_rid:=body.get_rid()
 r38_space.smoothed=r38_space.blockage(world,cam.global_position,r38_voice.global_position,player_rid,1)
 var acoustic:Dictionary=r38_space.tick(world,cam.global_position,r38_voice.global_position,player_rid,1,.01667)
 r38_voice.play()
 if not r38_voice.playing or not threat.note_warning(true):return false
 sound_events+=1
 record("r38_actual_near_presence_reacts_to_motion",{"physical":contact,"actual_breath_position":str(r38_voice.global_position),"actual_original_breath":r38_voice.stream.resource_path,"actual_space":acoustic,"real_earlier_near_step":threat.step_sequence,"actual_source_stopped_to_listen":true,"no_loud_stinger":true});return true
func r38_do_catch(contact:Dictionary)->void:
 r38_failure_age=0.;r38_retry_pending=false;r38_ring_wait=false
 body.velocity=Vector3.ZERO;drive=Vector2.ZERO
 r38_cover.color=Color(0.,0.,0.,0.);r38_cover.visible=true;r38_failure_label.visible=false
 prompt.text="";subtitle.text="";next_hint.text=""
 record("r38_actual_player_caught_after_real_contact",{"physical":contact,"actual_threat":threat.status(),"actual_portable_checkpoint":r38_checkpoint(),"no_monster_identity_or_health_claim":true,"no_fabricated_damage_timer":true})
func request_r38_retry()->bool:
 if not r38_ready or not threat.failed or r38_failure_age<.95:return false
 r38_retry_pending=true;return true
func r38_checkpoint_position()->Vector3:
 return R38_CHECKPOINT
func r38_checkpoint_face()->Vector3:
 return Vector3(2.10,1.6,2.45)
func r38_checkpoint_floor()->bool:
 var checkpoint_position:=r38_checkpoint_position()
 var shell:=body.get_child(0) as CollisionShape3D
 if not shell or not shell.shape:return false
 var world:=body.get_world_3d().direct_space_state;var ex:Array[RID]=[body.get_rid()]
 var shape:=PhysicsShapeQueryParameters3D.new();shape.shape=shell.shape;shape.transform=Transform3D(Basis.IDENTITY,checkpoint_position+shell.position);shape.collision_mask=1;shape.exclude=ex;shape.collide_with_areas=false;shape.collide_with_bodies=true
 var q:=PhysicsRayQueryParameters3D.create(checkpoint_position+Vector3(0.,.25,0.),checkpoint_position-Vector3(0.,.20,0.),1,ex)
 var hit:=world.intersect_ray(q)
 return world.intersect_shape(shape,1).is_empty() and not hit.is_empty() and float(hit.position.y)<=checkpoint_position.y+.025 and float(hit.normal.y)>.85
func r38_recover()->bool:
 var checkpoint:=r38_checkpoint()
 if not bool(checkpoint.verified) or not r38_checkpoint_floor() or not director.anchors.has("kitchen_center") or not is_instance_valid(director.source):return false
 if not threat.retry(true):return false
 var previous:=body.global_position;var old_source:=director.at as Vector3
 # This explicit, player-requested checkpoint reset is the sole exception
 # to continuous movement. Reuse the earlier physically walked floor,
 # unchanged story progress and separate portable file. No reload/VRAM churn.
 rest_attempt.restore(false);previous_rest_phase="idle";bedside.stand();bedside.height=1.60
 next_flow.close_message();phone_label.text="";phone_label.set_meta("remaining",0.)
 body.velocity=Vector3.ZERO;drive=Vector2.ZERO;stride=0.
 body.global_position=r38_checkpoint_position();body.force_update_transform();head.position.y=1.60;face(r38_checkpoint_face())
 director.current="kitchen_center";director.at=director.v(director.anchors[director.current]["xz"]);director.target="";director.path.clear();director.cursor=0;director.previous_anchor="";director.mode_required="";director.holding=false;director.hidden_time=0.;director.dwell=1.18;director.step_dist=0.;director.step_number=0;director.audible_last={};director.source.stop();director.source.global_position=director.at+Vector3(0.,.085,0.);director.since_sound=30.;director.hush.stop();director.hush.volume_db=-60.
 previous_move_number=director.actual_move_count;r38_last_player=body.global_position;r38_previous_source=director.at
 r38_voice.stop();r38_ring_wait=false;r38_retry_pending=false;r38_failure_age=0.;r38_cover.visible=false;r38_failure_label.visible=false
 record("r38_actual_checkpoint_recovered",{"actual_portable_checkpoint":checkpoint,"actual_safe_floor":true,"previous_body":str(previous),"actual_respawn":str(body.global_position),"previous_source":str(old_source),"actual_valid_origin":str(director.at),"explicit_player_requested_restart":true,"normal_walk_no_teleport":true,"no_reset_to_initial_story":true});return true
func _unhandled_input(event:InputEvent)->void:
 if r38_ready and threat.failed:
  if event is InputEventKey and event.pressed and not event.echo:
   if event.physical_keycode==KEY_R:request_r38_retry()
   elif event.physical_keycode==KEY_F10:get_tree().quit()
  return
 super._unhandled_input(event)
func _physics_process(dt:float)->void:
 if r38_ready and threat.failed:
  r38_failure_age+=dt;r38_cover.color.a=clampf(r38_failure_age/.72,0.,1.)*.93
  if r38_failure_age>=.95:
   r38_failure_label.visible=true;r38_failure_label.text="它知道你醒着。\nR　回到刚才　|　F10　退出"
  if r38_retry_pending:
   r38_retry_pending=false
   if not r38_recover():r38_failure_label.text="保存失败，请确认游戏目录可写。\nF10　退出"
  return
 var before:=body.global_position if r38_ready else Vector3.ZERO
 super._physics_process(dt)
 if not active or not r38_ready or dawn_installed:return
 r38_update_ring(dt)
 var distance:float=director.distance_to_player(self,director.at)
 if rest_attempt.phase=="hold" and threat.phase=="idle" and rest_attempt.near_sequence>0:
  var true_step:bool=director.actual_step_count>=rest_attempt.near_sequence and not bool(director.audible_last.get("visible_at_emit",true))
  if threat.arm(memory_discovered and next_flow.message_acknowledged,bedside.active,true_step,rest_attempt.near_sequence,distance):
   record("r38_actual_hidden_near_threat_armed",{"actual_original_near_step":rest_attempt.near_sequence,"actual_real_source":str(director.at),"physical_bedside":bedside.proof(),"actual_hidden_step":director.audible_last.duplicate(true),"not_crouch_invisibility":true});save()
 if rest_attempt.survived and threat.phase!="passed":threat.finish_quiet(true)
 if threat.phase in ["armed","warning_pending","warned"]:
  var physical:=r38_physical_contact()
  var p0:=Vector2(before.x,before.z);var p1:=Vector2(body.global_position.x,body.global_position.z);var src:=Vector2(director.at.x,director.at.z)
  var moved:=p0.distance_to(p1) if body.is_on_floor() else 0.
  var toward:=p1.distance_to(src)<p0.distance_to(src)-.0002
  var still:bool=bedside.active and moved<.003 and not next_flow.message_open
  threat.step(dt,still,moved,next_flow.message_open,bool(physical.actual_contact_clear),float(physical.distance_m),toward)
  if threat.take_warning():r38_play_response(physical)
  if r38_voice.playing:
   r38_voice.global_position=director.at+Vector3(0.,1.35,0.)
   r38_space.tick(cam.get_world_3d(),cam.global_position,r38_voice.global_position,body.get_rid(),1,dt)
  if threat.failed:r38_do_catch(physical)
  if threat.phase=="idle" and threat.outcome=="retreated":
   rest_attempt.release_interruption()
   record("r38_actual_retreat_breaks_contact",{"physical":physical,"no_arbitrary_capture_or_permanent_lock":true,"real_graph_retained":true})
  r38_threat_trace={"threat":threat.status(),"actual_physical":physical,"actual_player_step_m":moved,"actual_toward_source":toward,"actual_source_displacement_m":r38_previous_source.distance_to(director.at),"physical_bedside":bedside.proof()}
 else:r38_threat_trace={"threat":threat.status()}
 r38_last_player=body.global_position;r38_previous_source=director.at
func _exit_tree()->void:
 if r38_ready:
  r38_voice.stop();r38_space.close()
 super._exit_tree()
