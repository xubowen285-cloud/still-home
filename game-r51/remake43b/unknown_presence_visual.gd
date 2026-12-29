extends "res://remake41/unknown_presence_visual.gd"
## Independent local R43: the existing source's recognizable, impossibly
## mismatched face rather than a new character. Never modifies shared actor.
const DERIVER=preload("res://remake43/face_local_variant.gd")
const RECEIPT=preload("res://remake43b/mesh_variant_receipt.gd")
var variant_receipt=RECEIPT.new()
const CLOTH_SHADER="""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 uv_scale=vec2(1.0);
uniform vec2 uv_offset=vec2(0.0);
void fragment() {
	vec2 coords=UV*uv_scale+uv_offset;
	vec3 cloth=texture(albedo_tex,coords).rgb;
	float y=dot(cloth,vec3(.2126,.7152,.0722));
	// Conceal the high-contrast gold-looking print under warm light, while
	// leaving the real original dye, flower edges and weave in the texture.
	float t=.025+.42*y;
	vec3 muted=cloth*(t/max(y,.006));
	float fade=.22*smoothstep(.045,.25,y);
	ALBEDO=clamp(mix(muted,vec3(t),fade),vec3(0.),vec3(1.));
	NORMAL_MAP=texture(normal_tex,coords).rgb;
	NORMAL_MAP_DEPTH=.35;
	vec3 orm=texture(orm_tex,coords).rgb;
	AO=orm.r;
	ROUGHNESS=.90+.08*orm.g;
	METALLIC=0.;
	SPECULAR=.045;
}
"""
var candidate_ready:=false
var records:Array[Dictionary]=[]
func source_part(key:String)->MeshInstance3D:
 for n in shape.find_children("*","MeshInstance3D",true,false):
  if normalized(str(n.name))==key:return n as MeshInstance3D
 return null
func cloth(mat:BaseMaterial3D)->ShaderMaterial:
 if not mat or not mat.albedo_texture or not mat.normal_texture or not mat.roughness_texture:return null
 if not "grandma_calico" in mat.albedo_texture.resource_path or not "grandma_calico_normal" in mat.normal_texture.resource_path or not "grandma_calico_orm" in mat.roughness_texture.resource_path:return null
 var s:=Shader.new();s.code=CLOTH_SHADER
 var out:=ShaderMaterial.new();out.shader=s
 out.set_shader_parameter("albedo_tex",mat.albedo_texture);out.set_shader_parameter("normal_tex",mat.normal_texture);out.set_shader_parameter("orm_tex",mat.roughness_texture)
 out.set_shader_parameter("uv_scale",Vector2(mat.uv1_scale.x,mat.uv1_scale.y));out.set_shader_parameter("uv_offset",Vector2(mat.uv1_offset.x,mat.uv1_offset.y))
 return out
func snapshot(part:MeshInstance3D)->void:
 records.append({"node":part,"mesh":part.mesh,"material":part.material_override,"surface":part.get_surface_override_material(0)})
func reject(reason:String)->bool:
 rollback_variant()
 actual_report["r43_candidate_ready"]=false;actual_report["r43_refusal"]=reason
 # The original actor stays installed and hidden; no unreviewed fallback
 # claimed as the new entity. Integration explicitly checks readiness.
 return true
func install(host:Node3D)->bool:
 if not super.install(host):return false
 var d=DERIVER.new()
 var face:=source_part("grandmafaceneck");var eyes:=source_part("grandmaeyes");var hands:=source_part("grandmahands")
 if not face or not eyes or not hands or not face.skin or not eyes.skin:return reject("actual original face eye skin missing")
 var original_face:=face.get_active_material(0) as BaseMaterial3D
 var original_eyes:=eyes.get_active_material(0) as BaseMaterial3D
 var original_hands:=hands.get_active_material(0) as BaseMaterial3D
 if not original_face or not original_face.albedo_texture or not original_face.normal_texture or not original_face.roughness_texture or not original_eyes or not original_eyes.albedo_texture or not original_hands:return reject("actual original skin PBR closure missing")
 if not "grandma_elder" in original_face.albedo_texture.resource_path or not "grandma_umber" in original_eyes.albedo_texture.resource_path:return reject("actual original face/iris material path mismatch")
 var face_result:Dictionary=d.derive_face(face.mesh)
 if not face_result.has("mesh"):return reject(str(face_result.get("error","face derivative failed")))
 var eye_result:Dictionary=d.derive_eyes(eyes.mesh)
 if not eye_result.has("mesh"):return reject(str(eye_result.get("error","eye derivative failed")))
 var cloth_parts:Array[MeshInstance3D]=[];var cloth_materials:Array[ShaderMaterial]=[]
 for key in ["cottonjacket","quiltedsleevel","quiltedsleever"]:
  var part:=source_part(key)
  if not part:return reject("original printed cloth piece absent "+key)
  var mat:=cloth(part.get_active_material(0) as BaseMaterial3D)
  if not mat:return reject("original actual calico PBR paths absent "+key)
  cloth_parts.append(part);cloth_materials.append(mat)
 if not variant_receipt.set_derived(actual_report,false):return reject("actual original actor receipt contract mismatch")
 # All candidates are proven before changing a single existing instance.
 for part in [face,eyes,hands]:snapshot(part)
 for part in cloth_parts:snapshot(part)
 face.mesh=face_result.mesh;eyes.mesh=eye_result.mesh
 var face_mat:=original_face.duplicate() as BaseMaterial3D
 face_mat.albedo_color=Color(.68,.76,.84);face_mat.emission_enabled=false
 face.set_surface_override_material(0,face_mat)
 var hands_mat:=original_hands.duplicate() as BaseMaterial3D
 hands_mat.albedo_color=Color(.65,.69,.75);hands_mat.emission_enabled=false
 hands.set_surface_override_material(0,hands_mat)
 # Original skin references, skeleton paths, contact shape, entire scene
 # lighting and source position remain intact.
 for i in range(cloth_parts.size()):cloth_parts[i].material_override=cloth_materials[i]
 face_result.erase("mesh");eye_result.erase("mesh")
 if not variant_receipt.set_derived(actual_report,true):return reject("actual original actor receipt changed during local commit")
 actual_report["r43_local_variant"]={"face":face_result,"eyes":eye_result,"cloth_original_pbr_textures_reused":true,"cloth_only_three_original_pieces":true,"skin_original_texture_preserved":true,"no_emission_or_new_light":true,"native_original_skinning_retained":true,"actual_static_source_max_radius":.314501073,"actual_face_derived_instance_only":true}
 actual_report["r43_candidate_ready"]=true;candidate_ready=true
 return true
func rollback_variant()->void:
 for r in records:
  var part:MeshInstance3D=r.node
  if not is_instance_valid(part):continue
  part.mesh=r.mesh;part.material_override=r.material;part.set_surface_override_material(0,r.surface)
 records.clear();candidate_ready=false
 variant_receipt.set_derived(actual_report,false)
 actual_report.erase("r43_local_variant");actual_report["r43_candidate_ready"]=false
