extends RefCounted
## The measured low pose leaves the actor source root at ground level.
## Actual raw source/49 bone rest and explicit actor anchor are checked.
const POSE_PATH:="res://remake50/data/grounded_pose.json"
const POSE_SHA:="07f146df8f611dca0d8de7f29d46f44024b32c86a2acf26bf5953f21e7f8e0a3"
const SOURCE_PATH:="res://remake50/data/source_contact_triangles.json"
const SOURCE_SHA:="ac844d02b458a3a0a5dbcf66d23c8642957d4536ed3f30f1507010bf1ec20229"
const MAP=preload("res://remake50/signed_triangle_map.gd")
const SURFACE=preload("res://remake50/native_skin_contact.gd")
const HERO="res://remake47/hero_arm_assets/hero_upper.gltf"
const VISITOR="res://remake28/meal_actor/assets/grandma.glb"
const HERO_SHA="b07c8c0d556486fe27fde813329c566fde80e07df4b76ad16bf5a6e86b97452a"
const VISITOR_SHA="ba9a9ec3d038af6a35609675810eaaa2319aec8e4a78369946df782b01f8254b"
const FINGERS=["finger5-1.L","finger5-2.L","finger5-3.L"]
var pose:Dictionary={}
var source:Dictionary={}
var skin=MAP.new()
var surface=SURFACE.new()
var registered:Dictionary={}
var refusal:=""
func v(a:Array)->Vector3:return Vector3(float(a[0]),float(a[1]),float(a[2]))
func q(a:Array)->Quaternion:return Quaternion(float(a[0]),float(a[1]),float(a[2]),float(a[3])).normalized()
func fail(why:String)->bool:refusal=why;return false
func data()->bool:
 if FileAccess.get_sha256(POSE_PATH)!=POSE_SHA or FileAccess.get_sha256(SOURCE_PATH)!=SOURCE_SHA:return fail("signed native source receipts absent or changed")
 var a:Variant=JSON.parse_string(FileAccess.get_file_as_string(POSE_PATH));var b:Variant=JSON.parse_string(FileAccess.get_file_as_string(SOURCE_PATH))
 if not a is Dictionary or not b is Dictionary or a.source_contact_receipt_sha!=SOURCE_SHA or a.bone_poses.size()!=49:return fail("signed source receipt malformed")
 if b.actual_R47_hero_subset_sha!=HERO_SHA or b.original_visitor_sha!=VISITOR_SHA:return fail("incorrect raw source")
 pose=a;source=b;return true
func skeleton_for(actor:Node3D)->Skeleton3D:
 var rig:=actor.find_children("*","Skeleton3D",true,false)
 if rig.size()!=1:return null
 return rig[0] as Skeleton3D
func hands_for(actor:Node3D)->MeshInstance3D:
 for m in actor.find_children("*","MeshInstance3D",true,false):
  if str(m.name).to_lower().replace("_","").contains("hands"):return m as MeshInstance3D
 return null
func valid_rig(actor:Node3D,skeleton:Skeleton3D)->bool:
 if not is_instance_valid(skeleton) or skeleton.get_bone_count()!=49 or not skeleton.global_transform.is_equal_approx(actor.global_transform):return fail("original native actor/skeleton rest space mismatch")
 for row in pose.bone_poses:
  var i:int=int(row.native_index)
  if i<0 or i>=49 or str(skeleton.get_bone_name(i))!=str(row.bone) or skeleton.get_bone_parent(i)!=int(row.parent_index):return fail("original bone map mismatch")
  var r:=skeleton.get_bone_rest(i)
  if r.origin.distance_to(v(row.rest_position_unchanged))>.000005:return fail("original rest translation mismatch "+str(row.bone))
  if absf(r.basis.orthonormalized().get_rotation_quaternion().dot(q(row.rest_rotation_xyzw)))<.999999:return fail("original rest rotation mismatch "+str(row.bone))
  if r.basis.get_scale().distance_to(v(row.rest_scale_unchanged))>.00001:return fail("original rest scale mismatch "+str(row.bone))
 return true
func make_spec(mesh:MeshInstance3D,sk:Skeleton3D,rows:Array,path:String,sha:String)->Dictionary:
 var actual:=skin.map_face(mesh,sk,0,rows)
 if actual.is_empty():return {}
 actual.merge({"node":mesh,"skeleton":sk,"source_path":path,"source_sha256":sha,"surface":0,"required_bones":FINGERS})
 return actual
func register(hero:Node3D,visitor:Node3D)->bool:
 if not data():return false
 var hs:=skeleton_for(hero);var vs:=skeleton_for(visitor);var hm:=hands_for(hero);var vm:=hands_for(visitor)
 if not is_instance_valid(hs) or not is_instance_valid(hm) or not is_instance_valid(vm) or not valid_rig(visitor,vs):return false
 var a:=make_spec(hm,hs,source.hero_source_vertices,HERO,HERO_SHA);var b:=make_spec(vm,vs,source.visitor_source_vertices,VISITOR,VISITOR_SHA)
 if a.is_empty() or b.is_empty():return fail("native original skin triangle mapping refused")
 var aa:=surface.bind_mesh(hm,hs,a);var bb:=surface.bind_mesh(vm,vs,b)
 if not aa.get("accepted",false) or not bb.get("accepted",false):return fail("native mapped finger surfaces refused")
 registered={"hero":hero,"visitor":visitor,"sk":vs,"hero_spec":a,"visitor_spec":b,"hero_probe":aa,"visitor_probe":bb}
 return true
func apply_final(actual_source:Vector3)->bool:
 # Caller must actually get the original source to this anchor. This is
 # only the signed end pose, not a teleport, route or transition routine.
 if registered.is_empty() or not actual_source.is_finite():return false
 var actor:Node3D=registered.visitor;var sk:Skeleton3D=registered.sk
 if not actor.global_transform.origin.is_equal_approx(actual_source) or actual_source.distance_to(v(pose.director_ground_anchor))>.003:return fail("source anchor not actually reached")
 if absf(angle_difference(actor.global_rotation.y,float(pose.actor_yaw_rad)))>.003:return fail("source actor yaw not actually aligned")
 if not valid_rig(actor,sk):return false
 for row in pose.bone_poses:
  var i:int=int(row.native_index)
  sk.set_bone_pose_position(i,v(row.pose_position_xyz));sk.set_bone_pose_rotation(i,q(row.pose_rotation_xyzw));sk.set_bone_pose_scale(i,v(row.pose_scale_xyz))
 sk.force_update_all_bone_transforms()
 for row in pose.bone_poses:
  if sk.get_bone_global_pose(int(row.native_index)).origin.distance_to(v(row.expected_global_origin_actor_local))>.001:return fail("native actual posed bone differs "+str(row.bone))
 return true
func verify_final()->Dictionary:
 if registered.is_empty():return {}
 return surface.verify(registered.hero_probe,registered.visitor_probe)
