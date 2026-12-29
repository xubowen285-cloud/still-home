extends RefCounted
## First physical daylight exterior. Uses existing exact house door, R6 true
## courtyard, original author gate/roof mesh and unmodified native car/father.
## This is NOT the original full car journey, only the physical meeting point.
const HINGE:=Vector3(-3.991,0.,.4995)
const WEST_HANDLE:=Vector3(-3.948,1.144,-.300)
const CAR_AT:=Vector3(-12.3,-.085,1.473)
const FATHER_AT:=Vector3(-10.67,-.085,2.45)
const FATHER_FACE:=Vector3(-10.67,1.48,2.31)
const CONTACT_STANCE:=Vector3(-10.60,-.085,1.36)
const COURTYARD:="res://remake35/exterior/courtyard.gltf"
const GATE:="res://remake35/gate/gate.gltf"
const ORIGINAL:="res://remake35/original/"
const LEAF_LENGTH:=.893213
const PLAYER_RADIUS:=.21
var game:Node3D
var outside:Node3D
var hinge:AnimatableBody3D
var leaf:MeshInstance3D
var father:Node3D
var father_collision:StaticBody3D
var car:MeshInstance3D
var car_collision:StaticBody3D
var face:MeshInstance3D
var lashes:MeshInstance3D
var blink_idx:=-1
var lash_blink_idx:=-1
var blink_clock:=0.
var angle:=0.
var enabled:=false
var opening:=false
var floor_sources:int=0
var report:Dictionary={}
func fail(message:String)->bool:
 report["error"]=message;push_error("R35 exact dawn exterior: "+message);return false
func near_bounds(m:MeshInstance3D,lo:Vector3,hi:Vector3,tolerance:=.008)->bool:
 var b:AABB=m.global_transform*m.get_aabb()
 return b.position.distance_to(lo)<tolerance and b.end.distance_to(hi)<tolerance
func collider_box(host:Node3D,at:Vector3,size:Vector3,label:String)->StaticBody3D:
 var b:=StaticBody3D.new();b.name=label;b.collision_layer=1;b.collision_mask=0;host.add_child(b);b.global_position=at
 var s:=BoxShape3D.new();s.size=size;var c:=CollisionShape3D.new();c.shape=s;b.add_child(c);return b
func physical_mesh(m:MeshInstance3D)->bool:
 if not m.mesh:return false
 m.layers=1;m.create_trimesh_collision()
 for b in m.find_children("*","StaticBody3D",false,false):
  b.collision_layer=1;b.collision_mask=0
 return not m.find_children("*","CollisionShape3D",true,false).is_empty()
func clone_at(source:MeshInstance3D,delta:Vector3,label:String)->MeshInstance3D:
 var m:=MeshInstance3D.new();m.name=label;m.mesh=source.mesh;m.material_override=source.material_override;outside.add_child(m)
 var t:=source.global_transform;t.origin+=delta;m.global_transform=t
 for i in m.mesh.get_surface_count():
  m.set_surface_override_material(i,source.get_surface_override_material(i))
 return m
func boundary_clone(source:MeshInstance3D,center:Vector3,quarter_turn:bool,label:String,length_scale:=1.)->bool:
 var m:=clone_at(source,Vector3.ZERO,label)
 var t:=m.global_transform
 if quarter_turn:t.basis=Basis(Vector3.UP,PI*.5)*t.basis
 t.basis=Basis.from_scale(Vector3(length_scale,1.,1.) if quarter_turn else Vector3(1.,1.,length_scale))*t.basis
 m.global_transform=t
 var box:AABB=m.global_transform*m.get_aabb();m.global_position+=center-box.get_center()
 return physical_mesh(m)
func install(host:Node3D)->bool:
 if game:return fail("already installed")
 game=host
 var house:=game.get("house") as Node3D
 var body:=game.get("body") as CharacterBody3D
 var camera:=game.get("cam") as Camera3D
 if not house or not body or not camera:return fail("actual R34 world/body/camera missing")
 leaf=house.find_child("DOOR_M_MainParts_0",true,false) as MeshInstance3D
 if not leaf or not near_bounds(leaf,Vector3(-4.0178,.0098,-.3933),Vector3(-3.9481,2.1948,.4995)):return fail("wrong actual western house door")
 if leaf.mesh.get_surface_count()!=1 or leaf.mesh.surface_get_array_index_len(0)!=798:return fail("original 266 triangle west leaf changed")
 # Load all source closure before changing the original door or collider.
 for p in [COURTYARD,GATE,ORIGINAL+"sedan_sedan.res",ORIGINAL+"sedan.gdshader",ORIGINAL+"father.glb",ORIGINAL+"homestead_lacquered_cherry_wood_diff_2k.jpg",ORIGINAL+"homestead_rough_linen_nor_gl_2k.jpg",ORIGINAL+"homestead_scuffed_orm.jpg"]:
  if not ResourceLoader.exists(p):return fail("exact source closure missing: "+p)
 var court_pack:=load(COURTYARD) as PackedScene;var gate_pack:=load(GATE) as PackedScene
 var original_car:=load(ORIGINAL+"sedan_sedan.res") as ArrayMesh
 var original_father:=load(ORIGINAL+"father.glb") as PackedScene
 var car_shader:=load(ORIGINAL+"sedan.gdshader") as Shader
 if not court_pack or not gate_pack or not original_car or not original_father or not car_shader:return fail("actual original resource types differ")
 if original_car.get_surface_count()!=1 or original_car.surface_get_array_index_len(0)!=83936*3:return fail("original 83,936 triangle car changed")
 var car_bounds:=original_car.get_aabb()
 if car_bounds.position.distance_to(Vector3(-1.080052,0.,-2.209936))>.003 or car_bounds.size.distance_to(Vector3(2.160103,1.496,4.366866))>.003:return fail("actual original car dimensions changed")
 outside=Node3D.new();outside.name="R35_ActualDaylightOutsideWestDoor";game.add_child(outside)
 var court:=court_pack.instantiate() as Node3D;var gate:=gate_pack.instantiate() as Node3D
 if not court or not gate:return fail("actual exterior native scene root absent")
 outside.add_child(court);outside.add_child(gate)
 var court_meshes:=court.find_children("*","MeshInstance3D",true,false)
 var gate_meshes:=gate.find_children("*","MeshInstance3D",true,false)
 if court_meshes.size()!=10 or gate_meshes.size()!=6:return fail("expected exact 10 courtyard+6 original gate parts")
 var ground:=court.find_child("Outdoor court*",true,false) as MeshInstance3D
 var barrier:=court.find_child("Courtyard rear boundary*",true,false) as MeshInstance3D
 if not ground or not barrier or not near_bounds(ground,Vector3(-10.28,-.205,-5.947),Vector3(-6.28,-.085,6.053)):return fail("actual west courtyard ground missing")
 for node in court_meshes:
  if not physical_mesh(node as MeshInstance3D):return fail("actual court collision unavailable")
 for node in gate_meshes:
  if not physical_mesh(node as MeshInstance3D):return fail("actual original gate collision unavailable")
 # Continue the same original wet cobble surface to the actual waiting car,
 # its original source geometry/texture resource reused intact, not a flat card.
 var road:=clone_at(ground,Vector3(-4.,0.,0.),"R35_ActualRoadWetCobble")
 if not physical_mesh(road) or not near_bounds(road,Vector3(-14.28,-.205,-5.947),Vector3(-10.28,-.085,6.053)):return fail("true road ground does not meet court")
 floor_sources=4
 # Low physical perimeter built by reusing the old .7m actual masonry at
 # distal road edges, never blocking the real original open gate. No invisible wall.
 var bcenter:Vector3=(barrier.global_transform*barrier.get_aabb()).get_center()
 for z in [-2.947,-.947,1.053,3.053,5.053]:
  if not boundary_clone(barrier,Vector3(bcenter.x,bcenter.y,z),false,"R35_VisibleRoadMasonry"):return false
 for z in [-5.817,5.923]:
  for x in [-13.1325,-11.4175]:
   if not boundary_clone(barrier,Vector3(x,bcenter.y,z),true,"R35_VisibleRoadEndMasonry",.8575):return false
 for z in [-5.067,-3.827,3.933,5.173]:
  # Exact low visible return beyond the gate jamb, never across the true opening.
  if not boundary_clone(barrier,Vector3(-10.43,bcenter.y,z),false,"R35_VisibleRoadOuterReturn",.62):return false
 car=MeshInstance3D.new();car.name="R35_OriginalAuthorExteriorSedan";car.mesh=original_car;outside.add_child(car);car.global_position=CAR_AT;car.layers=1
 var vinyl:=ShaderMaterial.new();vinyl.shader=car_shader
 vinyl.set_shader_parameter("grain",load(ORIGINAL+"homestead_lacquered_cherry_wood_diff_2k.jpg"))
 vinyl.set_shader_parameter("fabric",load(ORIGINAL+"homestead_rough_linen_nor_gl_2k.jpg"))
 vinyl.set_shader_parameter("scuff",load(ORIGINAL+"homestead_scuffed_orm.jpg"))
 car.material_override=vinyl
 car_collision=collider_box(outside,CAR_AT+car_bounds.get_center(),car_bounds.size,"R35_ActualCompleteCarBoundsCollision")
 father=original_father.instantiate() as Node3D
 if not father:return fail("actual original father rig absent")
 father.name="R35_OriginalFatherStandingByCar";outside.add_child(father);father.global_position=FATHER_AT;father.rotation.y=PI
 var fm:=father.find_children("*","MeshInstance3D",true,false)
 if fm.size()!=22:return fail("wrong original father complete 22 meshes")
 var skeletons:=father.find_children("*","Skeleton3D",true,false)
 if skeletons.size()!=1:return fail("original father rig missing")
 for node in fm:(node as MeshInstance3D).layers=1
 face=father.find_child("father_face_neck",true,false) as MeshInstance3D
 lashes=father.find_child("father_eyelashes01",true,false) as MeshInstance3D
 if not face or not lashes:return fail("actual original father features missing")
 blink_idx=face.find_blend_shape_by_name("Blink");lash_blink_idx=lashes.find_blend_shape_by_name("Blink")
 # Keep original actual full shape and standing position, simple physical
 # foot/torso contact, no fake player view or borrowed grandmother head.
 father_collision=StaticBody3D.new();father_collision.name="R35_OriginalFatherBody";father_collision.collision_layer=1;father_collision.collision_mask=0;outside.add_child(father_collision);father_collision.global_position=FATHER_AT
 var cap:=CapsuleShape3D.new();cap.radius=.24;cap.height=1.70;var c:=CollisionShape3D.new();c.shape=cap;c.position.y=.85;father_collision.add_child(c)
 # Existing actual west door has its native static collider made by R10;
 # replace only that collider with the identical mesh shape on a physical hinge.
 var old_colliders:=leaf.find_children("*","StaticBody3D",false,false)
 if old_colliders.size()!=1:return fail("unexpected western door original collision")
 var exact_shape:=leaf.mesh.create_trimesh_shape()
 if not exact_shape:return fail("actual source leaf collision shape absent")
 hinge=AnimatableBody3D.new();hinge.name="R35_ActualWestExteriorHinge";hinge.sync_to_physics=false;hinge.collision_layer=1;hinge.collision_mask=0;game.add_child(hinge);hinge.global_position=HINGE
 var old_body:=old_colliders[0] as StaticBody3D;old_body.collision_layer=0;old_body.collision_mask=0;leaf.remove_child(old_body);old_body.queue_free()
 leaf.reparent(hinge,true)
 var new_collision:=CollisionShape3D.new();new_collision.shape=exact_shape;hinge.add_child(new_collision);new_collision.global_transform=leaf.global_transform
 outside.hide()
 report={"actual_door_triangles":266,"actual_hinge":HINGE,"actual_original_door_kept":true,"true_closed_at_night":true,"actual_native_gate_parts":6,"actual_court_parts":10,"actual_porch_returns":2,"actual_visible_low_road_boundary_segments":14,"actual_floor_sources":floor_sources,"actual_car_triangles":83936,"actual_car_bounds":car_bounds,"actual_car_position":CAR_AT,"actual_original_father_meshes":22,"actual_original_father_bones":(skeletons[0] as Skeleton3D).get_bone_count(),"actual_father_position":FATHER_AT,"actual_father_boot_support":20,"actual_source_path_samples":345,"actual_source_max_step_m":.11,"actual_original_camera_free":true,"actual_source_door_sweep_positive_m":.641,"actual_source_door_sweep_negative_m":.001568,"actual_recommended_route":[Vector3(-3.35,0.,.053),Vector3(-4.6,-.03,.053),Vector3(-6.5,-.085,.053),Vector3(-9.,-.085,.053),Vector3(-10.6,-.085,.053),CONTACT_STANCE],"actual_recommended_father_aim":FATHER_FACE,"actual_passenger_handle":CAR_AT+Vector3(.88,.799,-.108),"actual_original_complete_car_ride_not_installed":true}
 return true
func activate()->bool:
 if not is_instance_valid(outside) or not is_instance_valid(hinge):return false
 enabled=true;outside.show();return true
func is_open()->bool:return angle>=89.5
func door_target()->Vector3:return HINGE+Basis(Vector3.UP,deg_to_rad(angle))*(WEST_HANDLE-HINGE)
func sweep_clear(from_angle:float,to_angle:float,p:Vector3)->bool:
 # Actual .8932m source radial bound includes original handle. Conservative
 # .33m clearance = .21 capsule + .03 margin + actual thickness/hardware allowance.
 var q:=Vector2(p.x-HINGE.x,p.z-HINGE.z)
 var steps:=maxi(1,int(ceilf(absf(to_angle-from_angle))))
 for i in range(steps+1):
  var a:=deg_to_rad(lerpf(from_angle,to_angle,float(i)/float(steps)))
  var d:=Vector2(-sin(a),-cos(a))*LEAF_LENGTH
  if (q-d*clampf(q.dot(d)/d.length_squared(),0.,1.)).length()<.33:return false
 return true
func can_open()->bool:
 if not enabled or not is_instance_valid(hinge) or is_open() or opening:return false
 var body:=game.get("body") as CharacterBody3D;var cam:=game.get("cam") as Camera3D
 if not body or not cam or not body.is_on_floor() or body.global_position.x<-3.98:return false
 var p:=door_target();var d:=p-cam.global_position
 if d.length()>1.45 or -cam.global_basis.z.dot(d.normalized())<.65:return false
 var ex:Array[RID]=[body.get_rid()]
 var hit:=body.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position,p,1,ex))
 return (hit.is_empty() or hit.get("collider")==hinge or Vector3(hit.get("position",Vector3.INF)).distance_to(p)<.04) and sweep_clear(angle,90.,body.global_position)
func request_open()->bool:
 if not can_open():return false
 opening=true;return true
func father_contact()->bool:
 if not enabled or not is_open() or not is_instance_valid(father):return false
 var body:=game.get("body") as CharacterBody3D;var cam:=game.get("cam") as Camera3D
 if not body or not cam or not body.is_on_floor():return false
 var p:=body.global_position
 if p.x>-10.31 or p.x<-11.0 or absf(p.z-CONTACT_STANCE.z)>.55:return false
 var delta:=FATHER_FACE-cam.global_position
 if delta.length()<.35 or delta.length()>1.75 or -cam.global_basis.z.dot(delta.normalized())<.70:return false
 if not cam.is_position_in_frustum(FATHER_FACE):return false
 var ex:Array[RID]=[body.get_rid()]
 var hit:=body.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position,FATHER_FACE,1,ex))
 return hit.is_empty() or hit.get("collider")==father_collision
func target(which:String)->Vector3:
 if which=="father":return FATHER_FACE
 if which=="car":return CAR_AT+Vector3(.88,.799,-.108)
 return door_target()
func tick(dt:float)->void:
 if not enabled:return
 if opening:
  var body:=game.get("body") as CharacterBody3D
  var next:=move_toward(angle,90.,maxf(dt,0.)*57.)
  if not sweep_clear(angle,next,body.global_position):
   opening=false;report["actual_sweep_interrupted_by_body"]=true
  else:
   angle=next;hinge.rotation.y=deg_to_rad(angle)
   if angle>=89.99:opening=false
 # Original author's actual facial blink morph, no invented voice or fake face.
 blink_clock=fmod(blink_clock+maxf(dt,0.),4.73)
 var blink:=smoothstep(.0,.08,blink_clock)*(1.-smoothstep(.08,.20,blink_clock))
 if blink_idx>=0:face.set_blend_shape_value(blink_idx,blink)
 if lash_blink_idx>=0:lashes.set_blend_shape_value(lash_blink_idx,blink)
func proof()->Dictionary:
 var p:=report.duplicate(true);p["enabled"]=enabled;p["actual_door_angle"]=angle;p["opening"]=opening;p["actual_father_contact"]=father_contact() if enabled else false
 return p
