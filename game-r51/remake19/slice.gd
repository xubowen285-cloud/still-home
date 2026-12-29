extends "res://remake18/slice.gd"
## First watch. The impossible event violates a real family ritual.
## All movement and collision remain native R18. No jump scare, fixed camera or forced dialogue failure.
const KITCHEN:=Vector3(-.14018,.93014,-2.79998)
const KITCHEN_EYE:=Vector3(-.14018,1.60,-2.16)
const AUDIO:="res://remake19/audio/"
const R19_RITUAL:="res://remake19/ritual/ritual.gltf"
const BOWL_SHIFT:=.16
const R19_SAVE:="r19_first_watch.cfg"
var kitchen_sound:=AudioStreamPlayer3D.new()
var incense_sound:=AudioStreamPlayer3D.new()
var phone_sound:=AudioStreamPlayer.new()
var scrape_sound:=AudioStreamPlayer3D.new()
var kitchen_space=ACOUSTICS.new()
var trace:Array[Dictionary]=[]
var beat_delay:=-1.
var beat_index:=0
var call_hidden:=false
var call_start_hidden:=false
var call_exposure_time:=0.
var call_ray:=""
var phone_label:Label
var pending_q:=""
var ritual:Node3D
var altar_focus:=Vector3(-3.63,.98,-1.07)
var quiet_time:=0.
var r19_motion_time:=-1.
var original_r19_bowl:=Vector3.ZERO
var verified_photo:=false
var invitation_seen:=false
var call_complete:=false
var bowl_witnessed:=false
var saved_stage:=""
var restored:=false

func record(kind:String,extra:Dictionary={})->void:
 var event={"event":kind,"seconds":elapsed,"stage":stage,"position":[body.position.x,body.position.y,body.position.z]}
 event.merge(extra);trace.append(event);print("R19_BEAT ",JSON.stringify(event))

func _ready()->void:
 stage="r19_memorial"
 super._ready()
 if not active:return
 save_path=OS.get_user_data_dir().path_join(R19_SAVE)
 original_r19_bowl=second_rest
 if not restored:
  stage="r19_memorial"
  face(portrait)
  phone_message("爸：奶奶今早走了。你回去守一夜，香别断。",7.)
  record("father_death_message")
 elif stage=="r19_memorial":
  face(portrait);phone_message("爸：奶奶今早走了。你回去守一夜，香别断。",7.)
 elif stage=="r19_invitation" or stage=="r19_phone":
  stage="r19_phone";invitation_seen=true;verified_photo=true
  say("厨房刚才传来了熟悉的声音。",3.)
 elif stage=="r19_return":
  call_complete=true;invitation_seen=true;verified_photo=true;quiet_time=0.
 elif stage=="r19_end":
  call_complete=true;invitation_seen=true;verified_photo=true;bowl_witnessed=true;second_seen=true
  second.global_position=original_r19_bowl+Vector3(-BOWL_SHIFT,.0007,0)
  second.global_rotation=second_rest_rotation+Vector3(0,.04,0)
  second_point=(second.global_transform*second.get_aabb()).get_center()
 print("R19 portable path ",save_path)

func restore()->void:
 var f:=ConfigFile.new()
 if f.load(OS.get_user_data_dir().path_join(R19_SAVE))==OK:
  var s:=str(f.get_value("progress","stage","r19_memorial"))
  if not s in ["r19_memorial","r19_invitation","r19_phone","r19_return","r19_end"]:return
  restored=true;stage="r19_memorial" if s=="r19_invitation" else s

func save()->bool:
 if qa:return true
 var stable:=stage
 if stable=="r19_invitation":stable="r19_memorial"
 if stable=="r19_call":stable="r19_phone"
 if stable=="r19_anomaly":stable="r19_return"
 var f:=ConfigFile.new();f.set_value("progress","stage",stable)
 var err:=f.save(save_path)
 if err!=OK:say("保存失败，请确认游戏目录可写。",6.);return false
 saved_stage=stable;return true

func make_environment()->void:
 super.make_environment()
 if not active:return
 var kitchen:=get_node_or_null("R16_Downlight_0") as SpotLight3D
 var dining:=get_node_or_null("R16_Downlight_1") as SpotLight3D
 var shade:=get_node_or_null("R16_Diffuser_0") as MeshInstance3D
 if not kitchen or not dining or not shade:
  stop("R19 requires actual R16 practical fixtures");return
 # Dusk rain: retain readable cold sky/roof, one occupied room practical, and a dark adjacent working zone.
 kitchen.light_energy=0.
 var shade_mat:=shade.material_override.duplicate() as StandardMaterial3D
 shade_mat.emission_enabled=false;shade.material_override=shade_mat
 dining.light_color=Color(1.,.88,.72);dining.light_energy=.94
 for n in get_children():
  if n is WorldEnvironment:
   n.environment.background_energy_multiplier=.27;n.environment.ambient_light_energy=.17
  if n is SpotLight3D and (str(n.name).begins_with("R16_EastPane") or str(n.name)=="R16_SouthAperture"):
   n.light_energy=.30
 var memorial:=load(R19_RITUAL) as PackedScene if ResourceLoader.exists(R19_RITUAL) else null
 if not memorial:stop("R19 requires approved original physical incense memorial module");return
 ritual=memorial.instantiate();ritual.name="R19_Ritual";add_child(ritual)
 ritual.global_transform=Transform3D.IDENTITY
 var glow:=ritual.find_child("H_Flame_2",true,false) as Node3D
 var incense:=ritual.find_child("H_Tripod_incense_burner",true,false) as Node3D
 if not glow or not incense:stop("R19 actual ritual node missing");return
 altar_focus=incense.global_position+Vector3(0,.12,0)
 var flame_light:=OmniLight3D.new();flame_light.name="R19_ActualOilFlameLight";add_child(flame_light)
 flame_light.global_position=Vector3(-3.65,.905333,-1.481062)
 flame_light.light_color=Color(1.,.57,.25);flame_light.light_energy=.26;flame_light.omni_range=1.35
 flame_light.omni_attenuation=1.70;flame_light.shadow_enabled=true;flame_light.light_size=.015

func label(top:float,bottom:float,size:int)->Label:
 var l:=super.label(top,bottom,size)
 var full:=load("res://remake19/font/FirstWatchR19.otf") as Font
 if full:l.add_theme_font_override("font",full)
 return l

func make_ui()->void:
 super.make_ui()
 phone_label=label(.11,.24,22)
 phone_label.add_theme_color_override("font_color",Color("#d6decd"))
 phone_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 phone_label.anchor_left=.41;phone_label.anchor_right=.94
 phone_label.text=""
 
func phone_message(txt:String,duration:float)->void:
 phone_label.text=txt;phone_label.show()
 pending_q=txt
 # Phone label uses its own countdown; inherited subtitle remains independent.
 phone_label.set_meta("remaining",duration)

func make_audio()->void:
 super.make_audio()
 if not active:return
 for p in [kitchen_sound,incense_sound,scrape_sound]:
  add_child(p);p.max_polyphony=1;p.unit_size=1.;p.max_distance=12.
 kitchen_sound.name="R19_ActualKitchenBoard";kitchen_sound.position=KITCHEN;kitchen_sound.volume_db=-14.
 incense_sound.position=altar_focus;incense_sound.volume_db=-14.
 scrape_sound.volume_db=-15.
 add_child(phone_sound);phone_sound.volume_db=-20.
 if not kitchen_space.install("StillHomeR19KitchenSpace",kitchen_sound):stop("R19 kitchen spatial bus unavailable")

func play_file(p:Node,file:String,tag:String)->void:
 var s:=load(AUDIO+file+".wav") as AudioStream
 if not s:stop("R19 missing original audio "+file);return
 p.stream=s;p.play();sound_events+=1
 var extra={"file":file,"duration":s.get_length(),"spatial":p is AudioStreamPlayer3D}
 if p is AudioStreamPlayer3D:extra["source"]=[p.global_position.x,p.global_position.y,p.global_position.z]
 record(tag,extra)

func clear_look(target:Vector3,radius:float,front_x:bool=false)->bool:
 if front_x and cam.global_position.x<portrait.x+.18:return false
 if not near(target,radius) or cam.is_position_behind(target):return false
 var dims:=cam.get_viewport().get_visible_rect().size
 if dims.x<2 or dims.y<2:return false
 var uv:=cam.unproject_position(target)/dims
 if uv.x<.09 or uv.x>.91 or uv.y<.10 or uv.y>.90:return false
 var except:Array[RID]=[body.get_rid()]
 var ray:=PhysicsRayQueryParameters3D.create(cam.global_position,target,1,except)
 return body.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func check_call_cover()->bool:
 var except:Array[RID]=[body.get_rid()]
 var query:=PhysicsRayQueryParameters3D.create(KITCHEN_EYE,cam.global_position,1,except)
 var hit:=body.get_world_3d().direct_space_state.intersect_ray(query)
 call_ray=str(hit.get("collider").name) if not hit.is_empty() else ""
 return not hit.is_empty()

func interact()->void:
 if not active:return
 if stage=="r19_memorial" and clear_look(portrait,1.70,true):
  verified_photo=true;stage="r19_invitation";beat_index=0;beat_delay=1.55
  incense_sound.position=altar_focus
  play_file(incense_sound,"incense_03","player_checks_incense")
  say("奶奶，我回来了。",2.2);record("player_confirms_memorial")
  save()
 elif stage=="r19_phone":
  call_hidden=check_call_cover();call_start_hidden=call_hidden;call_exposure_time=0.;stage="r19_call";beat_index=0;beat_delay=2.15
  play_file(phone_sound,"dial","player_calls_father")
  record("phone_line_of_sight",{"hidden":call_hidden,"collider":call_ray})
  phone_message("正在给爸打电话…",2.16)
 elif stage=="r19_anomaly" and bowl_witnessed and clear_look(second_point,1.85):
  stage="r19_end";record("player_confirms_moved_bowl")
  say("这只碗，奶奶每次都留给我。",4.);save()

func timed_beat()->void:
 if stage=="r19_invitation":
  match beat_index:
   0:play_file(kitchen_sound,"chop_01","kitchen_chop_1");beat_delay=.63
   1:play_file(kitchen_sound,"chop_02","kitchen_chop_2");beat_delay=.49
   2:play_file(kitchen_sound,"chop_03","kitchen_chop_3");beat_delay=1.1
   3:
    say("厨房｜奶奶：回来啦，饿不饿？",4.2)
    invitation_seen=true;record("impossible_invitation",{"source":str(KITCHEN),"voiced":false})
    beat_delay=4.2
   4:stage="r19_phone";beat_delay=-1.;save()
  beat_index+=1
 elif stage=="r19_call":
  match beat_index:
   0:
    play_file(phone_sound,"connect","phone_connect")
    phone_message("我：爸……你不是说奶奶走了吗？",3.3);record("player_questions_death");beat_delay=3.3
   1:
    phone_message("爸：她看见你打电话了吗？",3.4);record("father_asks_seen");beat_delay=3.4
   2:
    phone_message("我：没有。" if call_hidden else "我：可能……",2.1)
    record("player_answers",{"hidden_at_call_start":call_start_hidden,"hidden_until_question":call_hidden});beat_delay=2.1
   3:
    phone_message("爸：先别让她知道。你就当……什么都没看见。",4.6)
    record("father_warning");beat_delay=4.6
   4:
    phone_label.text="";play_file(phone_sound,"hangup","phone_hangup")
    stage="r19_return";call_complete=true;quiet_time=1.55;beat_delay=-1.
    record("call_complete");save()
  beat_index+=1

func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active or not phone_label or second==null:return
 if phone_label.has_meta("remaining"):
  var rem:=float(phone_label.get_meta("remaining"))-dt
  phone_label.set_meta("remaining",rem)
  if rem<=0.:phone_label.text=""
 if acoustics_enabled and is_instance_valid(kitchen_sound):
  kitchen_space.tick(cam.get_world_3d(),cam.global_position,kitchen_sound.global_position,body.get_rid(),1,dt)
 if stage=="r19_call" and beat_index<=1 and call_hidden:
  call_exposure_time=call_exposure_time+dt if not check_call_cover() else 0.
  if call_exposure_time>=.30:
   call_hidden=false;record("player_steps_into_kitchen_line_of_sight",{"hidden_at_call_start":call_start_hidden})
 if beat_delay>=0.:
  beat_delay-=dt
  if beat_delay<=0.:beat_delay=-1.;timed_beat()
 if stage=="r19_return" and call_complete:
  quiet_time=maxf(0.,quiet_time-dt)
  if quiet_time<=0.:
   looking_time=looking_time+dt if real_clear_look_point() else 0.
   if looking_time>.32:
    stage="r19_anomaly";r19_motion_time=0.;second_started=true
    scrape_sound.position=second_point;play_file(scrape_sound,"table_drag_01","autonomous_bowl_scrape")
    record("bowl_moves_before_player_e",{"shift_m":BOWL_SHIFT})
 if stage=="r19_anomaly" and r19_motion_time>=0.:
  r19_motion_time+=dt
  var t:=minf(r19_motion_time/.72,1.)
  second.global_position=original_r19_bowl+Vector3(-BOWL_SHIFT*t*t*(3.-2.*t),.0007*sin(t*PI),0)
  second.global_rotation=second_rest_rotation+Vector3(0,.04*t,0)
  if t>=1.:
   r19_motion_time=-1.;bowl_witnessed=true;second_seen=true
   second.global_position=original_r19_bowl+Vector3(-BOWL_SHIFT,0,0)
   second_point=(second.global_transform*second.get_aabb()).get_center()
   record("bowl_settles",{"actual_shift_m":second.global_position.distance_to(original_r19_bowl)})
 match stage:
  "r19_memorial":prompt.text="E　看看遗照，守香" if clear_look(portrait,1.70,true) else ""
  "r19_phone":prompt.text="E　给爸打电话（避开厨房视线）"
  "r19_anomaly":prompt.text="E　查看这只碗" if bowl_witnessed and clear_look(second_point,1.85) else ""
  "r19_end":prompt.text="守夜仍未结束　·　F10 保存退出"
  _:prompt.text=""

func _exit_tree()->void:
 for p in [kitchen_sound,incense_sound,scrape_sound,phone_sound]:
  if is_instance_valid(p):p.stop()
 kitchen_space.close()
 super._exit_tree()
