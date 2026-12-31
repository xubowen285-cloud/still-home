extends RefCounted
## Original ceramic scan only, same original 2.3m UV and physical floor.
## One material assignment: remove source-wide exaggerated indoor wear contrast
## while retaining the same grout, old ceramic, original PBR roughness/AO.
const OLD_DIFF:="res://remake10/world/textures_mip_v1/c900a66f7307a100ec52a246bda856f37fd39ee2cda2f155aa4f7d37258326a8.jpg"
const OLD_NOR:="res://remake10/world/textures_mip_v1/da86ecd63bc84ea2d371a90bae30f3914796056d93617f247aac51d79e9fa0f3.jpg"
const OLD_ARM:="res://remake10/world/textures_mip_v1/86f7bbc9dc79adc1762ef5248257766f13fbeda872330490cb7ea0ec70a060ec.png"
const NEW_SHA:="4eb0a90291a7288987b9350219ed590dd0e82b3fcc3cb76e7b9fe0499fc6d273"
var floor:MeshInstance3D
var mesh:Mesh
var surface:=-1
var old_override:Material
var old_active:BaseMaterial3D
var replacement:BaseMaterial3D
var active:=false
var installed:=false
var report:Dictionary={}
func fail(s:String)->bool:report["refusal"]=s;return false
func install(host:Node3D)->bool:
 if installed or not host:return fail("invalid/used room")
 var house:=host.get("house") as Node3D
 if not house:return fail("actual source house absent")
 floor=house.find_child("Base_M_MainParts_0",true,false) as MeshInstance3D
 if not floor or not floor.mesh or floor.material_override:return fail("actual source native Base identity")
 for i in floor.mesh.get_surface_count():
  var m:=floor.get_active_material(i) as BaseMaterial3D
  if m and m.resource_name=="Real worn domestic floor ceramics":
   if surface!=-1:return fail("duplicate floor role")
   surface=i;old_active=m
 if surface<0 or not old_active or not old_active.albedo_texture or not old_active.normal_texture or not old_active.roughness_texture:return fail("actual floor PBR role missing")
 if old_active.albedo_texture.resource_path!=OLD_DIFF or old_active.normal_texture.resource_path!=OLD_NOR or old_active.roughness_texture.resource_path!=OLD_ARM:return fail("actual original texture owner changed")
 if not is_equal_approx(old_active.normal_scale,.85) or not is_zero_approx(old_active.metallic):return fail("original surface material response changed")
 var arr:=floor.mesh.surface_get_arrays(surface);var p:PackedVector3Array=arr[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV]
 if p.size()!=24 or uv.size()!=24:return fail("actual floor native geometry mismatch")
 var worst:=0.
 for i in p.size():
  worst=maxf(worst,uv[i].distance_to(Vector2(p[i].x/2.3,1.+p[i].z/2.3)))
  if absf(p[i].y-.000054419)>.001:return fail("actual floor surface includes non-floor geometry")
 if worst>.001:return fail("actual original scale/UV mismatch")
 var wall:=house.find_child("bathroom_wall_M_MainParts_0",true,false) as MeshInstance3D
 var cabinet:=house.find_child("cabinets_M_Kitchen_0",true,false) as MeshInstance3D
 if not wall or not cabinet or int(wall.mesh.get_faces().size()/3)!=36 or int(cabinet.mesh.get_faces().size()/3)!=198:return fail("actual original wall/cabinet geometry absent")
 var path:String=get_script().resource_path.get_base_dir().path_join("floor-original-contrast.png")
 if FileAccess.get_sha256(path)!=NEW_SHA:return fail("exact source-derived texture missing")
 var t:Texture2D
 if path.begins_with("res://") and ResourceLoader.exists(path):t=load(path) as Texture2D
 else:
  var img:=Image.load_from_file(path)
  if img.is_empty() or img.get_size()!=Vector2i(2048,2048):return fail("actual source-derived texture dimensions")
  img.generate_mipmaps();t=ImageTexture.create_from_image(img)
 if not t or t.get_width()!=2048 or t.get_height()!=2048 or not t.get_image().has_mipmaps():return fail("actual texture mips not available")
 old_override=floor.get_surface_override_material(surface);mesh=floor.mesh
 replacement=old_active.duplicate() as BaseMaterial3D
 replacement.resource_name="R97_OriginalCeramicControlledWear";replacement.albedo_texture=t;replacement.normal_scale=.40
 installed=true
 report={"source":OLD_DIFF,"source_normal":OLD_NOR,"source_roughness":OLD_ARM,"candidate_sha":NEW_SHA,"original_physical_repeat_m":2.3,"actual_uv_error":worst,"actual_native_floor_vertex_count":p.size(),"actual_original_normal_scale":old_active.normal_scale,"actual_candidate_normal_scale":replacement.normal_scale,"same_normal_roughness_AO":replacement.normal_texture==old_active.normal_texture and replacement.roughness_texture==old_active.roughness_texture and replacement.ao_texture==old_active.ao_texture,"wall_cabinet_not_changed":true,"actual_cabinet_198_triangles":true,"actual_wall_36_triangles":true,"no_light_changes":true}
 return set_candidate_visible(true)
func set_candidate_visible(on:bool)->bool:
 if not installed or not is_instance_valid(floor) or floor.mesh!=mesh:return false
 if floor.get_surface_override_material(surface)!=(replacement if active else old_override):return fail("actual floor owner changed")
 floor.set_surface_override_material(surface,replacement if on else old_override)
 active=on;report["active"]=active
 return floor.get_active_material(surface)==(replacement if on else old_active)
func rollback()->bool:return set_candidate_visible(false)
func proof()->Dictionary:return report.duplicate(true)
