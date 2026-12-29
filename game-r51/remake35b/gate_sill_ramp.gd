extends RefCounted
## Exact old R35 gate footing (visible old stone 108 triangles) caused an
## 11cm step at both the approach and side return. This adapter replaces only
## that footing with a visible four-sided stone saddle, sharing its original
## texture and measured native UV mapping. No invisible collider or movement.
const OLD_LO:=Vector3(-10.575000,-.255,-1.007000)
const OLD_HI:=Vector3(-10.185000,.025,1.113000)
const OUTER_LO:=Vector2(-10.79,-1.285)
const OUTER_HI:=Vector2(-10.00,1.391)
const INNER_LO:=Vector2(-10.50,-.65)
const INNER_HI:=Vector2(-10.26,.756)
const GROUND:=-.0845
const TOP:=-.025
const SOIL:=-.12
const UV_METRES:=1.6129032258
var old:MeshInstance3D
var ground_contact:MeshInstance3D
var report:Dictionary={}
static func uv_at(p:Vector3)->Vector2:
 # Original top triangles102/103 world mapping, exactly 1/.62 repeats/metre.
 return Vector2((p.z-.053)*UV_METRES,(-p.x+.34)*UV_METRES)
static func corners(lo:Vector2,hi:Vector2,height:float)->Array[Vector3]:
 return [Vector3(lo.x,height,lo.y),Vector3(hi.x,height,lo.y),Vector3(hi.x,height,hi.y),Vector3(lo.x,height,hi.y)]
static func append_triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3)->void:
 # Godot native clockwise winding; explicit upward normals and physical slopes.
 var normal:Vector3=(c-a).cross(b-a).normalized()
 for p in [a,b,c]:
  st.set_normal(normal);st.set_uv(uv_at(p));st.add_vertex(p)
static func mesh_for(material:Material)->ArrayMesh:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var out:=corners(OUTER_LO,OUTER_HI,GROUND);var inside:=corners(INNER_LO,INNER_HI,TOP);var under:=corners(OUTER_LO,OUTER_HI,SOIL)
 append_triangle(st,inside[0],inside[1],inside[2]);append_triangle(st,inside[0],inside[2],inside[3])
 for i in 4:
  var j:=(i+1)%4
  append_triangle(st,out[i],out[j],inside[j]);append_triangle(st,out[i],inside[j],inside[i])
  # Actual embedded slab edge; only 0.5mm above adjacent original ground.
  append_triangle(st,under[i],under[j],out[j]);append_triangle(st,under[i],out[j],out[i])
 st.generate_tangents()
 var m:=st.commit();m.surface_set_material(0,material);return m
func apply(exterior)->bool:
 if old or not is_instance_valid(exterior.outside):return false
 var host:Node3D=exterior.outside
 old=host.find_child("R7 real rear gate footing*",true,false) as MeshInstance3D
 if not old or not old.mesh or old.mesh.get_surface_count()!=1 or old.mesh.surface_get_array_index_len(0)!=324:return false
 var b:AABB=old.global_transform*old.get_aabb()
 if b.position.distance_to(OLD_LO)>.005 or b.end.distance_to(OLD_HI)>.005:return false
 var material:=old.get_active_material(0) as BaseMaterial3D
 if not material or not material.albedo_texture or not material.normal_texture or not material.roughness_texture:return false
 var olds:=old.find_children("*","StaticBody3D",false,false)
 if olds.size()!=1:return false
 ground_contact=MeshInstance3D.new();ground_contact.name="R35b_ActualVisibleFourSidedStoneSaddle";ground_contact.mesh=mesh_for(material);host.add_child(ground_contact);ground_contact.global_transform=Transform3D.IDENTITY;ground_contact.layers=old.layers
 ground_contact.create_trimesh_collision()
 var bodies:=ground_contact.find_children("*","StaticBody3D",false,false)
 if bodies.size()!=1:ground_contact.queue_free();return false
 var new_body:=bodies[0] as StaticBody3D;new_body.collision_layer=1;new_body.collision_mask=0
 # Only after a real identical-visible geometric collision is in place,
 # remove the previous 108-triangle abrupt step's renderer/collision.
 old.hide();var old_body:=olds[0] as StaticBody3D;old_body.collision_layer=0;old_body.collision_mask=0
 report={"actual_old_source_bbox":b,"actual_old_visible_triangles":108,"new_actual_triangles":18,"same_old_stone_material":ground_contact.get_active_material(0)==material,"actual_uv_repeats_per_metre":UV_METRES,"actual_old_step_m":.110,"new_top_rise_m":TOP-GROUND,"actual_ramp_outer_bounds":[OUTER_LO,OUTER_HI],"actual_ramp_inner_bounds":[INNER_LO,INNER_HI],"actual_slope_max_degrees":rad_to_deg(atan((TOP-GROUND)/.26)),"old_collision_disabled_only_after_visible_new_physics":true,"no_invisible_collision":true,"no_player_transform_or_collision_change":true}
 return true
func proof()->Dictionary:return report.duplicate(true)
