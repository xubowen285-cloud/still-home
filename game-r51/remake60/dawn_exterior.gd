extends "res://remake36/dawn_exterior.gd"
## The original exact west leaf still belongs to the actual R35 assembly.
## A synchronous handoff presents that original resource to R35 while its
## exact collider and hinge are constructed. The night material comes back
## in the same physics call; neither an await nor a render is introduced.
func install(host:Node3D)->bool:
 var art=host.get("r60_doors")
 var night:bool=bool(host.get("r60_door_ready")) and not bool(host.get("dawn_installed"))
 if not night:return super.install(host)
 var frame:=Engine.get_physics_frames()
 if not art.prepare_west_for_prefetch():return fail("R60 original west exact prefetch handoff refused")
 if not super.install(host):return false
 if not art.reapply_west_after_prefetch(hinge):return fail("R60 original new real hinge handoff refused")
 if frame!=Engine.get_physics_frames():return fail("R60 synchronous exact handoff crossed physics frame")
 host.call("record","r60_actual_original_prefetch_same_tick_hinge_handoff",{"actual_physics_frame":frame,"actual_original_266_check_passed":true,"actual_original_hinge":str(hinge.name),"actual_no_await_or_render":true,"proof":art.proof()})
 return true
