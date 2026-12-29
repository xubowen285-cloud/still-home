extends RefCounted
## R27b isolated sky radiance/visible background separation.
## Godot 4.5 official Sky shader AT_CUBEMAP_PASS allows separate sky material
## output for cubemap IBL versus actual visible background. No global exposure,
## no color replacement of original HDR, no time or camera-position uniform.
var actual_report:Dictionary={}
var prior_sky:Sky
var environment:Environment
var material:ShaderMaterial
var panorama:PanoramaSkyMaterial
var source_energy:=1.
func install(game:Node3D)->bool:
 for child in game.get_children():
  if child is WorldEnvironment:
   if environment:return false
   environment=child.environment
 if not environment or not environment.sky:return false
 prior_sky=environment.sky
 panorama=prior_sky.sky_material as PanoramaSkyMaterial
 if not panorama or not panorama.panorama:return false
 source_energy=panorama.energy_multiplier
 var filter_hint:="filter_linear" if panorama.filter else "filter_nearest"
 var shader:=Shader.new()
 shader.code="""shader_type sky;
uniform sampler2D actual_hdr : %s, source_color, hint_default_black;
uniform float original_energy = 1.0;
uniform float visible_background_factor = 1.0;
void sky() {
 vec3 radiance = texture(actual_hdr, SKY_COORDS).rgb * original_energy;
 COLOR = radiance * (AT_CUBEMAP_PASS ? 1.0 : visible_background_factor);
}
"""%filter_hint
 material=ShaderMaterial.new();material.shader=shader
 material.set_shader_parameter("actual_hdr",panorama.panorama)
 material.set_shader_parameter("original_energy",source_energy)
 material.set_shader_parameter("visible_background_factor",1.0)
 var sky:=prior_sky.duplicate() as Sky
 sky.sky_material=material
 environment.sky=sky
 actual_report={"actual_hdr":panorama.panorama.resource_path,"same_native_hdr_resource":material.get_shader_parameter("actual_hdr")==panorama.panorama,"original_sky_energy":source_energy,"filter":filter_hint,"environment_background_energy":environment.background_energy_multiplier,"environment_ambient_energy":environment.ambient_light_energy,"environment_exposure":environment.tonemap_exposure,"original_radiance_size":int(prior_sky.radiance_size),"new_radiance_size":int(sky.radiance_size),"original_process_mode":int(prior_sky.process_mode),"new_process_mode":int(sky.process_mode),"background_only_uniform":1.0,"shader_source":shader.code,"scope":"Static sky shader, same source; shader unity and visual native A/B are required before adopting."}
 return true
func set_visible_factor(factor:float)->bool:
 if not material or factor<=0. or factor>1.:return false
 material.set_shader_parameter("visible_background_factor",factor)
 actual_report["background_only_uniform"]=factor
 return true
func restore()->void:
 if environment and prior_sky:environment.sky=prior_sky
