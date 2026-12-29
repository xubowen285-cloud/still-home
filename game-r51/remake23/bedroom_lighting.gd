extends RefCounted
## Native R23 local bedroom optical candidate. No scene geometry, player camera,
## switch/door/actor state, global exposure, or face-directed light changes.
## Set each scope boolean before apply for short A/B (default combined).
var panes_enabled:=true
var bounce_enabled:=true
var cloth_enabled:=true
var actual_report:Dictionary={}
var error_message:=""
const WEST_PANE:=Vector3(.65,1.70,3.38)
const EAST_PANE:=Vector3(1.66,1.70,3.38)
const FLOOR_PATCH:=Vector3(.90,.035,1.65)
const WINDOW_DIR_COLOR:=Color(.64,.76,.94)
const BOUNCE_COLOR:=Color(.55,.66,.84)
func fail(message:String)->bool:
 error_message=message;push_error("R23 bedroom optic: "+message);return false
func configure_spot(light:SpotLight3D,at:Vector3,aim:Vector3,col:Color,energy:float,range_m:float,cone:float,size_m:float,spec:float)->void:
 light.global_position=at;light.look_at(aim,Vector3.UP)
 light.light_color=col;light.light_energy=energy;light.spot_range=range_m;light.spot_angle=cone
 light.spot_attenuation=1.7;light.spot_angle_attenuation=1.0
 light.light_size=size_m;light.light_specular=spec;light.shadow_enabled=true
func new_spot(game:Node3D,label:String)->SpotLight3D:
 var l:=SpotLight3D.new();l.name=label;game.add_child(l);return l
func vector(a:Vector3)->Array:
 return [a.x,a.y,a.z]
func apply(game:Node3D)->bool:
 if not actual_report.is_empty():return fail("do not stack candidate")
 var south:=game.get_node_or_null("R16_SouthAperture") as SpotLight3D
 var house:=game.get("house") as Node3D
 var form:=game.get("shadow_form") as Node3D
 var bed:=game.get("bed_module") as Node3D
 if not south or not house or not form or not bed:return fail("missing actual installed R22 bedroom or aperture")
 var win:=house.find_child("polySurface16_M_MainParts_0",true,false) as MeshInstance3D
 if not win:return fail("missing real south glass")
 var box:AABB=win.global_transform*win.get_aabb()
 if box.get_center().distance_to(Vector3(1.14674,1.70754,3.43567))>.006:return fail("source aperture position differs")
 if absf(box.size.x-2.03239)>.02 or absf(box.size.y-1.04662)>.02:return fail("source aperture bounds differ")
 var meshes:=form.find_children("*","MeshInstance3D",true,false)
 if meshes.size()!=1 or bed.find_children("*","MeshInstance3D",true,false).size()!=6:return fail("unexpected actual form/bed mesh count")
 var figure:=meshes[0] as MeshInstance3D
 if figure.mesh.get_surface_count()!=1:return fail("form material layout changed")
 var original:=figure.get_active_material(0) as BaseMaterial3D
 if not original or original.resource_name!="Unidentified_dark_matte_cloth":return fail("original dark form material mismatch")
 # Explicitly preserve all geometry and collision. Cloth candidate remains matte
 # and textureless as in original, with physically plausible low linear reflectance.
 # Camera sees the back; no facial details, emission or direct face key.
 if cloth_enabled:
  var m:=original.duplicate() as BaseMaterial3D
  m.resource_name="R23_LocalDarkCloth"
  # Godot Color used by standard material is sRGB; encode low .032/.037/.045
  # scene-linear diffuse reflectance, not a white/gray painted mannequin.
  m.albedo_color=Color(.032,.037,.045,1.).linear_to_srgb()
  m.roughness=.96;m.metallic=0.0;m.emission_enabled=false
  figure.set_surface_override_material(0,m)
  actual_report["cloth"]={"source_name":original.resource_name,"old_albedo_property":str(original.albedo_color),"new_albedo_property":str(m.albedo_color),"desired_linear_rgb":[.032,.037,.045],"roughness":m.roughness,"no_emission":true,"source_mesh_unchanged":true}
 if panes_enabled:
  actual_report["south_original"]={"position":vector(south.global_position),"energy":south.light_energy,"direction":vector(-south.global_basis.z),"range":south.spot_range,"color":str(south.light_color)}
  # These are transmitted aperture quadrature samples 5.6cm inside the verified
  # *actual* 2.03m×1.05m glazing, not fabricated room lamps. This avoids treating
  # alpha-glazing as a black shadow barrier and allows existing wall/bed shadows.
  var aim_w:=Vector3(1.42,.72,1.30)
  configure_spot(south,WEST_PANE,aim_w,WINDOW_DIR_COLOR,.68,4.5,69.,.35,.10)
  var right:=new_spot(game,"R23_ActualSouthEastPane")
  var aim_e:=Vector3(2.88,.60,1.92)
  configure_spot(right,EAST_PANE,aim_e,WINDOW_DIR_COLOR,.74,4.5,69.,.35,.10)
  actual_report["panes"]={"source_bounds_center":vector(box.get_center()),"west_source":vector(WEST_PANE),"east_source":vector(EAST_PANE),"west_aim":vector(aim_w),"east_aim":vector(aim_e),"energies":[.68,.74],"shadow_on":true,"light_source_side":"both south of human form"}
 if bounce_enabled:
  # One low-energy Lambertian approximation of the actual south-window-lit floor
  # patch. Static source proof independently verifies real floor support,
  # both aperture->patch rays, patch->person side, and patch->bed cloth rays.
  # Light is placed just 3.5cm above the floor, never on the camera or head.
  var bounce:=new_spot(game,"R23_SouthWindowFloorBounce")
  var aim_b:=Vector3(1.8,.82,2.55)
  configure_spot(bounce,FLOOR_PATCH,aim_b,BOUNCE_COLOR,.22,2.8,64.,.42,0.0)
  actual_report["one_bounce"]={"actual_floor_patch":vector(FLOOR_PATCH),"aim":vector(aim_b),"energy":.22,"specular":0.0,"shadow_on":true,"scope":"local floor diffuse reflection approximation; not path-traced GI"}
 actual_report["unchanged"]=["physical switch and overhead energy","all existing shadows outside these local sources","door/bed/form collision","form transforms and identity","camera","global environment and all tonemap parameters"]
 return true
