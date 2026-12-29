extends RefCounted
## R27 two concrete real-camera horror accents, using the reusable motivated
## light rig. Tested separately before choosing combined scope. Direct cold
## moon rim and dark exterior; localized portrait low light from an actual
## oil-lit console patch. No new music, no copying reference art, no camera fill.
const RIG=preload("res://remake27/motivated_light_rig.gd")
const WEST_EVIDENCE:="R26/R27 actual source ray audit; true aperture .79,1.95,3.38, exterior sky direction 0,+8,+18 unobstructed by both actual roofs, real start/end visible back-edge head/shoulder triangles with n_z<0."
const EAST_EVIDENCE:="R26/R27 actual source ray audit; true aperture 2.08,1.65,3.38, exterior sky direction clear, real start/end visible back-edge head/shoulder triangles. Nearer transmitted sample kept weak."
const PORTRAIT_EVIDENCE:="Original oil source -3.65,.905,-1.481 to actual console wood top (-3.528,.758633,-1.23), normal +Y and .315m, real source triangle path; reflected ray to actual framed photo front x-3.57447 and 12/15 lower/middle test points clear, lowest three blocked by real frame."
var rig=RIG.new()
var actual_report:Dictionary={}
func install(game:Node3D)->bool:return rig.attach(game)
func darken_background()->bool:
 # Real existing sky/exterior darkened; keep diffuse and exposure parameters
 # unchanged. The actual rendered interior must be separately checked.
 return rig.background_only(.16,.065,"R25_OutsideOvercastMoonDiffuse",.17)
func shape_moon(game:Node3D)->bool:
 if not rig.aperture({"light":"R16_SouthAperture","window":"polySurface16_M_MainParts_0","at":[.79,1.95,3.38],"aim":[1.57,1.30,3.03],"color":[.52,.72,.98],"energy":.95,"range":3.15,"cone":36.,"specular":.06,"size":.18,"evidence":WEST_EVIDENCE}):return false
 if not rig.aperture({"light":"R23_ActualSouthEastPane","window":"polySurface16_M_MainParts_0","at":[2.08,1.65,3.38],"aim":[1.77,1.32,3.06],"color":[.60,.75,.94],"energy":.24,"range":2.7,"cone":48.,"specular":.03,"size":.24,"evidence":EAST_EVIDENCE}):return false
 var bounce:=game.get_node_or_null("R23_SouthWindowFloorBounce") as SpotLight3D
 if not bounce:return false
 var before:=bounce.light_energy
 # Same real floor reflection verified previously; gently supports nearby bed
 # and wall, not a direct key shining into the unknown person's face.
 bounce.light_energy=.26;bounce.light_color=Color(.52,.65,.86)
 actual_report["soft_floor"]={"old_energy":before,"new_energy":bounce.light_energy,"actual_source_pos":[bounce.global_position.x,bounce.global_position.y,bounce.global_position.z],"no_global_ambient_or_exposure_change":true}
 return true
func portrait_underlight(ratio:float=.28)->bool:
 return rig.add_reflection({"name":"R27_ActualOilLitConsolePortraitBounce","source":"R19_ActualOilFlameLight","source_at":[-3.65,.905333,-1.481062],"at":[-3.528,.765,-1.23],"aim":[-3.57447,1.09,-1.07],"ratio":ratio,"color":[1.,.63,.40],"range":1.02,"cone":52.,"size":.12,"evidence":PORTRAIT_EVIDENCE})
func set_portrait_ratio(ratio:float)->bool:return rig.set_reflection_ratio("R27_ActualOilLitConsolePortraitBounce",ratio)
func refresh()->void:rig.refresh()
func proof()->Dictionary:return {"rig":rig.actual_report.duplicate(true),"local_soft_floor":actual_report.get("soft_floor",{})}
