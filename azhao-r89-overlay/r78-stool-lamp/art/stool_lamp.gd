extends RefCounted
## The exact already placed licensed wooden stool and original low kerosene lamp,
## not another light. Installed only after the original R52 floor/optics gate.
const OLD_STOOL:=Vector3(.27,0.,2.87)
const NEW_STOOL:=Vector3(.55,0.,2.72)
const HEIGHT:=.57778082549
const OLD_WICK:=Vector3(.95,.12,2.50)
const NEW_WICK:=Vector3(.55,.69778082549,2.72)
const PATCH:=Vector3(1.50,.035,2.40)
var game:Node3D
var body:CharacterBody3D
var stool:MeshInstance3D
var lamp
var atmosphere
var support:StaticBody3D
var support_shape:CollisionShape3D
var old_stool:Transform3D
var old_lamp:Transform3D
var old_blocker:Transform3D
var old_support:Transform3D
var old_report:Dictionary
var old_enabled:=true
var old_bounce_energy:=0.
var old_bounce_visible:=false
var ratio:=0.
var moved:=false
var active:=false
var data:Dictionary={}
func fail(reason:String)->bool:
 data["refusal"]=reason
 if moved:rollback()
 return false
func graph_margin()->float:
 var raw:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://remake22/presence_graph.json"))
 if not raw is Dictionary:return -INF
 var best:=INF;var at:=Vector2(NEW_STOOL.x,NEW_STOOL.z)
 for edge in raw.get("edges",[]):
  for mode in edge.get("modes",{}):
   var path:Array=edge.modes[mode].get("waypoints_xz",[])
   for i in range(path.size()-1):
    var a:=Vector2(path[i][0],path[i][1]);var b:=Vector2(path[i+1][0],path[i+1][1])
    var d:=b-a;if d.length_squared()<.000000001:continue
    best=minf(best,at.distance_to(a+d*clampf((at-a).dot(d)/d.length_squared(),0.,1.)))
 return best-.296
func bind(host:Node3D,art,atmos)->bool:
 if game:return false
 game=host;body=host.get("body") as CharacterBody3D
 lamp=art.bedside_oil;atmosphere=atmos
 stool=host.find_child("R54_OriginalWoodStoolBesideWindow",true,false) as MeshInstance3D
 var curtain:=host.find_child("R54_ActualGatheredLeftLinenCurtain",true,false) as MeshInstance3D
 var cabinet:=host.find_child("H_Television_cabinet",true,false) as MeshInstance3D
 if not body or not stool or not curtain or not cabinet or not lamp or not lamp.active or not atmosphere or not atmosphere.validated:return fail("original lamp, R52 validated source or actual domestic closure absent")
 if not is_instance_valid(lamp.tray) or lamp.tray.mesh.get_class()!="CylinderMesh" or not is_instance_valid(lamp.blocker) or not is_instance_valid(atmosphere.bounce):return fail("original actual metal catch tray, volume or source-coupled reflection absent")
 var tray:=lamp.tray.mesh as CylinderMesh
 if tray.top_radius<.09 or tray.height<.01:return fail("existing metal catch tray no longer sufficient")
 if stool.mesh.get_surface_count()!=1 or stool.mesh.surface_get_array_index_len(0)!=636:return fail("original physical 212 triangle stool differs")
 var wb:=stool.global_transform*stool.get_aabb()
 if Vector3(wb.get_center().x,wb.position.y,wb.get_center().z).distance_to(OLD_STOOL)>.012 or absf(wb.end.y-HEIGHT)>.012:return fail("original authorized stool position/top differs")
 var rb:=stool.find_children("*","StaticBody3D",true,false)
 if rb.size()!=1:return fail("original stool collision owner missing")
 support=rb[0] as StaticBody3D
 var sc:=support.find_children("*","CollisionShape3D",true,false)
 if sc.size()!=1 or not sc[0].shape is ConcavePolygonShape3D or (support.collision_layer&1)==0:return fail("actual original stool triangle collision missing")
 support_shape=sc[0] as CollisionShape3D
 if lamp.source.global_position.distance_to(OLD_WICK)>.025 or not lamp.source.shadow_enabled or absf(lamp.source.omni_range-2.05)>.01 or not atmosphere.enabled:return fail("original actual wick range/source or R52 owner changed")
 var curb:=curtain.global_transform*curtain.get_aabb();var cb:=cabinet.global_transform*cabinet.get_aabb()
 var curtain_gap:float=curb.position.z-NEW_WICK.z
 var cabinet_gap:float=NEW_WICK.x-cb.end.x
 var paper_gap:=Vector2(NEW_WICK.x-1.75,NEW_WICK.z-2.97).length()-.21
 var clearance:=graph_margin()
 if curtain_gap<.40 or cabinet_gap<.45 or paper_gap<.80 or clearance<.60:return fail("actual flammable clearances or original route envelope inadequate")
 if lamp.source.global_position.y>=1.6 or NEW_WICK.y>=1.6:return fail("candidate exceeds original low visual lamp")
 var space:=body.get_world_3d().direct_space_state
 var ex:Array[RID]=[body.get_rid(),support.get_rid(),lamp.blocker.get_rid()]
 for off in [Vector3.ZERO,Vector3(.13,0,0),Vector3(-.13,0,0),Vector3(0,0,.13),Vector3(0,0,-.13)]:
  var p:Vector3=NEW_STOOL+off
  var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.12,p-Vector3.UP*.08,1,ex))
  if h.is_empty() or absf(Vector3(h.position).y)>.025 or Vector3(h.normal).y<.85:return fail("actual candidate five floor support rays refused")
 var box:=BoxShape3D.new();box.size=Vector3(wb.size.x-.02,wb.size.y-.05,wb.size.z-.02)
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=box;q.transform=Transform3D(Basis.IDENTITY,NEW_STOOL+Vector3(0.,wb.size.y*.5+.025,0.));q.collision_mask=1;q.exclude=ex
 if not space.intersect_shape(q,1).is_empty():return fail("actual relocated stool not empty")
 old_stool=stool.global_transform;old_lamp=lamp.lamp.global_transform;old_blocker=lamp.blocker.global_transform;old_support=support_shape.global_transform
 old_report=lamp.report.duplicate(true);old_enabled=atmosphere.enabled;old_bounce_energy=atmosphere.bounce.light_energy;old_bounce_visible=atmosphere.bounce.visible
 data={"actual_stool_mesh":str(stool.mesh.get_instance_id()),"actual_stool_shape":str(support_shape.shape.get_instance_id()),"real_floor_support":5,"actual_graph_clearance_after_stool_radius_m":clearance,"actual_curtain_horizontal_clearance_m":curtain_gap,"actual_cabinet_horizontal_clearance_m":cabinet_gap,"actual_paper_surface_clearance_m":paper_gap,"same_existing_metal_catch_tray":true,"original_actual_R52_validated":true}
 return true
func relocate()->bool:
 if not game or moved or old_stool==Transform3D.IDENTITY:return false
 moved=true
 stool.global_position+=NEW_STOOL-OLD_STOOL
 var delta:=NEW_WICK-OLD_WICK
 lamp.lamp.global_position+=delta;lamp.blocker.global_position+=delta
 return true
func validate_relocated()->bool:
 if not moved:return false
 if lamp.source.global_position.distance_to(NEW_WICK)>.012 or support_shape.global_position.distance_to(old_support.origin+NEW_STOOL-OLD_STOOL)>.012:return fail("native source or original mesh-collision failed to follow")
 var space:=body.get_world_3d().direct_space_state
 var ex:Array[RID]=[body.get_rid(),lamp.blocker.get_rid()]
 for i in 17:
  var angle:=TAU*float(i)/16.
  var off:=Vector3(cos(angle),0.,sin(angle))*.094 if i<16 else Vector3.ZERO
  var p:=Vector3(NEW_STOOL.x,HEIGHT,NEW_STOOL.z)+off
  var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.06,p-Vector3.UP*.04,1,ex))
  if h.is_empty() or h.collider!=support or absf(Vector3(h.position).y-HEIGHT)>.012 or Vector3(h.normal).y<.95:return fail("actual 17 native seat support rays failed")
 var ray:=space.intersect_ray(PhysicsRayQueryParameters3D.create(lamp.source.global_position,PATCH,1,ex))
 if not ray.is_empty():return fail("new direct wick to original supported stone reflection changed/blocked")
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=lamp.blocker.get_child(0).shape;q.transform=lamp.blocker.global_transform;q.collision_mask=1;q.exclude=[body.get_rid(),lamp.blocker.get_rid(),support.get_rid()]
 if not space.intersect_shape(q,1).is_empty():return fail("actual elevated lamp intrudes other physical geometry")
 var a:=OLD_WICK-PATCH;var b:Vector3=lamp.source.global_position-PATCH
 ratio=clampf((b.y/pow(b.length(),3.))/(a.y/pow(a.length(),3.)),0.,1.)
 if ratio<.70:return fail("original hand reflection incoming physical estimate too weak")
 atmosphere.set_enabled(false)
 active=true
 lamp.report["actual_previous_floor"]=OLD_WICK
 lamp.report["lamp_base"]=lamp.lamp.global_position
 lamp.report["actual_wick_source"]=lamp.source.global_position
 lamp.report["actual_lamp_on_same_existing_supported_stool"]=true
 lamp.report["actual_five_floor_rays_clear"]=false
 data.merge({"actual_seat_support_rays":17,"actual_source":str(lamp.source.global_position),"actual_bounce_patch":str(PATCH),"actual_original_patch_direct_clear":true,"actual_inverse_square_cosine_ratio":ratio,"actual_existing_reflection_reused":true,"actual_stool_collision_ID_preserved":support_shape.shape.get_instance_id(),"actual_lamp_low":true,"active":true})
 tick(game)
 return true
func tick(host:Node3D)->void:
 if host!=game or not active:return
 # Original R52 owner is disabled; only this same existing bounce follows
 # the existing real wick clock with conservative newly estimated incoming ratio.
 var b:SpotLight3D=atmosphere.bounce
 var e:=.075*clampf(lamp.source.light_energy/.28,0.,1.2)*ratio if lamp.active and lamp.source.is_visible_in_tree() and not bool(game.get("dawn_installed")) else 0.
 b.light_energy=e;b.visible=e>.0001
 data["actual_reused_bounce_energy"]=e
func rollback()->void:
 if not moved:return
 active=false;moved=false
 stool.global_transform=old_stool;lamp.lamp.global_transform=old_lamp;lamp.blocker.global_transform=old_blocker;lamp.report=old_report.duplicate(true)
 atmosphere.set_enabled(old_enabled);atmosphere.bounce.light_energy=old_bounce_energy;atmosphere.bounce.visible=old_bounce_visible
 data["active"]=false;data["restored"]=true
func proof()->Dictionary:return data.duplicate(true)
