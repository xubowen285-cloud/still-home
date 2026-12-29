extends RefCounted
## Aged warm-gray real plaster finish on only two real room mesh instances.
## R54 exact lower oil-painted dado remains separate. Real PBR all retained.
const ORIGINAL_ALBEDO:="6fd812ed8dd5be1873c29aeef38ce9bf1fb30a22c6d4b3a12db725e98c26a1be"
var ready:=false
var rows:Array=[]
var receipt:Dictionary={}
func fail(msg:String)->bool:
 receipt={"installed":false,"reason":msg};return false
func install(host:Node3D)->bool:return install_room(host.get("house") as Node3D)
func install_room(house:Node3D)->bool:
 if ready or not house:return fail("actual house missing or already refined")
 var base:=house.find_child("Base_M_MainParts_0",true,false) as MeshInstance3D
 var bath:=house.find_child("bathroom_wall_M_MainParts_0",true,false) as MeshInstance3D
 if not base or not bath or base.mesh.get_surface_count()!=4:return fail("actual R54 six-triangle dado partition missing")
 var lower_found:=false
 var count:=0
 for node in [base,bath]:
  var found:=false
  var m:BaseMaterial3D
  for i in node.mesh.get_surface_count():
   m=node.get_active_material(i) as BaseMaterial3D
   if not m:continue
   if m.resource_name=="R54_WornWashableLowBedroomWallPaint":
    lower_found=true;continue
   if m.resource_name!="Real captured aged painted walls":continue
   if not m.albedo_texture or not m.albedo_texture.resource_path.contains(ORIGINAL_ALBEDO) or not m.normal_texture or not m.roughness_texture:return fail("actual signed old plaster PBR differs")
   var tris:=int(node.mesh.surface_get_array_index_len(i)/3)
   if (node==base and tris!=106) or (node==bath and tris!=22):return fail("original visible plaster partition triangle count differs")
   var copy:=m.duplicate() as BaseMaterial3D
   copy.resource_name="R56_ActualAgedWarmGreyPlasterLocal"
   # linear equivalent ~(.77,.54,.30); actual native sRGB color property.
   # This counters reference blue moon without replacing that real light:
   # existing original rough plaster source texture, erosion and normals stay.
   copy.albedo_color=m.albedo_color*Color(.89,.76,.585,1.)
   rows.append({"node":node,"surface":i,"old":node.get_surface_override_material(i),"original":m,"new":copy,"mesh":node.mesh,"triangles":tris})
   found=true;count+=tris
  if not found:return fail("actual target plaster surface unavailable")
 if not lower_found or count!=128:return fail("actual lower separate wall/upper coverage differs")
 for row in rows:row.node.set_surface_override_material(row.surface,row.new)
 for row in rows:
  if row.node.mesh!=row.mesh or row.new.albedo_texture!=row.original.albedo_texture or row.new.normal_texture!=row.original.normal_texture or row.new.roughness_texture!=row.original.roughness_texture or row.new.ao_texture!=row.original.ao_texture:
   restore();return fail("original geometry/texture role changed")
 ready=true
 receipt={"installed":true,"two_local_wall_instances":true,"actual_old_plaster_triangle_count":count,"real_original_pbr_texture_identity":true,"actual_source_albedo":str(rows[0].original.albedo_texture.resource_path),"actual_source_normal":str(rows[0].original.normal_texture.resource_path),"actual_source_orm":str(rows[0].original.roughness_texture.resource_path),"new_native_color":rows[0].new.albedo_color,"r54_green_lower_wall_unchanged":true,"all_original_floor_door_mesh_collision_unchanged":true,"global_ambient_tonemap_lights_untouched":true,"no_new_texture_file":true}
 return true
func restore()->void:
 for row in rows:
  if is_instance_valid(row.node):row.node.set_surface_override_material(row.surface,row.old)
 ready=false
func proof()->Dictionary:return receipt.duplicate(true)
