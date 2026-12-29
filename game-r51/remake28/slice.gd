extends "res://remake26/slice.gd"
## Independent first-night extension. Movement, inputs, collisions, ritual,
## true door, light and observation remain the untouched R26 implementation.
## The meal is player led; actual original actor and props are separate adapter.
const MEAL_FLOW=preload("res://remake28/meal_beats.gd")
const MEAL_ACTOR=preload("res://remake28/meal_actor.gd")
const R28_SAVE:="r28_first_night.cfg"
var meal=MEAL_FLOW.new()
var performer=MEAL_ACTOR.new()
var meal_trace:Dictionary={}
var meal_sound:=AudioStreamPlayer3D.new()
var meal_trace_index:=0
var meal_gesture_visible_for:=0.
var meal_offer_started:=false
var meal_restored_complete:=false
var meal_restored_choice:=""
var meal_installed:=false
var meal_phone_fact_started:=false
var meal_phone_fact_seconds:=0.
var meal_allow_decline_after:=.75
var meal_active_pose:=""
var meal_proof_delay:=0.
var meal_previous_phase:=""
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join(R28_SAVE)
func _ready()->void:
 super._ready()
 if not active:return
 save_path=portable_r28_path()
 if save_path.is_empty():stop("R28 requires portable game directory");return
 if not performer.install(self):stop("R28 actual original meal performer unavailable");return
 meal_installed=true
 add_child(meal_sound);meal_sound.name="R28_ActualSupperFoley";meal_sound.unit_size=1.;meal_sound.max_distance=11.;meal_sound.volume_db=-12.
 if meal_restored_complete:
  meal.phase=MEAL_FLOW.FINISH;meal.warning_known=true;meal.witness_familiar=true;meal.heard_private_call_fact=true;meal.key_taken=true;meal.choice=meal_restored_choice
 record("r28_meal_source_adapter_installed",{"proof":performer.proof(),"portable_path":save_path,"no_camera_lock":true})
func label(top:float,bottom:float,size:int)->Label:
 var l:=super.label(top,bottom,size)
 var font:=load("res://remake28/font/FirstNightR28.otf") as Font
 if font:l.add_theme_font_override("font",font)
 return l
func restore()->void:
 var path:=portable_r28_path()
 if path.is_empty():return
 var f:=ConfigFile.new()
 if f.load(path)!=OK:return
 var s:=str(f.get_value("progress","stage","r19_memorial"))
 if not s in ["r19_memorial","r19_phone","r20_recheck_incense","r20_end"]:return
 restored=true;stage=s
 restored_lights_out=bool(f.get_value("r22","lights_out",false))
 restored_form_seen=bool(f.get_value("r22","form_seen",false))
 restored_form_changed=bool(f.get_value("r22","form_changed",false))
 meal_restored_complete=stage=="r20_end" and bool(f.get_value("r28","key_taken",false))
 meal_restored_choice=str(f.get_value("r28","choice",""))
 call_hidden=bool(f.get_value("r28","call_hidden",false))
 r20_response_branch=str(f.get_value("r28","door_at_question",""))
func save()->bool:
 if qa:return true
 var path:=portable_r28_path()
 if path.is_empty():say("保存失败，请确认游戏目录可写。",6.);return false
 var stable:=stage
 if stable in ["r19_invitation","r20_confirm_kitchen","r20_before_call_table","r20_table_seen"]:stable="r19_memorial"
 elif stable=="r19_call":stable="r19_phone"
 var f:=ConfigFile.new();f.set_value("progress","stage",stable)
 f.set_value("r22","lights_out",lights_out);f.set_value("r22","form_seen",form_seen);f.set_value("r22","form_changed",form_changed)
 # Intermediate meal phases restart the coherent interaction at its entrance;
 # only the actual key receipt becomes a completed meal checkpoint.
 f.set_value("r28","key_taken",meal.key_taken);f.set_value("r28","choice",meal.choice if meal.key_taken else "")
 f.set_value("r28","call_hidden",call_hidden);f.set_value("r28","door_at_question",r20_response_branch)
 if f.save(path)!=OK:say("保存失败，请确认游戏目录可写。",6.);return false
 return true
func meal_actual_target(which:String,radius:float)->bool:
 var pt:Vector3=performer.target(which)
 if not pt.is_finite() or pt==Vector3.ZERO:return false
 if not near(pt,radius) or cam.is_position_behind(pt):return false
 var viewport_dims:=cam.get_viewport().get_visible_rect().size
 if viewport_dims.x<2. or viewport_dims.y<2.:return false
 var uv:=cam.unproject_position(pt)/viewport_dims
 if uv.x<.07 or uv.x>.93 or uv.y<.08 or uv.y>.92:return false
 var excluded:Array[RID]=[body.get_rid()]
 var q:=PhysicsRayQueryParameters3D.create(cam.global_position,pt,1,excluded)
 var hit:=cam.get_world_3d().direct_space_state.intersect_ray(q)
 if hit.is_empty():return true
 # An actor collision may be in front of the exact skin point; never treat an
 # unrelated wall/table/door as target. Require actual endpoint proximity.
 var h:Vector3=hit["position"]
 return h.distance_to(pt)<.095
func meal_actor_might_be_seen()->bool:
 var p:Vector3=performer.target("seat")
 if not p.is_finite() or p==Vector3.ZERO:return true
 # Existing 16-ray full body observer, plus the actor adapter's actual
 # local target checks. Do not repeat 144 rays/frame for the same body.
 return director.is_observed(self,Vector3(p.x,0.,p.z),true)
func meal_foley(which:String,file:String,tag:String)->void:
 meal_sound.global_position=performer.target(which)
 var path: String="res://remake28/audio/"+file+".wav" if file in ["keys_01","sleeve_01","bowl_03"] else AUDIO+file+".wav"
 var stream:=load(path) as AudioStream
 if not stream:stop("R28 expected original Foley missing: "+file);return
 meal_sound.stream=stream;meal_sound.play();sound_events+=1
 record(tag,{"actual_source":str(meal_sound.global_position),"original_file":path,"duration":stream.get_length(),"spatial":true})
func flush_meal_trace()->void:
 while meal_trace_index<meal.trace.size():
  var item:Dictionary=meal.trace[meal_trace_index];meal_trace_index+=1
  record("r28_"+str(item["event"]),item)
func set_meal_pose(which:String,dt:float)->void:
 meal_active_pose=which
 performer.tick(dt,which)
func interact()->void:
 if not active:return
 if stage!="r20_end" or not meal_installed:
  super.interact();return
 match meal.phase:
  MEAL_FLOW.INVITED:
   if meal_actual_target("bowl",1.82) and meal.pass_bowl(true):
    set_meal_pose("pass",0.)
    meal_foley("bowl","bowl_03","r28_accepts_offered_bowl_actual_tableware")
  MEAL_FLOW.GESTURE:
   if meal_actual_target("hand",1.65) and meal.respond(true,true):
    set_meal_pose("gesture",0.)
    meal_foley("hand","sleeve_01","r28_responded_to_actual_hand")
  MEAL_FLOW.OFFER:
   if meal_actual_target("key",1.72) and performer.take_key() and meal.take_key(true):
    set_meal_pose("withdraw",0.)
    meal_foley("key","keys_01","r28_actual_key_and_arm_withdraw")
    say("去里屋看看那盒旧录像。",3.5);save()
  _:
   pass
 flush_meal_trace()
func tick_meal(dt:float)->void:
 if stage!="r20_end" or not meal_installed:return
 meal.step(dt)
 match meal.phase:
  MEAL_FLOW.WAIT:
   if not meal_actor_might_be_seen() and meal.elapsed_here>=.40 and performer.show_at_table() and meal.begin(call_complete,false):
    set_meal_pose("idle",0.)
    meal_foley("bowl","chop_01","r28_normal_supper_source")
    say("奶奶：给你留着呢，过来吃饭。",3.6)
  MEAL_FLOW.INVITED:
   set_meal_pose("idle",dt)
  MEAL_FLOW.PASSING:
   set_meal_pose("pass",dt)
   if performer.beat_done("pass") and meal.reveal_gesture(true):
    set_meal_pose("gesture",0.)
    say("奶奶：小指头还和小时候一样。",3.5)
  MEAL_FLOW.GESTURE:
   set_meal_pose("gesture",dt)
   if performer.beat_done("gesture"):
    if meal_actual_target("hand",1.82):
     meal_gesture_visible_for+=dt
     if meal_gesture_visible_for>=.25:meal.witness_gesture(true)
    elif not meal.witness_familiar:
     meal_gesture_visible_for=0.
   # The player may simply step back after seeing the familiar gesture.
   # That is a distinct physical choice, not a timeout or failed QTE.
   if meal.witness_familiar and meal.elapsed_here>=meal_allow_decline_after:
    var hand_pt:Vector3=performer.target("hand")
    var gap:=Vector2(body.global_position.x-hand_pt.x,body.global_position.z-hand_pt.z).length()
    if gap>1.85 and meal.respond(false,true):
     set_meal_pose("withdraw",0.)
     meal_foley("hand","sleeve_01","r28_player_withdraws_from_actual_gesture")
  MEAL_FLOW.RESPOND:
   var pose_name:="gesture" if meal.choice=="accepted_pinky" and meal.elapsed_here<.50 else "withdraw"
   if not meal_phone_fact_started:
    set_meal_pose(pose_name,dt)
    if meal.elapsed_here>=.66 and performer.beat_done("withdraw"):
     if meal.expose_phone_fact(true):
      meal_phone_fact_started=true;meal_phone_fact_seconds=0.
      # She knows the call even on a verified hidden route. Ambiguous when
      # player actually exposed the call, never claim otherwise.
      say("奶奶：关着门打电话，你爸说了些什么？" if call_hidden and r20_response_branch=="closed" else "奶奶：刚才打给你爸了？",4.2)
      record("r28_private_call_knowledge",{"call_hidden_actual":call_hidden,"door_at_question":r20_response_branch,"voice_track_original_public_muted":true})
   else:
    meal_phone_fact_seconds+=dt
    if meal_phone_fact_seconds<4.2:set_meal_pose("idle",dt)
    else:
     if not meal_offer_started:
      meal_offer_started=true;set_meal_pose("offer",0.)
      say("奶奶：里屋柜子那盒录像，你小时候爱看。",3.8)
     set_meal_pose("offer",dt)
     if performer.beat_done("offer"):meal.offer_key(true)
  MEAL_FLOW.OFFER:
   set_meal_pose("offer",dt)
  MEAL_FLOW.FINISH:
   if not meal_restored_complete:set_meal_pose("withdraw",dt)
 flush_meal_trace()
 meal_proof_delay-=dt
 if meal_previous_phase!=meal.phase or meal_proof_delay<=0.:
  meal_proof_delay=.25;meal_previous_phase=meal.phase
  meal_trace={"flow":meal.status(),"actor":performer.proof(),"actual_pose":meal_active_pose,"actual_player":[body.global_position.x,body.global_position.y,body.global_position.z],"actual_key_point":str(performer.target("key"))}
 # Only the actual interaction target announces a prompt. No distant quest card.
 match meal.phase:
  MEAL_FLOW.INVITED:prompt.text="E　接碗" if meal_actual_target("bowl",1.82) else ""
  MEAL_FLOW.GESTURE:prompt.text="E　回应她的小指" if meal.witness_familiar and meal_actual_target("hand",1.65) else ""
  MEAL_FLOW.OFFER:prompt.text="E　接过钥匙" if meal_actual_target("key",1.72) else ""
  MEAL_FLOW.FINISH:prompt.text="F10 保存退出"
  _:prompt.text=""
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if active:tick_meal(dt)
func _exit_tree()->void:
 if is_instance_valid(meal_sound):meal_sound.stop()
 super._exit_tree()
