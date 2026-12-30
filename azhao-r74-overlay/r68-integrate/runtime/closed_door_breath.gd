extends "door_evidence.gd"
## Listening beyond the closed leaf. No touch, force, motion, or additional danger.
const BREATH="res://remake38/audio/breath_01.wav"
const BREATH_SHA="7947906450af1f5abb40515716e297738790783fbae638a71f3774672b149253"
var closed_seq:=0
var previous_mode:=""
var last_at:=Vector3.INF
var stationary_s:=0.
var emission_root:=Vector3.INF
func closest_triangle(p:Vector3,a:Vector3,b:Vector3,c:Vector3)->Vector3:
 var best:=Geometry3D.get_closest_point_to_segment(p,a,b)
 for q in [Geometry3D.get_closest_point_to_segment(p,b,c),Geometry3D.get_closest_point_to_segment(p,c,a)]:
  if p.distance_squared_to(q)<p.distance_squared_to(best):best=q
 var n:Vector3=(b-a).cross(c-a)
 if n.length_squared()<1e-12:return best
 var q:Vector3=p-n*((p-a).dot(n)/n.length_squared())
 if n.dot((b-a).cross(q-a))>=-1e-9 and n.dot((c-b).cross(q-b))>=-1e-9 and n.dot((a-c).cross(q-c))>=-1e-9:
  if p.distance_squared_to(q)<p.distance_squared_to(best):best=q
 return best
func actual_leaf_distance(game:Node3D,at:Vector3)->Dictionary:
 var leaf:=game.door_leaf as MeshInstance3D
 if not is_instance_valid(leaf) or not leaf.mesh:return {}
 var faces:=leaf.mesh.get_faces()
 var s:=at+Vector3(0,1.35,0);var nearest:=Vector3.INF;var dist:=INF;var index:=-1
 for i in range(0,faces.size(),3):
  var q:=closest_triangle(s,leaf.to_global(faces[i]),leaf.to_global(faces[i+1]),leaf.to_global(faces[i+2]))
  if q.distance_squared_to(s)<dist:dist=q.distance_squared_to(s);nearest=q;index=i/3
 if not nearest.is_finite() or dist<=1e-8:return {}
 var direction:Vector3=(s-nearest).normalized()
 var p:Vector3=game.body.global_position+Vector3(0,1.35,0)
 return {"leaf_distance_m":sqrt(dist),"leaf_point":nearest,"leaf_triangle":index,"actual_leaf_triangles":faces.size()/3,"player_other_side_dot_m":(p-nearest).dot(direction)}
func cue_context(game:Node3D)->bool:
 if not game.next_flow.message_open:return super.cue_context(game)
 # Only a previously read original message voluntarily reopened through R33.
 # The existing phone label/light remain the actual input and lighting owners.
 if not game.active or not game.r39_ready or game.dawn_installed or game.threat.failed or game.bedside.active:return false
 return game.stage=="r20_end" and game.memory_discovered and game.threat.phase=="idle" and game.next_flow.message_acknowledged and game.next_flow.message_pending and is_instance_valid(game.phone_label) and game.phone_label.is_visible_in_tree() and game.phone_label.text==game.FATHER_TEXT and is_instance_valid(game.phone_light) and game.phone_light.is_visible_in_tree() and absf(game.phone_light.light_energy-.08)<.002
func tick(game:Node3D)->void:
 if not game.r39_ready:return
 var d=game.director;var mode:String=d.stable_mode(game);var at:Vector3=d.at
 if mode=="closed" and previous_mode!="closed":
  closed_seq=d.investigation.accepted_sequence
 previous_mode=mode
 if last_at.is_finite() and at.distance_to(last_at)<.0001:stationary_s+=1./60.
 else:stationary_s=0.
 last_at=at
 if active:
  # The production R38 warning may have replaced our playback earlier on this same tick.
  # Once the warning state owns this voice, do not mutate its stream, playback or bus.
  if game.threat.phase in ["warning_pending","warned","caught"]:
   active=false
   last_report["actual_relinquished_to_original_warning"]=true
   last_report["actual_warning_phase"]=game.threat.phase
   last_report["actual_voice_still_playing"]=game.r38_voice.playing
   game.record("r62_actual_closed_door_breath_ended",proof())
   return
  if at.distance_to(emission_root)>.025 or mode!="closed":
   game.r38_voice.stop();active=false
   last_report["actual_ended_on_source_or_door_change"]=true
   game.record("r62_actual_closed_door_breath_ended",proof())
  elif not game.r38_voice.playing:
   active=false;last_report["actual_clip_ended"]=true
   game.record("r62_actual_closed_door_breath_ended",proof())
  return
 if fired_sequence>0 or not cue_context(game) or mode!="closed" or closed_seq<=0 or stationary_s<.25:return
 var m=d.investigation
 if m.accepted_sequence!=closed_seq or m.phase not in ["investigate","search"] or m.age>=12. or str(m.last_plan.get("destination",""))!="bath_threshold":return
 if m.heard_position.z>1.50 or m.heard_position.z<.55 or m.heard_position.x> -1.15:return
 var r:=collect(game)
 for key in ["actual_closed","actual_same_hinge","actual_source_clear","actual_source_legitimate","actual_player_inside","actual_step_emitted_hidden","actual_door_blocks_ray","actual_rattle_idle","actual_sound_not_busy"]:
  if not r.get(key,false):return
 if int(r.actual_leaf_blocking_rays)!=3 or int(d.last_investigative_step.get("actual_stimulus_sequence",0))!=closed_seq:return
 var heard:Dictionary=r.actual_original_sound_snapshot
 if heard.get("actual_original_source_sha256","")!=STEP_SHA or not heard.get("raw_source_hash_verified",false) or not heard.get("actual_audible",false) or not heard.get("audio_played",false) or not heard.get("actual_occlusion_clear",false):return
 var geo:=actual_leaf_distance(game,at)
 if geo.is_empty() or geo.leaf_distance_m>.80 or geo.player_other_side_dot_m>=-.15:return
 if r.actual_player_sweep_m<=.285 or r.actual_source_sweep_m<=.35:return
 if not game.r38_ready or not is_instance_valid(game.r38_voice) or game.r38_voice.playing or game.threat.phase in ["warning_pending","warned","caught"]:return
 var voice:=game.r38_voice as AudioStreamPlayer3D
 if not voice.stream or voice.stream.resource_path!=BREATH or FileAccess.get_sha256(BREATH)!=BREATH_SHA or absf(voice.stream.get_length()-2.35)>.001:return
 var position:=at+Vector3(0,1.35,0)
 if position.distance_to(game.cam.global_position)>2.4:return
 var space=game.r38_space;var world:World3D=game.cam.get_world_3d()
 var blocked:float=space.blockage(world,game.cam.global_position,position,game.body.get_rid(),1)
 if blocked<.6:return
 voice.global_position=position
 space.smoothed=blocked
 var acoustics:Dictionary=space.tick(world,game.cam.global_position,position,game.body.get_rid(),1,.01667)
 voice.play()
 if not voice.playing:return
 fired_sequence=closed_seq;active=true;emission_root=at
 last_report=r;last_report.merge(geo,true)
 last_report.merge({"actual_breath_source":BREATH,"actual_breath_sha256":BREATH_SHA,"actual_breath_playing":true,"actual_breath_seconds":voice.stream.get_length(),"actual_breath_position":position,"actual_listener":game.cam.global_position,"actual_source_gain_db":voice.volume_db,"actual_source_distance_m":position.distance_to(game.cam.global_position),"actual_space":acoustics,"actual_memory_age_s":m.age,"actual_stationary_seconds":stationary_s,"actual_closed_before_same_accepted_seq":closed_seq,"actual_door_angle":game.door_angle,"no_door_motion_or_contact":true,"no_new_threat_or_live_player_target":true,"existing_voice_and_acoustics":true},true)
 game.record("r62_actual_closed_door_breath_after_real_steps",proof())