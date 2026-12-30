extends RefCounted
## Actual original bathroom door and one native moving source. This is an
## uncertain, non-lethal cue evidence only; no door mutation or audio creation.
const THRESHOLD:=Vector3(-2.10,0.,.85)
const HINGE:=Vector3(-1.50732133,1.31207692,1.31567321)
const STEP_SHA:="b9a55a8fc6ba33aadeb116a3f8daa762d362b28c7361ecf744221f7248416652"
var fired_sequence:=0
var active:=false
var last_report:Dictionary={}
func proof()->Dictionary:return last_report.duplicate(true)
func cue_context(game:Node3D)->bool:
 if not game.active or not game.r39_ready or game.dawn_installed or game.threat.failed or game.bedside.active or game.next_flow.message_open:return false
 # The earlier phone episode is still governed by actual R55 accepted
 # hearing. The later original father's warning is another legitimate
 # opportunity for the same existing listener, before the actual bed rest.
 return game.r53_actual_early_investigation() or (game.stage=="r20_end" and game.next_flow.message_acknowledged and game.memory_discovered)
func before_native_tick(game:Node3D)->void:
 # Prevent the legacy autonomous time-only door cue from racing our causal
 # cue at this particular eligible live sound episode. All other old
 # scenes keep their exact original presence timing.
 if not cue_context(game):return
 var d=game.director
 if d.investigation.accepted_sequence>0 and d.investigation.phase in ["investigate","search"] and d.stable_mode(game)=="closed":
  d.since_door=minf(float(d.since_door),13.)
func source_gap(at:Vector3,degrees:float)->float:
 var angle:=deg_to_rad(degrees)
 var axis:=Vector2(-.91352579,.40678082)
 var d:=Vector2(cos(angle)*axis.x+sin(angle)*axis.y,-sin(angle)*axis.x+cos(angle)*axis.y)*.87
 var q:=Vector2(at.x-HINGE.x,at.z-HINGE.z)
 return (q-d*clampf(q.dot(d)/d.length_squared(),0.,1.)).length()
func geometry(game:Node3D,at:Vector3)->Dictionary:
 var door:=game.door as AnimatableBody3D
 var body:=game.body as CharacterBody3D
 if not is_instance_valid(door) or not is_instance_valid(body):return {}
 var shape:=door.get_node_or_null("ActualLeafCollision") as CollisionShape3D
 var exact:=door.name=="R20_ActualBathroomHingedDoor" and door.global_position.distance_to(HINGE)<.003 and shape!=null and not shape.disabled and shape.shape!=null and door.collision_layer==1 and absf(rad_to_deg(door.rotation.y)-float(game.door_angle))<.02
 var hits:=0
 var world:=body.get_world_3d().direct_space_state
 for height in [.35,.95,1.42]:
  var a:=at+Vector3(0,height,0);var b:=body.global_position+Vector3(0,height,0)
  var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,[body.get_rid()]))
  if not hit.is_empty() and hit.collider==door:hits+=1
 var p_gap:=INF;var s_gap:=INF
 for i in 9:
  var degree:=float(game.door_angle)+4.*float(i)/8.
  p_gap=minf(p_gap,float(game.sweep_gap(degree)));s_gap=minf(s_gap,source_gap(at,degree))
 return {"actual_same_hinge":exact,"actual_door_blocks_ray":hits>=1,"actual_leaf_blocking_rays":hits,"actual_player_sweep_m":p_gap,"actual_source_sweep_m":s_gap}
func source_clear_query(game:Node3D,d,at:Vector3)->bool:
 var player:=game.body as CharacterBody3D
 if Vector2(at.x-player.global_position.x,at.z-player.global_position.z).length()<.85:return false
 var query:=PhysicsShapeQueryParameters3D.new()
 query.shape=d.probe_shape;query.transform=Transform3D(Basis.IDENTITY,at+Vector3(0,.795,0))
 query.collision_mask=1;query.exclude=[player.get_rid()]
 query.collide_with_areas=false;query.collide_with_bodies=true
 if not player.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():return false
 return not d.has_entity() or d.entity.can_move_to(at,0.)
func collect(game:Node3D)->Dictionary:
 var d=game.director
 var m=d.investigation
 var seq:int=m.accepted_sequence
 var foot:Vector3=m.heard_position
 var at:Vector3=d.at
 var p:Vector3=game.body.global_position
 var real_step:Dictionary=d.last_investigative_step
 var cue:Dictionary=real_step.get("source_step",{})
 var plan:Dictionary=m.last_plan
 var heard_ev:Dictionary={}
 for i in range(game.trace.size()-1,maxi(-1,game.trace.size()-240),-1):
  var event:Dictionary=game.trace[i]
  if event.event=="r39_actual_player_step_heard_at_last_position" and int(event.get("physical_audio_model",{}).get("sequence",0))==seq:
   heard_ev=event.physical_audio_model;break
 var fresh:bool=not heard_ev.is_empty() and heard_ev.get("raw_source_hash_verified",false)==true and heard_ev.get("actual_original_source_sha256","")==STEP_SHA and heard_ev.get("audio_played",false)==true and heard_ev.get("actual_audible",false)==true and heard_ev.get("actual_occlusion_clear",false)==true and heard_ev.get("position",Vector3.INF).distance_to(foot)<.001
 # Last accepted footpoint must be on the interior side (as in the old
 # actual R40b history); this is not player live tracking.
 var inside_foot:=foot.z>1.50 and foot.x< -1.15
 var actual_cue_pos:Variant=cue.get("source",[])
 var source_step_point:=Vector3.INF
 if actual_cue_pos is Array and actual_cue_pos.size()==3:source_step_point=Vector3(float(actual_cue_pos[0]),float(actual_cue_pos[1]),float(actual_cue_pos[2]))-Vector3(0,.085,0)
 var legitimate:bool=is_instance_valid(d.source) and source_step_point.is_finite() and source_step_point.distance_to(at)<.52 and d.source.global_position.distance_to(at+Vector3(0,.085,0))<.003 and d.actual_move_count>0 and int(real_step.get("actual_source_step",0))==d.actual_step_count
 var r:Dictionary={"actual_early_context":cue_context(game),"actual_closed":d.stable_mode(game)=="closed" and absf(float(game.door_goal)+24.)<.12,"actual_source_near_threshold":at.distance_to(THRESHOLD)<.035 and Vector2(at.x-HINGE.x,at.z-HINGE.z).length()<=1.0,"actual_old_graph_arrived":d.current=="bath_threshold" and d.target.is_empty() and str(plan.get("destination",""))=="bath_threshold","actual_new_heard_sequence":seq,"actual_same_seq_step":fresh and inside_foot and int(real_step.get("actual_stimulus_sequence",0))==seq,"actual_step_emitted_hidden":cue.get("visible_at_emit",true)==false,"actual_live_memory":m.phase in ["investigate","search"] and m.age<12.,"actual_sound_not_busy":is_instance_valid(d.source) and not d.source.playing,"actual_player_inside":game.body.is_on_floor() and game.door_near() and p.z>1.50 and p.x< -1.15 and Vector2(at.x-p.x,at.z-p.z).length()>=.85,"actual_source_clear":source_clear_query(game,d,at) and not d.is_observed(game,at),"actual_rattle_idle":float(game.r20_rattle_time)<0.,"actual_source_legitimate":legitimate,"actual_source":at,"actual_heard_footpoint":foot,"actual_player":p,"actual_source_footstep":real_step.duplicate(true),"actual_original_sound_snapshot":heard_ev,"actual_original_graph_plan":plan.duplicate(true)}
 r.merge(geometry(game,at),true)
 return r
