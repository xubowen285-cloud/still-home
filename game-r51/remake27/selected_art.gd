extends RefCounted
## Only independently observed positive R27 optical mechanisms are composed.
## R27 background multiplier (coupled indoor darkening), original two re-aimed
## moon spot experiment, and later weak blue hotspot are NOT active.
const SKY=preload("res://remake27/sky_pass_isolation.gd")
const ACCENTS=preload("res://remake27/scene_accents.gd")
const MATTE=preload("res://remake27/closet_matte.gd")
var sky=SKY.new()
var accents=ACCENTS.new()
var matte=MATTE.new()
var actual_report:Dictionary={}
func install(game:Node3D)->bool:
 if not sky.install(game) or not sky.set_visible_factor(.40625):return false
 var outside:=game.find_child("R25_OutsideOvercastMoonDiffuse",true,false) as DirectionalLight3D
 if not outside or absf(outside.light_energy-.32)>.002:return false
 outside.light_energy=.17
 if not accents.install(game) or not accents.portrait_underlight(.40):return false
 if not matte.apply(game):return false
 actual_report={"sky":sky.actual_report,"exterior_energy":outside.light_energy,"portrait":accents.proof(),"closet":matte.actual_report,"old_R26_aperture_spots_unchanged":true,"no_R27_failed_rim":true,"scope":"optical components each passed targeted native review; combined playable scene still requires actual verification"}
 return true
func tick()->void:accents.refresh()
