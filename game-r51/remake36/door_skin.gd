extends RefCounted
## Restore the culturally coherent weathered wood *appearance* of the actual
## west leaf at dawn. Its 8 old large leaf triangles and 258 actual handle
## triangles keep their exact original geometry/collision. Real existing
## original author wood PBR textures, no new texture import or artificial gloss.
const MATERIAL_ROOT="res://remake35/gate/textures/"
var actual:Dictionary={}
static func partition_indices(mesh:ArrayMesh)->Dictionary:
 if not mesh or mesh.get_surface_count()!=1 or mesh.surface_get_array_index_len(0)!=266*3:return {}
 var arr:=mesh.surface_get_arrays(0)
 var vs:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var ii:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
 var leaf:=PackedInt32Array();var fittings:=PackedInt32Array()
 for j in range(0,ii.size(),3):
  var a:=vs[ii[j]];var b:=vs[ii[j+1]];var c:=vs[ii[j+2]]
  var lo:=a.min(b).min(c);var hi:=a.max(b).max(c)
  var span:=hi-lo
  var to_leaf:=span.y>.8 or span.z>.8
  if to_leaf:leaf.append_array(PackedInt32Array([ii[j],ii[j+1],ii[j+2]]))
  else:fittings.append_array(PackedInt32Array([ii[j],ii[j+1],ii[j+2]]))
 if leaf.size()!=8*3 or fittings.size()!=258*3:return {}
 return {"source":arr,"leaf":leaf,"fittings":fittings}
static func rebuild(source:ArrayMesh,wood:Material,old_mat:Material)->ArrayMesh:
 var q:=partition_indices(source)
 if q.is_empty() or not wood or not old_mat:return null
 var out:=ArrayMesh.new()
 for row in [["leaf",wood],["fittings",old_mat]]:
  var arr:Array=q["source"].duplicate(true);arr[Mesh.ARRAY_INDEX]=q[row[0]]
  out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
  out.surface_set_material(out.get_surface_count()-1,row[1])
 return out
func apply(leaf:MeshInstance3D,hinge:AnimatableBody3D)->bool:
 if not actual.is_empty() or not leaf or not hinge or leaf.get_parent()!=hinge:return false
 var old_mesh:=leaf.mesh as ArrayMesh
 var old_mat:=leaf.get_active_material(0) as BaseMaterial3D
 if not old_mesh or not old_mat:return false
 var b:=old_mesh.get_aabb()
 var albedo:=load(MATERIAL_ROOT+"homestead_wood.jpg") as Texture2D
 var normal:=load(MATERIAL_ROOT+"homestead_wood_n.jpg") as Texture2D
 var orm:=load(MATERIAL_ROOT+"homestead_wood_orm.jpg") as Texture2D
 if not albedo or not normal or not orm:return false
 var w:=StandardMaterial3D.new();w.resource_name="R36_OriginalOldTimberDoor"
 w.albedo_texture=albedo;w.albedo_color=Color(.86,.82,.76)
 w.normal_enabled=true;w.normal_texture=normal;w.normal_scale=.72
 w.metallic=0.;w.roughness=.84;w.roughness_texture=orm;w.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
 w.ao_enabled=true;w.ao_texture=orm;w.ao_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
 w.metallic_specular=.22
 w.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 w.uv1_triplanar=true;w.uv1_triplanar_sharpness=5.
 # The original static coordinates are in centimetre-scaled scene units,
 # world basis ~.87. Vertical grain is elongated like a wooden leaf.
 w.uv1_scale=Vector3(.95,.58,.95)
 w.cull_mode=old_mat.cull_mode
 var next:=rebuild(old_mesh,w,old_mat)
 if not next or next.get_aabb()!=b:return false
 var shapes:=hinge.find_children("*","CollisionShape3D",false,false)
 if shapes.size()!=1 or not (shapes[0] as CollisionShape3D).shape:return false
 var original_shape:Shape3D=(shapes[0] as CollisionShape3D).shape
 # The existing exact original source collision remains independently
 # attached to the hinge. Only the MeshInstance rendering surface changes.
 var prior:=leaf.global_transform
 leaf.mesh=next
 leaf.material_override=null
 leaf.set_surface_override_material(0,null);leaf.set_surface_override_material(1,null)
 if leaf.global_transform!=prior or (shapes[0] as CollisionShape3D).shape!=original_shape:return false
 actual={"original_visible_triangles":266,"actual_leaf_wood_triangles":8,"actual_original_hardware_triangles":258,"exact_original_bounds":str(b),"old_hardware_material_exact":next.surface_get_material(1)==old_mat,"physical_hinge_unchanged":true,"old_player_collision_unchanged":true,"actual_albedo":albedo.resource_path,"actual_normal":normal.resource_path,"actual_roughness_ao":orm.resource_path,"only_daylight_material_partition":true}
 return true
func proof()->Dictionary:return actual.duplicate(true)
