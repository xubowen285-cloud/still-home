extends "res://remake54/scene_art.gd"
const CABINET56=preload("res://remake56/cabinet_finish.gd")
const APRON56=preload("res://remake56/apron_art.gd")
const WINDOW56=preload("res://remake56/window_depth.gd")
const PLASTER56=preload("res://remake56/plaster_finish.gd")
var old_cabinet=CABINET56.new()
var family_apron=APRON56.new()
var window_depth=WINDOW56.new()
var lived_plaster=PLASTER56.new()
var old_cabinet_ready:=false
var window_ready:=false
var apron_attempted:=false
var apron_ready:=false
var plaster_ready:=false
func install(host:Node3D)->bool:
 if not super.install(host):return false
 if not bool(host.get("dawn_installed")):
  old_cabinet_ready=old_cabinet.install(host)
  window_ready=window_depth.prepare(host,false)
 return true
func install_preview(host:Node3D)->bool:
 if not super.install_preview(host):return false
 old_cabinet_ready=old_cabinet.install(host)
 window_ready=window_depth.prepare(host,true)
 return old_cabinet_ready and window_ready
func tick(host:Node3D,dt:float)->void:
 super.tick(host,dt)
 if window_ready:window_depth.tick(host)
 if not preview and bool(host.get("dawn_installed")):return
 if validated and domestic_ready and not apron_attempted:
  apron_attempted=true;apron_ready=family_apron.install(host)
  plaster_ready=lived_plaster.install(host)
func proof()->Dictionary:
 var d:=super.proof()
 d["r56_old_lived_in_kitchen"]={"actual_cabinet":old_cabinet.proof(),"actual_window_depth":window_depth.proof(),"actual_apron":family_apron.proof(),"apron_attempted":apron_attempted,"actual_plaster":lived_plaster.proof()}
 return d
