extends RefCounted
## Diagnostic-only material look on the original late R44b actor. Do not
## invoke R90 early owner or production save/visibility/animation.
const ENTITY="res://remake44b/unknown_presence_visual.gd"
const GLB="res://remake28/meal_actor/assets/grandma.glb"
const GLB_SHA="ba9a9ec3d038af6a35609675810eaaa2319aec8e4a78369946df782b01f8254b"
const SHADER_SHA="72e91d1779d22cdaf5eb4e611fd2495467eace4803c1c594c917ec213b8361b5"
const HEAD_BIND="616c0759fa517bceb547af8093f22a7a6cdbbe376d63d1f31e132222680fc39a"
const OLD_CURVE="float t=.025+.42*y;"
const NEW_CURVE="float t=.04+.52*y;"
const CLOTH=[
 ["Cotton jacket",38448,"25c9bb59b6f08bf731a57d92ebab04a1caea1112c7dcadb31fd91eda62a7f2e9"],
 ["Quilted sleeve_R",14640,"4848fa54310d0050f114f5f53214f89342de8796bb8d0636d62a0dd3558dd9b7"],
 ["Quilted sleeve_L",14640,"692db97ac55ad9f26ee5b51a7d882092e59ddcff3166289f5d996cc40509e730"]]
const KEYS=["albedo_tex","normal_tex","orm_tex","uv_scale","uv_offset"]
var host:Node3D
var actor:RefCounted
var rows:Array[Dictionary]=[]
var tex:Dictionary={}
var receipt:Dictionary={}
var installed:=false
var active:=false
func sha(bytes:PackedByteArray)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(bytes);return h.finish().hex_encode()
func refuse(reason:String)->bool:receipt["refusal"]=reason;return false
func exact_child(root:Node3D,spec:Array,rig:Skeleton3D)->MeshInstance3D:
 var found:MeshInstance3D
 for n in root.find_children("*","MeshInstance3D",true,false):
  if str(n.name)==str(spec[0]):
   if found:return null
   found=n as MeshInstance3D
 if not found or not found.mesh or not found.skin or found.mesh.get_surface_count()!=1 or found.mesh.surface_get_array_index_len(0)!=spec[1]:return null
 if sha(var_to_bytes(found.mesh.surface_get_arrays(0)))!=spec[2] or found.skin.get_bind_count()!=49 or str(found.skin.get_bind_name(4))!="head":return null
 if sha(var_to_bytes(found.skin.get_bind_pose(4)))!=HEAD_BIND or not found.global_transform.is_equal_approx(rig.global_transform):return null
 return found
func install(game:Node3D)->bool:
 if installed or not game or not game.get("active") or str(game.get("stage"))!="r20_end" or not game.get("restored") or not game.get("r90_unknown_attempted") or game.get("r90_unknown_ready") or game.get("day_enabled") or game.get("dawn_installed"):return refuse("actual original late owner only")
 if FileAccess.get_sha256(GLB)!=GLB_SHA:return refuse("raw original actor source mismatch")
 host=game;actor=game.get("entity")
 if not actor or actor.get_script().resource_path!=ENTITY or not actor.get("candidate_ready"):return refuse("actual original R44b source identity")
 var root:=actor.get("shape") as Node3D;var rig:=actor.get("skeleton") as Skeleton3D
 if not root or not rig or rig.get_bone_count()!=49 or str(rig.get_bone_name(4))!="head":return refuse("original actual rig identity")
 # Use exact pure original R90 texture helper in a private object; never
 # invoke install_entity(), set_candidate_visible(), or tick() on it.
 var helper_script:=preload("../r90b-unknown-cloth/unknown_art.gd") as Script
 if not helper_script or not helper_script.can_instantiate():return refuse("exact authorized original mip helper missing")
 var helper=helper_script.new()
 var staged:Array[Dictionary]=[];var shader:Shader
 for spec in CLOTH:
  var n:=exact_child(root,spec,rig)
  if not n or not n.visible:return refuse("actual exact original late cloth role "+str(spec[0]))
  var old:=n.material_override as ShaderMaterial
  if not old or not old.shader or sha(old.shader.code.to_utf8_buffer())!=SHADER_SHA or old.shader.code.count(OLD_CURVE)!=1 or old.shader.code.contains("EMISSION"):return refuse("actual original R43 late shader")
  var new:=old.duplicate() as ShaderMaterial
  for k in ["albedo_tex","normal_tex","orm_tex"]:
   var original:=old.get_shader_parameter(k) as Texture2D
   if not original:return refuse("actual source texture absent")
   var source_spec:Array=helper.TEXTURES[k]
   if original.resource_path!="res://remake28/meal_actor/assets/"+str(source_spec[0]) or FileAccess.get_sha256(original.resource_path)!=source_spec[1] or original.get_width()!=2048 or original.get_height()!=2048:return refuse("exact original PBR source SHA "+k)
   if not tex.has(k):
    var candidate:=helper.texture_candidate(original,k) as Texture2D
    if not candidate:return refuse("actual pure original mip helper refused "+k)
    tex[k]=candidate
   new.set_shader_parameter(k,tex[k])
  if not shader:
   shader=Shader.new()
   shader.code=old.shader.code.replace(OLD_CURVE,NEW_CURVE)
  new.shader=shader
  # Godot shader change can reset parameters; always restore every original.
  for k in ["albedo_tex","normal_tex","orm_tex"]:new.set_shader_parameter(k,tex[k])
  for k in ["uv_scale","uv_offset"]:new.set_shader_parameter(k,old.get_shader_parameter(k))
  staged.append({"node":n,"mesh":n.mesh,"skin":n.skin,"old":old,"new":new,"source_values":{"uv_scale":old.get_shader_parameter("uv_scale"),"uv_offset":old.get_shader_parameter("uv_offset")}})
 rows=staged;installed=true
 receipt={"actual_original_late_owner":true,"actual_same_mesh_skin_rig":true,"actual_three_original_cloth_roles":rows.size(),"actual_33_mip_levels":33,"native_original_texture_proof":helper.receipt.duplicate(true),"actual_new_sha":sha(shader.code.to_utf8_buffer()),"actual_original_sha":SHADER_SHA,"source_SHA":GLB_SHA,"scope":"diagnostic same-frame material only; original late actor/face/hair/pose/physics unchanged; no R90 early controller invocation"}
 return set_candidate_visible(true)
func owns(r:Dictionary,wanted:bool)->bool:
 var n:=r.node as MeshInstance3D
 if not is_instance_valid(n) or n.mesh!=r.mesh or n.skin!=r.skin or n.material_override!=(r.new if wanted else r.old):return false
 var m:=n.material_override as ShaderMaterial
 if not m:return false
 for k in ["uv_scale","uv_offset"]:
  if m.get_shader_parameter(k)!=r.source_values[k]:return false
 if wanted:
  for k in ["albedo_tex","normal_tex","orm_tex"]:
   if m.get_shader_parameter(k)!=tex[k]:return false
 return true
func set_candidate_visible(on:bool)->bool:
 if not installed or not is_instance_valid(host) or host.get("entity")!=actor:return refuse("actual actor ownership changed")
 for r in rows:
  if not owns(r,active):return refuse("actual original material or node owner changed")
 if active==on:return true
 for r in rows:r.node.material_override=r.new if on else r.old
 for r in rows:
  if not owns(r,on):
   for prior in rows:prior.node.material_override=prior.new if active else prior.old
   return refuse("native candidate readback rejected")
 active=on;receipt["active"]=active
 return true
func rollback()->bool:
 if not installed or not active:return true
 return set_candidate_visible(false)
func proof()->Dictionary:
 var d:=receipt.duplicate(true);d["installed"]=installed;d["active"]=active;return d