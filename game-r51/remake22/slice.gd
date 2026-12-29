extends "res://remake21/slice.gd"
## R22: continuous uncertain space and a real moonlit, identity-unconfirmed bedside shape.
## All original R20 story beats, player body and physical door remain.
const R22_SAVE:="r22_first_watch.cfg"
const PRESENCE=preload("res://remake22/presence_director.gd")
const BED_SCENE:="res://remake22/bedroom/bed.gltf"
const FORM_SCENE:="res://remake22/presence_form.glb"
const FORM_START:=Vector3(1.75,.002,2.55)
const FORM_END:=Vector3(1.75,.002,2.41)
var director=PRESENCE.new()
var bed_module:Node3D
var bed_collider:StaticBody3D
var shadow_form:AnimatableBody3D
var actual_switch:MeshInstance3D
var switch_point:=Vector3.ZERO
var switch_sound:=AudioStreamPlayer3D.new()
var warm_lamp:SpotLight3D
var warm_diffuser:MeshInstance3D
var warm_diffuser_mat:BaseMaterial3D
var original_warm_energy:=0.
var lights_out:=false
var restored_lights_out:=false
var restored_form_changed:=false
var restored_form_seen:=false
var form_seen:=false
var form_changed:=false
var form_reseen:=false
var form_out_time:=0.
var form_moving:=false
var form_hold_logged:=false
var r22_trace_state:Dictionary={}

func portable_r22_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join(R22_SAVE)

func _ready()->void:
 super._ready()
 if not active:return
 save_path=portable_r22_path()
 if save_path.is_empty():stop("R22 requires portable game path");return
 if not install_bedroom():stop("R22 real original bed/form/lighting module missing");return
 if not director.install(self):stop("R22 actual presence graph/audio failed");return
 if restored:
  lights_out=restored_lights_out;warm_lamp.light_energy=0. if lights_out else original_warm_energy
  warm_diffuser_mat.emission_enabled=not lights_out
  form_seen=restored_form_seen;form_changed=restored_form_changed
  if form_changed:shadow_form.global_position=FORM_END;shadow_form.rotation.y=.22
 print("R22 game-root portable save ",save_path)

func restore()->void:
 var path:=portable_r22_path()
 if path.is_empty():return
 var f:=ConfigFile.new()
 if f.load(path)==OK:
  var s:=str(f.get_value("progress","stage","r19_memorial"))
  if s in ["r19_memorial","r19_phone","r20_recheck_incense","r20_end"]:
   restored=true;stage=s
   restored_lights_out=bool(f.get_value("r22","lights_out",false))
   restored_form_seen=bool(f.get_value("r22","form_seen",false))
   restored_form_changed=bool(f.get_value("r22","form_changed",false))

func save()->bool:
 if qa:return true
 var stable:=stage
 if stable in ["r19_invitation","r20_confirm_kitchen","r20_before_call_table","r20_table_seen"]:stable="r19_memorial"
 elif stable=="r19_call":stable="r19_phone"
 var f:=ConfigFile.new();f.set_value("progress","stage",stable)
 f.set_value("r22","lights_out",lights_out);f.set_value("r22","form_seen",form_seen);f.set_value("r22","form_changed",form_changed)
 if f.save(save_path)!=OK:say("保存失败，请确认游戏目录可写。",6.);return false
 return true

func label(top:float,bottom:float,size:int)->Label:
 var l:=super.label(top,bottom,size)
 var font:=load("res://remake22/font/FirstWatchR22.otf") as Font
 if font:l.add_theme_font_override("font",font)
 return l

func install_bedroom()->bool:
 var bed_pack:=load(BED_SCENE) as PackedScene if ResourceLoader.exists(BED_SCENE) else null
 var form_pack:=load(FORM_SCENE) as PackedScene if ResourceLoader.exists(FORM_SCENE) else null
 if not bed_pack or not form_pack:return false
 bed_module=bed_pack.instantiate();bed_module.name="R22_RealRecoveredOriginalBed";add_child(bed_module)
 bed_module.global_transform=Transform3D.IDENTITY
 if bed_module.find_children("*","MeshInstance3D",true,false).size()!=6:return false
 # Conservative measured original bed footprint, actual frame legs and blanket geometry retained.
 bed_collider=StaticBody3D.new();bed_collider.name="R22_ActualBedPhysicalFootprint";add_child(bed_collider)
 bed_collider.global_position=Vector3(3.284,.353,2.208)
 var shape:=BoxShape3D.new();shape.size=Vector3(1.652,.706,1.976)
 var c:=CollisionShape3D.new();c.shape=shape;bed_collider.add_child(c);native_collision_count+=1
 shadow_form=AnimatableBody3D.new();shadow_form.name="R22_UnknownStandingFormPhysical";shadow_form.sync_to_physics=false;shadow_form.collision_layer=1;shadow_form.collision_mask=0
 add_child(shadow_form);shadow_form.global_position=FORM_START
 var mesh:=form_pack.instantiate() as Node3D
 if not mesh:return false
 shadow_form.add_child(mesh);mesh.transform=Transform3D.IDENTITY
 # Original clothed silhouette faces +Z toward actual south window, not the player.
 shadow_form.rotation.y=0.
 var cap:=CapsuleShape3D.new();cap.radius=.21;cap.height=1.50
 var fc:=CollisionShape3D.new();fc.shape=cap;fc.position.y=.76;shadow_form.add_child(fc);native_collision_count+=1
 actual_switch=house.find_child("Switch4_M_LivingRoom_0",true,false) as MeshInstance3D
 warm_lamp=get_node_or_null("R16_Downlight_1") as SpotLight3D
 warm_diffuser=get_node_or_null("R16_Diffuser_1") as MeshInstance3D
 var moon:=get_node_or_null("R16_SouthAperture") as SpotLight3D
 if not actual_switch or not warm_lamp or not warm_diffuser or not moon:return false
 switch_point=(actual_switch.global_transform*actual_switch.get_aabb()).get_center()
 warm_diffuser_mat=warm_diffuser.material_override.duplicate() as BaseMaterial3D
 warm_diffuser.material_override=warm_diffuser_mat
 original_warm_energy=warm_lamp.light_energy
 # One real cold night aperture (south window z3.436), not a camera light or global black filter.
 moon.light_color=Color(.56,.69,.91);moon.light_energy=.46
 for n in get_children():
  if n is WorldEnvironment:
   n.environment.background_energy_multiplier=.11;n.environment.ambient_light_energy=.13
 add_child(switch_sound);switch_sound.name="R22_RealSwitchClickSource";switch_sound.global_position=switch_point
 switch_sound.stream=load("res://remake22/audio/wood_tick_01.wav") as AudioStream
 switch_sound.volume_db=-17.;switch_sound.unit_size=.8;switch_sound.max_distance=5.
 if not switch_sound.stream:return false
 record("r22_recovered_bed_and_moonlit_form",{"bed_meshes":6,"actual_form_position":[shadow_form.global_position.x,shadow_form.global_position.y,shadow_form.global_position.z],"actual_window_source":[moon.global_position.x,moon.global_position.y,moon.global_position.z],"actual_switch":[switch_point.x,switch_point.y,switch_point.z],"identity":"unconfirmed"})
 return true

func light_switch_readable()->bool:
 if not actual_switch or not near(switch_point,1.72):return false
 var exclude:Array[RID]=[body.get_rid()]
 var ray:=PhysicsRayQueryParameters3D.create(cam.global_position,switch_point,1,exclude)
 var hit:=body.get_world_3d().direct_space_state.intersect_ray(ray)
 if hit.is_empty():return true
 var hit_point:Vector3=hit["position"];return hit_point.distance_to(switch_point)<.10

func request_light()->bool:
 if not active or not light_switch_readable():return false
 lights_out=not lights_out
 warm_lamp.light_energy=0. if lights_out else original_warm_energy
 warm_diffuser_mat.emission_enabled=not lights_out
 switch_sound.play()
 record("r22_player_physical_light_switch",{"lights_out":lights_out,"actual_overhead_energy":warm_lamp.light_energy,"actual_switch":[switch_point.x,switch_point.y,switch_point.z],"moon_source_unchanged":true})
 return true

func _unhandled_input(event:InputEvent)->void:
 if not qa and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_L:
  request_light();return
 super._unhandled_input(event)

func form_visible_at(p:Vector3)->bool:
 if not shadow_form:return false
 return director.is_observed(self,p,false,shadow_form.get_rid())

func form_story_visible(p:Vector3)->bool:
 # Real upper body rays and in-frame head/chest, not empty space above silhouette.
 if not shadow_form or cam.global_position.distance_to(p)>4.5:return false
 var dims:=cam.get_viewport().get_visible_rect().size
 if dims.x<2 or dims.y<2:return false
 var hits:=0
 for off in [Vector3(0,1.18,0),Vector3(0,1.42,0),Vector3(.13,1.2,0),Vector3(-.13,1.2,0)]:
  var point:Vector3=p+off
  if cam.is_position_behind(point):continue
  var uv:=cam.unproject_position(point)/dims
  if uv.x<.08 or uv.x>.92 or uv.y<.08 or uv.y>.92:continue
  var exclude:Array[RID]=[body.get_rid(),shadow_form.get_rid()]
  var ray:=PhysicsRayQueryParameters3D.create(cam.global_position,point,1,exclude)
  if body.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():hits+=1
 return hits>=2

func tick_form(dt:float)->void:
 if not shadow_form:return
 var pos:=shadow_form.global_position
 var visible:=form_visible_at(pos)
 if lights_out and form_story_visible(pos) and not form_seen:
  form_seen=true;form_out_time=0.
  record("r22_player_observes_moonlit_unknown_form",{"actual_form_position":[pos.x,pos.y,pos.z],"camera_rear_relative_to_form":shadow_form.global_basis.z.dot((cam.global_position-pos).normalized())<-.25,"actual_player_camera":[cam.global_position.x,cam.global_position.y,cam.global_position.z],"actual_overhead_energy":warm_lamp.light_energy})
 if form_seen and lights_out and form_story_visible(pos) and form_changed and not form_reseen:
  form_reseen=true
  record("r22_player_reobserves_changed_unknown_form",{"actual_form_position":[pos.x,pos.y,pos.z],"actual_displacement_m":pos.distance_to(FORM_START)})
 if not form_seen or form_changed or not lights_out:return
 if visible:form_out_time=0.
 else:form_out_time+=dt
 if not form_moving and form_out_time>1.42 and not visible and body.global_position.distance_to(pos)>1.20:
  form_moving=true;form_hold_logged=false
  record("r22_form_begins_unseen_change",{"actual_before":[pos.x,pos.y,pos.z],"unobserved_duration_s":form_out_time})
 if form_moving:
  var next:=pos.move_toward(FORM_END,.24*dt)
  if visible or form_visible_at(next) or body.global_position.distance_to(next)<1.20:
   if not form_hold_logged:
    form_hold_logged=true
    record("r22_form_holds_while_observed",{"actual_position":[pos.x,pos.y,pos.z]})
   return
  shadow_form.global_position=next
  shadow_form.rotation.y=.22*clampf(pos.distance_to(FORM_START)/FORM_START.distance_to(FORM_END),0.,1.)
  if next.distance_to(FORM_END)<.001:
   form_moving=false;form_changed=true
   record("r22_actual_unseen_form_changes_position",{"actual_after":[next.x,next.y,next.z],"actual_shift_m":next.distance_to(FORM_START),"visible_when_moved":false})

func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active or not shadow_form:return
 director.tick(self,dt);tick_form(dt)
 if light_switch_readable():
  var light_action:="L　开灯" if lights_out else "L　熄灯"
  prompt.text=light_action if prompt.text.is_empty() else prompt.text+"　|　"+light_action
 r22_trace_state=director.trace.duplicate(true)
 var p:=shadow_form.global_position
 r22_trace_state.merge({"lights_out":lights_out,"actual_overhead_energy":warm_lamp.light_energy,"actual_switch":[switch_point.x,switch_point.y,switch_point.z],"actual_form_position":[p.x,p.y,p.z],"actual_form_yaw":shadow_form.rotation.y,"form_visible_now":form_visible_at(p),"form_seen":form_seen,"form_changed":form_changed,"form_reseen":form_reseen,"form_out_time":form_out_time,"form_moving":form_moving,"form_identity":"unconfirmed","actual_actor_mesh_is_bedform":false})

func _exit_tree()->void:
 if is_instance_valid(switch_sound):switch_sound.stop()
 director.close()
 super._exit_tree()
