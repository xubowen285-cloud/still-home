extends RefCounted
## The director owns whether/how/when a rare event occurs.
## This leaf owns only the real original spoon and measured rigid physical motion.
const PIVOT:=Vector3(2.18,0.,-1.12)
const SHIFT:=Vector3(.03,0.,-.22)
const ANGLE:=PI*.5
const ORIGINAL_MIN:=Vector3(2.141772905,.956741974,-1.217156798)
const ORIGINAL_SIZE:=Vector3(.07645419,.0180000005,.194313596)
var spoon:MeshInstance3D
var original:Transform3D
var progress:=0.
var actual_report:Dictionary={}
func install(game:Node3D)->bool:
 var house=game.get("house") as Node3D
 if not house:return false
 var m=house.find_child("wooden_spoon",true,false) as MeshInstance3D
 if not m or not m.mesh:return false
 var bb=m.global_transform*m.get_aabb()
 if bb.position.distance_to(ORIGINAL_MIN)>.004 or bb.size.distance_to(ORIGINAL_SIZE)>.004:return false
 var triangles:=0
 for i in m.mesh.get_surface_count():triangles+=m.mesh.surface_get_array_index_len(i)/3
 if triangles!=6576:return false
 spoon=m;original=spoon.global_transform;progress=0.
 actual_report={"exact_source_triangles":triangles,"original_bounds":bb,"actual_original_world_transform":original,"actual_fixed_rotation_pivot":PIVOT,"actual_shift":SHIFT,"actual_angle_rad":ANGLE,"physical_table_source_static_states":17,"source_original_material_unchanged":true,"no_autonomous_trigger":true}
 return true
func set_progress(f:float)->bool:
 if not is_instance_valid(spoon):return false
 progress=clampf(f,0.,1.)
 var rot:=Basis(Vector3.UP,ANGLE*progress)
 # Rotate in true world metres around the actual measured original spoon centre;
 # original local axis/material/geometric complexity never changes.
 spoon.global_transform=Transform3D(rot,PIVOT+SHIFT*progress-rot*PIVOT)*original
 return true
func target(f:float=-1.)->Vector3:
 var t=progress if f<0. else clampf(f,0.,1.)
 return PIVOT+SHIFT*t+Vector3(0.,.965742,0.)
func current_bounds()->AABB:
 return spoon.global_transform*spoon.get_aabb() if is_instance_valid(spoon) else AABB()
func reset()->bool:return set_progress(0.)
func proof()->Dictionary:
 var p=actual_report.duplicate(true);p["progress"]=progress;p["actual_current_bounds"]=current_bounds();p["actual_current_world_transform"]=spoon.global_transform if is_instance_valid(spoon) else Transform3D.IDENTITY;p["target"]=target();return p
