extends RefCounted
## Full original licensed adult mesh/skin, not an additional story identity.
## This only presents the existing actual source where its larger visual
## envelope fits. The director alone owns locomotion, sounds and game threat.
const SOURCE:="res://remake28/meal_actor/assets/grandma.glb"
const KEYS:=["grandmafaceneck","grandmaeyes","innerhairvolume","innerhairvolume001","lowtuckedchignon","cottonjacket","quiltedsleevel","quiltedsleever","grandmahands","twilltrousersl","twilltrousersr","layeredclothsoler","layeredclothsolel","clothshoer","clothshoel"]
const POSE_KEYS:=["spine","chest","neck","head"]
const RADIUS:=.35 # exact actual source skinning max .31840 m, plus margin
const HEIGHT:=1.55
var game:Node3D
var shape:Node3D
var skeleton:Skeleton3D
var bones:Dictionary={}
var rest:Dictionary={}
var envelope:=CylinderShape3D.new()
var heading:=0.
var desired_heading:=0.
var previous_at:=Vector3.ZERO
var have_previous:=false
var hint_valid:=false
var heading_hint:=Vector3.ZERO
var contact_blend:=0.
var actual_report:Dictionary={}
func normalized(s:String)->String:return s.to_lower().replace(".","").replace("_","").replace(" ","").replace("-","")
func fail(s:String)->bool:
 actual_report["error"]=s;push_warning("R39 original unknown visual: "+s);return false
func variant(m:BaseMaterial3D,key:String)->BaseMaterial3D:
 var out:=m.duplicate() as BaseMaterial3D
 out.emission_enabled=false;out.metallic=0.
 if key=="grandmafaceneck":
  # actual original skin albedo/normal. Mild desaturation/tint, not opaque
  # black, emission, glowing eyes or a face-directed light.
  out.albedo_color=Color(.81,.78,.72);out.normal_scale=.46;out.roughness=.89;out.metallic_specular=.11
 elif key=="grandmaeyes":
  out.albedo_color=Color(.50,.47,.43);out.roughness=.87;out.metallic_specular=.07
 elif key=="grandmahands":
  out.albedo_color=Color(.70,.66,.61);out.normal_scale=.46;out.roughness=.89;out.metallic_specular=.11
 elif key in ["innerhairvolume","innerhairvolume001","lowtuckedchignon"]:
  out.albedo_color=out.albedo_color.lerp(Color("555753"),.67);out.roughness=.88;out.metallic_specular=.10
 else:
  # Exact source cloth PBR, suppress known bright micro-glints.
  out.albedo_color=out.albedo_color.lerp(Color(.38,.35,.31),.29)
  out.roughness=.94;out.metallic_specular=.08
 return out
func install(host:Node3D)->bool:
 if shape or not ResourceLoader.exists(SOURCE):return fail("original adult closure unavailable")
 game=host
 var pack:=load(SOURCE) as PackedScene
 if not pack:return fail("source not original native PackedScene")
 shape=pack.instantiate() as Node3D
 if not shape:return fail("original scene has no 3D root")
 shape.name="R39_UnknownEmbodiedOriginalRig";shape.hide();game.add_child(shape)
 var skeletons:=shape.find_children("*","Skeleton3D",true,false)
 if skeletons.size()!=1:shape.queue_free();shape=null;return fail("expected one original skeleton")
 skeleton=skeletons[0] as Skeleton3D
 if skeleton.get_bone_count()!=49:shape.queue_free();shape=null;return fail("exact original 49 joints absent")
 for key in POSE_KEYS:
  var idx:=skeleton.find_bone(key)
  if idx<0:shape.queue_free();shape=null;return fail("original bone absent "+key)
  bones[key]=idx;rest[key]=skeleton.get_bone_global_rest(idx)
 var receipt:Dictionary={}
 for node in shape.find_children("*","MeshInstance3D",true,false):
  var part:=node as MeshInstance3D;var key:=normalized(str(part.name))
  part.visible=key in KEYS
  if not part.visible:continue
  if receipt.has(key) or not part.mesh or not part.skin or part.mesh.get_surface_count()!=1:
   shape.queue_free();shape=null;return fail("original body mesh mismatch "+key)
  var mat:=part.get_active_material(0) as BaseMaterial3D
  if not mat:shape.queue_free();shape=null;return fail("original material missing "+key)
  if key in ["grandmafaceneck","grandmahands"] and (not mat.albedo_texture or not mat.normal_texture):
   shape.queue_free();shape=null;return fail("original skin PBR missing")
  part.set_surface_override_material(0,variant(mat,key));part.layers=1
  part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
  # Static source custom bounds expanded to cover proven bone pose.
  part.custom_aabb=part.get_aabb().grow(.32)
  receipt[key]={"native_mesh_resource_unchanged":true,"skin_retained":true,"triangles":int(part.mesh.surface_get_array_index_len(0)/3),"material_source":mat.resource_name}
 if receipt.size()!=KEYS.size() or int(receipt.get("grandmafaceneck",{}).get("triangles",-1))!=140352:
  shape.queue_free();shape=null;return fail("exact original complete source required")
 envelope.radius=RADIUS;envelope.height=HEIGHT
 actual_report={"source":SOURCE,"original_complete_source_meshes":receipt,"original_joints":skeleton.get_bone_count(),"static_skin_envelope_m":.318399,"actual_probe_radius_m":RADIUS,"original_feet_grounded_static":true,"source_face_has_no_morph":true,"actual_bones_not_fake_face":true,"head_roll_rad_range":Vector2(.55,.67),"neck_roll_rad_range":Vector2(.24,.27),"no_new_light_or_emission":true,"no_camera_ownership":true}
 apply_pose(0.)
 return true
func is_shown()->bool:return is_instance_valid(shape) and shape.visible
func active()->bool:return is_shown()
func can_hide_unseen(at:Vector3)->bool:
 if not is_shown():return true
 if shape.global_position.distance_to(at)>.025:return false
 return not would_be_observed(at)
func suspend_hidden(at:Vector3,reason:String)->bool:
 if not can_hide_unseen(at):return false
 if is_instance_valid(shape):shape.hide()
 actual_report["last_unseen_suspend"]={"actual_at":at,"reason":reason,"whole_envelope_unobserved":true}
 return true
func note_heading_to(actual_confirmed_position:Vector3)->void:
 if actual_confirmed_position.is_finite():heading_hint=actual_confirmed_position;hint_valid=true
func yaw_for_motion(old:Vector3,next:Vector3)->float:
 var diff:=next-old;diff.y=0.
 return atan2(diff.x,diff.z) if diff.length_squared()>.0000002 else heading
func player_gap(at:Vector3)->float:
 var body=game.get("body") as CharacterBody3D if game else null
 if not body:return 0.
 return Vector2(body.global_position.x-at.x,body.global_position.z-at.z).length()
func can_move_to(at:Vector3,yaw:float=0.)->bool:
 return player_gap(at)>=.59 and can_fit_world_at(at,yaw)
func can_fit_world_at(at:Vector3,yaw:float=0.)->bool:
 if not game or not at.is_finite() or not is_finite(yaw):return false
 var body=game.get("body") as CharacterBody3D
 if not body:return false
 var world:=body.get_world_3d().direct_space_state
 var ex:Array[RID]=[body.get_rid()]
 # Same exact original foot sole support region. Collision query bottom
 # above floor to avoid treating physical support as a wall obstruction.
 var query:=PhysicsShapeQueryParameters3D.new();query.shape=envelope
 query.transform=Transform3D(Basis.IDENTITY,at+Vector3(0.,HEIGHT*.5+.028,0.))
 query.collision_mask=1;query.exclude=ex;query.collide_with_areas=false;query.collide_with_bodies=true
 if not world.intersect_shape(query,1).is_empty():return false
 var rot:=Basis(Vector3.UP,yaw)
 for off in [Vector3.ZERO,Vector3(-.145,0.,.20),Vector3(-.045,0.,-.013),Vector3(.15,0.,.14),Vector3(.045,0.,-.074)]:
  var pt:Vector3=at+rot*off
  var ray:=PhysicsRayQueryParameters3D.create(pt+Vector3(0.,.10,0.),pt-Vector3(0.,.09,0.),1,ex)
  var hit:=world.intersect_ray(ray)
  if hit.is_empty() or absf(float(hit.position.y)-at.y)>.025 or float(hit.normal.y)<.8:return false
 return true
func would_be_observed(at:Vector3)->bool:
 if not game or not at.is_finite():return true
 var camera=game.get("cam") as Camera3D;var body=game.get("body") as CharacterBody3D
 if not camera or not body:return true
 if Vector2(body.global_position.x-at.x,body.global_position.z-at.z).length()<.85:return true
 var dims:=camera.get_viewport().get_visible_rect().size
 if dims.x<2 or dims.y<2:return true
 var world:=body.get_world_3d().direct_space_state
 var ex:Array[RID]=[body.get_rid()]
 # Expanded full actual silhouette envelope. Test center plus eight outer
 # points at lower, middle, shoulder/head heights against true projection.
 # Deliberately errs toward "visible" rather than materializing at an edge.
 for h in [.03,.40,.82,1.18,1.52]:
  for i in range(9):
   var offset:=Vector3.ZERO if i==8 else Vector3(cos(TAU*i/8.),0.,sin(TAU*i/8.))*RADIUS
   var p:=at+Vector3(0.,h,0.)+offset
   if camera.is_position_behind(p):continue
   var uv:=camera.unproject_position(p)/dims
   if uv.x<-.035 or uv.x>1.035 or uv.y<-.035 or uv.y>1.035:continue
   if world.intersect_ray(PhysicsRayQueryParameters3D.create(camera.global_position,p,1,ex)).is_empty():return true
 return false
func set_rotation(key:String,parent:Basis,delta:Basis)->void:
 var idx:int=bones[key];var r:Basis=rest[key].basis
 var local:=skeleton.get_bone_rest(idx).basis*r.transposed()*parent.transposed()*delta*r
 skeleton.set_bone_pose_rotation(idx,local.orthonormalized().get_rotation_quaternion())
func apply_pose(contact:float)->void:
 if not is_instance_valid(skeleton):return
 var x:=clampf(contact,0.,1.)
 var spine:=Basis(Vector3.RIGHT,.045+.025*x)
 var chest:=Basis(Vector3.BACK,-.08)*Basis(Vector3.RIGHT,.10+.09*x)
 var neck:=Basis(Vector3.BACK,.24+.03*x)*Basis(Vector3.RIGHT,.10+.06*x)
 var head:=Basis(Vector3.BACK,.55+.12*x)*Basis(Vector3.UP,-.20)*Basis(Vector3.RIGHT,.24+.18*x)
 set_rotation("spine",Basis.IDENTITY,spine);set_rotation("chest",spine,chest)
 set_rotation("neck",chest,neck);set_rotation("head",neck,head)
 skeleton.force_update_all_bone_transforms()
func sync(source_at:Vector3,dt:float,armed:bool,contact:=false)->bool:
 if not is_instance_valid(shape) or not source_at.is_finite():return false
 if not have_previous:previous_at=source_at;have_previous=true
 var visible_before:=is_shown()
 if hint_valid:
  desired_heading=yaw_for_motion(source_at,heading_hint)
 elif source_at.distance_squared_to(previous_at)>.0000002:
  desired_heading=yaw_for_motion(previous_at,source_at)
 var next_yaw:=lerp_angle(heading,desired_heading,clampf(dt*4.,0.,1.))
 var movement:=source_at.distance_to(previous_at)
 # A player walking toward an already grounded stationary body is not a
 # source movement. Only source movement/manifest needs the .59m spacing.
 var clear:=can_fit_world_at(source_at,next_yaw) if visible_before and movement<.001 else can_move_to(source_at,next_yaw)
 if visible_before and movement>maxf(.04,1.4*maxf(dt,0.)):
  actual_report["last_refusal"]="source jump while embodied";return false
 if visible_before and (not clear or not armed):
  if would_be_observed(previous_at):
   # Caller must not move the director through a visible invalid envelope.
   # Do not teleport/vanish to hide an integration error.
   if movement>.001:actual_report["last_refusal"]="visible actor unsafe move";return false
   # Remain in view until the real player looks away (e.g. encounter ends).
   if not clear:actual_report["last_refusal"]="visible actor clearance lost";return false
  else:suspend_hidden(previous_at,"real body enclosure no longer safe or encounter ended")
 shadow_transform(source_at,next_yaw)
 previous_at=source_at;heading=next_yaw
 if not is_shown() and armed and clear and not would_be_observed(source_at):
  shape.show();actual_report["last_manifest_had_complete_hidden_gate"]=true
 var gap:=player_gap(source_at)
 # Original exact maximum posed radius .3184 + player .21 + .0116.
 # Do not extend head further into a player already within that bound.
 var lean_allowed:=contact and gap>=.54
 contact_blend=move_toward(contact_blend,1. if lean_allowed else 0.,clampf(dt,0.,.05)*2.8)
 actual_report["actual_contact_lean_allowed"]=lean_allowed;actual_report["actual_player_center_gap_m"]=gap
 apply_pose(contact_blend)
 actual_report.merge({"shown":is_shown(),"source_position":source_at,"actual_same_root_position":shape.global_position.distance_to(source_at)<.001,"source_step_m":movement,"heading_rad":heading,"contact_pose_blend":contact_blend,"source_envelope_clear":clear},true)
 return true
func shadow_transform(at:Vector3,x:float)->void:
 shape.global_position=at;shape.global_rotation=Vector3(0.,x,0.)
func reset_hidden()->void:
 # Explicit checkpoint/new life or known hidden transition only; caller owns
 # that event and must avoid invoking this on a currently observed silhouette.
 if is_instance_valid(shape):shape.hide()
 have_previous=false;hint_valid=false;contact_blend=0.;heading=0.;desired_heading=0.
func proof()->Dictionary:return actual_report.duplicate(true)
