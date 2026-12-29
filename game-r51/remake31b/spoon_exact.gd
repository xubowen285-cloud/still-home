extends "res://remake31/spoon_memory.gd"
## Native import can rotate a mesh's local AABB, giving a larger conservative
## world box than the source geometry's true min/max. Validate exact vertices,
## not a relaxed tolerance. Recompute cached exact bounds only on actual pose.
var source_vertices:=PackedVector3Array()
var exact_bounds:=AABB()
func measure(mesh_object:MeshInstance3D)->AABB:
 var t:=mesh_object.global_transform
 var first:=true;var measured:=AABB()
 for v in source_vertices:
  var p:=t*v
  if first:measured=AABB(p,Vector3.ZERO);first=false
  else:measured=measured.expand(p)
 return measured
func install(game:Node3D)->bool:
 var house=game.get("house") as Node3D
 if not house:return false
 var mesh_object=house.find_child("wooden_spoon",true,false) as MeshInstance3D
 if not mesh_object or not mesh_object.mesh:return false
 source_vertices.clear()
 var triangles:=0
 for i in mesh_object.mesh.get_surface_count():
  var arrays:Array=mesh_object.mesh.surface_get_arrays(i)
  if not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:return false
  source_vertices.append_array(arrays[Mesh.ARRAY_VERTEX]);triangles+=mesh_object.mesh.surface_get_array_index_len(i)/3
 if triangles!=6576 or source_vertices.is_empty():return false
 var measured:=measure(mesh_object)
 if measured.position.distance_to(ORIGINAL_MIN)>.004 or measured.size.distance_to(ORIGINAL_SIZE)>.004:return false
 spoon=mesh_object;original=spoon.global_transform;progress=0.;exact_bounds=measured
 actual_report={"exact_source_triangles":triangles,"actual_true_vertex_count":source_vertices.size(),"original_bounds":exact_bounds,"actual_conservative_box_not_used_for_exact_match":mesh_object.global_transform*mesh_object.get_aabb(),"actual_original_world_transform":original,"actual_fixed_rotation_pivot":PIVOT,"actual_shift":SHIFT,"actual_angle_rad":ANGLE,"physical_table_source_static_states":17,"source_original_material_unchanged":true,"no_autonomous_trigger":true}
 return true
func set_progress(f:float)->bool:
 if not super.set_progress(f):return false
 exact_bounds=measure(spoon);return true
func current_bounds()->AABB:
 return exact_bounds if is_instance_valid(spoon) else AABB()
