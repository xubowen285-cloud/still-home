extends RefCounted
## Three real physically linked window-aperture/bounced cold light sources.
## Slow irregular cloud attenuation is independent of the oil wick clock.
## No exposure, camera, global ambient, sky tint, or screen flash changes.
const LIGHTS:=["R16_SouthAperture","R23_ActualSouthEastPane","R23_SouthWindowFloorBounce"]
var nodes:Array[Light3D]=[]
var base:Array[float]=[]
var rng:=RandomNumberGenerator.new()
var phase_time:=0.
var period:=7.
var start_value:=1.
var next_value:=.72
var accessibility_mix:=0.
var factor:=1.
var report:Dictionary={}
func install(game:Node3D,seed_value:int,reduced:bool)->bool:
 if not nodes.is_empty():return false
 for name in LIGHTS:
  var light:=game.get_node_or_null(NodePath(name)) as SpotLight3D
  if not light or light.light_energy<=0.:return false
  nodes.append(light);base.append(light.light_energy)
 rng.seed=seed_value;accessibility_mix=1. if reduced else 0.;start_value=1.;next_value=rng.randf_range(.65,.79);period=rng.randf_range(5.8,9.2)
 report={"physical_window_sources":LIGHTS,"original_base_energy":base.duplicate(),"original_source_locations":nodes.map(func(n:Light3D):return str(n.global_position)),"actual_only_window_and_coupled_floor_bounce":true,"camera_exposure_and_ambient_untouched":true,"no_fast_red_or_white_flashes":true}
 return true
func smooth(x:float)->float:
 var y:=clampf(x,0.,1.);return y*y*(3.-2.*y)
func step(dt:float,reduced:bool,qa_match:float=-1.)->float:
 if nodes.size()!=3:return 1.
 var delta:=clampf(dt,0.,.05);phase_time+=delta
 accessibility_mix=move_toward(accessibility_mix,1. if reduced else 0.,delta*.65)
 if phase_time>=period:
  phase_time-=period;start_value=next_value;next_value=rng.randf_range(.62,1.);period=rng.randf_range(6.7,13.4)
 var cloud:=lerpf(start_value,next_value,smooth(phase_time/period))
 factor=lerpf(cloud,1.,accessibility_mix*.75)
 if qa_match>=.62 and qa_match<=1.:factor=qa_match
 for i in 3:nodes[i].light_energy=base[i]*factor
 report["actual_factor"]=factor;report["cloud_undimmed_model"]=cloud;report["reduced_mix"]=accessibility_mix;report["actual_source_energies"]=nodes.map(func(n:Light3D):return n.light_energy);report["qa_matched_still_only"]=qa_match>=.62
 return factor
func restore_base()->void:
 for i in nodes.size():nodes[i].light_energy=base[i]
 factor=1.;report["original_base_restored"]=true
func proof()->Dictionary:return report.duplicate(true)
