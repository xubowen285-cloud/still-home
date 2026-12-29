extends RefCounted
## One source-bound tabletop diffuse bounce for the actor's hands. Low warm
## material cues as in mature horror staging, not copied scene/asset or camera
## light. Do not enable until real meal, and never revive when L switches off.
const RIG=preload("res://remake27/motivated_light_rig.gd")
var rig=RIG.new()
var actual_report:Dictionary={}
func install(game:Node3D,ratio:float=.10)->bool:
 if not rig.attach(game):return false
 var evidence:="Actual original source room triangles: ceiling practical (1.92,2.708,-1.04) -> tabletop (2.86,.956742,-1.44) direct ray clear; original table_M_LivingRoom_0 support and exact y; from +.005m tabletop source to hand proxy (2.75,1.10,-1.67) and lower face proxy(3.16,1.33,-1.65), static original room triangle rays both clear. Actual final posed skin, visibility and lighting still require native same-view A/B."
 if not rig.add_reflection({"name":"R28_ActualDiningTableBounce","source":"R16_Downlight_1","source_at":[1.92,2.708,-1.04],"at":[2.86,.962,-1.44],"aim":[2.75,1.10,-1.67],"ratio":ratio,"color":[1.,.78,.51],"range":.95,"cone":74.,"size":.20,"evidence":evidence}):return false
 actual_report=rig.actual_report
 return true
func set_ratio(ratio:float)->bool:return rig.set_reflection_ratio("R28_ActualDiningTableBounce",ratio)
func tick()->void:rig.refresh()
