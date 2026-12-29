extends "res://remake35/daylight.gd"
## A physically softer overcast morning. The actual baseline rendered the
## white near wall at Y~216/255, while the face was ~147/255. Keep exposure and
## the entire night exact; modestly reduce only the existing morning sky and
## directional photon energy, retain real shadowed depth and original HDR.
## A/B art review may reject this local candidate; environment QA override
## returns the exact original R35b illumination.
var use_original_morning:=false
func install(host:Node3D)->bool:
 if not super.install(host):return false
 use_original_morning=OS.get_environment("SH_R36_ORIGINAL_DAWN")=="1"
 report["R36_baseline_actual_day_white_wall_srgb_median"]=215.57
 report["R36_baseline_actual_day_face_srgb_median"]=147.43
 report["R36_same_existing_night_and_fixed_exposure"]=true
 report["R36_correction"]=not use_original_morning
 return true
func apply(fraction:float)->void:
 if use_original_morning:
  super.apply(fraction)
  return
 var f:=clampf(fraction,0.,1.)
 if absf(applied-f)<.0005:return
 applied=f
 env.background_energy_multiplier=lerpf(night_bg,.88,f)
 env.ambient_light_energy=lerpf(night_ambient,.42,f)
 env.tonemap_exposure=night_exposure
 outside.light_energy=lerpf(outside_energy,.13,f)
 dawn_sun.light_energy=.80*f;dawn_sun.visible=f>.001
