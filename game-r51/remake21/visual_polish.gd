extends RefCounted
## R21 reversible visual-only policy. No meshes, transforms, collisions, geometry,
## story state, texture imports or source files are changed.
## Select scope before apply() for independent A/B; defaults = combined candidate.
var smoke_enabled:=true
var oil_enabled:=true
var door_enabled:=true
var actual_report:Dictionary={}
var error_message:=""
const SMOKE_CODE:="""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float phase=0.0;
void fragment() {
  vec2 uv=clamp(UV,vec2(0.0),vec2(1.0));
  float h=clamp(1.0-uv.y,0.0,1.0);
  float bend=(0.13*sin(8.0*h-0.82*TIME+phase)+0.075*sin(19.0*h+0.53*TIME+phase))*h;
  float q=(uv.x-0.5-bend)/max(0.045+0.15*h,0.045);
  float density=exp(-q*q*1.3)*smoothstep(0.0,0.10,h)*pow(max(1.0-h,0.0),1.4);
  density*=clamp(0.72+0.28*sin(17.0*h-1.05*TIME+phase),0.0,1.0);
  // Force texture edges to zero rather than let nearly-zero-alpha fragments
  // and an undefined fractional power contaminate the transparent quad.
  float perimeter=smoothstep(0.0,0.06,uv.x)*smoothstep(0.0,0.06,1.0-uv.x)*smoothstep(0.0,0.06,uv.y);
  float a=clamp(0.092*density*perimeter,0.0,0.092);
  if (a<0.0025) { discard; }
  ALBEDO=vec3(0.66,0.64,0.61);
  ALPHA=a;
}
"""
func fail(why:String)->bool:
 error_message=why
 push_error("R21 visual candidate: "+why)
 return false

func apply(game:Node3D)->bool:
 if not actual_report.is_empty():return fail("already applied; do not layer edits")
 var wisps=game.get("ritual_smokes")
 var ritual_node:=game.get("ritual") as Node3D
 var leaf:=game.get("door_leaf") as MeshInstance3D
 var oil:=game.get_node_or_null("R19_ActualOilFlameLight") as OmniLight3D
 var flame:MeshInstance3D
 var pine:BaseMaterial3D
 var original_door:BaseMaterial3D
 var flame_mat:BaseMaterial3D
 var flame_index:=-1
 if not ritual_node:return fail("missing actual original memorial")
 if smoke_enabled:
  if not wisps is Array or wisps.size()!=3:return fail("expected 3 source incense wisps")
  for w in wisps:
   if not w is MeshInstance3D or not w.material_override is ShaderMaterial:return fail("source smoke material mismatch")
 if oil_enabled:
  flame=ritual_node.find_child("H_Flame_2",true,false) as MeshInstance3D
  if not oil or not flame:return fail("missing actual oil lamp source")
  for i in flame.mesh.get_surface_count():
   var mat:=flame.get_active_material(i) as BaseMaterial3D
   if mat and mat.resource_name=="H_fire":flame_mat=mat;flame_index=i;break
  # The R20 override is duplicated but should retain resource_name. Fail closed.
  if flame_index<0 or not flame_mat.emission_enabled:return fail("original H_fire emission missing")
 if door_enabled:
  var stick:=ritual_node.find_child("H_Incense_stick_0",true,false) as MeshInstance3D
  if not stick or not leaf or leaf.mesh.get_surface_count()!=1:return fail("source door or H_pine donor missing")
  for i in stick.mesh.get_surface_count():
   var m:=stick.get_active_material(i) as BaseMaterial3D
   if m and m.resource_name=="H_pine":pine=m;break
  if not pine or not pine.albedo_texture or not pine.normal_texture or not pine.roughness_texture:return fail("H_pine source PBR roles incomplete")
  original_door=leaf.get_active_material(0) as BaseMaterial3D
  if not original_door:return fail("source door material missing")
 # All prerequisites checked before touching any source node.
 if smoke_enabled:
  var shader:=Shader.new()
  shader.code=SMOKE_CODE
  var vis:Array=[]
  for w in wisps:
   var old:=w.material_override as ShaderMaterial
   var phase=old.get_shader_parameter("phase")
   var replacement:=ShaderMaterial.new()
   replacement.shader=shader
   replacement.set_shader_parameter("phase",phase)
   replacement.render_priority=old.render_priority
   w.material_override=replacement
   vis.append(w.visible)
  actual_report["smoke"]={"preexisting_count":3,"same_mesh_and_nodes":true,"visibility_at_install":vis,"release_gate":"native smoke unlit/lit/extinguished, no upper edge black lines","max_alpha":0.092}
 if oil_enabled:
  var new_flame:=flame_mat.duplicate() as BaseMaterial3D
  actual_report["oil"]={"old_energy":oil.light_energy,"old_specular":oil.light_specular,"old_flame_emission":flame_mat.emission_energy_multiplier,"source_position":str(oil.global_position)}
  # Oil source stays at real wick. Surface self shadow remains disabled.
  oil.light_energy=.105
  oil.light_specular=.24
  oil.light_color=Color(1.0,.68,.40)
  oil.light_size=.033
  flame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  new_flame.emission_energy_multiplier=.95
  flame.set_surface_override_material(flame_index,new_flame)
  actual_report["oil"].merge({"new_energy":oil.light_energy,"new_specular":oil.light_specular,"new_flame_emission":new_flame.emission_energy_multiplier,"no_added_light":true})
 if door_enabled:
  # Local object-space triplanar sampling remains attached to the *moving leaf*.
  # Source world scale .869565m/local unit; texture repeats roughly once per metre.
  # Preserve true source H_pine base, corresponding original worn-wood normal and
  # roughness inputs/channel assignments. Source pine material is original project
  # asset combination, not a claimed homogeneous measured scan.
  var mat:=pine.duplicate() as BaseMaterial3D
  mat.resource_name="R21_DoorLeafMutedPine"
  mat.albedo_color=Color(.64,.59,.52,1.0)
  mat.metallic=0.0
  mat.metallic_texture=null
  mat.roughness=1.0
  mat.normal_scale=.48
  mat.uv1_triplanar=true
  mat.uv1_world_triplanar=false
  mat.uv1_scale=Vector3(1.05,1.05,1.05)
  mat.uv1_triplanar_sharpness=5.0
  mat.texture_repeat=true
  leaf.set_surface_override_material(0,mat)
  actual_report["leaf"]={"node":str(leaf.name),"old_material":original_door.resource_name,"donor":"H_pine","base_texture":pine.albedo_texture.resource_path,"normal_texture":pine.normal_texture.resource_path,"roughness_texture":pine.roughness_texture.resource_path,"normal_scale":mat.normal_scale,"world_metric_scale":.869565,"only_leaf_material":true,"glass_and_handle_untouched":true}
 return true
