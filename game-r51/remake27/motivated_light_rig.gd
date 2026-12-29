extends RefCounted
## Reusable actual-room horror light accents. One physically named practical
## or window source, source-bound diffuse reflection, independent background.
## A ray descriptor documents verified source-based geometry; actual native
## rendered images and player agency remain the acceptance gate. No copied art,
## no scene camera attached fill, no global exposure changes.
var game_ref:Node3D
var environment:Environment
var reflections:Dictionary={}
var actual_report:Dictionary={"reflections":[],"apertures":[],"background":[]}
var error_message:=""
func fail(message:String)->bool:
 error_message=message;push_error("Motivated light rig: "+message);return false
func v(row:Array)->Vector3:return Vector3(float(row[0]),float(row[1]),float(row[2]))
func arr(p:Vector3)->Array:return [p.x,p.y,p.z]
func col(row:Array)->Color:return Color(float(row[0]),float(row[1]),float(row[2]))
func attach(game:Node3D)->bool:
 if game_ref:return fail("rig already attached")
 game_ref=game
 for child in game.get_children():
  if child is WorldEnvironment:
   if environment:return fail("ambiguous real environment")
   environment=child.environment
 return environment!=null
func actual_named_light(name:String)->Light3D:
 var item:=game_ref.find_child(name,true,false) as Light3D
 return item
func background_only(expected:float,new_value:float,exterior_name:String,exterior_energy:float)->bool:
 if not environment or absf(environment.background_energy_multiplier-expected)>.002:return fail("actual reference background differs")
 if new_value<.01 or new_value>expected or exterior_energy<0.:return fail("invalid dark background candidate")
 var ext:=actual_named_light(exterior_name)
 if not ext:return fail("actual exterior light missing")
 var previous_ambient:=environment.ambient_light_energy;var previous_exposure:=environment.tonemap_exposure
 var old_env:=environment.background_energy_multiplier;var old_ext:=ext.light_energy
 environment.background_energy_multiplier=new_value;ext.light_energy=exterior_energy
 actual_report["background"].append({"old_background":old_env,"new_background":environment.background_energy_multiplier,"old_exterior":old_ext,"new_exterior":ext.light_energy,"ambient_parameter_unchanged":environment.ambient_light_energy==previous_ambient,"exposure_unchanged":environment.tonemap_exposure==previous_exposure,"source":"actual existing sky/exterior only"})
 return true
func aperture(desc:Dictionary)->bool:
 if not game_ref or not desc.has_all(["light","window","at","aim","color","energy","range","cone","evidence"]):return fail("incomplete actual aperture descriptor")
 if str(desc["evidence"]).is_empty():return fail("verified actual ray evidence required")
 var house:=game_ref.get("house") as Node3D
 var window:=house.find_child(str(desc["window"]),true,false) as MeshInstance3D if house else null
 var spot:=actual_named_light(str(desc["light"])) as SpotLight3D
 if not window or not spot:return fail("actual light/window missing")
 var bounds:AABB=window.global_transform*window.get_aabb()
 var p:=v(desc["at"]);var aim:=v(desc["aim"])
 # Actual window's thinnest axis locates its glass plane. Require a small
 # transmitted source within its aperture and <10cm from real plane.
 var dims:=bounds.size
 if dims.z<=dims.x and dims.z<=dims.y:
  if absf(p.z-bounds.get_center().z)>.10 or p.x<bounds.position.x or p.x>bounds.end.x or p.y<bounds.position.y or p.y>bounds.end.y:return fail("transmitted source outside actual glass")
 elif dims.x<=dims.y and dims.x<=dims.z:
  if absf(p.x-bounds.get_center().x)>.10 or p.z<bounds.position.z or p.z>bounds.end.z or p.y<bounds.position.y or p.y>bounds.end.y:return fail("transmitted source outside actual glass")
 else:return fail("unexpected actual aperture axis")
 if p.distance_to(aim)<.10 or float(desc["energy"])<=0. or float(desc["range"])<.3 or float(desc["cone"])<5. or float(desc["cone"])>89.:return fail("invalid directed source")
 var old={"position":arr(spot.global_position),"direction":arr(-spot.global_basis.z),"energy":spot.light_energy,"range":spot.spot_range,"cone":spot.spot_angle}
 spot.global_position=p;spot.look_at(aim,Vector3.UP);spot.light_color=col(desc["color"]);spot.light_energy=float(desc["energy"]);spot.spot_range=float(desc["range"]);spot.spot_angle=float(desc["cone"])
 spot.light_specular=float(desc.get("specular",.08));spot.light_size=float(desc.get("size",.25));spot.shadow_enabled=true
 # Existing exact native glass receiver cull remains intact.
 actual_report["apertures"].append({"light":str(spot.name),"actual_window":str(window.name),"old":old,"new_position":arr(p),"new_aim":arr(aim),"new_energy":spot.light_energy,"new_cone_deg":spot.spot_angle,"new_color":str(spot.light_color),"evidence":desc["evidence"],"no_camera_attachment":true})
 return true
func add_reflection(desc:Dictionary)->bool:
 if not game_ref or not desc.has_all(["name","source","source_at","at","aim","ratio","color","range","cone","evidence"]):return fail("incomplete actual reflection descriptor")
 var name:=str(desc["name"])
 if reflections.has(name) or str(desc["evidence"]).is_empty():return fail("duplicate or unsupported bounce")
 var source:=actual_named_light(str(desc["source"]))
 if not source or source.global_position.distance_to(v(desc["source_at"]))>.008:return fail("actual named physical source location differs")
 var p:=v(desc["at"]);var aim:=v(desc["aim"]);var ratio:=float(desc["ratio"])
 if ratio<0. or ratio>.45 or p.distance_to(aim)<.06 or float(desc["range"])<.2 or float(desc["cone"])<5. or float(desc["cone"])>89.:return fail("invalid bounded reflection")
 var s:=SpotLight3D.new();s.name=name;game_ref.add_child(s);s.global_position=p;s.look_at(aim,Vector3.UP)
 s.light_color=col(desc["color"]);s.spot_range=float(desc["range"]);s.spot_angle=float(desc["cone"]);s.spot_attenuation=1.7;s.spot_angle_attenuation=1.
 s.light_size=float(desc.get("size",.12));s.light_specular=0.;s.shadow_enabled=true
 s.light_cull_mask=s.light_cull_mask&~((1<<16)|(1<<17)|(1<<18))
 reflections[name]={"source":source,"lamp":s,"ratio":ratio};refresh()
 actual_report["reflections"].append({"name":name,"actual_source":str(source.name),"source_energy_now":source.light_energy,"physical_reflection_patch":arr(p),"physical_target":arr(aim),"ratio":ratio,"actual_energy":s.light_energy,"evidence":desc["evidence"],"specular_zero":true,"source_off_means_zero":true})
 return true
func set_reflection_ratio(name:String,ratio:float)->bool:
 if not reflections.has(name) or ratio<0. or ratio>.45:return fail("unknown or excessive reflection ratio")
 reflections[name]["ratio"]=ratio;refresh()
 var s:SpotLight3D=reflections[name]["lamp"]
 actual_report["reflections"].append({"name":name,"changed_ratio":ratio,"actual_energy":s.light_energy})
 return true
func refresh()->void:
 for key in reflections:
  var row:Dictionary=reflections[key];var src:Light3D=row["source"];var lamp:SpotLight3D=row["lamp"]
  lamp.light_energy=src.light_energy*float(row["ratio"]) if src.visible else 0.
