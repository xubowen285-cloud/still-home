extends "res://remake35/dawn_exterior.gd"
const SADDLE=preload("res://remake35b/gate_sill_ramp.gd")
var saddle=SADDLE.new()
func install(host:Node3D)->bool:
 if not super.install(host):return false
 if not saddle.apply(self):return fail("R35b actual four-sided stone threshold unavailable")
 return true
func proof()->Dictionary:
 var p:=super.proof();p["actual_gate_saddle"]=saddle.proof();return p
