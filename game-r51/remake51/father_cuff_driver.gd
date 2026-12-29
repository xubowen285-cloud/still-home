extends RefCounted
## Actual original father at supported parked passenger scene. One real own
## sleeve fold, then a separate own-wrist recheck, never a fake second fold.
## Signed source full-skin samples + actual native bone/position/physics
## guards. Source right shoulder has explicitly bounded soft-seat pressure;
## do not describe these samples as zero whole-body geometry crossing.
const DATA:="res://remake51/data/father_cuff_action.json"
const DATA_SHA:="635a06e3903a70af5448f4c7630c15453693866dc756ee8cd57c8e9dedd0b8e7"
const FATHER_SHA:="62568e69b72780d9e2407fb8b94c545d1402628705b35f2f18a5cea5b3b930c8"
const MORPH=preload("res://remake51/cuff_morph.gd")
const C:=1<<25
const BUN_OFFSET:=Vector3(.0768,.0137955887773249,-.0716)
const SEAT:=Vector3(.348,.94914,-.06)
var morph=MORPH.new()
var cabin:Node3D
var actors
var sk:Skeleton3D
var coat:MeshInstance3D
var hands:MeshInstance3D
var data:Dictionary={}
var installed:=false
var active:=false
var done:=false
var age:=0.
var old_poses:Array=[]
var old_bao_position:=Vector3.ZERO
var old_bao_visible:=false
var old_right_wrist:=Vector3.ZERO
var old_bun_local:=Vector3.ZERO
var old_right_basis:=Basis.IDENTITY
var recheck_start:=Vector3.INF
var last_right_world:=Vector3.INF
var report:Dictionary={}
func v(a:Array)->Vector3:return Vector3(float(a[0]),float(a[1]),float(a[2]))
func q(a:Array)->Quaternion:return Quaternion(float(a[0]),float(a[1]),float(a[2]),float(a[3])).normalized()
func refuse(reason:String)->bool:
 report["actual_refusal"]=reason
 return false
func install(host:Node3D,original)->bool:
 if installed or not is_instance_valid(host) or not original or not original.installed:return refuse("actual original parked father not ready")
 if FileAccess.get_sha256(DATA)!=DATA_SHA or FileAccess.get_sha256("res://remake35/original/father.glb")!=FATHER_SHA:return refuse("signed original action/source mismatch")
 var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(DATA))
 if not d is Dictionary or not d.get("rows") is Array or d.rows.size()!=24:return refuse("signed original 24 sampled poses missing")
 cabin=host;actors=original;sk=actors.sk
 if not is_instance_valid(sk) or sk.get_bone_count()!=49 or actors.cabin!=cabin or not is_instance_valid(actors.actor):return refuse("actual original 49-bone rig/cabin unavailable")
 coat=actors.actor.find_child("father_chore_coat",true,false) as MeshInstance3D
 hands=actors.actor.find_child("father_hands",true,false) as MeshInstance3D
 if not coat or not hands or not is_instance_valid(actors.bao):return refuse("actual original father sleeve/hands/bun unavailable")
 if not morph.install(coat,hands,sk):return refuse("actual original sleeve native morph correspondence refused")
 for row:Dictionary in d.rows:
  if row.poses.size()!=49 or float(row.soft_shoulder_seat_contact.max_depth_m)>.005 or float(row.passenger_capsule_radial_margin_m)<.19:return refuse("unsigned/unsafe sampled original pose")
  for key in row.crossings:
   if key!="right_sleeve_cabin" and int(row.crossings[key][0])!=0:return refuse("signed hard seat/hand geometry collision")
  for i in 49:
   var p:Dictionary=row.poses[i]
   if int(p.native_index)!=i or str(sk.get_bone_name(i))!=p.bone or sk.get_bone_rest(i).origin.distance_to(v(p.pose_position_xyz))>.001:return refuse("actual native bone rest or name differs")
 data=d;installed=true
 report={"installed":true,"father_sha256":FATHER_SHA,"actual_scope":"one real sleeve fold and subsequent own-wrist recheck; signed original sampled soft-seat compression plus actual native bone and hard-space guards","signed_sample_max_soft_shoulder_pressure_m":float(d.explicit_right_shoulder_only_soft_back_pressure_m),"right_hand_retains_original_bun":true,"actual_refusal":""}
 return true
func begin()->bool:
 if not installed or active or not cabin.is_visible_in_tree() or not actors.supported_in_lap or actors.offering or not actors.bao.is_visible_in_tree():return refuse("actual original held bun not safely returned to lap")
 if not actor_transform_ok():return refuse("original parked actor transform changed")
 old_poses.clear()
 for i in 49:old_poses.append({"p":sk.get_bone_pose_position(i),"q":sk.get_bone_pose_rotation(i),"s":sk.get_bone_pose_scale(i)})
 old_bao_position=actors.bao.position;old_bao_visible=actors.bao.visible;old_right_wrist=actors.wrist_local;old_bun_local=actors.bun_local
 old_right_basis=sk.get_bone_global_pose(sk.find_bone("hand.R")).basis.orthonormalized()
 var actual:=wrist_local("hand.R")
 if actual.distance_to(Vector3(-.195,.783,-.20))>.006 or old_bao_position.distance_to(actual+BUN_OFFSET)>.005:return refuse("actual original right wrist/bun start differs")
 age=0.;done=false;active=true;recheck_start=Vector3.INF;last_right_world=sk.to_global(sk.get_bone_global_pose(sk.find_bone("hand.R")).origin)
 report["actual_refusal"]=""
 report["actual_done"]=false
 report["actual_cancelled"]=false
 if not apply_current():
  var why:=str(report.get("actual_refusal","actual cuff begin failed"));cancel();report["actual_refusal"]=why;return false
 return true
func actor_transform_ok()->bool:
 if not is_instance_valid(cabin) or not is_instance_valid(sk) or not is_instance_valid(actors.actor):return false
 var a:=actors.actor as Node3D
 var rel:=cabin.global_transform.affine_inverse()*a.global_transform
 return rel.origin.distance_to(Vector3(-.363,1.215-sk.get_bone_global_rest(sk.find_bone("head")).origin.y,.1))<.002 and rel.basis.is_equal_approx(Basis(Vector3.UP,PI)) and a.global_transform.affine_inverse().basis.is_equal_approx(sk.global_transform.affine_inverse().basis) and a.global_position.distance_to(sk.global_position)<.002
func wrist_local(name:String)->Vector3:
 return cabin.to_local(sk.to_global(sk.get_bone_global_pose(sk.find_bone(name)).origin))
func hard_space()->bool:
 if not actors.real_spatial_support():return refuse("actual right wrist/bun/seat/arm support refused: "+str(actors.proof().get("actual_refusal","")))
 var world:=cabin.get_world_3d().direct_space_state
 var shoulder:=sk.to_global(sk.get_bone_global_pose(sk.find_bone("arm.L")).origin)
 var elbow:=sk.to_global(sk.get_bone_global_pose(sk.find_bone("forearm.L")).origin)
 var wrist:=sk.to_global(sk.get_bone_global_pose(sk.find_bone("hand.L")).origin)
 var sphere:=SphereShape3D.new();sphere.radius=.028
 var query:=PhysicsShapeQueryParameters3D.new();query.shape=sphere;query.collision_mask=C;query.margin=.001
 for seg in [[shoulder,elbow],[elbow,wrist]]:
  for i in 5:
   var p:Vector3=seg[0].lerp(seg[1],float(i)/4.)
   query.transform=Transform3D(Basis.IDENTITY,p)
   if not world.intersect_shape(query,1).is_empty():return refuse("actual moving left arm centerline touches hard cabin")
 for p in [cabin.to_local(wrist),wrist_local("hand.R"),actors.bao.position]:
  var dx:=Vector2(p.x-SEAT.x,p.z-SEAT.z).length()
  if dx<.27 and p.y>.61 and p.y<1.30:return refuse("actual moving wrist/bun near seated passenger")
 return true
func at_rows()->Array:
 var rows:Array=data.rows
 for i in range(1,rows.size()):
  if age<=float(rows[i].time_s):
   var a:Dictionary=rows[i-1];var b:Dictionary=rows[i]
   return [a,b,clampf((age-float(a.time_s))/maxf(.000001,float(b.time_s)-float(a.time_s)),0.,1.)]
 return [rows[-1],rows[-1],0.]
func apply_current()->bool:
 if not active or not actor_transform_ok():return refuse("actual parked father root changed")
 var frames:=at_rows();var a:Dictionary=frames[0];var b:Dictionary=frames[1];var f:float=frames[2]
 var max_position_error:=0.;var min_quat_dot:=1.
 for i in 49:
  var x:Dictionary=a.poses[i];var y:Dictionary=b.poses[i]
  var p:=v(x.pose_position_xyz).lerp(v(y.pose_position_xyz),f)
  var r:=q(x.pose_rotation_xyzw).slerp(q(y.pose_rotation_xyzw),f).normalized()
  var s:=v(x.pose_scale_xyz).lerp(v(y.pose_scale_xyz),f)
  sk.set_bone_pose_position(i,p);sk.set_bone_pose_rotation(i,r);sk.set_bone_pose_scale(i,s)
  max_position_error=maxf(max_position_error,sk.get_bone_pose_position(i).distance_to(p))
  min_quat_dot=minf(min_quat_dot,absf(sk.get_bone_pose_rotation(i).dot(r)))
 sk.force_update_all_bone_transforms()
 if max_position_error>.0005 or min_quat_dot<.99999:return refuse("actual native father pose assignment mismatch")
 var right:=wrist_local("hand.R");var left:=wrist_local("hand.L")
 var expect_r:=v(a.actual_right_wrist_local).lerp(v(b.actual_right_wrist_local),f)
 var expect_l:=v(a.actual_left_wrist_local).lerp(v(b.actual_left_wrist_local),f)
 var rerr:=right.distance_to(expect_r);var lerr:=left.distance_to(expect_l)
 if rerr>.008 or lerr>.015:return refuse("actual two native wrist paths differ from signed source pose")
 var actual_right_basis:=sk.get_bone_global_pose(sk.find_bone("hand.R")).basis.orthonormalized()
 if absf(actual_right_basis.get_rotation_quaternion().dot(old_right_basis.get_rotation_quaternion()))<.9995:return refuse("actual supporting old right palm rotated unexpectedly")
 actors.wrist_local=right;actors.bun_local=right+BUN_OFFSET;actors.bao.position=actors.bun_local;actors.bao.rotation=Vector3.ZERO
 if not actors.bao.is_visible_in_tree() or actors.bao.position.distance_to(right+BUN_OFFSET)>.001:return refuse("actual supported original bun disappeared or drifted")
 var w:=lerpf(float(a.cuff_weight),float(b.cuff_weight),f)
 if not morph.apply_weight(w):return refuse("actual original coat native morph failed")
 if not hard_space():return false
 var pp:Dictionary=morph.points()
 var cloth:Vector3=pp.get("cloth_world",Vector3.INF);var finger:Vector3=pp.get("hand_world",Vector3.INF)
 var changed_vertex:Vector3=pp.get("cloth_vertex_world",Vector3.INF);var original_vertex:Vector3=pp.get("cloth_vertex_unmorphed_world",Vector3.INF)
 if not cloth.is_finite() or not finger.is_finite() or not changed_vertex.is_finite() or not original_vertex.is_finite():return refuse("actual native sleeve/index skin samples missing")
 var gap:=cloth.distance_to(finger);var normal_dot:=float(pp.get("normal_dot",1.))
 var fold_open:=age>=.82 and age<=1.41
 var actual_contact:=fold_open and gap<=.006 and normal_dot<-.50
 if fold_open and not actual_contact:return refuse("actual own-cuff contact lost during fold")
 var right_world:=cabin.to_global(right)
 # Recheck is its own real right-wrist motion. No contact or new flap
 # sound is fabricated, and original right hand keeps supporting the bun.
 if age>=1.76 and not recheck_start.is_finite():
  recheck_start=last_right_world if last_right_world.is_finite() else right_world
 last_right_world=right_world
 var fold_index:=1 if fold_open else (2 if age>=1.76 else 0)
 var move_m:=changed_vertex.distance_to(original_vertex) if fold_index==1 else (right_world.distance_to(recheck_start) if fold_index==2 and recheck_start.is_finite() else 0.)
 var cuff_held:=fold_index==1 and age>=1.17 and age<=1.41 and move_m>=.006
 var recheck_held:=fold_index==2 and age>=2.04 and move_m>=.006
 report.merge({"father_sha256":FATHER_SHA,"actual_pose_age_s":age,"fold_index":fold_index,"actual_own_sleeve":fold_index!=0,"actual_cuff_contact":actual_contact,"actual_own_sleeve_recheck":fold_index==2,"actual_motion_m":move_m,"cloth_target_world":cloth,"actual_finger_world":finger,"actual_contact_gap_m":gap,"actual_contact_normal_dot":normal_dot,"actual_cuff_weight":w,"actual_cabin_pose_safe":true,"actual_signed_soft_shoulder_pressure_upper_m":maxf(float(a.soft_shoulder_seat_contact.max_depth_m),float(b.soft_shoulder_seat_contact.max_depth_m)),"actual_soft_seat_back_not_zero_crossing":true,"actual_native_pose_position_error_m":max_position_error,"actual_native_pose_min_quaternion_dot":min_quat_dot,"actual_right_wrist_path_error_m":rerr,"actual_left_wrist_path_error_m":lerr,"actual_right_wrist_local":right,"actual_left_wrist_local":left,"actual_bun_origin_local":actors.bun_local,"actual_fold_held":cuff_held,"actual_recheck_held":recheck_held,"actual_no_second_cuff_contact_or_new_sound":fold_index==2,"actual_refusal":""},true)
 return true
func tick(dt:float)->bool:
 if done:return true
 if not active or not is_finite(dt) or dt<0. or dt>.05:return refuse("actual cuff action inactive or invalid tick")
 age=minf(float(data.duration_s),age+dt)
 if not apply_current():
  var why:=str(report.get("actual_refusal","actual cuff refused"));cancel();report["actual_refusal"]=why;report["actual_cabin_pose_safe"]=false
  return false
 if age>=float(data.duration_s)-.000001:done=true;report["actual_done"]=true
 return true
func cancel()->void:
 if not installed:return
 if not old_poses.is_empty() and is_instance_valid(sk):
  for i in old_poses.size():
   var x:Dictionary=old_poses[i];sk.set_bone_pose_position(i,x.p);sk.set_bone_pose_rotation(i,x.q);sk.set_bone_pose_scale(i,x.s)
  sk.force_update_all_bone_transforms()
  morph.apply_weight(0.)
  if is_instance_valid(actors.bao):actors.bao.position=old_bao_position;actors.bao.visible=old_bao_visible
  actors.wrist_local=old_right_wrist;actors.bun_local=old_bun_local
 old_poses.clear();active=false;done=false
 report["actual_cancelled"]=true;report["actual_done"]=false;report["actual_cuff_contact"]=false;report["actual_own_sleeve_recheck"]=false;report["actual_cabin_pose_safe"]=false
func proof()->Dictionary:
 var d:=report.duplicate(true);d["installed"]=installed;d["active"]=active;d["done"]=done;d["complete"]=done
 return d
