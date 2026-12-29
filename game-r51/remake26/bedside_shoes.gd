extends RefCounted
## R26 original pair of ordinary indoor slippers beside an actual recovered bed.
## Not an actor identity, not a clue puzzle, no new movement, trigger, or dialogue.
const SOURCE:="res://remake26/bedside_shoes/shoes.gltf"
var matte_teal_enabled:=true
var actual_report:Dictionary={}
var error_message:=""
func fail(s:String)->bool:
 error_message=s;push_error("R26 original bedside slippers: "+s);return false
func vec(v:Vector3)->Array:return [v.x,v.y,v.z]
func apply(game:Node3D)->bool:
 if not actual_report.is_empty():return fail("already installed")
 var bed:=game.get("bed_module") as Node3D
 var form:=game.get("shadow_form") as Node3D
 if not bed or not form:return fail("missing actual R22 bed/form")
 var pack:=load(SOURCE) as PackedScene if ResourceLoader.exists(SOURCE) else null
 if not pack:return fail("missing exact original rigid shoe subset")
 var imported:=pack.instantiate() as Node3D
 if not imported:return fail("cannot instantiate exact source")
 var root:=Node3D.new();root.name="R26_OriginalQuietBedsidePair";game.add_child(root);root.global_transform=Transform3D.IDENTITY
 root.add_child(imported) # preserve imported mesh root transform even if singleton
 var mesh:=imported as MeshInstance3D
 if not mesh:mesh=imported.find_child("P04_PorchShoes",true,false) as MeshInstance3D
 if not mesh or mesh.mesh.get_surface_count()!=3:
  root.queue_free();return fail("source surface layout changed")
 var wb:=mesh.global_transform*mesh.get_aabb()
 # The source glTF has the original full transform flattened, not a fake sprite.
 # Actual source-proven 27.2cm individual sole length (pair ~35.7cm×35.5cm).
 if wb.get_center().distance_to(Vector3(2.23,.0445,2.95))>.025 or absf(wb.size.y-.089)>.015:
  root.queue_free();return fail("actual original shoe placement deviates from physical proof")
 var roles:Array=[]
 var expected:=["Y_rubber","Y_teal","Y_wicker"]
 for i in mesh.mesh.get_surface_count():
  var m:=mesh.get_active_material(i) as BaseMaterial3D
  if not m or not m.albedo_texture or not expected.has(m.resource_name):
   root.queue_free();return fail("original shoe material missing")
  var oldname:=m.resource_name
  var row={"original_role":oldname,"texture_resource":m.albedo_texture.resource_path,"original_metallic":m.metallic,"original_roughness":m.roughness}
  expected.erase(oldname)
  # Matte soft woven/rubber strap, not a metal prop. Local copy only, preserve
  # original source albedo texture, UV, base colour and complete geometry.
  if matte_teal_enabled and oldname=="Y_teal":
   var mat:=m.duplicate() as BaseMaterial3D
   mat.resource_name="R26_OriginalWovenStrapLocalMatte";mat.metallic=0.;mat.roughness=.78
   mesh.set_surface_override_material(i,mat)
   row["local_metallic"]=mat.metallic;row["local_roughness"]=mat.roughness
  roles.append(row)
 if not expected.is_empty():
  root.queue_free();return fail("source material roles incomplete")
 actual_report={"actual_bounds":[vec(wb.position),vec(wb.end)],"material_roles":roles,"source_node":"P04_PorchShoes","ordinary_pair":true,"visible_static_only":true,"identity_unconfirmed":true,"no_extra_gameplay_collision_or_trigger":true}
 return true
