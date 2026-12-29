extends RefCounted
## Local visual mesh only; true original collision and instance transform unchanged.
var actual_report:Dictionary={}
var source_mesh:Mesh
var target:MeshInstance3D
func apply(game:Node3D)->bool:
 if not actual_report.is_empty():return false
 var house=game.get("house") as Node3D
 if not house:return false
 target=house.find_child("closet_door_M_MainParts_0",true,false) as MeshInstance3D
 if not target or target.mesh.get_surface_count()!=1:return false
 var old_mat=target.get_active_material(0) as BaseMaterial3D
 if not old_mat or old_mat.resource_name!="M_MainParts":return false
 var packed=load("res://remake27/closet_matte/closet.gltf") as PackedScene
 if not packed:return false
 var root=packed.instantiate()
 var donor:MeshInstance3D=root as MeshInstance3D
 if not donor:donor=root.find_child("A_R27_ClosetMatte",true,false) as MeshInstance3D
 if not donor or donor.mesh.get_surface_count()!=2:
  root.free();return false
 var new_mesh=donor.mesh as ArrayMesh
 if not new_mesh or new_mesh.surface_get_array_index_len(0)!=1614 or new_mesh.surface_get_array_index_len(1)!=426:
  root.free();return false
 var old_bounds=target.mesh.get_aabb();var new_bounds=new_mesh.get_aabb()
 if old_bounds.position.distance_to(new_bounds.position)>.001 or old_bounds.size.distance_to(new_bounds.size)>.001:
  root.free();return false
 # Native old material exactly from runtime resource, not reimported clone. Paint only retains old appearance, changes roughness channel to matte.
 var paint=old_mat.duplicate() as BaseMaterial3D
 paint.resource_name="R27_Matte_Old_Closet_Paint"
 paint.roughness_texture=null;paint.metallic_texture=null;paint.metallic=0.;paint.roughness=.55
 source_mesh=target.mesh
 target.mesh=new_mesh;target.set_surface_override_material(0,old_mat);target.set_surface_override_material(1,paint)
 root.free()
 actual_report={"source_node":str(target.name),"original_geometry_surface_count":1,"actual_new_surface_counts":[538,142],"paint_roughness":paint.roughness,"original_material_handle_preserved":target.get_active_material(0)==old_mat,"old_and_new_texture_identity":paint.albedo_texture==old_mat.albedo_texture and paint.normal_texture==old_mat.normal_texture,"collision_untouched":true,"new_image_bytes":0}
 return true
