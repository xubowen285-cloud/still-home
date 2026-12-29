extends "res://remake28b/meal_actor.gd"
## R28c isolated only: put existing original brass ring on the *actual* distal
## index finger, with keys following gravity. Native pose, original sizes,
## materials, bowl, collision and all interaction distances are unchanged.
const INDEX_TIP:=Vector3(-.17869556,.70900750,.19607727)
const THUMB_TIP:=Vector3(-.14827536,.76707166,.20543710)
const TABLE_Y:=.956742
func tick(dt:float,beat:String)->void:
 super.tick(dt,beat)
 if not key_available or not keyring or not keyring.visible:return
 place_actual_key()
func key_bounds()->AABB:
 var b:AABB;var count:=0
 for n in keyring.find_children("*","MeshInstance3D",true,false):
  var m=n as MeshInstance3D
  if not m:continue
  var q=m.global_transform*m.get_aabb()
  b=q if count==0 else b.merge(q);count+=1
 return b
func object_clear(b:AABB)->bool:
 var bm=bowl as MeshInstance3D
 if not bm:return false
 var q=bm.global_transform*bm.get_aabb()
 return not b.intersects(q.grow(.003))
func table_supported(b:AABB)->bool:
 return b.position.x>=1.813+.004 and b.end.x<=2.983-.004 and b.position.z>=-1.968+.004 and b.end.z<=-.798-.004
func place_actual_key()->void:
 if not joints.has("finger2-3.R") or not joints.has("finger1-3.R"):return
 var original_pose=keyring.global_transform
 var tip=fingertip("finger2-3.R",INDEX_TIP)
 var thumb=fingertip("finger1-3.R",THUMB_TIP)
 var joint_origin=sk.to_global(sk.get_bone_global_pose(joints["finger2-3.R"]).origin)
 var axis=(tip-joint_origin).normalized()
 var down=Vector3.DOWN.slide(axis)
 var wrist=sk.to_global(sk.get_bone_global_pose(joints["hand.R"]).origin)
 # Actual ring inner radius 20.8mm, outer 23.2mm; loop around the real distal
 # index finger, not a fabricated pinch. Ring weight hangs 14mm below bone.
 var support=joint_origin.lerp(tip,.52)
 if down.length()>.22 and tip.distance_to(joint_origin)>=.008 and thumb.distance_to(support)<.10 and support.distance_to(wrist)>.075:
  down=down.normalized()
  keyring.global_transform=Transform3D(Basis(axis.cross(down).normalized(),axis,down),support+down*.014)
  var b=key_bounds()
  if b.position.y>=TABLE_Y+.006 and object_clear(b):
   actual_report["r28c_key"]={"mode":"real_index_ring_gravity","index_tip":tip,"index_joint":joint_origin,"thumb_tip":thumb,"true_ring_support":support,"finger_to_wrist_m":support.distance_to(wrist),"thumb_distance_m":thumb.distance_to(support),"key_down_dot":down.dot(Vector3.DOWN),"actual_key_bbox":b,"table_clearance_m":b.position.y-TABLE_Y,"bowl_clear":true,"original_key_geometry_unchanged":true}
   return
 # Source-backed fallback: the actual outstretched hand places its original
 # keys onto the real tabletop. Only valid if the mesh can rest on wood at
 # this actual hand location, outside the bowl and the table's edges.
 keyring.global_basis=Basis(Vector3.UP,YAW)
 keyring.global_position=Vector3(support.x,TABLE_Y+.025,support.z)
 var bb=key_bounds();keyring.global_position.y+=TABLE_Y+.001-bb.position.y;bb=key_bounds()
 if support.y-TABLE_Y<.18 and table_supported(bb) and object_clear(bb):
  actual_report["r28c_key"]={"mode":"real_table_supported","index_tip":tip,"thumb_tip":thumb,"actual_key_bbox":bb,"table_clearance_m":bb.position.y-TABLE_Y,"bowl_clear":true,"original_key_geometry_unchanged":true}
  return
 keyring.global_transform=original_pose
 actual_report["r28c_key"]={"mode":"candidate_rejected_original_retained","index_tip":tip,"thumb_tip":thumb,"index_joint":joint_origin,"support":support,"original_key_geometry_unchanged":true}
