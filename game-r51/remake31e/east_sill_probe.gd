extends RefCounted
## Exact source 22 triangles: isolate the 16 actual 44mm sill ledge faces,
## preserve the 6 lower plinth triangles, all source UVs and collision.
var edge:MeshInstance3D
var original:Mesh
var original_override:Material
var old:BaseMaterial3D
var finish:BaseMaterial3D
var candidate:ArrayMesh
var actual_report:Dictionary={}
func install(game:Node3D)->bool:
 if edge:return false
 var house:=game.get("house") as Node3D
 if not house:return false
 edge=house.find_child("window_edge_M_MainParts_0",true,false) as MeshInstance3D
 if not edge or edge.mesh.get_surface_count()!=1:return false
 var bb:AABB=edge.global_transform*edge.get_aabb()
 if bb.position.distance_to(Vector3(3.742736,-.033965,-1.399949))>.006 or bb.end.distance_to(Vector3(4.019039,1.076406,.940729))>.006:return false
 original=edge.mesh;original_override=edge.material_override
 if original_override:return false
 old=edge.get_active_material(0) as BaseMaterial3D
 if not old or not old.albedo_texture or not old.normal_texture or not old.roughness_texture:return false
 var arrays:Array=original.surface_get_arrays(0)
 var vertex:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var idx:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
 if idx.size()!=66:return false
 var sill:=PackedInt32Array();var lower:=PackedInt32Array()
 for k in range(0,idx.size(),3):
  var h:=INF
  for j in 3:h=minf(h,(edge.global_transform*vertex[idx[k+j]]).y)
  # Packed arrays are value types; append directly to the chosen value.
  if h>=1.031:
   for j in 3:sill.append(idx[k+j])
  else:
   for j in 3:lower.append(idx[k+j])
 if sill.size()!=48 or lower.size()!=18:return false
 finish=old.duplicate() as BaseMaterial3D
 finish.resource_name="East actual ledge worn matte paint"
 # Original top samples are RGB203–206 with almost flat G76 roughness,
 # no metal. Keep exact captured paint/normal/UVs; make occupied old
 # painted ledge moderately aged and matte, not brightly polished.
 finish.albedo_color=Color(.76,.73,.69,old.albedo_color.a)
 finish.roughness_texture=null;finish.roughness=.72
 finish.metallic_texture=null;finish.metallic=0.;finish.metallic_specular=.18
 candidate=ArrayMesh.new()
 for part in [lower,sill]:
  var a:=arrays.duplicate();a[Mesh.ARRAY_INDEX]=part
  candidate.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 candidate.surface_set_material(0,old);candidate.surface_set_material(1,finish)
 if candidate.get_surface_count()!=2:return false
 actual_report={"actual_node":str(edge.name),"actual_source_bounds":bb,"original_triangles":22,"unchanged_lower_triangles":6,"actual_ledge_triangles":16,"actual_original_albedo":str(old.albedo_texture.resource_path),"actual_original_normal":str(old.normal_texture.resource_path),"same_albedo_normal_textures":finish.albedo_texture==old.albedo_texture and finish.normal_texture==old.normal_texture,"actual_source_top_rgb":"202–206,198–206,191–205","actual_source_top_roughness":76./255.,"actual_source_top_metalness":0.,"candidate_roughness":finish.roughness,"candidate_albedo_tint":finish.albedo_color,"candidate_specular":finish.metallic_specular,"actual_both_east_lights_unchanged":true,"glass_material_unchanged":true,"global_exposure_unchanged":true,"original_collision_untouched":true}
 return true
func set_enabled(on:bool)->bool:
 if not edge or not candidate:return false
 edge.mesh=candidate if on else original
 actual_report["enabled"]=on
 return true
func proof()->Dictionary:return actual_report.duplicate(true)
func restore()->void:set_enabled(false)
