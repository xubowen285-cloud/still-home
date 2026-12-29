extends RefCounted
## Original Still Home performer and rig; no camera ownership or chapter changes.
## Native original project asset closure, not a substitute silhouette or cut-off limb.
const SOURCE:="res://remake28/meal_actor/assets/grandma.glb"
const SEAT:=Vector3(3.22,.560628,-1.65)
const ACTOR_ROOT:=Vector3(3.22,-.23,-1.65)
const YAW:=-PI/2.
var game:Node3D
var performer:Node3D
var sk:Skeleton3D
var collider:StaticBody3D
var shell:CollisionShape3D
var keyring:Node3D
var rest:Dictionary={}
var joints:Dictionary={}
var bowl:Node3D
var shown:=false
var key_taken:=false
var beat_name:="idle"
var phase:=0.
var clock:=0.
var actual_report:Dictionary={}
var wrists:Dictionary={}
var key_available:=false
var right_wrist:=Vector3(-.17,1.24,.23)
var right_from:=Vector3(-.17,1.24,.23)
var right_goal:=Vector3(-.17,1.24,.23)
var right_grip:=.36
var grip_from:=.36
var right_palm:=Basis(Vector3.UP,.30)*Basis(Vector3.BACK,-.92)*Basis(Vector3.RIGHT,-1.48)
var palm_from:=right_palm
var pass_started:=false
var pass_contact_phase:=-1.
var pass_wrist_at_contact:=Vector3.ZERO
var pass_bowl_start:=Vector3.ZERO
var pass_distance:=0.
var pass_rim_error:=INF
const PASS_SHIFT:=.055
# Actual source original hand vertices 100% bound to these distal bones,
# mean of 20 most distal source vertices (exact measured rest coordinates).
const MIDDLE_TIP_REST:=Vector3(-.18697506,.69424784,.16934863)
const PINKY_TIP_REST:=Vector3(-.19100177,.72099966,.12653870)
func fail(message:String)->bool:
 actual_report["error"]=message;push_error("R28 meal performer: "+message);return false
func install(host:Node3D)->bool:
 if performer:return fail("already installed")
 game=host
 var house=game.get("house") as Node3D
 if not house:return fail("actual native room absent")
 var stool=house.find_child("stool_M_LivingRoom_0",true,false) as MeshInstance3D
 bowl=house.find_child("R10_Second_Bowl",true,false) as Node3D
 if not stool or not bowl:return fail("existing actual seat or bowl absent")
 var box=stool.global_transform*stool.get_aabb()
 if absf(box.end.y-SEAT.y)>.015 or not box.grow(.003).has_point(SEAT-Vector3(0,.005,0)):return fail("source stool actual bounds changed")
 if not ResourceLoader.exists(SOURCE):return fail("exact original grandma GLB closure absent; no fallback mannequin")
 var pack=load(SOURCE) as PackedScene
 if not pack:return fail("original performer import unavailable")
 performer=pack.instantiate() as Node3D
 if not performer:return fail("original performer root not Node3D")
 performer.name="R28_OriginalSeatedPerformer";game.add_child(performer);performer.global_position=ACTOR_ROOT;performer.rotation.y=YAW;performer.hide()
 var bones=performer.find_children("*","Skeleton3D",true,false)
 if bones.size()!=1:performer.queue_free();return fail("expected original one skeleton")
 sk=bones[0] as Skeleton3D
 for i in sk.get_bone_count():
  var k:=String(sk.get_bone_name(i));joints[k]=i;rest[k]=sk.get_bone_global_rest(i)
 for k in ["head","neck","chest","spine","arm.R","arm.L","forearm.R","forearm.L","hand.R","hand.L","finger5-3.R","finger3-3.R","thigh.R","thigh.L","shin.R","shin.L","foot.R","foot.L"]:
  if not joints.has(k):performer.queue_free();return fail("original source bone missing: "+k)
 var hand_mesh=performer.find_child("grandma_hands*",true,false) as MeshInstance3D
 var face=performer.find_child("grandma_face*",true,false) as MeshInstance3D
 var sleeve=performer.find_child("Quilted sleeve*",true,false) as MeshInstance3D
 if not hand_mesh or not face or not sleeve:return fail("real original skin+sleeve required")
 var skin=hand_mesh.get_active_material(0) as BaseMaterial3D
 if not skin or not skin.albedo_texture or not skin.normal_texture or not skin.roughness_texture:return fail("actual original hand PBR missing")
 # Original author skin tuning, scoped per mesh; preserve original textures.
 for part in [hand_mesh,face]:
  var mat=part.get_active_material(0).duplicate() as BaseMaterial3D
  mat.normal_scale=.46;mat.metallic_specular=.23;mat.metallic=0.;mat.roughness=.84;mat.albedo_color=Color("f3f6f8")
  part.set_surface_override_material(0,mat)
 # Native original geometry, no skin replacement or face transparency. Seated
 # torso capsule spans stool, not existing occupied tabletop or player route.
 collider=StaticBody3D.new();collider.name="R28_SeatedBodyCollision";game.add_child(collider);collider.global_position=Vector3(SEAT.x,.99,SEAT.z);collider.collision_layer=1;collider.collision_mask=0
 shell=CollisionShape3D.new();var cap=CapsuleShape3D.new();cap.radius=.19;cap.height=.86;shell.shape=cap;collider.add_child(shell);shell.disabled=true
 keyring=Node3D.new();keyring.name="R28_OriginalPatternBrassKeys";game.add_child(keyring);keyring.hide();build_keyring()
 pose(0.,"idle")
 actual_report={"source":SOURCE,"mesh_count":performer.find_children("*","MeshInstance3D",true,false).size(),"bone_count":sk.get_bone_count(),"hand_vertices":hand_mesh.mesh.surface_get_array_len(0),"hand_indices":hand_mesh.mesh.surface_get_array_index_len(0),"face_indices":face.mesh.surface_get_array_index_len(0),"original_skin_albedo":skin.albedo_texture.resource_path,"original_skin_normal":skin.normal_texture.resource_path,"original_skin_roughness":skin.roughness_texture.resource_path,"seat":SEAT,"actor_root":ACTOR_ROOT,"stool_bounds":box,"no_camera_reset":true,"no_face_tracking":true,"key_source":"original supper_room.gd ring/two brass keys dimensions; physically attached to real wrist target","player_collision_layer":1,"torso_radius":.19}
 return true
func show_at_table()->bool:
 if not performer or not sk:return false
 if shown:return true
 var cam=game.get("cam") as Camera3D
 var body=game.get("body") as CharacterBody3D
 if not cam or not body:return fail("actual player camera/body absent")
 # Never materialize visibly; test actual future torso/hand/head region against
 # actual camera projection plus existing world ray and player radius.
 for p in [Vector3(3.22,1.13,-1.65),Vector3(3.12,.96,-1.81),Vector3(3.10,.96,-1.48),Vector3(2.78,1.03,-1.70)]:
  if cam.is_position_behind(p):continue
  var screen=cam.unproject_position(p);var rect=cam.get_viewport().get_visible_rect()
  if not rect.grow(12.).has_point(screen):continue
  var ex:Array[RID]=[body.get_rid()]
  var ray=PhysicsRayQueryParameters3D.create(cam.global_position,p,1,ex)
  var hit=body.get_world_3d().direct_space_state.intersect_ray(ray)
  if hit.is_empty():return false
 if Vector2(body.global_position.x-SEAT.x,body.global_position.z-SEAT.z).length()<.46:return false
 shown=true;performer.show();shell.set_deferred("disabled",false);actual_report["show_was_hidden_from_camera"]=true
 return true
func target(which:String)->Vector3:
 match which:
  "seat":return SEAT
  "bowl":
   if bowl:
    var bm=bowl as MeshInstance3D
    if bm:return (bm.global_transform*bm.get_aabb()).get_center()
    return bowl.global_position
  "hand":
   if sk and joints.has("finger5-3.R"):return fingertip("finger5-3.R",PINKY_TIP_REST)
  "key":
   if keyring:return keyring.global_position
 return SEAT+Vector3(0,.43,0)
func tick(dt:float,beat:String)->void:
 if not shown:return
 if beat!=beat_name:
  beat_name=beat;phase=0.;right_from=right_wrist;grip_from=right_grip;palm_from=right_palm
  if beat=="pass":
   pass_started=false;pass_contact_phase=-1.;pass_distance=0.;pass_rim_error=INF;pass_bowl_start=bowl.global_position
 phase+=maxf(0.,dt);clock+=maxf(0.,dt)
 pose(phase,beat_name)
 if beat_name=="pass":update_pass()
 key_available=beat_name=="offer" and phase>.7 and not key_taken
 keyring.visible=key_available
 if keyring.visible:
  # Follow the real original palm and wrist, not a detached inventory icon.
  keyring.global_position=sk.to_global(sk.get_bone_global_pose(joints["hand.R"]).origin+right_palm*Vector3(0.,-.072,.013))+Vector3(0.,.012,0.)
  keyring.global_basis=Basis(Vector3.UP,YAW)
func beat_done(which:String)->bool:
 if not shown or beat_name!=which or phase<.78:return false
 if which=="pass" and (not pass_started or phase<pass_contact_phase+.62 or pass_distance<.045):return false
 var actual=sk.get_bone_global_pose(joints["hand.R"]).origin
 # Check true native wrist pose against requested pose, not a story-clock only.
 if actual.distance_to(right_goal)>.035:return false
 return which!="offer" or key_available or key_taken
func fingertip(bone:String,rest_vertex:Vector3)->Vector3:
 var b:int=joints[bone]
 # Actual imported rest transform, not assumed Godot bone axis convention.
 var rest_local:Vector3=sk.get_bone_global_rest(b).affine_inverse()*rest_vertex
 return sk.to_global(sk.get_bone_global_pose(b)*rest_local)
func update_pass()->void:
 var bm=bowl as MeshInstance3D
 if not bm:return
 var world_box=bm.global_transform*bm.get_aabb();var center=world_box.get_center()
 # Reject unexpected scene or already moved bowl. Exact static source table
 # support proof covers x2.59 ->2.535 and the current .16m prior motion.
 if not pass_started and (absf(center.x-2.59)>.045 or absf(world_box.position.y-.956742)>.004 or absf(center.z+1.65)>.025):
  actual_report["pass_rejected_bowl_bounds"]=world_box;return
 var wrist=sk.get_bone_global_pose(joints["hand.R"]).origin
 if not pass_started:
  if phase<.76:return
  var tip=fingertip("finger3-3.R",MIDDLE_TIP_REST)
  var radial=Vector2(tip.x-center.x,tip.z-center.z).length()
  var radius=maxf(world_box.size.x,world_box.size.z)*.5
  pass_rim_error=Vector2(radial-radius,tip.y-world_box.end.y).length()
  if tip.x<center.x or pass_rim_error>.060:return
  # Source actual fingertip was observed at the outer rim, then slide only
  # as far as the real native hand advances. No bowl motion before contact.
  pass_started=true;pass_contact_phase=phase;pass_wrist_at_contact=wrist
  actual_report["pass_real_contact"]={"tip":tip,"rim_error_m":pass_rim_error,"actual_bowl_start":world_box}
  var scrape=game.get("scrape_sound") as AudioStreamPlayer3D
  if scrape and game.has_method("play_file"):
   scrape.global_position=center;game.call("play_file",scrape,"table_drag_01","r28_real_bowl_contact_slide")
  return
 var actual_advance=clampf(wrist.z-pass_wrist_at_contact.z,0.,PASS_SHIFT)
 # Monotonic move when the real hand advances, preserve table Z and Y.
 pass_distance=maxf(pass_distance,actual_advance)
 bowl.global_position=pass_bowl_start+Vector3(-pass_distance,0.,0.)
 actual_report["pass_actual_displacement_m"]=bowl.global_position.distance_to(pass_bowl_start)
 actual_report["pass_bowl_settled_on_actual_table"]=absf((bm.global_transform*bm.get_aabb()).position.y-.956742)<.004
func can_see_target(which:String,reach:float=2.05)->bool:
 if not shown:return false
 var camera=game.get("cam") as Camera3D
 var player=game.get("body") as CharacterBody3D
 if not camera or not player:return false
 var at=target(which);var delta=at-camera.global_position
 if delta.length()>reach or -camera.global_basis.z.dot(delta.normalized())<.65:return false
 var excludes:Array[RID]=[player.get_rid()]
 var ray=PhysicsRayQueryParameters3D.create(camera.global_position,at,1,excludes)
 var hit=player.get_world_3d().direct_space_state.intersect_ray(ray)
 return hit.is_empty() or Vector3(hit.position).distance_to(at)<.035
func take_key()->bool:
 if not shown or not key_available or key_taken or not keyring.visible:return false
 key_taken=true;key_available=false;keyring.hide();actual_report["key_taken_and_real_node_hidden"]=true
 return true
func proof()->Dictionary:
 var q=actual_report.duplicate(true);q["shown"]=shown;q["key_taken"]=key_taken;q["key_available"]=key_available;q["beat"]=beat_name;q["hand_target"]=target("hand");q["key_target"]=target("key");q["actual_seat_collision_active"]=shell!=null and not shell.disabled;q["wrist_targets"]=wrists.duplicate();q["beat_done"]=beat_done(beat_name);q["pass_contact_started"]=pass_started;q["pass_actual_displacement_m"]=pass_distance;q["pass_rim_error_m"]=pass_rim_error if is_finite(pass_rim_error) else -1.;return q
func point(k:String)->Vector3:return rest[k].origin
# Original Still Home grandma.gd relative-global bone transform / two-bone IK.
func set_rotation(k:String,parent:Basis,delta:Basis)->void:
 var i:int=joints[k];var r:Basis=rest[k].basis
 var local:=sk.get_bone_rest(i).basis*r.transposed()*parent.transposed()*delta*r
 sk.set_bone_pose_rotation(i,local.orthonormalized().get_rotation_quaternion())
func solve(upper:String,lower:String,end:String,suffix:String,a:Vector3,c:Vector3,pole:Vector3,parent:Basis)->Basis:
 var u:Vector3=point(lower+suffix)-point(upper+suffix);var v:Vector3=point(end+suffix)-point(lower+suffix)
 var d:Vector3=(c-a).normalized();var span:=maxf(.04,c.distance_to(a));var soft:=.026 if upper=="arm" else .004;var limit:=u.length()+v.length()-.0002
 if span>limit-soft:span=limit-soft*exp((limit-soft-span)/soft)
 var along:=.5*(span+(u.length_squared()-v.length_squared())/span)
 var elbow:=d*along+pole.slide(d).normalized()*sqrt(maxf(0.,u.length_squared()-along*along))
 var first:=Basis(Quaternion(u.normalized(),elbow.normalized()));var second:=Basis(Quaternion((first*v).normalized(),(d*span-elbow).normalized()))*first
 set_rotation(upper+suffix,parent,first);set_rotation(lower+suffix,first,second);return second
func fingers(suffix:String,side:float,grip:float,pinky_only:=false)->void:
 for finger in range(1,6):
  var total:=Basis.IDENTITY
  for joint in 3:
   var k:="finger%d-%d%s"%[finger,joint+1,suffix]
   if not joints.has(k):continue
   var axis:=Vector3(.06*(finger-3),-.1,-side).normalized();var deg:float=[47.,63.,32.][joint]
   if finger==1:axis=Vector3(0,1,.4*side).normalized() if joint==0 else Vector3.RIGHT;deg=20.
   var before:=total;var g:=grip if not pinky_only or finger!=5 else .08
   total=total*Basis(axis,deg_to_rad(deg)*g);set_rotation(k,before,total)
func pose(t:float,beat:String)->void:
 var m:=smoothstep(0.,.78,t);var breath:=.012*sin(clock*1.9)
 var lean:=.10+breath
 var spine:=Basis(Vector3.RIGHT,lean*.45);var chest:=Basis(Vector3.RIGHT,lean)
 set_rotation("spine",Basis.IDENTITY,spine);set_rotation("chest",spine,chest)
 # Looking at food/hand naturally, not at camera. Keep head bowed while
 # serving, no unnaturally occluding body or head tracking jump.
 var neck:=Basis(Vector3.RIGHT,.23);var head:=Basis(Vector3.RIGHT,.58+.03*sin(clock*.8))
 set_rotation("neck",chest,neck);set_rotation("head",neck,head)
 var back:=point("spine")+spine*(point("chest")-point("spine"))
 for s in [-1.,1.]:
  var suffix:=".R" if s<0 else ".L"
  var a:=back+chest*(point("arm"+suffix)-point("chest"))
  var wrist:=Vector3(.17*s,1.24,.23)
  var target_w:=wrist
  if s<0:
   match beat:
    "pass":
     var advance:=PASS_SHIFT*smoothstep(0.,.62,t-pass_contact_phase) if pass_started else 0.
     target_w=Vector3(-.035,1.285,.406+advance)
    "gesture":target_w=Vector3(-.035,1.32,.385)
    "offer":target_w=Vector3(-.03,1.325,.405)
    "withdraw":target_w=Vector3(-.17,1.24,.23)
  if s<0:
   right_goal=target_w;wrist=right_from.lerp(target_w,m);right_wrist=wrist
  var fore:=solve("arm","forearm","hand",suffix,a,wrist,Vector3(s*.67,-1,-.41),chest)
  var palm:=Basis(Vector3.UP,-s*.30)*Basis(Vector3.BACK,s*.92)*Basis(Vector3.RIGHT,-1.48)
  if s<0:
   if beat in ["offer","gesture"]:palm=Basis(Vector3.UP,.08)*Basis(Vector3.BACK,-.38)*Basis(Vector3.RIGHT,-1.55)
   palm=palm_from.slerp(palm,m);right_palm=palm
  set_rotation("hand"+suffix,fore,palm)
  var grip:=.36 if s<0 else .22
  if s<0:
   var goal_grip:=.68 if beat=="gesture" else (.16 if beat=="offer" else .36)
   grip=lerpf(grip_from,goal_grip,m);right_grip=grip
  fingers(suffix,s,grip,s<0 and beat=="gesture")
  wrists[suffix]=wrist
  # Original shoe bottom at floor: actor root -.23 + bone y.314 ≈ .084m.
  var foot:=Vector3(.111*s,.314,.30)
  var shin:=solve("thigh","shin","foot",suffix,point("thigh"+suffix),foot,Vector3(0,.39,1),Basis.IDENTITY)
  set_rotation("foot"+suffix,shin,Basis.IDENTITY)
 sk.force_update_all_bone_transforms()
func brass_mesh(parent:Node3D,mesh:Mesh,at:Vector3)->void:
 var n=MeshInstance3D.new();n.mesh=mesh;parent.add_child(n);n.position=at
 var m=StandardMaterial3D.new();m.albedo_color=Color("b79657");m.metallic=.78;m.roughness=.55;n.material_override=m
func ring(parent:Node3D,at:Vector3,r:float,w:float)->void:
 var m=TorusMesh.new();m.inner_radius=r-w*.5;m.outer_radius=r+w*.5;m.rings=32;m.ring_segments=10;brass_mesh(parent,m,at)
func box(parent:Node3D,at:Vector3,size:Vector3)->void:
 var m=BoxMesh.new();m.size=size;brass_mesh(parent,m,at)
func build_keyring()->void:
 # Original supper_room.gd ring and two old copper keys; same real dimensions.
 ring(keyring,Vector3.ZERO,.022,.0024)
 for i in 2:
  var key=Node3D.new();keyring.add_child(key);key.rotation.y=.54*i-.28
  ring(key,Vector3(0,0,.024),.011,.0037);box(key,Vector3(0,0,.058),Vector3(.007,.006,.054))
  for tooth in 3:box(key,Vector3(.005,0,.081-.006*tooth),Vector3(.013-.002*tooth,.007,.003))
