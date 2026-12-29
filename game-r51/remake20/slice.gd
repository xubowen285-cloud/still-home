extends "res://remake19/slice.gd"
## R20: a familiar rule becomes unreliable. The original room, ability to walk, real
## spatial acoustic and existing bowl geometry remain; no forced camera or monster reveal.
const R20_SAVE:="r20_first_watch.cfg"
const HINGE:=Vector3(-1.50732133,1.31207692,1.31567321)
const OPEN_DEG:=48.
const CLOSED_DEG:=-24.
const AJAR_DEG:=-11.
const DOOR_SOURCE:=Vector3(-2.20,1.12,1.10)
const DOOR_SOURCE_2:=Vector3(-1.84,1.12,1.04)
const DOOR_SOURCE_3:=Vector3(-1.55,1.12,.96)
const TENSION_PATH:="res://remake20/audio/first_watch_pressure.wav"
var door:AnimatableBody3D
var door_leaf:MeshInstance3D
var door_handle:MeshInstance3D
var door_angle:=OPEN_DEG
var door_goal:=OPEN_DEG
var door_open_mode:="open"
var door_choice:="open"
var door_move_source:="player"
var door_motion_reported:=false
var phone_light:SpotLight3D
var door_sound:=AudioStreamPlayer3D.new()
var door_space=ACOUSTICS.new()
var tension:=AudioStreamPlayer.new()
var tension_goal:=-60.
var ritual_smokes:Array[MeshInstance3D]=[]
var fresh_incense:MeshInstance3D
var fresh_incense_material:BaseMaterial3D
var fresh_incense_surface:=-1
var fresh_incense_position:=Vector3.ZERO
var insertion_time:=-1.
var ember_out:=false
var r20_board_checked:=false
var r20_table_time:=-1.
var r20_table_look:=0.
var r20_knock_delay:=-1.
var r20_knock_index:=0
var r20_response_branch:=""
var r20_rattle_time:=-1.
var r20_door_rest:=0.
var r20_phone_near_door:=false
var r20_restored_bowl:=false

func _ready()->void:
 super._ready()
 if not active:return
 save_path=OS.get_user_data_dir().path_join(R20_SAVE)
 fresh_incense=ritual.find_child("H_Incense_stick_1",true,false) as MeshInstance3D
 if not fresh_incense:
  stop("R20 actual third incense is missing");return
 fresh_incense_position=fresh_incense.global_position
 for idx in fresh_incense.mesh.get_surface_count():
  var mat:=fresh_incense.get_active_material(idx) as BaseMaterial3D
  if mat and mat.resource_name=="H_tip":
   fresh_incense_surface=idx;fresh_incense_material=mat.duplicate() as BaseMaterial3D
   fresh_incense.set_surface_override_material(idx,fresh_incense_material)
 if fresh_incense_surface<0:
  stop("R20 actual original ember material missing");return
 fresh_incense.visible=stage!="r19_memorial"
 if stage=="r19_phone":
  r20_restored_bowl=true;bowl_witnessed=true;second_seen=true
  second.global_position=original_r19_bowl+Vector3(-BOWL_SHIFT,0,0)
  second.global_rotation=second_rest_rotation+Vector3(0,.04,0)
  second_point=(second.global_transform*second.get_aabb()).get_center()
 elif stage=="r20_recheck_incense":
  call_complete=true;verified_photo=true;invitation_seen=true;r20_restored_bowl=true;bowl_witnessed=true
  second.global_position=original_r19_bowl+Vector3(-BOWL_SHIFT,0,0)
  set_ember(false)
 elif stage=="r20_end":
  call_complete=true;verified_photo=true;invitation_seen=true;r20_restored_bowl=true;bowl_witnessed=true
  second.global_position=original_r19_bowl+Vector3(-BOWL_SHIFT,0,0)
  set_ember(true)
 install_incense_smoke()
 print("R20 independent portable save ",save_path)

func restore()->void:
 var f:=ConfigFile.new()
 if f.load(OS.get_user_data_dir().path_join(R20_SAVE))==OK:
  var s:=str(f.get_value("progress","stage","r19_memorial"))
  if s in ["r19_memorial","r19_phone","r20_recheck_incense","r20_end"]:
   restored=true;stage=s

func save()->bool:
 if qa:return true
 var stable:=stage
 if stable in ["r19_invitation","r20_confirm_kitchen","r20_before_call_table","r20_table_seen"]:stable="r19_memorial"
 elif stable=="r19_call":stable="r19_phone"
 var f:=ConfigFile.new();f.set_value("progress","stage",stable)
 var err:=f.save(save_path)
 if err!=OK:say("保存失败，请确认游戏目录可写。",6.);return false
 return true

func label(top:float,bottom:float,size:int)->Label:
 var l:=super.label(top,bottom,size)
 var font:=load("res://remake20/font/FirstWatchR20.otf") as Font
 if font:l.add_theme_font_override("font",font)
 return l

func make_environment()->void:
 super.make_environment()
 if not active:return
 # Source light is physically inside the glowing flame mesh: it cannot block itself as opaque.
 var flame:=ritual.find_child("H_Flame_2",true,false) as MeshInstance3D
 if not flame:
  stop("Actual flame missing");return
 flame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 for i in flame.mesh.get_surface_count():
  var m:=flame.get_active_material(i) as BaseMaterial3D
  if m and m.emission_enabled:
   var material:=m.duplicate() as BaseMaterial3D
   material.emission_energy_multiplier=1.9
   flame.set_surface_override_material(i,material)
 var oil:=get_node_or_null("R19_ActualOilFlameLight") as OmniLight3D
 if oil:
  oil.light_energy=.18;oil.light_size=.033
 for n in get_children():
  if n is WorldEnvironment:
   n.environment.adjustment_enabled=true
   n.environment.adjustment_saturation=.89
   n.environment.adjustment_contrast=1.035
   n.environment.adjustment_brightness=1.
 # Original door leaf and two actual latch/handle meshes remain unmodified source geometry.
 if not install_real_door():
  stop("R20 actual hinged door assembly missing");return
 # Small light from the player's phone screen held below the field of view, not an
 # invisible room-filling key. Off outside calls; real shadow and distance falloff.
 phone_light=SpotLight3D.new();phone_light.name="R20_PhoneScreenBounce"
 cam.add_child(phone_light);phone_light.position=Vector3(.17,-.25,-.08)
 phone_light.light_color=Color(.78,.88,1.)
 phone_light.light_energy=.10;phone_light.spot_range=2.2;phone_light.spot_angle=76.
 phone_light.spot_attenuation=2.;phone_light.light_size=.035;phone_light.shadow_enabled=true
 phone_light.visible=false

func install_real_door()->bool:
 var names=["polySurface44_M_MainParts_0","polySurface49_M_MainParts_0","polySurface50_M_MainParts_0","polySurface45_M_MainParts_0"]
 var meshes:Array[MeshInstance3D]=[]
 for n in names:
  var m:=house.find_child(n,true,false) as MeshInstance3D
  if not m or not m.mesh:return false
  meshes.append(m)
 door_leaf=meshes[0];door_handle=meshes[1]
 door=AnimatableBody3D.new();door.name="R20_ActualBathroomHingedDoor"
 door.sync_to_physics=false;door.collision_layer=1;door.collision_mask=0
 add_child(door);door.global_position=HINGE
 for m in meshes:m.reparent(door,true)
 # Glass 45 belongs to the leaf, even though source grouped it outside bathroom_door.
 for idx in [0,3]:
  var piece:=meshes[idx];var collider:=CollisionShape3D.new()
  collider.name="ActualLeafCollision" if idx==0 else "ActualDoorGlassCollision"
  collider.shape=piece.mesh.create_trimesh_shape()
  if collider.shape==null:return false
  door.add_child(collider);collider.global_transform=piece.global_transform
  native_collision_count+=1
 door.rotation.y=deg_to_rad(OPEN_DEG)
 return true

func make_audio()->void:
 super.make_audio()
 if not active:return
 # R19's real Master revealed quiet first motif and masking by the player's feet.
 # Change those sources, not the Master and not the peak dynamics of the whole game.
 kitchen_sound.volume_db=-4.
 feet.volume_db=-21.
 rain.volume_db=-23.
 add_child(door_sound);door_sound.name="R20_ActualDoorThresholdFoley"
 door_sound.global_position=DOOR_SOURCE;door_sound.volume_db=-20.;door_sound.unit_size=.9;door_sound.max_distance=10.;door_sound.max_polyphony=1
 if not door_space.install("StillHomeR20DoorSpace",door_sound):
  stop("R20 independent door acoustic bus unavailable");return
 add_child(tension);tension.stream=load(TENSION_PATH) as AudioStream
 tension.volume_db=-60.
 if not tension.stream:stop("Original R20 pressure texture missing")

func install_incense_smoke()->void:
 # Small procedural transparent wisps placed at the measured original ash tips.
 # The newly lit third plume disappears only when that actual ember extinguishes.
 var tips:Array[Vector3]=[Vector3(-3.650007,1.119814,-.617269),Vector3(-3.650007,1.134634,-.650029),Vector3(-3.650007,1.149454,-.682789)]
 var shader:=Shader.new()
 shader.code="""shader_type spatial;
 render_mode unshaded,blend_mix,depth_draw_never,cull_disabled,shadows_disabled;
 uniform float phase=0.0;
 void fragment() {
  float h=1.0-UV.y;
  float bend=(0.13*sin(8.0*h-0.82*TIME+phase)+0.075*sin(19.0*h+0.53*TIME+phase))*h;
  float q=(UV.x-0.5-bend)/(0.045+0.15*h);
  float density=exp(-q*q*1.3)*smoothstep(0.0,0.10,h)*pow(1.0-h,1.4);
  density*=0.72+0.28*sin(17.0*h-1.05*TIME+phase);
  ALBEDO=vec3(0.72,0.69,0.65);
  ALPHA=0.13*density;
 }
 """
 for i in tips.size():
  var wisp:=MeshInstance3D.new();var quad:=QuadMesh.new();quad.size=Vector2(.14,.30);wisp.mesh=quad
  var m:=ShaderMaterial.new();m.shader=shader;m.set_shader_parameter("phase",float(i)*2.17);wisp.material_override=m
  wisp.name="R20_IncenseWisp_"+str(i);wisp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(wisp);wisp.global_position=tips[i]+Vector3(0,.15,0)
  ritual_smokes.append(wisp)
 ritual_smokes[2].visible=fresh_incense.visible and not ember_out

func set_ember(lit:bool)->void:
 if not fresh_incense_material:return
 fresh_incense_material.emission_enabled=lit
 fresh_incense_material.emission_energy_multiplier=3. if lit else 0.
 fresh_incense_material.albedo_color=Color(1.,.06,.003) if lit else Color(.075,.038,.018)
 ember_out=not lit
 if ritual_smokes.size()==3:ritual_smokes[2].visible=lit and fresh_incense.visible

func door_handle_point()->Vector3:
 return (door_handle.global_transform*door_handle.get_aabb()).get_center() if door_handle else HINGE

func door_near()->bool:
 if not door:return false
 var p:=door_handle_point()
 return cam.global_position.distance_to(p)<1.8

func sweep_gap(degrees:float)->float:
 # Conservative enclosing horizontal door line (true leaf length <.86 m), plus its
 # measured real slab thickness. Actual concave shape also collides in the native world.
 var angle:=deg_to_rad(degrees)
 var axis:=Vector2(-.91352579,.40678082)
 var d:=Vector2(cos(angle)*axis.x+sin(angle)*axis.y,-sin(angle)*axis.x+cos(angle)*axis.y)*.87
 var q:=Vector2(body.global_position.x-HINGE.x,body.global_position.z-HINGE.z)
 var amount:=clampf(q.dot(d)/d.length_squared(),0.,1.)
 return (q-d*amount).length()

func request_door(mode:String)->bool:
 if not active or not door_near() or not mode in ["open","closed","ajar"]:return false
 var target:=OPEN_DEG if mode=="open" else CLOSED_DEG if mode=="closed" else AJAR_DEG
 for i in 26:
  if sweep_gap(lerpf(door_angle,target,float(i)/25.))<.285:
   say("先让开门口。",1.2);record("r20_door_player_sweep_refused",{"goal":mode});return false
 door_goal=target;door_choice=mode;door_move_source="player";door_motion_reported=false
 record("r20_player_door_choice",{"mode":mode,"from_deg":door_angle,"goal_deg":target})
 return true

func _unhandled_input(event:InputEvent)->void:
 if not qa and event is InputEventKey and event.pressed and not event.echo:
  if event.physical_keycode==KEY_F:
   request_door("closed" if door_open_mode!="closed" else "open");return
  if event.physical_keycode==KEY_G:
   request_door("ajar");return
 super._unhandled_input(event)

func interact()->void:
 if not active:return
 if stage=="r19_memorial" and clear_look(portrait,1.70,true):
  fresh_incense.visible=true;fresh_incense.global_position=fresh_incense_position+Vector3(0,.19,0);insertion_time=0.
  set_ember(true);super.interact();record("r20_player_adds_original_incense")
 elif stage=="r20_confirm_kitchen" and clear_look(KITCHEN,2.05):
  r20_board_checked=true;stage="r20_before_call_table"
  record("r20_player_verifies_empty_kitchen",{"original_board":str(KITCHEN)})
 elif stage=="r20_table_seen" and bowl_witnessed and clear_look(second_point,1.85):
  stage="r19_phone";record("r20_player_confirms_moved_bowl_before_call");save()
 elif stage=="r20_recheck_incense" and ember_out and clear_look(portrait,1.70,true):
  record("r20_player_verifies_fresh_ember_extinguished")
  set_ember(true);play_file(incense_sound,"incense_03","r20_player_relights_incense")
  stage="r20_end";record("r20_ritual_restored_but_unresolved")
  say("这支香，刚才明明还亮着。",3.0);save()
 else:super.interact()

func timed_beat()->void:
 if stage=="r19_invitation":
  if beat_index<3:
   super.timed_beat();return
  if beat_index==3:
   say("厨房｜奶奶：回来啦，饿不饿？",2.8);invitation_seen=true
   record("impossible_invitation",{"source":str(KITCHEN),"voiced":false});beat_delay=2.8;beat_index+=1;return
  stage="r20_confirm_kitchen";beat_delay=-1.;return
 if stage=="r19_call":
  match beat_index:
   0:
    play_file(phone_sound,"connect","phone_connect")
    phone_message("我：爸……你不是说奶奶走了吗？",2.3);record("player_questions_death");beat_delay=2.3
   1:
    phone_message("爸：她看见你打电话了吗？",2.65);record("father_asks_seen")
    r20_phone_near_door=body.global_position.z>1.50 and body.global_position.x< -1.15 and door_near()
    r20_response_branch=door_open_mode if r20_phone_near_door else "away"
    r20_knock_delay=.28;r20_knock_index=0;beat_delay=2.65
    record("r20_familiar_motif_changes_location",{"door_mode":r20_response_branch,"actual_door_deg":door_angle})
   2:
    phone_message("我：没有。" if call_hidden else "我：可能……",1.7)
    record("player_answers",{"hidden_at_call_start":call_start_hidden,"hidden_until_question":call_hidden});beat_delay=1.7
   3:
    phone_message("爸：别让她知道。就当……什么也没看见。",3.0)
    record("father_warning");beat_delay=3.0
   4:
    phone_label.text="";play_file(phone_sound,"hangup","phone_hangup")
    stage="r20_recheck_incense";call_complete=true;beat_delay=-1.
    set_ember(false);record("r20_fresh_ember_extinguished",{"fresh_incense_visible":fresh_incense.visible,"emission_enabled":fresh_incense_material.emission_enabled,"fresh_plume_visible":ritual_smokes[2].visible if ritual_smokes.size()==3 else false})
    record("call_complete");save()
  beat_index+=1
  return
 super.timed_beat()

func knock_beat()->void:
 if r20_knock_index==0:
  if tension.stream:
   tension.volume_db=-60.;tension.play();tension_goal=-16.
  door_sound.global_position=DOOR_SOURCE if r20_phone_near_door else KITCHEN
  play_file(door_sound,"chop_01","r20_threshold_echo_1")
  r20_knock_delay=.63
 elif r20_knock_index==1:
  door_sound.global_position=DOOR_SOURCE if r20_response_branch=="closed" else DOOR_SOURCE_2 if r20_phone_near_door else KITCHEN
  play_file(door_sound,"chop_02","r20_threshold_echo_2")
  r20_knock_delay=.49
  if r20_response_branch=="closed" and absf(door_angle-CLOSED_DEG)<.6 and sweep_gap(CLOSED_DEG+4.)>.285:
   r20_rattle_time=0.;r20_door_rest=door_angle
   record("r20_closed_door_moves_without_player",{"before_deg":door_angle,"requested_delta_deg":4.})
 elif r20_knock_index==2:
  door_sound.global_position=DOOR_SOURCE if r20_response_branch=="closed" else DOOR_SOURCE_3 if r20_phone_near_door else KITCHEN
  play_file(door_sound,"chop_03","r20_threshold_echo_3")
  r20_knock_delay=-1.
  if r20_phone_near_door and r20_response_branch!="closed":
   record("r20_open_gap_unexplained_passing_sound",{"door_mode":r20_response_branch,"actual_door_deg":door_angle})
 r20_knock_index+=1

func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active or not door or not fresh_incense:return
 if insertion_time>=0.:
  insertion_time+=dt;var t:=minf(insertion_time/.42,1.)
  fresh_incense.global_position=fresh_incense_position+Vector3(0,.19*(1.-t),0)
  if ritual_smokes.size()==3:ritual_smokes[2].global_position=Vector3(-3.650007,1.299454+.19*(1.-t),-.682789)
  if t>=1.:
   insertion_time=-1.;record("r20_incense_seated",{"actual_seat_m":str(fresh_incense.global_position),"ember_lit":fresh_incense_material.emission_enabled})
 if r20_rattle_time>=0.:
  r20_rattle_time+=dt;var t:=minf(r20_rattle_time/.8,1.)
  var a:=r20_door_rest+4.*sin(t*PI)
  if sweep_gap(a)>.285:door_angle=a;door.rotation.y=deg_to_rad(a)
  if t>=1.:
   r20_rattle_time=-1.;door_angle=r20_door_rest;door.rotation.y=deg_to_rad(door_angle)
   record("r20_actual_door_rattle_settled",{"actual_deg":door_angle})
 elif absf(door_angle-door_goal)>.03:
  var candidate:=move_toward(door_angle,door_goal,dt*92.)
  if sweep_gap(candidate)>.285:
   door_angle=candidate;door.rotation.y=deg_to_rad(door_angle)
   if absf(door_angle-door_goal)<.04:
    door_open_mode=door_choice
    if not door_motion_reported:
     door_motion_reported=true;record("r20_actual_door_settled",{"mode":door_open_mode,"actual_deg":door_angle})
  else:
   door_goal=door_angle
   record("r20_player_blocked_door_motion",{"actual_deg":door_angle})
 if acoustics_enabled:door_space.tick(cam.get_world_3d(),cam.global_position,door_sound.global_position,body.get_rid(),1,dt)
 phone_light.visible=stage=="r19_call" or (stage=="r19_memorial" and phone_label.text!="")
 for wisp in ritual_smokes:
  var at:=cam.global_position;at.y=wisp.global_position.y
  if at.distance_squared_to(wisp.global_position)>.0001:wisp.look_at(at,Vector3.UP)
 if r20_knock_delay>=0.:
  r20_knock_delay-=dt
  if r20_knock_delay<=0.:
   r20_knock_delay=-1.;knock_beat()
 if stage!="r19_call":tension_goal=-60.
 tension.volume_db=move_toward(tension.volume_db,tension_goal,dt*15.)
 if tension.volume_db< -59. and tension_goal< -59. and tension.playing:tension.stop()
 if stage=="r20_before_call_table" and r20_table_time<0. and not bowl_witnessed:
  r20_table_look=r20_table_look+dt if real_clear_look_point() else 0.
  if r20_table_look>.32:
   r20_table_time=0.;scrape_sound.global_position=second_point
   play_file(scrape_sound,"table_drag_01","r20_bowl_scrape_before_phone")
   record("r20_autonomous_bowl_before_player_e",{"shift_m":BOWL_SHIFT})
 if r20_table_time>=0.:
  r20_table_time+=dt;var t:=minf(r20_table_time/.72,1.)
  second.global_position=original_r19_bowl+Vector3(-BOWL_SHIFT*t*t*(3.-2.*t),.0007*sin(t*PI),0)
  second.global_rotation=second_rest_rotation+Vector3(0,.04*t,0)
  if t>=1.:
   r20_table_time=-1.;bowl_witnessed=true;second_seen=true
   second.global_position=original_r19_bowl+Vector3(-BOWL_SHIFT,0,0)
   second_point=(second.global_transform*second.get_aabb()).get_center()
   stage="r20_table_seen";record("r20_actual_bowl_settles",{"actual_shift_m":second.global_position.distance_to(original_r19_bowl)})
 match stage:
  "r19_memorial":prompt.text="E　添一炷香" if clear_look(portrait,1.70,true) else ""
  "r20_confirm_kitchen":prompt.text="E　查看砧板" if clear_look(KITCHEN,2.05) else ""
  "r20_table_seen":prompt.text="E　查看自己移动的碗" if clear_look(second_point,1.85) else ""
  "r19_phone":prompt.text="E　给爸打电话" + ("　F 关门/开门　G 留缝" if door_near() else "")
  "r19_call":prompt.text="F 关门/开门　G 留缝" if door_near() else ""
  "r20_recheck_incense":
   prompt.text="E　看看刚添的香" if clear_look(portrait,1.70,true) else ("F 关门/开门　G 留缝" if door_near() else "")
  "r20_end":prompt.text="守夜仍未结束　·　F10 保存退出"

func _exit_tree()->void:
 if is_instance_valid(tension):tension.stop()
 if is_instance_valid(door_sound):door_sound.stop()
 door_space.close()
 super._exit_tree()
