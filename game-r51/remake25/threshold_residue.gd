extends RefCounted
## R25 unknown threshold pressure. A separate phenomenon from the unseen
## walking source: bind ONLY to the actual original three closed-door sounds
## and the real door obstruction already present in game. No new actor asserted.
const ORIGINAL_THRESHOLD:=Vector3(-2.20,1.12,1.10)
const RETRY_S:=1.35
const HEARD_TTL_S:=10.0
var armed:=false
var spent:=false
var heard_at:=-1.
var actual_source:=Vector3.ZERO
var hold_remaining:=0.
var attempts:=0
var trace:Dictionary={}
func v(p:Vector3)->Array:return [p.x,p.y,p.z]
func actual_door_blocks_source(game:Node3D,p:Vector3)->bool:
 var cam:=game.get("cam") as Camera3D
 var body:=game.get("body") as CharacterBody3D
 var door:=game.get("door") as AnimatableBody3D
 if not cam or not body or not door:return false
 var excluded:Array[RID]=[body.get_rid()]
 var ray:=PhysicsRayQueryParameters3D.create(cam.global_position,p,1,excluded)
 var hit:=body.get_world_3d().direct_space_state.intersect_ray(ray)
 if hit.is_empty():return false
 var col:=hit["collider"] as Node
 return is_instance_valid(col) and (col==door or door.is_ancestor_of(col))
func actually_closed(game:Node3D)->bool:
 return str(game.get("door_open_mode"))=="closed" and absf(float(game.get("door_angle"))+24.)<.12
func observe(game:Node3D,dt:float)->void:
 if hold_remaining>0.:
  hold_remaining=maxf(0.,hold_remaining-dt)
  if hold_remaining==0.:
   game.call("record","r25_actual_threshold_pressure_release",{"attempts":attempts,"actual_door_deg":float(game.get("door_angle")),"available_retry":true,"no_automatic_open":true})
 if not spent and not armed:
  if str(game.get("stage"))=="r19_call" and str(game.get("r20_response_branch"))=="closed" and bool(game.get("r20_phone_near_door")):
   var sound:=game.get("door_sound") as AudioStreamPlayer3D
   var angle:=float(game.get("door_angle"))
   # Native original motif third event is real StreamPlayer playback. During
   # the preceding rattle, actual closed leaf is -24..-20deg (proved R20/R24).
   if int(game.get("r20_knock_index"))==3 and float(game.get("r20_knock_delay"))<0. and angle>=-24.12 and angle<=-19.8 and sound and sound.playing and sound.stream and sound.stream.resource_path.get_file()=="chop_03.wav":
    var p:=sound.global_position
    if p.distance_to(ORIGINAL_THRESHOLD)<.02 and actual_door_blocks_source(game,p):
     armed=true;heard_at=float(game.get("elapsed"));actual_source=p
     game.call("record","r25_real_old_threshold_motif_arms_pressure",{"actual_source":v(p),"actual_original_stream":sound.stream.resource_path,"actual_closed_door_occlusion":true,"actual_leaf_deg":angle,"source_identity":"not established, independent from walking source"})
 if armed:
  if float(game.get("elapsed"))-heard_at>HEARD_TTL_S or not actual_door_blocks_source(game,actual_source):
   armed=false;spent=true
   game.call("record","r25_threshold_pressure_disarms_without_event",{"reason":"actual source no longer occluded or elapsed window expired","actual_source":v(actual_source)})
 trace={"armed":armed,"spent":spent,"heard_at":heard_at,"actual_source":v(actual_source),"hold_remaining_s":hold_remaining,"attempts":attempts,"distinct_from_walking_source":true}
func maybe_resist(game:Node3D,mode:String)->bool:
 if not mode in ["open","ajar"] or not bool(game.call("door_near")):return false
 if hold_remaining>0.:
  attempts+=1
  game.call("record","r25_actual_threshold_retry_before_release",{"actual_door_deg":float(game.get("door_angle")),"remaining_s":hold_remaining})
  return true
 if not armed or spent or str(game.get("stage"))!="r20_recheck_incense" or not actually_closed(game):return false
 if float(game.get("elapsed"))-heard_at>HEARD_TTL_S or not actual_door_blocks_source(game,actual_source):return false
 var body:=game.get("body") as CharacterBody3D
 if not body or body.global_position.z<=1.5 or body.global_position.x>=-1.15:return false
 if float(game.get("r20_rattle_time"))>=0.:return false
 var angle:=float(game.get("door_angle"))
 for i in 9:
  if float(game.call("sweep_gap",angle+4.*float(i)/8.))<.285:return false
 var sound:=game.get("door_sound") as AudioStreamPlayer3D
 var click:=load("res://remake22/audio/wood_tick_01.wav") as AudioStream
 if not sound or not click:return false
 # First reachable F/G physically budges the actual closed leaf but fails to
 # open. Use the original native 4-degree rattle/sweep with bounded release.
 # No automatic door state switch or permanent lock; second F after pause
 # invokes original input exactly. Source is prior *actual* motif location.
 armed=false;spent=true;hold_remaining=RETRY_S;attempts=1
 game.set("r20_rattle_time",0.);game.set("r20_door_rest",angle)
 sound.global_position=actual_source;sound.stream=click;sound.play()
 game.call("record","r25_actual_threshold_resists_first_player_open",{"requested_mode":mode,"actual_source":v(actual_source),"actual_door_deg":angle,"actual_native_sweep_deg":4.,"actual_prior_motif_at_s":heard_at,"since_original_motif_s":float(game.get("elapsed"))-heard_at,"actual_door_occluded":true,"source_identity":"unconfirmed, distinct from walking source","max_retry_wait_s":RETRY_S,"no_automatic_open":true,"original_wood_source":click.resource_path})
 return true
