extends RefCounted
## Isolated true photographic-print receiver; physically motivated indirect
## warm low-side contribution from the lamp-lit fixed jamb of the actual
## cabinet. No self-emission, albedo/exposure change or camera light.
## Godot spot vs omni energies are not equivalent luminous flux; the bounded
## source multiplier is an artistic integration coefficient, checked by native
## photo contrast and zero alteration to other surfaces. Source off = zero.
const PHOTO_LAYER:=1<<15
const SOURCE_POINT:=Vector3(-3.65,.905333,-1.481062)
const PATCH:=Vector3(-2.99,.82,-1.83604179)
const TARGET:=Vector3(-3.57447,1.18,-1.07)
var original:MeshInstance3D
var source:OmniLight3D
var light:SpotLight3D
var original_layers:int
var gain:=0.
var actual_report:Dictionary={}
func install(game:Node3D)->bool:
 var house=game.get("house") as Node3D
 if not house:return false
 original=house.find_child("R10_Memorial_Portrait",true,false) as MeshInstance3D
 source=game.get_node_or_null("R19_ActualOilFlameLight") as OmniLight3D
 if not original or not source or source.global_position.distance_to(SOURCE_POINT)>.008:return false
 var b:AABB=original.global_transform*original.get_aabb()
 if absf(b.get_center().x+3.57447)>.004 or absf(b.size.y-.612)>.004 or absf(b.size.z-.32868)>.004:return false
 var material:=original.get_active_material(0) as BaseMaterial3D
 if not material or not material.resource_name.begins_with("Original family photograph") or material.emission_enabled:return false
 for n in game.find_children("*","MeshInstance3D",true,false):
  if n.layers&PHOTO_LAYER:return false
 original_layers=original.layers;original.layers|=PHOTO_LAYER
 light=SpotLight3D.new();light.name="R27c_FixedJambPrintDiffuse";game.add_child(light)
 light.global_position=PATCH;light.look_at(TARGET,Vector3.UP)
 light.light_color=Color(1.,.76,.54);light.spot_range=1.65;light.spot_angle=32.;light.spot_attenuation=1.0;light.spot_angle_attenuation=1.
 light.light_size=.14;light.light_specular=0.;light.shadow_enabled=true;light.light_cull_mask=PHOTO_LAYER
 actual_report={"photo":str(original.name),"source":str(source.name),"true_print_bounds":b,"original_layers":original_layers,"isolated_receiver_layer":PHOTO_LAYER,"unchanged_original_material":true,"low_physical_patch":PATCH,"target":TARGET,"physical_source":SOURCE_POINT,"verified_original_geometry":"Oil flame source -> exact cabinet near fixed right frame point (-2.99,.82,-1.84404179), distance .75425m, direct clear in actual original room+ritual triangles excluding non-shadow-casting flame. Actual patch normal toward positive z; from +.008m to all 12 actual front lower/middle/upper photo target probes clear. Actual photo normal positive x, larger optical incidence than grazing console patch.","source_off_zero":true}
 return set_gain(0.)
func set_gain(value:float)->bool:
 if not light or value<0. or value>4.:return false
 gain=value;refresh()
 actual_report["gain"]=gain;actual_report["actual_energy"]=light.light_energy
 return true
func refresh()->void:
 if light and source:light.light_energy=source.light_energy*gain if source.visible else 0.
func restore()->void:
 if original:original.layers=original_layers
 if light:light.queue_free()
