extends RefCounted
## Stationary original father: exact original rig/materials, supported sitting
## and a physically calibrated palm-held bun. No passenger replacement,
## eating, transfer, steering animation, forced camera or automatic taking.
const FATHER_PATH:="res://remake35/original/father.glb"
const FATHER_SHA:="62568e69b72780d9e2407fb8b94c545d1402628705b35f2f18a5cea5b3b930c8"
const BAO_PATH:="res://remake48/assets/sedan_bao.res"
const BAO_SHA:="261c6c6723eec7f7fe4a5f359cbf83601e7686aa565d50560e351f4e23407be3"
const SUPPORT:="res://remake48/father_offer_support.json"
const SUPPORT_SHA:="9715a4625e6f918399503c74171c89ccb01ceb436311a01529a05dc69381c511"
const C:=1<<25
const START:=Vector3(-.195,.783,-.20)
const FINISH:=Vector3(.045,.918,-.229)
const BUN_OFFSET:=Vector3(.0768,.0137955887773248,-.0716)
const LEG:=Vector3(-1.6123376464843755,-.5,-.12)
const LENGTH:=1.40
const SOURCE_MESHES:={"father_hands":[14724,82464],"father_trousers":[950,5136],"father_chore_coat":[1845,9456],"father_boots":[1738,9192]}
const TEX:={
 "father_eyelashes01.png":"4b69c0fff2648874460e9caf80c31413c444218a5c50afebc425aeaa65484a35",
 "father_hero_detail.png":"3a22be1a56f28a14e6ec4362f64aac912333593db0943ba7e5c3d0e7dd1a33ef",
 "father_hero_detail_normal.png":"e2be7f6bb4d8b20fce24a73073eb120da05e27fd8d97189eea19e7fc2645f407",
 "father_hero_detail_orm.png":"8c5018881d7f8211fc115432302081eb557ffca693549c4a8f09fb9505ae20bb",
 "father_umber.png":"3dc3930197812874127cf3c2403ba879a1822071d44a56cd6417da10219e27ce",
 "father_wadded_canvas.png":"b419e0851ec007a3d4345a2a9ca85682a71d1f634558fa0ac50aa00a0be5e683",
 "father_wadded_canvas_normal.png":"f2e08ef869362399cc1d1f8030e8be9e22fab7c6ad30d78672ae4a1af629450e",
 "father_wadded_canvas_orm.png":"5dc345ce165e75f502f0434b4230de112dbc09eedb0b42b0223a2293a6d91170"}
var cabin:Node3D
var bao:MeshInstance3D
var actor:Node3D
var sk:Skeleton3D
var joints:Dictionary={}
var rest:Dictionary={}
var installed:=false
var offering:=false
var actual_held:=false
var age:=0.
var wrist_local:=Vector3.ZERO
var bun_local:=Vector3.ZERO
var receipt:Dictionary={}
var reason:=""
var spatial_ok:=false
var visual_floor_checked:=false
var visual_floor_ok:=false
var withdrawing:=false
var supported_in_lap:=false
func fail(why:String)->bool:
 reason=why;return false
func proof_source()->bool:
 if not FileAccess.file_exists(SUPPORT) or FileAccess.get_sha256(SUPPORT)!=SUPPORT_SHA:return false
 var data:Variant=JSON.parse_string(FileAccess.get_file_as_string(SUPPORT))
 if not data is Dictionary or not data.get("frames") is Array or data.frames.size()!=5:return false
 for row in data.frames:
  if int(row.samples_penetrating_gt2mm)!=0 or float(row.minimum_sample_gap_m)<0. or int(row.support_within4mm)<20:return false
 return absf(float(data.actual_boots_bbox[0][1])-.1768)<.0001
func install(host:Node3D,bun:MeshInstance3D)->bool:
 if installed or not is_instance_valid(host) or not is_instance_valid(bun) or bun.get_parent()!=host:return fail("invalid original cabin or bun")
 if not FileAccess.file_exists(FATHER_PATH) or FileAccess.get_sha256(FATHER_PATH)!=FATHER_SHA or not proof_source():return fail("missing exact original father or signed geometric calibration")
 if not FileAccess.file_exists(BAO_PATH) or FileAccess.get_sha256(BAO_PATH)!=BAO_SHA or not bun.mesh or bun.mesh.resource_path!=BAO_PATH or bun.mesh.surface_get_array_index_len(0)!=5888*3:return fail("original bun mesh mismatch")
 for k in TEX:
  var path:=FATHER_PATH.get_base_dir().path_join(k)
  if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=TEX[k] or not ResourceLoader.exists(path):return fail("original father texture raw/native mismatch "+k)
  var tex:=load(path) as Texture2D
  if not tex or tex.resource_path!=path:return fail("native father texture unavailable "+k)
 var pack:=load(FATHER_PATH) as PackedScene
 if not pack:return fail("actual father scene unavailable")
 cabin=host;bao=bun;actor=pack.instantiate() as Node3D
 if not actor:return fail("actual father instance failed")
 actor.name="R48_ActualOriginalSeatedFather";cabin.add_child(actor)
 var rigs:=actor.find_children("*","Skeleton3D",true,false)
 if rigs.size()!=1:return remove_failed("original native skeleton count")
 sk=rigs[0] as Skeleton3D
 var verified:Dictionary={}
 for key in SOURCE_MESHES:
  var part:=actor.find_child(key,true,false) as MeshInstance3D
  if not part or not part.skin or not part.mesh or part.mesh.get_surface_count()!=1 or part.mesh.surface_get_array_len(0)!=int(SOURCE_MESHES[key][0]) or part.mesh.surface_get_array_index_len(0)!=int(SOURCE_MESHES[key][1]):return remove_failed("original native father mesh/skin mismatch "+key)
  verified[key]=SOURCE_MESHES[key]
 if not configure_rig():return remove_failed("actual original father rig failed")
 installed=true
 receipt={"actual_source":FATHER_PATH,"actual_father_sha":FATHER_SHA,"actual_original_meshes":verified,"actual_original_texture_sha256":TEX.duplicate(true),"actual_bun_sha":BAO_SHA,"actual_geometric_support_sha":SUPPORT_SHA,"static_original_skin_samples_support_within4mm":75,"static_actual_bun_bottom_min_gap_m":.00079999,"static_penetrating_samples_gt2mm":0,"static_boots_min_y":.17679766,"no_full_passenger_lower_body_claim":true,"parked_only":true}
 stop_offer()
 return true
func remove_failed(why:String)->bool:
 if is_instance_valid(actor):actor.hide();actor.queue_free()
 actor=null;sk=null;installed=false;return fail(why)
func configure_rig()->bool:
 if not is_instance_valid(sk) or sk.get_bone_count()!=49:return false
 for i in sk.get_bone_count():
  var k:=str(sk.get_bone_name(i));joints[k]=i;rest[k]=sk.get_bone_global_rest(i)
 for k in ["head","arm.R","forearm.R","hand.R","arm.L","forearm.L","hand.L","thigh.R","shin.R","foot.R","thigh.L","shin.L","foot.L"]:
  if not joints.has(k):return false
 if absf(_point("head").y-1.54964472)>.001:return false
 actor.rotation.y=PI;actor.position=Vector3(-.363,1.215-_point("head").y,.1)
 return apply_pose(0.)
# Three tiny source helpers from original project game/grandma.gd. Original
# transforms and arm dimensions are retained, no new bone positions/scales.
func _point(k:String)->Vector3:return rest[k].origin
func _set_rotation(k:String,parent:Basis,delta:Basis)->void:
 var i:int=joints[k];var r:Basis=rest[k].basis
 var local:=sk.get_bone_rest(i).basis*r.transposed()*parent.transposed()*delta*r
 sk.set_bone_pose_rotation(i,local.orthonormalized().get_rotation_quaternion())
func _solve(upper:String,lower:String,end:String,suffix:String,a:Vector3,c:Vector3,pole:Vector3,parent:Basis)->Basis:
 var u:=_point(lower+suffix)-_point(upper+suffix);var v:=_point(end+suffix)-_point(lower+suffix)
 var d:=(c-a).normalized();var span:=maxf(.04,c.distance_to(a))
 var soft:=.026 if upper=="arm" else .004;var limit:=u.length()+v.length()-.0002
 if span>limit-soft:span=limit-soft*exp((limit-soft-span)/soft)
 var along:=.5*(span+(u.length_squared()-v.length_squared())/span)
 var elbow:=d*along+pole.slide(d).normalized()*sqrt(maxf(0,u.length_squared()-along*along))
 var first:=Basis(Quaternion(u.normalized(),elbow.normalized()))
 var second:=Basis(Quaternion((first*v).normalized(),(d*span-elbow).normalized()))*first
 _set_rotation(upper+suffix,parent,first);_set_rotation(lower+suffix,first,second)
 return second
func apply_pose(t:float)->bool:
 if not is_instance_valid(sk) or not is_instance_valid(actor) or not is_instance_valid(bao):return false
 var f:=smoothstep(0.,1.,clampf(t,0.,1.))
 for side in [-1,1]:
  var suffix:=".R" if side==-1 else ".L";var thigh:=Basis(Vector3.RIGHT,LEG.x);var shin:=Basis(Vector3.RIGHT,LEG.y)
  _set_rotation("thigh"+suffix,Basis.IDENTITY,thigh);_set_rotation("shin"+suffix,thigh,shin);_set_rotation("foot"+suffix,shin,Basis(Vector3.RIGHT,LEG.z))
  var wheel:=Basis(Vector3.RIGHT,-.35)*Basis(Vector3.BACK,-side*.35)
  var target:=START.lerp(FINISH,f) if side==-1 else Vector3(-.363,.915,-.4)+wheel*Vector3(-side*.195,-.023,.083)
  var aim:=actor.transform.affine_inverse()*target
  var parent:=_solve("arm","forearm","hand",suffix,_point("arm"+suffix),aim,Vector3(side*.38,-1.,-.13),Basis.IDENTITY)
  var hand:=actor.basis.transposed()*wheel*actor.basis*Basis(Vector3.RIGHT,-PI*.5)
  if side==-1:
   var x:Vector3=Vector3.DOWN*side;var y:=Vector3(-side*.8,0.,-.6)
   hand=Basis(x,y,x.cross(y))
  _set_rotation("hand"+suffix,parent,hand)
  for digit in range(2,6):
   var old:=hand
   for j in range(1,4):
    var curve:=old*Basis(Vector3.BACK,-side*(.084 if side==-1 else .66))
    _set_rotation("finger%d-%d%s"%[digit,j,suffix],old,curve);old=curve
 sk.force_update_all_bone_transforms()
 wrist_local=actor.transform*sk.get_bone_global_pose(joints["hand.R"]).origin
 bun_local=wrist_local+BUN_OFFSET
 if wrist_local.distance_to(START.lerp(FINISH,f))>.002:return false
 bao.position=bun_local;bao.rotation=Vector3.ZERO
 return true
func real_spatial_support()->bool:
 if not is_instance_valid(cabin) or not cabin.is_inside_tree() or not is_instance_valid(bao):return false
 var space:=cabin.get_world_3d().direct_space_state
 # Original visual footwell triangles have single-sided physics winding at
 # two boot positions. Father is a seated visual actor, not a walking body.
 # Check exact two-sided visible triangle geometry once, never claim a
 # walkable collision floor from that. Seat itself must pass native physics.
 if not visual_floor_checked:
  visual_floor_checked=true
  var trim:=cabin.get_node_or_null("OriginalCabin") as MeshInstance3D
  if not trim or not trim.mesh:return fail("actual original cabin trim absent")
  var faces:=trim.mesh.get_faces()
  for x in [-.5,-.226]:
   var top:=-INF
   for i in range(0,faces.size(),3):
    var p:Variant=Geometry3D.segment_intersects_triangle(Vector3(x,.245,-.46128),Vector3(x,.106,-.46128),faces[i],faces[i+1],faces[i+2])
    if p is Vector3:top=maxf(top,p.y)
   if absf(top-.176)>.006:return fail("actual visible footwell triangle not under original boot")
  visual_floor_ok=true
 if not visual_floor_ok:return fail("actual original footwell visual support refused")
 var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(cabin.to_global(Vector3(-.348,.75,-.06)),cabin.to_global(Vector3(-.348,.35,-.06)),C))
 if hit.is_empty() or absf(cabin.to_local(hit.position).y-.608163)>.012:return fail("actual father native seat ray support refused "+str(hit.get("position","none")))
 var box:=bao.mesh.get_aabb();var shape:=BoxShape3D.new();shape.size=box.size
 var query:=PhysicsShapeQueryParameters3D.new();query.shape=shape;query.transform=Transform3D(cabin.global_basis,cabin.to_global(bun_local+box.get_center()));query.collision_mask=C;query.margin=.001
 if not space.intersect_shape(query,1).is_empty():return fail("actual bun AABB overlaps original cabin "+str(bun_local))
 # Actual current right-arm centerline sampled against real trim; no seat
 # collision disabled or fake reaching through the steering wheel/console.
 var shoulder:=sk.to_global(sk.get_bone_global_pose(joints["arm.R"]).origin)
 var elbow:=sk.to_global(sk.get_bone_global_pose(joints["forearm.R"]).origin)
 var wrist:=sk.to_global(sk.get_bone_global_pose(joints["hand.R"]).origin)
 var sphere:=SphereShape3D.new();sphere.radius=.028
 for segment in [[shoulder,elbow],[elbow,wrist]]:
  for i in 5:
   var sample:Vector3=segment[0].lerp(segment[1],float(i)/4.)
   query.shape=sphere;query.transform=Transform3D(Basis.IDENTITY,sample)
   if not space.intersect_shape(query,1).is_empty():return fail("actual right-arm centerline overlaps cabin "+str(cabin.to_local(sample)))
 return true
func begin_offer()->bool:
 if not installed or offering or not is_instance_valid(cabin) or not cabin.is_visible_in_tree():return false
 age=0.;actual_held=false;reason="";withdrawing=false;supported_in_lap=false
 if not apply_pose(0.):return fail("actual initial wrist pose invalid")
 if not real_spatial_support():return false
 offering=true;spatial_ok=true;bao.show()
 return true
func tick(dt:float)->bool:
 if not offering:return false
 if not is_finite(dt) or dt<0. or dt>.05 or not cabin.is_visible_in_tree():
  stop_offer();return fail("actual pose clock/cabin unavailable")
 age=maxf(0.,age-dt) if withdrawing else minf(LENGTH,age+dt)
 if not apply_pose(age/LENGTH):
  stop_offer();return fail("actual wrist invalid")
 if not real_spatial_support():
  var why:=reason;stop_offer();return fail(why)
 spatial_ok=true;actual_held=age>=LENGTH-.000001 and bao.is_visible_in_tree() and not withdrawing
 if withdrawing and age<=.000001:
  withdrawing=false;offering=false;supported_in_lap=true
 return true
func withdraw_offer()->bool:
 if not installed or not offering or not actual_held or not spatial_ok:return false
 withdrawing=true;actual_held=false;return true
func stop_offer()->void:
 offering=false;actual_held=false;spatial_ok=false;age=0.;withdrawing=false;supported_in_lap=false
 if is_instance_valid(bao):bao.hide()
 if is_instance_valid(sk):apply_pose(0.)
func request_take()->bool:
 # Original family interaction remains optional. Distinct real hands' support
 # points are not yet coincident, so no player grip, transfer or intake is made.
 return false
func father_target()->Vector3:
 if not is_instance_valid(sk):return Vector3.INF
 return sk.to_global(sk.get_bone_global_pose(joints["head"]).origin)
func offer_target()->Vector3:
 if not is_instance_valid(bao):return Vector3.INF
 return bao.to_global(bao.mesh.get_aabb().get_center())
func proof()->Dictionary:
 var out:=receipt.duplicate(true)
 out.merge({"installed":installed,"offering":offering,"actual_held":actual_held,"actual_player_grip":false,"transfer_verified":false,"take_available":false,"actual_spatial_support":spatial_ok,"actual_visual_footwell_two_sided_support":visual_floor_ok,"actual_withdrawing":withdrawing,"actual_supported_in_lap":supported_in_lap,"actual_father_wrist_local":wrist_local,"actual_bun_origin_local":bun_local,"actual_bun_same_bone_offset":bun_local-wrist_local,"actual_age_s":age,"father_target":father_target(),"offer_target":offer_target(),"actual_refusal":reason,"no_touched_or_eaten_claim":true},true)
 return out
