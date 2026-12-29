extends "res://remake39/presence_dynamic.gd"
## Install only by the new production branch, before first physics tick.
const SPUR=preload("res://remake50/local_source_route.gd")
var contact_route=SPUR.new()
func advance(game:Node3D,dt:float)->void:
 if contact_route.owns():
  contact_route.step(game,self,dt)
  return
 super.advance(game,dt)
func choose_edge(game:Node3D)->bool:
 if contact_route.owns():return false
 return super.choose_edge(game)
