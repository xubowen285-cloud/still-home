extends "res://remake35b/dawn_exterior.gd"
const VILLAGE_DEPTH=preload("res://remake36/village_depth.gd")
const DOOR_LOOK=preload("res://remake36/door_skin.gd")
var actual_village=VILLAGE_DEPTH.new()
var door_look=DOOR_LOOK.new()
func install(host:Node3D)->bool:
 if not super.install(host):return false
 if not actual_village.install(self):return fail("R36 actual original depth/masonry unavailable")
 return true
func activate()->bool:
 if enabled:return true
 if not door_look.apply(leaf,hinge):return fail("R36 exact original wood leaf/hardware partition unavailable")
 return super.activate()
func proof()->Dictionary:
 var p:=super.proof();p["actual_village_depth"]=actual_village.proof();p["actual_wood_leaf_daylight"]=door_look.proof();return p
