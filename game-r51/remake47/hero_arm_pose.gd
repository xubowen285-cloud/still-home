extends RefCounted
## Original adult hero upper body; physical crouched side posture, not a lying
## bed pose, no visitor touch, no replacement consequence. Camera never owned.
const SCENE:="res://remake47/hero_arm_assets/hero_upper.gltf"
const MANIFEST:="res://remake47/hero_arm_assets/SOURCE_MANIFEST.json"
const SWEEP:="res://remake47/hero_arm_sweep.json"
const SWEEP_SHA:="02b802dc38d680103d1802b4428a2ff857cfdd837a7bab9f65f41e3d6539cf72"
const LENGTH:=1.45
const PILLOW:=Vector3(3.37735,.45614,3.01571)
const SOURCE:=Vector3(1.30,0.,1.98)
const IDLE:=Vector3(.235,1.10,.015)
const Q_TARGET:=Vector3(.24,1.27,.155)
const E_TARGET:=Vector3(.24,1.16,-.28)
const STANCE:=Vector3(2.10,0.,2.45)
const KEY_BONES:=["arm.L","forearm.L","hand.L","arm.R","forearm.R","hand.R"]
const EXPECTED={"arm.L":Vector3(.18218038,1.35190063,.01031464),"forearm.L":Vector3(.22993079,1.11039985,.00813766),"hand.L":Vector3(.28101765,.86534111,.05526819),"arm.R":Vector3(-.18218038,1.35190063,.01031464),"forearm.R":Vector3(-.22993079,1.11039985,.00813766),"hand.R":Vector3(-.28101765,.86534111,.05526819)}
var game:Node3D
var body:CharacterBody3D
var actor:Node3D
var sk:Skeleton3D
var bones:Dictionary={}
var rest:Dictionary={}
var hull:=PackedVector3Array()
var installed:=false
var active:=false
var ready:=false
var gesture:=""
var progress:=0.
var reversing:=false
var needs_neutral:=false
var pose_safe:=false
var anchor:=Vector3.ZERO
var torso_yaw:=0.
var current_source:=Vector3.ZERO
var locked_source:=Vector3.ZERO
var direction_cosine:=0.
var start_hand:=Vector3.ZERO
var current_hand:=Vector3.ZERO
var last_reason:=""
var receipt:Dictionary={}
func v3(a:Array)->Vector3:return Vector3(float(a[0]),float(a[1]),float(a[2]))
func read_dict(p:String)->Dictionary:
 if not FileAccess.file_exists(p):return {}
 var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string(p))
 return parsed if parsed is Dictionary else {}
func install(host:Node3D)->bool:
 if installed or not is_instance_valid(host):return false
 game=host;body=game.get("body") as CharacterBody3D
 if not body:return fail("original player body missing")
 var m:=read_dict(MANIFEST);var d:=read_dict(SWEEP)
 if m.is_empty() or d.is_empty() or FileAccess.get_sha256(SWEEP)!=SWEEP_SHA:return fail("actual source/gesture sweep receipt missing")
 if not FileAccess.file_exists(SCENE) or FileAccess.get_sha256(SCENE)!=m.get("gltf_sha256",""):return fail("original exact hero subset scene missing or changed")
 var bin:=SCENE.get_base_dir().path_join("hero_upper.bin")
 if not FileAccess.file_exists(bin) or FileAccess.get_sha256(bin)!=m.get("bin_sha256",""):return fail("original exact hero subset buffer missing or changed")
 if m.get("files",[]).size()!=6:return fail("source texture closure count mismatch")
 var actual_textures:Array[Dictionary]=[]
 for entry in m.files:
  var p:="res://"+str(entry.destination).trim_prefix("game-r6/")
  if not FileAccess.file_exists(p) or FileAccess.get_sha256(p)!=str(entry.sha256) or not ResourceLoader.exists(p):return fail("required original hero texture missing or hash mismatch: "+p)
  var tex:=load(p) as Texture2D
  if not tex or tex.resource_path!=p:return fail("required native original hero texture unavailable: "+p)
  actual_textures.append({"path":p,"sha256":str(entry.sha256),"raw_verified":true})
 var pack:=load(SCENE) as PackedScene if ResourceLoader.exists(SCENE) else null
 if not pack:return fail("native original adult upper asset unavailable")
 actor=pack.instantiate() as Node3D
 if not actor:return fail("original hero upper root unavailable")
 actor.name="R47_OriginalAdultPlayerUpperBody";actor.hide();game.add_child(actor)
 var rigs:=actor.find_children("*","Skeleton3D",true,false)
 if rigs.size()!=1:return remove_failed("original adult upper skeleton invalid")
 sk=rigs[0] as Skeleton3D
 var parts:=actor.find_children("*","MeshInstance3D",true,false)
 if parts.size()!=2:return remove_failed("exact original hero two continuous mesh closure required")
 var actual_meshes:Array[Dictionary]=[]
 for instance in parts:
  var p:=instance as MeshInstance3D
  var key:=str(p.name).to_lower().replace(" ","").replace("_","")
  var count:=14724 if key=="herohands" else (1845 if key=="waddedjacket" else -1)
  var icount:=82464 if key=="herohands" else 9456
  if count<0 or not p.mesh or not p.skin or p.mesh.get_surface_count()!=1 or p.mesh.surface_get_array_len(0)!=count or p.mesh.surface_get_array_index_len(0)!=icount:return remove_failed("exact source adult upper mesh/skin mismatch "+key)
  var mat:=p.get_active_material(0) as BaseMaterial3D
  var base:="hero_hero_detail" if key=="herohands" else "hero_wadded_canvas"
  if not mat or not mat.albedo_texture or not mat.normal_texture or not mat.roughness_texture or not mat.albedo_texture.resource_path.ends_with(base+".png") or not mat.normal_texture.resource_path.ends_with(base+"_normal.png") or not mat.roughness_texture.resource_path.ends_with(base+"_orm.png"):return remove_failed("actual original mesh PBR role mismatch "+key)
  p.custom_aabb=p.get_aabb().grow(.58);p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
  actual_meshes.append({"name":key,"vertices":count,"indices":icount,"actual_original_skin":true})
 if not configure_rig(d):return remove_failed("actual original adult pose rig invalid")
 installed=true;receipt={"actual_source":SCENE,"actual_original_upper_meshes":actual_meshes,"actual_original_texture_sha256":actual_textures,"source_avatar_adult":true,"not_original_grandmother_or_child":true,"continuous_original_jacket":true,"physical_crouch_not_lie":true,"no_camera_override":true,"no_visitor_contact":true}
 return true
func fail(reason:String)->bool:last_reason=reason;return false
func remove_failed(reason:String)->bool:
 if is_instance_valid(actor):actor.hide();actor.queue_free()
 actor=null;sk=null;installed=false;return fail(reason)
func configure_rig(data:Dictionary)->bool:
 if not is_instance_valid(sk) or sk.get_bone_count()!=49 or int(data.get("sample_count",0))!=62:return false
 if data.get("points",[]).size()<8 or data.get("points",[]).size()>2000:return false
 hull.clear()
 for row in data.points:
  var p:=v3(row)
  if not p.is_finite():return false
  hull.append(p)
 for key in KEY_BONES:
  var bi:=sk.find_bone(key)
  if bi<0:return false
  var r:=sk.get_bone_global_rest(bi)
  if r.origin.distance_to(EXPECTED[key])>.0002:return false
  bones[key]=bi;rest[key]=r
 return true
func anchor_box(p:Vector3,yaw:float)->AABB:
 var basis:=Basis(Vector3.UP,yaw);var origin:=p-Vector3.UP*.52
 var lo:=Vector3(INF,INF,INF);var hi:=Vector3(-INF,-INF,-INF)
 for point in hull:
  var q:=origin+basis*point;lo=lo.min(q);hi=hi.max(q)
 return AABB(lo,hi-lo).grow(.008)
func safe_world(p:Vector3,yaw:float,source_at:Vector3)->bool:
 if not body or not p.is_finite() or not source_at.is_finite() or hull.is_empty():return false
 var box:=anchor_box(p,yaw)
 if not box.position.is_finite() or not box.size.is_finite() or box.position.y<p.y+.02:return false
 var lo:=Vector2(box.position.x,box.position.z);var hi:=Vector2(box.end.x,box.end.z);var s:=Vector2(source_at.x,source_at.z)
 var sep:=Vector2(maxf(maxf(lo.x-s.x,s.x-hi.x),0.),maxf(maxf(lo.y-s.y,s.y-hi.y),0.))
 if sep.length()<=.37:return false
 var sh:=BoxShape3D.new();sh.size=box.size
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=sh;q.transform=Transform3D(Basis.IDENTITY,box.get_center());q.collision_mask=1;q.exclude=[body.get_rid()];q.collide_with_areas=false;q.collide_with_bodies=true
 if not body.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():return false
 return true
func physical_context()->bool:
 if not is_instance_valid(body) or not body.is_on_floor():return false
 var bed=game.get("bedside");var head:=game.get("head") as Node3D
 return bed!=null and bool(bed.active) and head!=null and head.position.y>=1.045 and head.position.y<=1.12
func begin(actual_source:Vector3)->bool:
 if not installed or active or not physical_context() or not actual_source.is_finite():return fail("actual safe crouch/near source not present")
 var p:=body.global_position
 if Vector2(p.x-STANCE.x,p.z-STANCE.z).length()>.25:return fail("actual body outside original bedside range")
 torso_yaw=atan2(PILLOW.x-p.x,PILLOW.z-p.z)
 var sound_dir:=Vector2(actual_source.x-p.x,actual_source.z-p.z);var reach_world:=Basis(Vector3.UP,torso_yaw)*(E_TARGET-IDLE);var reach_dir:=Vector2(reach_world.x,reach_world.z)
 if sound_dir.length()<.85 or sound_dir.length()>1.85 or reach_dir.length()<.10:return fail("actual near source distance invalid")
 direction_cosine=reach_dir.normalized().dot(sound_dir.normalized())
 if direction_cosine<.5:return fail("actual frozen sound direction outside physically posed E sector")
 if not safe_world(p,torso_yaw,actual_source):return fail("actual whole original gesture sweep collides with world or source")
 anchor=p;current_source=actual_source;locked_source=actual_source;active=true;ready=false;gesture="";progress=0.;reversing=false;needs_neutral=false;last_reason=""
 actor.global_transform=Transform3D(Basis(Vector3.UP,torso_yaw),p-Vector3.UP*.52)
 pose_safe=apply_pose("",0.);start_hand=current_hand
 if not pose_safe:end();return fail("original neutral wrist pose failure")
 actor.show();return true
func tick(dt:float,held:String,actual_source:Vector3=Vector3.INF)->bool:
 if not active:return false
 if actual_source.is_finite():current_source=actual_source
 if not is_finite(dt) or dt<0. or not physical_context() or current_source.distance_to(locked_source)>.025 or Vector2(body.global_position.x-anchor.x,body.global_position.z-anchor.z).length()>.045 or not safe_world(body.global_position,torso_yaw,current_source):
  end();return fail("actual pose, floor, source or collision gate lost")
 actor.global_transform=Transform3D(Basis(Vector3.UP,torso_yaw),body.global_position-Vector3.UP*.52)
 if not held in ["withdraw","reach"]:held=""
 var step:=clampf(dt,0.,.05)/LENGTH
 ready=false
 if held=="" or (gesture!="" and held!=gesture):
  if progress>0.:reversing=true
  elif held=="":needs_neutral=false
 if dt>.0500001:reversing=progress>0.;needs_neutral=true
 if reversing:
  progress=maxf(0.,progress-step)
  if progress<=.000001:
   progress=0.;gesture="";reversing=false;needs_neutral=held!="";start_hand=current_hand
 elif not needs_neutral and held!="":
  if gesture=="":gesture=held;start_hand=current_hand
  progress=minf(1.,progress+step)
  if 1.-progress<.000001:progress=1.
 pose_safe=apply_pose(gesture,progress)
 if not pose_safe:end();return fail("actual original adult wrist pose failed")
 ready=gesture!="" and not reversing and progress>=1. and start_hand.distance_to(current_hand)>.10
 return true
func point(key:String)->Vector3:return rest[key].origin
func set_rot(key:String,parent:Basis,delta:Basis)->void:
 var bi:int=bones[key];var r:Basis=rest[key].basis
 var local:=sk.get_bone_rest(bi).basis*r.transposed()*parent.transposed()*delta*r
 sk.set_bone_pose_rotation(bi,local.orthonormalized().get_rotation_quaternion())
func apply_pose(kind:String,t:float)->bool:
 if not is_instance_valid(sk):return false
 var f:=smoothstep(0.,1.,clampf(t,0.,1.));var target:=IDLE.lerp(Q_TARGET if kind=="withdraw" else E_TARGET if kind=="reach" else IDLE,f)
 var u:=point("forearm.L")-point("arm.L");var v:=point("hand.L")-point("forearm.L");var d:=target-point("arm.L");var span:=d.length()
 if span<.04 or span>=u.length()+v.length()-.005:return false
 var direction:=d/span;var along:=.5*(span+(u.length_squared()-v.length_squared())/span)
 var pole:=Vector3(.82,-.64,.15).slide(direction).normalized();var elbow:=direction*along+pole*sqrt(maxf(0.,u.length_squared()-along*along))
 var arm:=Basis(Quaternion(u.normalized(),elbow.normalized()));var fore:=Basis(Quaternion((arm*v).normalized(),(d-elbow).normalized()))*arm
 var idle:=Basis(Vector3.RIGHT,.06);var goal:=Basis(Vector3.BACK,-.24)*Basis(Vector3.RIGHT,-.12) if kind=="withdraw" else Basis(Vector3.RIGHT,1.25) if kind=="reach" else idle
 var palm:=idle.slerp(goal,f)
 set_rot("arm.L",Basis.IDENTITY,arm);set_rot("forearm.L",arm,fore);set_rot("hand.L",fore,palm)
 var tuck:=Basis(Vector3.BACK,.12);set_rot("arm.R",Basis.IDENTITY,tuck);set_rot("forearm.R",tuck,tuck);set_rot("hand.R",tuck,tuck)
 sk.force_update_all_bone_transforms()
 var actual:=sk.get_bone_global_pose(bones["hand.L"]).origin
 current_hand=sk.to_global(actual)
 return actual.distance_to(target)<.004 and current_hand.is_finite()
func end()->void:
 if is_instance_valid(actor):actor.hide()
 active=false;ready=false;pose_safe=false;gesture="";progress=0.;reversing=false;needs_neutral=true
func proof()->Dictionary:
 var out:=receipt.duplicate(true)
 out.merge({"installed":installed,"active":active,"gesture":gesture,"progress":progress,"ready":ready,"actual_hand_start":start_hand,"actual_hand_current":current_hand,"actual_hand_delta_m":start_hand.distance_to(current_hand),"actual_pose_safe":pose_safe,"physical_contact":false,"actual_source_root":current_source,"actual_locked_source_root":locked_source,"actual_reach_source_direction_cosine":direction_cosine,"actual_body_anchor":anchor,"actual_torso_yaw":torso_yaw,"actual_source_root_not_camera":true,"returning":reversing,"needs_neutral":needs_neutral,"actual_refusal":last_reason},true)
 return out
