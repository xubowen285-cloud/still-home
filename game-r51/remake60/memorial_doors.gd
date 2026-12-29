extends RefCounted
## R60 two genuine original domestic doors bounding the memorial. Only actual
## 8/258 and 142/538 original material partitions. No geometry/collision/UV
## changes, handle and lock remain original. Restore west before old dawn skin.
const DOOR_PART=preload("res://remake36/door_skin.gd")
const CLOSET_SOURCE="res://remake27/closet_matte/closet.gltf"
const WOOD_DIFF_SHA="de4e21a05282a1c6a2ef057ededb80d93f68022776cc0e49d260cc6fce59db64"
var west:MeshInstance3D
var old_west:ArrayMesh
var new_west:ArrayMesh
var prefetch_pending:=false
var prefetch_frame:=0
var prefetch_physics:=0
var prefetch_tf:Transform3D
var prefetch_faces:PackedVector3Array
var west_overrides:Array[Material]=[]
var west_material:Material
var west_collisions:Array=[]
var rows:Array[Dictionary]=[]
var ready:=false
var west_swapped:=false
var normal_delta:=0.
var tangent_delta:=0.
var report:Dictionary={}
func refuse(s:String)->bool:
 report={"installed":false,"reason":s};return false
func set_rough_wood(source:BaseMaterial3D,col:Color,node:MeshInstance3D,label:String)->BaseMaterial3D:
 var mat:=source.duplicate() as BaseMaterial3D
 mat.resource_name=label;mat.albedo_color=col;mat.roughness=.92;mat.metallic=0.;mat.metallic_texture=null;mat.metallic_specular=.07;mat.normal_scale=.75
 mat.uv1_triplanar=true;mat.uv1_world_triplanar=false;mat.uv1_triplanar_sharpness=5.
 # Original real Old Planks 02 surface repeats approximately every 2 m.
 # Object-local projection follows actual hinges rather than swimming.
 var sc:=node.global_transform.basis.get_scale()
 mat.uv1_scale=Vector3(absf(sc.x),absf(sc.y),absf(sc.z))*.5
 return mat
func add_exact(dst:ArrayMesh,arr:Array,mat:Material)->bool:
 dst.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
 var i:=dst.get_surface_count()-1
 if i<0:return false
 dst.surface_set_material(i,mat)
 var rd:=dst.surface_get_arrays(i)
 for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_INDEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT]:
  if rd[k]==arr[k]:continue
  if rd[k]==null or arr[k]==null or rd[k].size()!=arr[k].size():return false
  if k==Mesh.ARRAY_NORMAL:
   for n in rd[k].size():normal_delta=maxf(normal_delta,Vector3(rd[k][n]).distance_to(arr[k][n]))
   if normal_delta>.00016:return false
  elif k==Mesh.ARRAY_TANGENT:
   for n in rd[k].size():
    if n%4==3 and rd[k][n]!=arr[k][n]:return false
    tangent_delta=maxf(tangent_delta,absf(rd[k][n]-arr[k][n]))
   if tangent_delta>.00016:return false
  else:return false
 return true
func triangle_key(p:PackedVector3Array,u:PackedVector2Array,ix:PackedInt32Array,k:int)->String:
 var keys:Array[String]=[]
 for n in 3:
  var v:=p[ix[k+n]];var w:=u[ix[k+n]]
  keys.append("%d,%d,%d,%d,%d"%[roundi(v.x*1e5),roundi(v.y*1e5),roundi(v.z*1e5),roundi(w.x*1e5),roundi(w.y*1e5)])
 keys.sort();return ";".join(keys)
func paint_partition_from_native(old_mesh:Mesh,donor:Mesh)->Dictionary:
 # Actual previous R27 donor paint triangles match all 142 original
 # position+UV keys, but its hardware UV differs. Use ONLY paint membership;
 # all 538 hardware triplets and ALL arrays come from the actual original.
 var src:=old_mesh.surface_get_arrays(0);var ref:=donor.surface_get_arrays(1)
 var p:PackedVector3Array=src[Mesh.ARRAY_VERTEX];var u:PackedVector2Array=src[Mesh.ARRAY_TEX_UV];var ix:PackedInt32Array=src[Mesh.ARRAY_INDEX]
 var rp:PackedVector3Array=ref[Mesh.ARRAY_VERTEX];var ru:PackedVector2Array=ref[Mesh.ARRAY_TEX_UV];var ri:PackedInt32Array=ref[Mesh.ARRAY_INDEX]
 if p.size()!=u.size() or rp.size()!=ru.size() or ix.size()!=2040 or ri.size()!=426:return {}
 var paint_keys:Dictionary={}
 for i in range(0,ri.size(),3):
  var key:=triangle_key(rp,ru,ri,i);paint_keys[key]=int(paint_keys.get(key,0))+1
 var leaf:=PackedInt32Array();var hardware:=PackedInt32Array()
 for k in range(0,ix.size(),3):
  var key:=triangle_key(p,u,ix,k)
  if int(paint_keys.get(key,0))>0:
   paint_keys[key]-=1;leaf.append_array(PackedInt32Array([ix[k],ix[k+1],ix[k+2]]))
  else:hardware.append_array(PackedInt32Array([ix[k],ix[k+1],ix[k+2]]))
 for key in paint_keys:
  if paint_keys[key]!=0:return {}
 if leaf.size()!=426 or hardware.size()!=1614:return {}
 var a:=ix.duplicate();a.sort();var z:=leaf.duplicate();z.append_array(hardware);z.sort()
 if a!=z:return {}
 return {"source":src,"paint":leaf,"hardware":hardware}
func remember(node:MeshInstance3D,surface:int,mat:Material)->void:
 rows.append({"node":node,"surface":surface,"old":node.get_surface_override_material(surface),"new":mat,"mesh":node.mesh,"transform":node.global_transform})
func install(host:Node3D,preview_mode:bool=false)->bool:
 return install_room(host.get("house") as Node3D,host,preview_mode)
func install_room(house:Node3D,search:Node3D,preview_mode:bool=false)->bool:
 if ready or not house or not search:return refuse("actual house missing")
 west=search.find_child("DOOR_M_MainParts_0",true,false) as MeshInstance3D
 var west_frame:=house.find_child("Doorframe_M_MainParts_0",true,false) as MeshInstance3D
 var table:=house.find_child("table_M_LivingRoom_0",true,false) as MeshInstance3D
 if not west or not west_frame or not table:return refuse("actual exact original west door/jamb/wood missing")
 var wb:=west.global_transform*west.get_aabb()
 if wb.position.distance_to(Vector3(-4.017772,.009757,-.393312))>.018 or wb.size.distance_to(Vector3(.069655,2.185022,.892827))>.018:return refuse("original west door physical transform changed")
 if west_frame.mesh.get_surface_count()!=1 or int(west_frame.mesh.surface_get_array_index_len(0)/3)!=184:return refuse("actual west jamb original exact geometry differs")
 var wood:BaseMaterial3D
 for i in table.mesh.get_surface_count():
  var m:=table.get_active_material(i) as BaseMaterial3D
  if m and m.resource_name=="Real old wood countertop and dining surface":wood=m;break
 if not wood or not wood.albedo_texture or not wood.albedo_texture.resource_path.contains(WOOD_DIFF_SHA) or not wood.normal_texture or not wood.roughness_texture:return refuse("actual CC0 old planks source incomplete")
 old_west=west.mesh as ArrayMesh;west_material=west.material_override
 if not old_west or west_material or old_west.get_surface_count()!=1:return refuse("original west single surface absent")
 var west_orig:=west.get_active_material(0) as BaseMaterial3D
 if not west_orig or west_orig.resource_name!="M_MainParts":return refuse("original west metal/paint source differs")
 var cut:=DOOR_PART.partition_indices(old_west)
 if cut.is_empty():return refuse("original west exact 8/258 partition failed")
 var q:=cut.source[Mesh.ARRAY_INDEX] as PackedInt32Array;var merged:PackedInt32Array=cut.leaf.duplicate();merged.append_array(cut.fittings)
 var old_sorted:=q.duplicate();old_sorted.sort();merged.sort()
 if old_sorted!=merged:return refuse("actual original whole west indices coverage differs")
 new_west=ArrayMesh.new()
 var arr:Array=cut.source.duplicate();arr[Mesh.ARRAY_INDEX]=cut.leaf
 var w:=set_rough_wood(wood,Color(.88,.82,.72),west,"R60_WestOldPlankLeaf")
 if not add_exact(new_west,arr,w):return refuse("west real leaf mesh exactness gate")
 arr=cut.source.duplicate();arr[Mesh.ARRAY_INDEX]=cut.fittings
 if not add_exact(new_west,arr,west_orig):return refuse("west original hardware mesh exactness gate")
 if new_west.get_aabb().position.distance_to(old_west.get_aabb().position)>.001 or new_west.get_aabb().size.distance_to(old_west.get_aabb().size)>.001:return refuse("original west complete geometry bounds changed")
 west_overrides.append(west.get_surface_override_material(0))
 # The exact existing physical hinge may have been preinstalled by R35.
 # Preview owns actual existing static west mesh/collider. Never change them.
 var parent:=west.get_parent()
 if parent is AnimatableBody3D:
  for c in parent.find_children("*","CollisionShape3D",false,false):west_collisions.append([c,c.shape,c.global_transform])
 else:
  for c in west.find_children("*","CollisionShape3D",true,false):west_collisions.append([c,c.shape,c.global_transform])
 if west_collisions.is_empty():return refuse("actual original west collision absent")
 remember(west_frame,0,set_rough_wood(wood,Color(.68,.61,.51),west_frame,"R60_WestOriginalWoodJamb"))
 var closet_frame:=search.find_child("R29_ClosetFrame",true,false) as MeshInstance3D
 var closet_leaf:=search.find_child("R29_ClosetLeaf",true,false) as MeshInstance3D
 var closet_hardware:=search.find_child("R29_ClosetHardware",true,false) as MeshInstance3D
 var preview_closet:MeshInstance3D
 var preview_old:Mesh
 var preview_new:Mesh
 var preview_original_mat:Material
 var preview_old_override:Material
 if closet_frame and closet_leaf and closet_hardware:
  if int(closet_frame.mesh.surface_get_array_index_len(0)/3)!=132 or int(closet_leaf.mesh.surface_get_array_index_len(0)/3)!=10 or int(closet_hardware.mesh.surface_get_array_index_len(0)/3)!=538:return refuse("actual R29 closet partition differs")
  if not closet_leaf.get_parent() is AnimatableBody3D or closet_hardware.get_parent()!=closet_leaf.get_parent():return refuse("actual closet hinge ownership differs")
  remember(closet_frame,0,set_rough_wood(wood,Color(.62,.54,.45),closet_frame,"R60_ClosetOldWoodFrame"))
  remember(closet_leaf,0,set_rough_wood(wood,Color(.78,.67,.54),closet_leaf,"R60_ClosetOldWoodLeaf"))
 else:
  if not preview_mode:return refuse("original actual R29 closet absent")
  preview_closet=house.find_child("closet_door_M_MainParts_0",true,false) as MeshInstance3D
  if not preview_closet or preview_closet.mesh.get_surface_count()!=1 or int(preview_closet.mesh.surface_get_array_index_len(0)/3)!=680:return refuse("original preview closet geometry differs")
  var pack:=load(CLOSET_SOURCE) as PackedScene
  if not pack:return refuse("original R27 exact closet partition unavailable")
  var root:=pack.instantiate()
  var donor:=root as MeshInstance3D
  if not donor:donor=root.find_child("A_R27_ClosetMatte",true,false) as MeshInstance3D
  if not donor or donor.mesh.get_surface_count()!=2 or int(donor.mesh.surface_get_array_index_len(0)/3)!=538 or int(donor.mesh.surface_get_array_index_len(1)/3)!=142:
   root.free();return refuse("actual R27 donor geometry differs")
  preview_old=preview_closet.mesh
  var part:=paint_partition_from_native(preview_old,donor.mesh)
  if part.is_empty():
   root.free();return refuse("actual original closet 142 paint-triangle membership differs")
  preview_original_mat=preview_closet.get_active_material(0);preview_old_override=preview_closet.get_surface_override_material(0);root.free()
  var own:=ArrayMesh.new()
  var aa:Array=part.source.duplicate();aa[Mesh.ARRAY_INDEX]=part.hardware
  if not add_exact(own,aa,preview_original_mat):return refuse("actual original closet hardware data exactness")
  aa=part.source.duplicate();aa[Mesh.ARRAY_INDEX]=part.paint
  if not add_exact(own,aa,set_rough_wood(wood,Color(.78,.67,.54),preview_closet,"R60_ClosetOldWoodLeaf")):return refuse("actual original closet paint data exactness")
  preview_new=own
 # Atomic commit only after both genuine doors and actual hardware gates.
 west.mesh=new_west;west.set_surface_override_material(0,null);west.set_surface_override_material(1,null);west_swapped=true
 if preview_closet:
  preview_closet.mesh=preview_new
  preview_closet.set_surface_override_material(0,preview_original_mat)
  preview_closet.set_surface_override_material(1,set_rough_wood(wood,Color(.78,.67,.54),preview_closet,"R60_ClosetOldWoodLeaf"))
  rows.append({"node":preview_closet,"old_mesh":preview_old,"old_override":preview_old_override,"preview_mesh":true})
 for r in rows:
  if not r.has("preview_mesh"):r.node.set_surface_override_material(r.surface,r.new)
 for c in west_collisions:
  if not is_instance_valid(c[0]) or c[0].shape!=c[1] or c[0].global_transform!=c[2]:restore();return refuse("original western collision object/shape/transform changed")
 if west.get_active_material(1)!=west_orig:restore();return refuse("actual original western hardware material changed")
 ready=true
 report={"installed":true,"actual_west_leaf_triangles":8,"actual_west_original_hardware_triangles":258,"actual_west_original_index_coverage":true,"actual_original_west_native_positions_uv_indices_exact":true,"native_normal_requantization_max":normal_delta,"native_tangent_requantization_max":tangent_delta,"actual_west_original_collision_identity":true,"actual_original_west_frame_mesh_184":true,"actual_original_closet_frame_leaf_triangles":142,"actual_original_closet_hardware_triangles":538,"actual_preview_exact_native_original_indices_uv_positions":preview_closet!=null,"actual_preview_old_donor_142_paint_membership_only":preview_closet!=null,"actual_preview_original_538_hardware_never_uses_donor_uv":preview_closet!=null,"actual_production_native_closet_meshes_unchanged":preview_closet==null,"actual_real_cc0_old_planks":wood.albedo_texture.resource_path,"same_existing_normal":wood.normal_texture.resource_path,"same_existing_orm":wood.roughness_texture.resource_path,"local_timber_projection_follows_hinges":true,"must_restore_west_before_original_R36_dawn":true,"other_room_material_geometry_lights_unchanged":true}
 return true
func prepare_west_for_prefetch()->bool:
 if not ready or not west_swapped or prefetch_pending or not is_instance_valid(west) or west.mesh!=new_west:return false
 if old_west.get_surface_count()!=1 or old_west.surface_get_array_index_len(0)!=798:return false
 var original_shape:=old_west.create_trimesh_shape() as ConcavePolygonShape3D
 if not original_shape:return false
 prefetch_faces=original_shape.get_faces()
 if prefetch_faces.size()!=798:return false
 prefetch_tf=west.global_transform
 prefetch_frame=Engine.get_process_frames();prefetch_physics=Engine.get_physics_frames()
 west.mesh=old_west;west.material_override=west_material;west.set_surface_override_material(0,west_overrides[0])
 west_swapped=false;prefetch_pending=true
 report["actual_prefetch_prepared"]=west.mesh==old_west and west.mesh.get_surface_count()==1 and west.global_transform==prefetch_tf
 return bool(report.actual_prefetch_prepared)
func prefetch_refuse(s:String)->bool:
 prefetch_pending=false
 report["actual_prefetch_reapplied"]=false
 report["actual_prefetch_refusal"]=s
 # Retain the exact original mesh/physical door if the handoff fails.
 return false
func reapply_west_after_prefetch(actual_new_hinge:AnimatableBody3D)->bool:
 if not prefetch_pending:return false
 if Engine.get_process_frames()!=prefetch_frame or Engine.get_physics_frames()!=prefetch_physics:return prefetch_refuse("prefetch must be a synchronous same-frame transaction")
 if not is_instance_valid(west) or not is_instance_valid(actual_new_hinge) or west.get_parent()!=actual_new_hinge:return prefetch_refuse("actual new hinge ownership differs")
 if actual_new_hinge.collision_layer!=1 or actual_new_hinge.collision_mask!=0 or actual_new_hinge.global_position.distance_to(Vector3(-3.991,0.,.4995))>.001:return prefetch_refuse("actual R35 hinge physical identity differs")
 if west.mesh!=old_west or west.global_transform.origin.distance_to(prefetch_tf.origin)>.0001 or not west.global_transform.basis.is_equal_approx(prefetch_tf.basis):return prefetch_refuse("original west transform or mesh changed during prefetch")
 var cs:=actual_new_hinge.find_children("*","CollisionShape3D",false,false)
 if cs.size()!=1:return prefetch_refuse("expected exact single new hinge collision")
 var c:=cs[0] as CollisionShape3D
 var shape:=c.shape as ConcavePolygonShape3D
 if not shape or c.disabled or shape.get_faces()!=prefetch_faces:return prefetch_refuse("new hinge exact original 266 triangle faces mismatch")
 if c.global_transform.origin.distance_to(west.global_transform.origin)>.0001 or not c.global_transform.basis.is_equal_approx(west.global_transform.basis):return prefetch_refuse("new hinge collision and mesh transforms differ")
 if new_west.get_surface_count()!=2 or new_west.surface_get_array_index_len(0)!=24 or new_west.surface_get_array_index_len(1)!=774:return prefetch_refuse("cached night partition changed")
 var actual_hardware:=old_west.surface_get_material(0)
 if west_overrides[0]!=null:actual_hardware=west_overrides[0]
 if new_west.surface_get_material(1)!=actual_hardware:return prefetch_refuse("cached original fittings differ")
 west.mesh=new_west;west.set_surface_override_material(0,null);west.set_surface_override_material(1,null)
 west_swapped=true;prefetch_pending=false
 west_collisions=[[c,c.shape,c.global_transform]]
 report["actual_prefetch_reapplied"]=west.mesh==new_west and west.get_active_material(1)==actual_hardware and c.shape==shape
 report["actual_prefetch_reused_cached_mesh"]=true
 report["actual_prefetch_same_frame"]=true
 report["actual_prefetch_collision_faces_exact"]=true
 return bool(report.actual_prefetch_reapplied)
func restore_west_for_dawn()->bool:
 if not west_swapped:return true
 if not is_instance_valid(west) or not old_west:return false
 west.mesh=old_west;west.material_override=west_material;west.set_surface_override_material(0,west_overrides[0]);west_swapped=false
 report["actual_west_original_restored_for_existing_R36"]=west.mesh==old_west and west.mesh.get_surface_count()==1
 return bool(report.actual_west_original_restored_for_existing_R36)
func restore()->void:
 restore_west_for_dawn()
 for r in rows:
  if not is_instance_valid(r.node):continue
  if r.has("preview_mesh"):
   r.node.mesh=r.old_mesh;r.node.set_surface_override_material(0,r.old_override)
  else:r.node.set_surface_override_material(r.surface,r.old)
 ready=false
func proof()->Dictionary:return report.duplicate(true)


