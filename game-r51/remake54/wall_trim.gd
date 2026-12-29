extends RefCounted
## Original world geometry partition: layer-specific historic washable
## paint finish on precisely the old lower wall panels, real timber jamb.
## All original triangles/UV/PBR texture data, collision and camera retained.
var ready:=false
var report:Dictionary={}
var wall:MeshInstance3D
var jamb:MeshInstance3D
var old_mesh:ArrayMesh
var old_jamb:Material
var old_wall_overrides:Array[Material]=[]
var maximum_native_normal_delta:=0.
var maximum_native_tangent_delta:=0.
func fail(s:String)->bool:
 report={"installed":false,"reason":s};return false
func is_low_bedroom_panel(p:Vector3)->bool:
 var south:=absf(p.z-3.234098)<.006 and p.x>=.034 and p.x<=3.996
 var east:=absf(p.x-3.991188)<.006 and p.z>=.856 and p.z<=3.240
 return (south or east) and p.y>=.09 and p.y<=1.101
func triangle_subset(v:PackedVector3Array,indices:PackedInt32Array,t:Transform3D)->Dictionary:
 var lower:=PackedInt32Array();var rest:=PackedInt32Array();var ids:Array=[]
 for i in range(0,indices.size(),3):
  var keep:=true
  for k in 3:
   if not is_low_bedroom_panel(t*v[indices[i+k]]):keep=false
  if keep:
   for k in 3:lower.append(indices[i+k])
   ids.append(i/3)
  else:
   for k in 3:rest.append(indices[i+k])
 return {"lower":lower,"rest":rest,"selected_native_triangle_indices":ids}
func add_verified(dst:ArrayMesh,arrays:Array,material:Material)->bool:
 dst.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var s:=dst.get_surface_count()-1
 if s<0:return false
 dst.surface_set_material(s,material)
 var rd:=dst.surface_get_arrays(s)
 for i in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_INDEX]:
  if rd[i]==arrays[i]:continue
  # Native Godot packs unit normals/tangents in octahedral representation;
  # re-encoding their readback can change a few ulps. Positions/index/UV
  # remain exact. Record and strictly bound that native quantization.
  if rd[i]==null or arrays[i]==null or rd[i].size()!=arrays[i].size():return false
  if i==Mesh.ARRAY_NORMAL:
   for k in rd[i].size():maximum_native_normal_delta=maxf(maximum_native_normal_delta,Vector3(rd[i][k]).distance_to(arrays[i][k]))
   if maximum_native_normal_delta>.00016:return false
  elif i==Mesh.ARRAY_TANGENT:
   for k in rd[i].size():
    if k%4==3 and rd[i][k]!=arrays[i][k]:return false
    maximum_native_tangent_delta=maxf(maximum_native_tangent_delta,absf(rd[i][k]-arrays[i][k]))
   if maximum_native_tangent_delta>.00016:return false
  else:return false
 return true
func install(host:Node3D)->bool:
 var house:=host.get("house") as Node3D
 return install_room(house)
func install_room(house:Node3D,preview_without_bath_jamb:bool=false)->bool:
 if ready or not house:return fail("actual unique room missing or already installed")
 wall=house.find_child("Base_M_MainParts_0",true,false) as MeshInstance3D
 jamb=house.find_child("door_frame_M_MainParts_0",true,false) as MeshInstance3D
 var table:=house.find_child("table_M_LivingRoom_0",true,false) as MeshInstance3D
 if not wall or not table or (not jamb and not preview_without_bath_jamb):return fail("actual source wall, bath jamb, original timber absent")
 old_mesh=wall.mesh as ArrayMesh
 if not old_mesh or old_mesh.get_surface_count()!=3 or wall.material_override:return fail("original 3-surface wall topology differs")
 if jamb and (jamb.mesh.get_surface_count()!=1 or int(jamb.mesh.surface_get_array_index_len(0)/3)!=108):return fail("actual bath jamb not original 108tri")
 var orig_jamb:=jamb.get_active_material(0) as BaseMaterial3D if jamb else null
 var timber:BaseMaterial3D
 for i in table.mesh.get_surface_count():
  var m:=table.get_active_material(i) as BaseMaterial3D
  if m and m.resource_name=="Real old wood countertop and dining surface":timber=m;break
 if (jamb and not orig_jamb) or not timber or not timber.albedo_texture or not timber.normal_texture or not timber.roughness_texture:return fail("original true old wood PBR closure incomplete")
 var wall_index:=-1
 var paint:BaseMaterial3D
 for i in old_mesh.get_surface_count():
  old_wall_overrides.append(wall.get_surface_override_material(i))
  var ma:=wall.get_active_material(i) as BaseMaterial3D
  if ma and ma.resource_name=="Real captured aged painted walls":wall_index=i;paint=ma
 if wall_index<0 or not paint or not paint.albedo_texture or not paint.normal_texture or not paint.roughness_texture:return fail("actual source painted plaster PBR absent")
 var a:=old_mesh.surface_get_arrays(wall_index)
 var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX]
 var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 if ids.size()!=336 or verts.is_empty():return fail("actual original painted wall triangle count differs")
 var pair:=triangle_subset(verts,ids,wall.global_transform)
 if pair.lower.size()!=18 or pair.rest.size()!=318:return fail("expected precise six original low bedroom triangles")
 # Each entry exactly one original triplet; topology/vertex/normal/UV/index
 # are unaltered. No geometric overlay and no wall-thickness changes.
 var prior:=ids.duplicate();prior.sort();var merged:PackedInt32Array=pair.lower.duplicate();merged.append_array(pair.rest);merged.sort()
 if prior!=merged:return fail("original triangle index coverage differs")
 var lower_paint:=paint.duplicate() as BaseMaterial3D
 lower_paint.resource_name="R54_WornWashableLowBedroomWallPaint"
 lower_paint.albedo_color=paint.albedo_color*Color(.70,.76,.58,1.)
 lower_paint.metallic=0.;lower_paint.metallic_specular=.18
 lower_paint.roughness=.92
 var next:=ArrayMesh.new()
 var selected_surface:=-1
 for i in old_mesh.get_surface_count():
  var aa:=old_mesh.surface_get_arrays(i);var ma:=wall.get_active_material(i)
  if i==wall_index:
   var high:=aa.duplicate();high[Mesh.ARRAY_INDEX]=pair.rest
   if not add_verified(next,high,ma):return fail("upper original array exactness failed")
   var low:=aa.duplicate();low[Mesh.ARRAY_INDEX]=pair.lower
   if not add_verified(next,low,lower_paint):return fail("lower actual array exactness failed")
   selected_surface=next.get_surface_count()-1
  else:
   if not add_verified(next,aa,ma):return fail("non-target original array exactness failed")
 if next.get_surface_count()!=4 or next.get_aabb().position.distance_to(old_mesh.get_aabb().position)>.001 or next.get_aabb().size.distance_to(old_mesh.get_aabb().size)>.001:return fail("original complete native wall bounds changed")
 var wood:=timber.duplicate() as BaseMaterial3D
 wood.resource_name="R54_OriginalScanOldWoodDoorJamb"
 wood.uv1_triplanar=true;wood.uv1_world_triplanar=true;wood.uv1_scale=Vector3(.85,.85,.85)
 wood.albedo_color=Color(.64,.58,.48)
 wood.metallic=0.;wood.metallic_specular=.13;wood.normal_scale=.62
 # No collider regeneration or frame shape replacement. Only visual mesh
 # partition with exactly original native geometric arrays; existing collision
 # objects continue using the already accepted original geometry.
 if jamb:old_jamb=jamb.get_surface_override_material(0)
 wall.mesh=next
 for i in next.get_surface_count():wall.set_surface_override_material(i,null)
 if jamb:jamb.set_surface_override_material(0,wood)
 ready=true
 report={"installed":true,"actual_painted_wall_source_triangle_count":112,"actual_target_triangle_count":6,"actual_target_native_indices":pair.selected_native_triangle_indices,"exact_native_position_uv_index_readback":true,"native_normal_requantization_max":maximum_native_normal_delta,"native_tangent_requantization_max":maximum_native_tangent_delta,"exact_original_index_coverage":true,"new_surface_count":4,"target_surface":selected_surface,"old_complete_mesh_bounds":old_mesh.get_aabb(),"new_complete_mesh_bounds":next.get_aabb(),"paint_source_texture":paint.albedo_texture.resource_path,"paint_source_normal":paint.normal_texture.resource_path,"paint_source_roughness":paint.roughness_texture.resource_path,"paint_authored_lower_finish_tint":lower_paint.albedo_color,"wall_upper_floor_trim_original":true,"jamb_original_triangle_count":108 if jamb else 0,"jamb_original_mesh_unchanged":true,"actual_bath_jamb_present":jamb!=null,"jamb_scan_albedo":wood.albedo_texture.resource_path,"jamb_scan_normal":wood.normal_texture.resource_path,"jamb_scan_roughness":wood.roughness_texture.resource_path,"no_new_texture_files":true,"no_collision_or_light_change":true,"no_camera_or_gameplay_change":true}
 return true
func restore()->void:
 if not ready:return
 wall.mesh=old_mesh
 for i in old_wall_overrides.size():wall.set_surface_override_material(i,old_wall_overrides[i])
 if jamb:jamb.set_surface_override_material(0,old_jamb)
 ready=false
func proof()->Dictionary:return report.duplicate(true)



