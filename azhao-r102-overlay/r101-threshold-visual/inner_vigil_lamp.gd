extends RefCounted
## Same original ordinary oil lamp, rack and catch plate on the opposite real
## bathroom wall. No new light geometry/material, no camera or enemy coupling.
const OLD=Vector3(-2.66,.703,1.19)
const BASE=Vector3(-2.95,.703,1.53857)
const WALL_Z=1.39957
const RADIUS=.1665082581
const ENERGY=.28
const DONOR="res://remake41b/passage_oil.gd"
const DONOR_SHA="89420fe491cd9d76d70bfcbb2d8d5323bc4903650089d69358f4ef25767ffe40"
var rack:StaticBody3D
var lamp:Node3D
var block:StaticBody3D
var source:OmniLight3D
var wick:MeshInstance3D
var plate:MeshInstance3D
var wick_mat:BaseMaterial3D
var active:=false
var report:Dictionary={}
var donor
var owner:Node3D
var visual:=false
func refusal(reason:String)->bool:
 report["reason"]=reason
 return false
func valid_host(g:Node3D)->bool:
 return is_instance_valid(g) and g.get("active") and not g.get("dawn_installed") and not g.get("day_enabled") and g.get("passage_accepted")
func hidden_mount(g:Node3D)->bool:
 # Do not pop an actual new practical or light into already-observed space.
 # In addition to the new object's physical envelope include the local wall
 # and floor patches that could receive its light.
 var cam:=g.get("cam") as Camera3D;var body:=g.get("body") as CharacterBody3D
 if not cam or not body:return false
 var world:=body.get_world_3d().direct_space_state
 for dx in [-.5,0.,.5]:
  for y in [.15,.8,1.4]:
   for z in [WALL_Z+.04,BASE.z+.3,BASE.z+.8]:
    var p:=Vector3(BASE.x+dx,y,z)
    if not cam.is_position_in_frustum(p):continue
    var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position,p,1,[body.get_rid()]))
    if hit.is_empty() or Vector3(hit.position).distance_to(p)<.035:return false
 return true
func clone_at(node:Node3D,name_:String)->Node3D:
 var n:=node.duplicate(0) as Node3D
 n.name=name_;owner.add_child(n)
 var rot:=Basis(Vector3.UP,PI)
 n.global_transform=Transform3D(rot,BASE-rot*OLD)*node.global_transform
 return n
func closest_xz(p:Vector2,a:Vector2,b:Vector2)->float:
 var d:=b-a
 return p.distance_to(a+d*clampf((p-a).dot(d)/maxf(1e-9,d.length_squared()),0.,1.))
func graph_clear(graph:Dictionary)->float:
 var mind:=INF
 for edge in graph.get("edges",[]):
  for mode in edge.get("modes",{}):
   var points:Array=edge.modes[mode].get("waypoints_xz",[])
   if points.size()<2:return -INF
   for j in range(points.size()-1):
    var a:Vector2=Vector2(float(points[j][0]),float(points[j][1]))
    var b:Vector2=Vector2(float(points[j+1][0]),float(points[j+1][1]))
    mind=minf(mind,closest_xz(Vector2(BASE.x,BASE.z),a,b)-RADIUS-.35)
 return mind
func candidate_clear(world:PhysicsDirectSpaceState3D,exclude:Array[RID])->bool:
 for group in [rack,block]:
  for c in group.get_children():
   if not c is CollisionShape3D:continue
   var shp:=c.shape.duplicate() as Shape3D
   if shp is BoxShape3D:shp.size-=Vector3.ONE*.001
   elif shp is CylinderShape3D:shp.radius-=.0005;shp.height-=.001
   else:return false
   var q:=PhysicsShapeQueryParameters3D.new();q.shape=shp;q.transform=c.global_transform;q.exclude=exclude;q.collision_mask=1
   if not world.intersect_shape(q,1).is_empty():return false
 return true
func supports()->int:
 var hits:=0
 var faces:=plate.mesh.get_faces();var tr:=plate.global_transform
 for off in [Vector3.ZERO,Vector3(.055,0,0),Vector3(-.055,0,0),Vector3(0,0,.055),Vector3(0,0,-.055)]:
  var best:=-INF
  for j in range(0,faces.size(),3):
   var p=Geometry3D.ray_intersects_triangle(BASE+off+Vector3.UP*.035,Vector3.DOWN,tr*faces[j],tr*faces[j+1],tr*faces[j+2])
   if p is Vector3:best=maxf(best,p.y)
  if absf(best-BASE.y)<.0015:hits+=1
 return hits
func install(g:Node3D)->bool:
 if active:return true
 if not valid_host(g):return refusal("wait for actual original passage owner")
 if not hidden_mount(g):return refusal("wait for new inner mounting area to be hidden")
 if FileAccess.get_sha256(DONOR)!=DONOR_SHA:return refusal("original donor source mismatch")
 donor=g.get("passage");owner=g
 var door:=g.get("door") as AnimatableBody3D;var body:=g.get("body") as CharacterBody3D;var director=g.get("director")
 if not donor or not donor.active or not is_instance_valid(donor.rack) or not is_instance_valid(donor.lamp) or not is_instance_valid(donor.lamp_block) or not door or not body or not director:return refusal("actual donor or physical scene unavailable")
 if donor.lamp.global_position.distance_to(OLD)>.004 or donor.source.global_position.distance_to(OLD+Vector3.UP*.108)>.004 or absf(donor.source.omni_range-1.43)>.001 or not donor.source.shadow_enabled:return refusal("actual old lamp optical geometry")
 var clearance:=graph_clear(director.graph)
 var door_r:float=donor.door_extent(door)
 var dm:=Vector2(BASE.x,BASE.z).distance_to(Vector2(-1.50732133,1.31567321))-RADIUS-door_r
 if clearance<.03 or not is_finite(dm) or dm<.03:return refusal("actual source graph or old hinge sweep")
 if Vector2(BASE.x,BASE.z).distance_to(Vector2(body.global_position.x,body.global_position.z))<RADIUS+.21+.03:return refusal("wait for player clear of new physical mounting")
 if Vector2(BASE.x,BASE.z).distance_to(Vector2(director.at.x,director.at.z))<RADIUS+.35+.03:return refusal("wait for actual source clear of new physical mounting")
 rack=clone_at(donor.rack,"R100_InnerVigilOriginalRack") as StaticBody3D;block=clone_at(donor.lamp_block,"R100_InnerVigilOriginalBody") as StaticBody3D;lamp=clone_at(donor.lamp,"R100_InnerVigilOriginalLamp")
 rack.collision_layer=0;block.collision_layer=0;rack.hide();lamp.hide()
 source=lamp.find_child("R31_ActualKeroseneWickLight",true,false) as OmniLight3D
 wick=lamp.find_child("ActualSmallWarmOilWickFlame",true,false) as MeshInstance3D
 plate=rack.find_child("PressedMetalLampCatchPlate",true,false) as MeshInstance3D
 if not source or not wick or not plate or not wick.material_override or source.global_position.distance_to(BASE+Vector3.UP*.108)>.004:close();return refusal("transformed original wick / support absent")
 wick_mat=wick.material_override.duplicate() as BaseMaterial3D
 if not wick_mat:close();return refusal("old wick material missing")
 wick.material_override=wick_mat
 var world:=body.get_world_3d().direct_space_state
 var ex:Array[RID]=[body.get_rid(),rack.get_rid(),block.get_rid()]
 var anchors:=0
 for side in [-1.,1.]:
  for y in [.60,.75]:
   var p:=Vector3(BASE.x+.065*side,y,WALL_Z)
   var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.BACK*.10,p+Vector3.FORWARD*.02,1,ex))
   if hit.is_empty() or absf(float(hit.position.z)-WALL_Z)>.008 or Vector3(hit.normal).dot(Vector3.BACK)<.90:close();return refusal("real mirrored wall anchor")
   anchors+=1
 var supported:=supports()
 if supported!=5 or not candidate_clear(world,ex):close();return refusal("real plate support or collision penetration")
 source.light_energy=ENERGY;source.visible=true;wick_mat.emission_energy_multiplier=.78;rack.collision_layer=1;block.collision_layer=1
 active=true;set_candidate_visible(true)
 report={"actual_original_donor":DONOR,"actual_donor_sha256":DONOR_SHA,"actual_mirror_wall_anchors":anchors,"actual_plate_support":supported,"actual_graph_margin_m":clearance,"actual_full_door_margin_m":dm,"actual_wick":source.global_position,"source_energy":source.light_energy,"range":source.omni_range,"no_old_owner_write":true,"closed_optics_verified":false}
 return true
func verify_closed_optics(g:Node3D)->bool:
 if not active or absf(float(g.get("door_angle"))+24.)>.12:return false
 var body:=g.get("body") as CharacterBody3D;var world:=body.get_world_3d().direct_space_state
 var ex:Array[RID]=[body.get_rid(),rack.get_rid(),block.get_rid()]
 var exposed:=0
 var outside:=Vector3(-2.137,0.,.764)
 for y in [.21,.84,1.47]:
  for xz in [Vector2.ZERO,Vector2(.21,0),Vector2(-.21,0),Vector2(0,.21),Vector2(0,-.21),Vector2(.14,.14),Vector2(-.14,-.14)]:
   var p:=outside+Vector3(xz.x,y,xz.y)
   if source.global_position.distance_to(p)<=source.omni_range and world.intersect_ray(PhysicsRayQueryParameters3D.create(source.global_position,p,1,ex)).is_empty():exposed+=1
 report["closed_outside_source_lit_points"]=exposed;report["closed_optics_verified"]=exposed==0
 if exposed>0:close();return false
 return true
func set_candidate_visible(wanted:bool)->bool:
 # QA still-frame comparison only. No movement while toggled off: physical
 # mount belongs to production once installed.
 if not active:return false
 visual=wanted;rack.visible=wanted;lamp.visible=wanted;source.visible=wanted;wick.visible=wanted
 return true
func rollback()->bool:
 close();return true
func close()->void:
 active=false;visual=false
 if is_instance_valid(source):source.hide();source.light_energy=0.
 for n in [rack,block,lamp]:
  if is_instance_valid(n):
   n.hide()
   if n is CollisionObject3D:n.collision_layer=0
   if n.get_parent():n.get_parent().remove_child(n)
   n.queue_free()
 rack=null;lamp=null;block=null;source=null;wick=null;plate=null;wick_mat=null;donor=null;owner=null
func proof()->Dictionary:
 var r:=report.duplicate(true);r["active"]=active;r["visible"]=visual;return r

func extinguish_at_dawn()->void:
 if not active:return
 if is_instance_valid(source):source.visible=false;source.light_energy=0.
 if is_instance_valid(wick):wick.hide()
 report["dawn_extinguished"]=true
 report["actual_dawn_shell_and_collision_retained"]=is_instance_valid(rack) and is_instance_valid(block) and rack.collision_layer==1 and block.collision_layer==1

func release_at_tree_exit()->void:
 # Entire host is already being freed; avoid removing children from the exiting tree.
 active=false;visual=false
 rack=null;lamp=null;block=null;source=null;wick=null;plate=null;wick_mat=null;donor=null;owner=null
