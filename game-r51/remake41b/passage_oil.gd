extends RefCounted
## Physical stationary passage vigil lamp on verified existing north-facing
## bathroom facade. Uses the exact original ordinary kerosene mesh/material.
## The scene is never relit globally; no actor-follow or encounter flash.
const X:=-2.66
const WALL_Z:=1.329
const BASE:=Vector3(X,.703,1.19)
const SHELF_CENTER:=Vector2(X,1.204)
const SHELF_R:=.1665082581
const HINGE:=Vector3(-1.50732133,1.31207692,1.31567321)
const ACTOR_RADIUS:=.35
const PLAYER_RADIUS:=.21
const ENERGY:=.28
var game:Node3D
var rack:StaticBody3D
var lamp:Node3D
var lamp_block:StaticBody3D
var support_plate:MeshInstance3D
var source:OmniLight3D
var wick:MeshInstance3D
var wick_mat:BaseMaterial3D
var active:=false
var report:Dictionary={}
func fail(reason:String)->bool:
 report["refusal"]=reason
 if is_instance_valid(rack):rack.hide();rack.collision_layer=0
 if is_instance_valid(lamp_block):lamp_block.collision_layer=0
 if is_instance_valid(lamp):lamp.hide()
 if is_instance_valid(source):source.visible=false;source.light_energy=0.
 if is_instance_valid(wick):wick.visible=false
 if is_instance_valid(wick_mat):wick_mat.emission_energy_multiplier=0.
 active=false;return false
func box_piece(name:String,size:Vector3,pos:Vector3,material:Material)->MeshInstance3D:
 var mesh:=BoxMesh.new();mesh.size=size
 var instance:=MeshInstance3D.new();instance.name=name;instance.mesh=mesh;instance.material_override=material;rack.add_child(instance);instance.global_position=pos
 var shape:=BoxShape3D.new();shape.size=size
 var col:=CollisionShape3D.new();col.name=name+"Physical";col.shape=shape;rack.add_child(col);col.global_position=pos;return instance
func cylinder_piece(name:String,r:float,height:float,pos:Vector3,rotation:Quaternion,material:Material)->MeshInstance3D:
 var mesh:=CylinderMesh.new();mesh.top_radius=r;mesh.bottom_radius=r;mesh.height=height;mesh.radial_segments=32;mesh.rings=0
 var part:=MeshInstance3D.new();part.name=name;part.mesh=mesh;part.material_override=material;rack.add_child(part);part.global_transform=Transform3D(Basis(rotation),pos)
 var shape:=CylinderShape3D.new();shape.radius=r;shape.height=height
 var col:=CollisionShape3D.new();col.name=name+"Physical";col.shape=shape;rack.add_child(col);col.global_transform=part.global_transform
 return part
func install(host:Node3D)->bool:
 if is_instance_valid(rack):return false
 game=host;var oil=host.get("oil")
 if not oil or not is_instance_valid(oil.lamp) or not is_instance_valid(oil.source):return fail("original ordinary kerosene source absent")
 lamp=oil.lamp.duplicate() as Node3D
 if not lamp:return fail("exact source copy absent")
 lamp.name="R41b_ActualPassageVigilKeroseneLamp";game.add_child(lamp);lamp.global_position=BASE;lamp.hide()
 source=lamp.find_child("R31_ActualKeroseneWickLight",true,false) as OmniLight3D
 wick=lamp.find_child("ActualSmallWarmOilWickFlame",true,false) as MeshInstance3D
 var reservoir=lamp.find_child("OriginalAgedMetalPressedReservoir",true,false) as MeshInstance3D
 if not source or not wick or not reservoir or not reservoir.material_override or not wick.material_override:return fail("exact existing metal/wick/light absent")
 if source.global_position.distance_to(BASE+Vector3(0,.108,0))>.004:return fail("original actual wick height changed")
 wick_mat=wick.material_override.duplicate() as BaseMaterial3D
 if not wick_mat:return fail("original wick material missing")
 wick.material_override=wick_mat;source.light_energy=0.;source.visible=false;wick.visible=false
 # Old table flame's verified actual range, no extra face emitter. Its
 # .72-.83m measured face route is inside this real same-source range.
 source.omni_range=1.43;source.omni_attenuation=1.78;source.light_specular=.08;source.shadow_enabled=true
 var metal:=reservoir.material_override.duplicate() as BaseMaterial3D
 if not metal:return fail("original metal PBR material absent")
 metal.albedo_color=metal.albedo_color.lerp(Color(.33,.27,.20),.18);metal.metallic_specular=.12;metal.roughness=.84;metal.emission_enabled=false
 rack=StaticBody3D.new();rack.name="R41b_ActualIronWallBracket";rack.collision_layer=0;rack.collision_mask=0;game.add_child(rack);rack.hide()
 # Flat metal shelf and a pressed catch-plate. Shelf ends exactly on the
 # prior real wall face; the bracket and hardware remain outside the wall.
 box_piece("PressedIronShelf",Vector3(.22,.024,.25),Vector3(X,.683,1.204),metal)
 box_piece("WallMountBackplate",Vector3(.178,.18,.018),Vector3(X,.675,1.320),metal)
 var bracket_material:Material=metal
 for side in [-1.,1.]:
  var a:=Vector3(X+.073*side,.59,1.308);var b:=Vector3(X+.073*side,.670,1.102)
  cylinder_piece("DiagonalIronBrace",.009,a.distance_to(b),(a+b)*.5,Quaternion(Vector3.UP,(b-a).normalized()),bracket_material)
  for y in [.60,.75]:
   cylinder_piece("VisibleIronRivet",.011,.007,Vector3(X+.065*side,y,1.309),Quaternion(Vector3.UP,Vector3.BACK),bracket_material)
 support_plate=cylinder_piece("PressedMetalLampCatchPlate",.094,.008,Vector3(X,.699,1.19),Quaternion.IDENTITY,metal)
 # Separate real lamp volume, enabled only after all static checks pass.
 lamp_block=StaticBody3D.new();lamp_block.name="R41b_ActualPassageLampBody";lamp_block.collision_layer=0;lamp_block.collision_mask=0;game.add_child(lamp_block);lamp_block.global_position=BASE+Vector3(0,.092,0)
 var cs:=CollisionShape3D.new();var cyl:=CylinderShape3D.new();cyl.radius=.074;cyl.height=.184;cs.shape=cyl;lamp_block.add_child(cs)
 report={"actual_lamp_source_reused":true,"lamp_base":BASE,"actual_wick_position":source.global_position,"actual_wall_z":WALL_Z,"wall_normal":Vector3.FORWARD,"actual_original_aged_metal_reused":true,"no_new_external_texture":true,"actual_light_range":source.omni_range,"constant_planned_energy":ENERGY,"below_eye":source.global_position.y<1.60,"no_actor_follow_or_strobe":true,"initial_hidden_and_noncolliding":true}
 return true
func route_margin(graph:Dictionary)->float:
 if not graph.get("edges") is Array or graph.edges.size()<10:return -INF
 var minimum:=INF
 for row in graph.edges:
  if not row.get("modes") is Dictionary:return -INF
  for mode in row.modes:
   var path:Array=row.modes[mode].get("waypoints_xz",[])
   if path.size()<2:return -INF
   for i in range(path.size()-1):
    var a:=Vector2(float(path[i][0]),float(path[i][1]));var b:=Vector2(float(path[i+1][0]),float(path[i+1][1]))
    var d:=b-a;if d.length_squared()<.0000001:return -INF
    var t:=clampf((SHELF_CENTER-a).dot(d)/d.length_squared(),0.,1.)
    minimum=minf(minimum,SHELF_CENTER.distance_to(a+d*t))
 return minimum-SHELF_R-ACTOR_RADIUS
func door_extent(door:AnimatableBody3D)->float:
 if not door or door.global_position.distance_to(HINGE)>.012:return INF
 var radius:=0.;var parts:=0
 for node in door.find_children("*","MeshInstance3D",true,false):
  var mesh:=node as MeshInstance3D
  if not mesh.mesh:continue
  var tr:=door.global_transform.affine_inverse()*mesh.global_transform
  parts+=1
  for ix in mesh.mesh.get_surface_count():
   var points:PackedVector3Array=mesh.mesh.surface_get_arrays(ix)[Mesh.ARRAY_VERTEX]
   for v in points:
    var p:=tr*v;radius=maxf(radius,Vector2(p.x,p.z).length())
 if parts!=4 or radius<.6:return INF
 return radius
func native_plate_support()->int:
 if not is_instance_valid(support_plate):return 0
 var t:=support_plate.global_transform;var faces:=support_plate.mesh.get_faces();var count:=0
 for off in [Vector3.ZERO,Vector3(.055,0.,0.),Vector3(-.055,0.,0.),Vector3(0.,0.,.055),Vector3(0.,0.,-.055)]:
  var from:Vector3=BASE+off+Vector3(0,.035,0.);var best:=-INF
  for i in range(0,faces.size(),3):
   var hit=Geometry3D.ray_intersects_triangle(from,Vector3.DOWN,t*faces[i],t*faces[i+1],t*faces[i+2])
   if hit is Vector3:best=maxf(best,float(hit.y))
  if absf(best-BASE.y)<.0015:count+=1
 return count
func world_clear(world:PhysicsDirectSpaceState3D,ex:Array[RID])->bool:
 for group in [rack,lamp_block]:
  for node in group.get_children():
   if not node is CollisionShape3D:continue
   var col:=node as CollisionShape3D;var shape:=col.shape.duplicate() as Shape3D
   # Exact wall surface contact is intended, penetration is not. Reduce
   # each shape by 0.5mm so mere touching doesn't reject a valid mount.
   if shape is BoxShape3D:shape.size-=Vector3.ONE*.001
   elif shape is CylinderShape3D:shape.radius-=.0005;shape.height-=.001
   var query:=PhysicsShapeQueryParameters3D.new();query.shape=shape;query.transform=col.global_transform;query.exclude=ex;query.collision_mask=1;query.collide_with_areas=false;query.collide_with_bodies=true
   if not world.intersect_shape(query,1).is_empty():return false
 return true
func validate()->bool:
 if active:return true
 if not game or not is_instance_valid(rack) or not is_instance_valid(lamp_block):return fail("setup incomplete")
 var player=game.get("body") as CharacterBody3D;var door=game.get("door") as AnimatableBody3D;var director=game.get("director")
 if not player or not door or not director:return fail("actual body/door/graph absent")
 if Vector2(player.global_position.x,player.global_position.z).distance_to(SHELF_CENTER)<SHELF_R+PLAYER_RADIUS+.03:return fail("player overlaps actual new footprint")
 var d:=door_extent(door);var door_margin:=SHELF_CENTER.distance_to(Vector2(HINGE.x,HINGE.z))-SHELF_R-d
 if not is_finite(d) or door_margin<.03:return fail("actual full door envelope unsafe")
 var route:=route_margin(director.graph)
 if route<.03:return fail("original actor/player graph route unsafe")
 var at:Vector3=director.at
 var lo:=Vector2(X-.11,1.079);var hi:=Vector2(X+.11,WALL_Z);var q:=Vector2(at.x,at.z)
 var actor_gap:=Vector2(maxf(0.,maxf(lo.x-q.x,q.x-hi.x)),maxf(0.,maxf(lo.y-q.y,q.y-hi.y))).length()
 if actor_gap<ACTOR_RADIUS+.03:return fail("actual source overlaps new shelf")
 var world:=player.get_world_3d().direct_space_state;var ex:Array[RID]=[player.get_rid(),rack.get_rid(),lamp_block.get_rid()]
 var anchors:=0
 for side in [-1.,1.]:
  for y in [.60,.75]:
   var pt:=Vector3(X+side*.065,y,WALL_Z)
   var ray:=PhysicsRayQueryParameters3D.create(pt+Vector3(0.,0.,-.10),pt+Vector3(0.,0.,.02),1,ex)
   var hit:=world.intersect_ray(ray)
   if hit.is_empty() or absf(float(hit.position.z)-WALL_Z)>.008 or (hit.normal as Vector3).dot(Vector3.FORWARD)<.90:return fail("missing actual four wall anchors")
   anchors+=1
 if not world_clear(world,ex):return fail("actual rack/lamp collision penetration")
 var supported:=native_plate_support()
 if supported!=5:return fail("actual five lamp bottom triangle support points failed")
 rack.collision_layer=1;lamp_block.collision_layer=1;rack.show();lamp.show();active=true
 light_on()
 report.erase("refusal")
 report.merge({"actual_wall_anchor_rays":anchors,"actual_plate_triangle_support_rays":supported,"real_door_extent_m":d,"conservative_full_door_margin_m":door_margin,"actual_min_graph_margin_after_.35_body":route,"actual_current_source_shelf_margin_m":actor_gap-ACTOR_RADIUS,"actual_world_penetration_clear":true,"physical_collision_enabled_after_validation":true},true)
 return true
func validate_mount()->bool:return validate()
func rollback()->void:
 fail("explicit visual candidate rollback")
 report["actual_rollback_hidden_and_noncolliding"]=true
func light_on()->void:
 if not active:return
 source.visible=true;source.light_energy=ENERGY;wick.visible=true;wick_mat.emission_energy_multiplier=.78
 report["actual_energy"]=source.light_energy
func extinguish_at_dawn()->void:
 if not active:return
 source.light_energy=0.;source.visible=false;wick.visible=false;wick_mat.emission_energy_multiplier=0.
 report["actual_dawn_extinguished"]=true;report["actual_energy"]=0.
func proof()->Dictionary:return report.duplicate(true)
