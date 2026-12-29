extends RefCounted
## Same native frozen camera/dim phase A/B. Actual east glass only.
## A baseline. B suppress its material specular (not alpha or background).
## C baseline material, suppress its *direct* receiver light intersections only.
## Neither B nor C is asserted physically correct until images establish cause.
const RESERVED:=1<<17
var glass:MeshInstance3D
var baseline:BaseMaterial3D
var muted:BaseMaterial3D
var prior_override:Material
var rows:Array=[]
var report:Dictionary={}
func install(game:Node3D)->bool:
 if glass:return false
 var house:=game.get("house") as Node3D
 if not house:return false
 glass=house.find_child("polySurface24_M_MainParts_0",true,false) as MeshInstance3D
 if not glass or glass.layers!=RESERVED or glass.mesh.get_surface_count()!=1:return false
 var box:AABB=glass.global_transform*glass.get_aabb()
 if box.get_center().distance_to(Vector3(4.13924,1.70754,-.25447))>.006:return false
 for n in game.find_children("*","GeometryInstance3D",true,false):
  if n!=glass and bool(n.layers&RESERVED):return false
 baseline=glass.get_active_material(0) as BaseMaterial3D
 if not baseline or baseline.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED or absf(baseline.albedo_color.a-.06757)>.001:return false
 if absf(baseline.roughness-.067)>.001:return false
 prior_override=glass.material_override
 muted=baseline.duplicate() as BaseMaterial3D
 muted.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
 muted.metallic_specular=0.
 var light_rows:Array=[]
 for n in game.find_children("*","Light3D",true,false):
  var light:=n as Light3D
  var mask:=light.light_cull_mask
  rows.append([light,mask])
  light_rows.append({"name":str(light.name),"receive":bool(mask&RESERVED),"mask":mask,"energy":light.light_energy,"position":light.global_position,"specular":light.light_specular})
 report={"actual_surface":str(glass.name),"actual_layer":glass.layers,"alpha":baseline.albedo_color.a,"roughness":baseline.roughness,"baseline_specular":baseline.metallic_specular,"baseline_mode":baseline.specular_mode,"all_actual_lights":light_rows,"mode":"A","same_transparent_geometry":true,"same_alpha":true,"same_roughness":true,"other_receivers_unchanged":true}
 return true
func set_mode(mode:String)->bool:
 if not glass or mode not in ["A","B","C"]:return false
 glass.material_override=muted if mode=="B" else prior_override
 for row in rows:
  var light:Light3D=row[0]
  if not is_instance_valid(light):return false
  light.light_cull_mask=int(row[1])&~RESERVED if mode=="C" else int(row[1])
 report["mode"]=mode
 return true
func proof()->Dictionary:return report.duplicate(true)
func restore()->void:set_mode("A")
