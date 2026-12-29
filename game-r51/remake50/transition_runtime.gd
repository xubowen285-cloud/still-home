extends RefCounted
## Exact original nine signed pose samples, interpolated in native bone
## space. Keep real source root on the ground; evaluate actual skinned sole
## vertices and actual room support/obstacle queries every update.
const POSE=preload("res://remake50/grounded_contact_pose.gd")
const MAP=preload("res://remake50/signed_triangle_map.gd")
const TRANSITION="res://remake50/data/transition.json"
const TRANSITION_SHA="0d6fe482a98716debec0c92541c8f26a4d058ffb063213a83aa2999fe6dc764c"
const SHOE="res://remake50/data/shoe_bind_samples.json"
const SHOE_SHA="d724346ce863449d4ea3d610284f68a3fb7041010513fdde6db34eb720c1bb7f"
var pose=POSE.new()
var map=MAP.new()
var data:Dictionary={}
var samples:Dictionary={}
var visitor:Node3D
var hero:Node3D
var sk:Skeleton3D
var body:CharacterBody3D
var ex:Array[RID]=[]
var prepared:=false
var last:Dictionary={}
var progress:=-1.
var root_offset:=0.
func v(a:Array)->Vector3:return pose.v(a)
func fail(reason:String)->bool:last["reason"]=reason;last["pass"]=false;return false
func normalize_name(s:String)->String:return s.to_lower().replace(" ","").replace(".","").replace("_","")
func bind_shoes(receipt:Dictionary)->bool:
 for key in receipt.feet:
  var m:MeshInstance3D
  for node in visitor.find_children("*","MeshInstance3D",true,false):
   if normalize_name(str(node.name))==key:m=node as MeshInstance3D;break
  if not is_instance_valid(m) or not m.global_transform.is_equal_approx(sk.global_transform):return false
  var b:=map.map_samples(m,sk,0,receipt.feet[key])
  if b.is_empty():return false
  samples[key]=b.bound
 return samples.size()==2
func prepare(player:Node3D,other:Node3D,actual_body:CharacterBody3D,ignore:Array[RID]=[])->bool:
 if prepared or not is_instance_valid(actual_body):return false
 hero=player;visitor=other;body=actual_body
 if not pose.register(hero,visitor):return fail(pose.refusal)
 sk=pose.registered.sk
 if FileAccess.get_sha256(TRANSITION)!=TRANSITION_SHA or FileAccess.get_sha256(SHOE)!=SHOE_SHA:return fail("signed animation/sample file mismatch")
 var a:Variant=JSON.parse_string(FileAccess.get_file_as_string(TRANSITION));var b:Variant=JSON.parse_string(FileAccess.get_file_as_string(SHOE))
 if not a is Dictionary or not b is Dictionary or a.actual_final_pose_source_sha!=pose.POSE_SHA or b.source_sha256!=pose.VISITOR_SHA or b.transition_sha256!=TRANSITION_SHA or a.rows.size()!=9:return fail("signed transition closure")
 for i in 9:
  var row:Dictionary=a.rows[i]
  if absf(float(row.t)-float(i)/8.)>.000001 or row.poses.size()!=49 or not row.actual_room_nonfloor_candidate_triangles.is_empty():return fail("invalid signed transition sample")
  for k in row.actual_hand_triangle_intersections_count_candidate_pairs:
   if row.actual_hand_triangle_intersections_count_candidate_pairs[k][0]!=0 or row.actual_hand_triangle_intersections_count_candidate_pairs[k][1]!=0:return fail("signed source transition contains overlap")
 data=a;ex=[body.get_rid()]
 for rid in ignore:
  if rid.is_valid():ex.append(rid)
 if not bind_shoes(b):return fail("actual signed shoe source vertices refused")
 prepared=true;return true
func at_row(t:float)->Dictionary:
 var r:=clampf(t,0.,1.)*8.;var lo:=mini(7,floori(r));var f:=r-float(lo)
 return {"a":data.rows[lo],"b":data.rows[lo+1],"f":f}
func apply_values(t:float,correction:float)->void:
 var segment:=at_row(t);var a:Dictionary=segment.a;var b:Dictionary=segment.b;var f:float=segment.f
 visitor.global_rotation=Vector3(0.,lerp_angle(float(a.actor_yaw),float(b.actor_yaw),f),0.)
 for i in 49:
  var x:Dictionary=a.poses[i];var y:Dictionary=b.poses[i]
  var p:Vector3=v(x.pose_position_xyz).lerp(v(y.pose_position_xyz),f)
  if i==0:p.y+=correction
  sk.set_bone_pose_position(i,p);sk.set_bone_pose_rotation(i,pose.q(x.pose_rotation_xyzw).slerp(pose.q(y.pose_rotation_xyzw),f));sk.set_bone_pose_scale(i,v(x.pose_scale_xyz).lerp(v(y.pose_scale_xyz),f))
 sk.force_update_all_bone_transforms()
func actual_shoes()->Dictionary:
 var out:Dictionary={};var actual_space:=body.get_world_3d().direct_space_state
 for key in samples:
  var rows:Array=[]
  for row in samples[key]:
   var p:=Vector3.ZERO
   for i in row:p+=(sk.get_bone_global_pose(i.bone)*Vector3(i.offset))*float(i.weight)
   p=sk.global_transform*p
   var hit:=actual_space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.095,p-Vector3.UP*.12,1,ex))
   if hit.is_empty() or Vector3(hit.normal).y<.8:return {}
   rows.append({"point":p,"floor":hit.position,"gap":p.y-Vector3(hit.position).y})
  out[key]=rows
 return out
func check_body(t:float)->bool:
 # Exact bracketing signed body envelopes plus explicit interpolation margin
 # and actual world shape query, excluding its own physical floor.
 var s:=at_row(t);var lo:Vector3=v(s.a.body_bbox[0]).min(v(s.b.body_bbox[0]));var hi:Vector3=v(s.a.body_bbox[1]).max(v(s.b.body_bbox[1]))
 lo.x-=.014;lo.z-=.014;hi.x+=.014;hi.z+=.014;hi.y+=.014;lo.y=maxf(lo.y,.027)
 var sh:=BoxShape3D.new();sh.size=hi-lo
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=sh;q.transform=Transform3D(Basis.IDENTITY,(lo+hi)*.5);q.collision_mask=1;q.exclude=ex
 if not body.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():return false
 # Actual room capsule is separate; do not let the low body overlap the player.
 var p:=body.global_position
 var gap:=Vector2(maxf(maxf(lo.x-p.x,p.x-hi.x),0.),maxf(maxf(lo.z-p.z,p.z-hi.z),0.)).length()
 if gap<.23:return false
 last["actual_body_box"]=AABB(lo,hi-lo);last["actual_player_axis_gap_m"]=gap
 return true
func restore_previous()->void:
 if progress>=0.:apply_values(progress,root_offset)
func update(t:float,actual_root:Vector3,require_signed_player:bool=true)->bool:
 if not prepared or not is_finite(t) or t<0. or t>1. or require_signed_player and not body.is_on_floor():return fail("missing actual grounded player or registered pose")
 if visitor.global_position.distance_to(actual_root)>.003 or actual_root.distance_to(v(pose.pose.director_ground_anchor))>.003:return fail("ground source anchor not actually reached")
 var pp:=body.global_position;var expected:=v(pose.source.player_body)
 if require_signed_player and (Vector2(pp.x-expected.x,pp.z-expected.z).length()>.012 or absf(pp.y-expected.y)>.025):return fail("actual player left signed contact stance")
 apply_values(t,0.)
 var feet:=actual_shoes()
 if feet.is_empty():restore_previous();return fail("actual native sole support ray missing")
 var gap:=INF
 for key in feet:
  for r in feet[key]:gap=minf(gap,float(r.gap))
 var correction:=-gap
 if absf(correction)>.012:restore_previous();return fail("unsafe native sole height correction")
 apply_values(t,correction)
 feet=actual_shoes()
 if feet.is_empty():restore_previous();return fail("corrected actual sole ray missing")
 var support:Dictionary={}
 for key in feet:
  var near:=0;var bottom:=INF
  for r in feet[key]:
   var g:float=r.gap;bottom=minf(bottom,g)
   if g<-.0025:restore_previous();return fail("actual sole penetrates floor")
   if g<=.006:near+=1
  if near<3 or bottom>.006:restore_previous();return fail("actual shoe lacks physical support")
  support[key]={"actual_support_samples":near,"min_gap_m":bottom,"rays":feet[key].size()}
 last={}
 if not check_body(t):restore_previous();return fail("actual body swept enclosure blocked")
 progress=t;root_offset=correction
 last.merge({"pass":true,"progress":t,"actual_shoe_support":support,"actual_ground_root":actual_root,"actual_bone_root_correction_m":correction,"actual_ground_support":true,"actual_body_sweep":true,"signed_original_sample_nonhand_clearance":true,"native_full_skin_continuous_nonhand_still_not_proven":true})
 return true
func proof()->Dictionary:return last.duplicate(true)
