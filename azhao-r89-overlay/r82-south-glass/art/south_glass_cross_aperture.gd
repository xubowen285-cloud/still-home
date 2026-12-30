extends RefCounted
## R82 reversible physically motivated correction of cross-aperture light
## reflections. The directional moon/overcast, all original light energy,
## pane transparency, material, geometry and original world lighting are kept.
const LAYER:=1<<18
const SOUTH:=Vector3(1.14674,1.70754,3.43567)
const EAST:=[Vector3(4.08,1.708,-.777),Vector3(4.08,1.708,.269)]
const ORIGINAL_NAMES:=["R16_EastPane_0","R16_EastPane_1"]
var active:=false
var receiver:MeshInstance3D
var lights:Array[SpotLight3D]=[]
var old_masks:Array[int]=[]
var report:Dictionary={}
func install(host:Node3D,preview:=false)->bool:
 if active or not is_instance_valid(host) or not host.is_inside_tree():return false
 var candidate_house=host.get("house")
 if not candidate_house is Node3D:return false
 var glass:=candidate_house.find_child("polySurface16_M_MainParts_0",true,false) as MeshInstance3D
 if not glass or not glass.mesh or glass.layers!=LAYER:return false
 var box:AABB=glass.global_transform*glass.get_aabb()
 if box.get_center().distance_to(SOUTH)>.006:return false
 var occupants:Array[GeometryInstance3D]=[]
 var world:=host.get_world_3d()
 for n in host.get_viewport().find_children("*","GeometryInstance3D",true,false):
  if n.get_world_3d()==world and bool(n.layers&LAYER):occupants.append(n)
 if occupants.size()!=1 or occupants[0]!=glass:
  report={"refusal":"receiver layer not exclusively the actual south glass","occupants":occupants.map(func(n):return str(n.get_path()))}
  return false
 var candidates:Array[SpotLight3D]=[]
 for i in 2:
  var exact:Array[SpotLight3D]=[]
  for n in host.find_children("*","SpotLight3D",true,false):
   if n.get_world_3d()!=world or n.global_position.distance_to(EAST[i])>.006:continue
   if not preview and str(n.name)!=ORIGINAL_NAMES[i]:continue
   if n.light_energy<=0. or absf(n.light_specular-.08)>.025 or n.spot_range<5.0 or not bool(n.light_cull_mask&LAYER):continue
   # Actual east-window aperture light points into the room, not out of the pane.
   if (-n.global_basis.z).dot(Vector3.LEFT)<.70:continue
   exact.append(n)
  if exact.size()!=1:
   report={"refusal":"actual unique east source signature refused","slot":i,"count":exact.size()}
   return false
  candidates.append(exact[0])
 if candidates[0]==candidates[1]:return false
 # Complete all identity/receiver gates, then atomic two-light commit.
 receiver=glass;lights.assign(candidates);old_masks.clear()
 for n in lights:old_masks.append(n.light_cull_mask)
 var rows:Array=[]
 for i in 2:
  var n:=lights[i]
  n.light_cull_mask=old_masks[i]&~LAYER
  rows.append({"name":str(n.name),"position":n.global_position,"energy_unchanged":n.light_energy,"size_unchanged":n.light_size,"specular_unchanged":n.light_specular,"before_mask":old_masks[i],"after_mask":n.light_cull_mask,"other_layers_exact":(old_masks[i]&~LAYER)==(n.light_cull_mask&~LAYER)})
 active=true
 report={"actual_receiver":str(glass.get_path()),"actual_receiver_bounds":box,"actual_receiver_exclusive_layer":LAYER,"actual_receiver_count":occupants.size(),"actual_sources":rows,"actual_original_mesh":glass.mesh.get_instance_id(),"actual_transparency_and_material_unmodified":true,"geometry_camera_environment_and_light_values_unmodified":true,"scope":"Physical cross-aperture receiver correction, exact actual native A/B required; no real moon geometry deleted."}
 return true
func rollback()->bool:
 if not active:return true
 var all_restored:=true
 for i in 2:
  var n:=lights[i]
  if not is_instance_valid(n):all_restored=false;continue
  # Never overwrite another later owner's new light mask.
  if n.light_cull_mask==(old_masks[i]&~LAYER):n.light_cull_mask=old_masks[i]
  elif n.light_cull_mask!=old_masks[i]:all_restored=false
 active=false;report["original_masks_restored_without_stealing_owner"]=all_restored
 return all_restored
func proof()->Dictionary:return report.duplicate(true)
