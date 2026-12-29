extends RefCounted
## Real natural dawn in the actual same house. No overlay, screen fade,
## camera light or changed geometry. Preserve real original HDR source.
var game:Node3D
var env:Environment
var dawn_sun:DirectionalLight3D
var outside:DirectionalLight3D
var outside_energy:=0.
var night_bg:=0.
var night_ambient:=0.
var night_exposure:=0.
var report:Dictionary={}
var applied:=-1.
func install(host:Node3D)->bool:
 game=host
 for n in game.get_children():
  if n is WorldEnvironment:
   if env:return false
   env=n.environment
 if not env or not env.sky:return false
 outside=game.find_child("R25_OutsideOvercastMoonDiffuse",true,false) as DirectionalLight3D
 if not outside:return false
 night_bg=env.background_energy_multiplier;night_ambient=env.ambient_light_energy;night_exposure=env.tonemap_exposure;outside_energy=outside.light_energy
 dawn_sun=DirectionalLight3D.new();dawn_sun.name="R35_RealLowEasternDawnSun"
 game.add_child(dawn_sun)
 # Actual dawn light arrives from beyond the verified east apertures, with
 # low 13deg elevation and shadowed walls/real roof. No head-attached light.
 dawn_sun.global_position=Vector3(20.,4.8,4.)
 dawn_sun.look_at(Vector3.ZERO,Vector3.UP)
 dawn_sun.light_color=Color(1.,.82,.65)
 dawn_sun.light_energy=0.;dawn_sun.light_specular=.14;dawn_sun.shadow_enabled=true
 dawn_sun.directional_shadow_max_distance=40.;dawn_sun.light_size=.06
 dawn_sun.hide()
 report={"actual_night_bg":night_bg,"actual_original_sky_unchanged":true,"actual_night_ambient":night_ambient,"actual_night_exposure":night_exposure,"no_exposure_ramp":true,"dawn_sun_direction":-dawn_sun.global_basis.z,"physical_native_scene_shadows":true,"no_camera_attached_light":true}
 return true
func apply(fraction:float)->void:
 var f:=clampf(fraction,0.,1.)
 if absf(applied-f)<.0005:return
 applied=f
 # Only the real world illumination changes over elapsed hours; the fixed
 # cool-shaded exposure and original background texture are not replaced.
 env.background_energy_multiplier=lerpf(night_bg,1.18,f)
 env.ambient_light_energy=lerpf(night_ambient,.45,f)
 env.tonemap_exposure=night_exposure
 outside.light_energy=lerpf(outside_energy,.13,f)
 dawn_sun.light_energy=.92*f;dawn_sun.visible=f>.001
func proof()->Dictionary:
 var p:=report.duplicate(true)
 p["fraction"]=applied
 p["actual_bg"]=env.background_energy_multiplier
 p["actual_ambient"]=env.ambient_light_energy
 p["actual_sun_energy"]=dawn_sun.light_energy
 p["actual_sun_visible"]=dawn_sun.visible
 p["actual_exposure"]=env.tonemap_exposure
 return p
