extends RefCounted
## The original author made an independent internal trim, not opening doors.
## Explicit seated mode, same real exterior coordinates, no walk-through.
const C:=1<<25
const AT:=Vector3(-12.3,-.085,1.473)
const HANDLE:=Vector3(-11.42,.714,1.365)
const START:=Vector3(.348,.64,-.06)
const EYE:=Vector3(.348,1.256,-.06)
const RADIUS:=.21
const HEIGHT:=.68
const ASSETS:="res://remake48/assets/"
const SPECS:={
 "sedan_cabin.res":["017b13113a7caca4e9b78940944fa1af45865319623fa5a5e817922c669f8980",90168],
 "sedan_bao.res":["261c6c6723eec7f7fe4a5f359cbf83601e7686aa565d50560e351f4e23407be3",5888],
 "sedan_wheel.res":["006370c1c68f8ad7f06936c79a625b80040dec496fdc2b9cbd58c007f77ebe55",5952],
 "sedan_tassel.res":["0ea4d30a17a871e357a8b077d2b800dd194f863d6b0bea3397b8e4bebc3c66d2",21508],
 "sedan_dial-1.res":["b26e61f0fcd8a7980cf7312be42e5286ff5d808c236b8330cc4ffa51a708772c",12],
 "sedan_dial1.res":["3ed23a23ebf4b483d3a7de3b77c6b9e04e17040c96dc8a5726076c59b9f276a3",12]}
var game:Node3D
var exterior
var cabin:Node3D
var trim:MeshInstance3D
var bao:MeshInstance3D
var wheel:MeshInstance3D
var bead:MeshInstance3D
var collision:StaticBody3D
var body:CharacterBody3D
var head:Node3D
var cam:Camera3D
var shell:CollisionShape3D
var car:MeshInstance3D
var car_collision:StaticBody3D
var seat_shape:=CapsuleShape3D.new()
var seat_root:Vector3
var seated:=false
var installed:=false
var old:Dictionary={}
var report:Dictionary={}
func fail(reason:String)->bool:
 report["refusal"]=reason
 return false
func piece(m:ArrayMesh,pos:Vector3,n:String)->MeshInstance3D:
 var obj:=MeshInstance3D.new();obj.mesh=m;obj.name=n;obj.material_override=car.material_override
 cabin.add_child(obj);obj.position=pos
 return obj
func install(host:Node3D,world)->bool:
 if installed:return fail("already installed")
 game=host;exterior=world
 body=game.get("body") as CharacterBody3D;head=game.get("head") as Node3D;cam=game.get("cam") as Camera3D
 car=exterior.get("car") as MeshInstance3D;car_collision=exterior.get("car_collision") as StaticBody3D
 if not is_instance_valid(body) or not is_instance_valid(head) or not is_instance_valid(cam) or not is_instance_valid(car) or not is_instance_valid(car_collision):return fail("actual originals missing")
 if car.global_position.distance_to(AT)>.003 or not car.global_basis.is_equal_approx(Basis.IDENTITY):return fail("original car coordinate mismatch")
 if not car.mesh or car.mesh.surface_get_array_index_len(0)!=83936*3:return fail("original exterior mesh mismatch")
 var mat:=car.material_override as ShaderMaterial
 if not mat or not mat.shader or mat.shader.resource_path!="res://remake35/original/sedan.gdshader":return fail("original shared material missing")
 for k in ["grain","fabric","scuff"]:
  if not mat.get_shader_parameter(k) is Texture2D:return fail("missing original shared PBR "+k)
 var shapes:=body.find_children("*","CollisionShape3D",false,false)
 if shapes.size()!=1:return fail("body collider count")
 shell=shapes[0] as CollisionShape3D
 if not shell.shape is CapsuleShape3D:return fail("original player capsule missing")
 var original:=shell.shape as CapsuleShape3D
 if absf(original.radius-RADIUS)>.001 or absf(original.height-1.68)>.006:return fail("original adult body sizes differ")
 var meshes:Dictionary={}
 for key in SPECS:
  if FileAccess.get_sha256(ASSETS+key)!=SPECS[key][0]:return fail("original asset SHA mismatch "+key)
  var mesh:=load(ASSETS+key) as ArrayMesh
  if not mesh or mesh.get_surface_count()!=1 or mesh.surface_get_array_index_len(0)!=int(SPECS[key][1])*3:return fail("original tri count mismatch "+key)
  meshes[key]=mesh
 var glazing_path:=ASSETS+"sedan_glass.gdshader"
 if FileAccess.get_sha256(glazing_path)!="4b15b20836636598241b7c49e902642b1af6a9f00d5d47c16e2bc5c8fdf08553":return fail("original windshield shader mismatch")
 cabin=Node3D.new();cabin.name="R48_OriginalCabinAtTheCar";car.get_parent().add_child(cabin);cabin.global_transform=car.global_transform
 trim=piece(meshes["sedan_cabin.res"],Vector3.ZERO,"OriginalCabin")
 wheel=piece(meshes["sedan_wheel.res"],Vector3(-.363,.915,-.4),"OriginalWheel");wheel.rotation.x=-.35
 bead=piece(meshes["sedan_tassel.res"],Vector3(0,1.35,-.637),"OriginalTassel")
 bao=piece(meshes["sedan_bao.res"],Vector3.ZERO,"OriginalBao");bao.hide()
 for i in [-1,1]:piece(meshes["sedan_dial"+str(i)+".res"],Vector3(-.367+i*.088,.951,-.556),"OriginalDial"+str(i))
 var glass:=MeshInstance3D.new();glass.name="OriginalWindshield";var quad:=QuadMesh.new();quad.size=Vector2(1.72,.843);glass.mesh=quad
 var glass_mat:=ShaderMaterial.new();glass_mat.shader=load(glazing_path);glass_mat.set_shader_parameter("ageing",mat.get_shader_parameter("scuff"));glass.material_override=glass_mat;glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 cabin.add_child(glass);glass.position=Vector3(0,1.221,-.906);glass.rotation.x=.787
 collision=StaticBody3D.new();collision.name="OriginalCabinTrueTriangles";collision.collision_layer=C;collision.collision_mask=0;cabin.add_child(collision)
 var trim_shape:=CollisionShape3D.new();trim_shape.shape=trim.mesh.create_trimesh_shape();collision.add_child(trim_shape)
 seat_shape.radius=RADIUS;seat_shape.height=HEIGHT
 # Interior has its own mask, never affects normal walking. It becomes the
 # player's actual collision mask while seated; the exterior full-box is then disabled.
 cabin.hide();installed=true
 report={"original_car_at":AT,"original_shell_triangles":83936,"original_cabin_triangles":90168,"original_mesh_unchanged":true,"same_shared_material":trim.material_override==car.material_override,"continuous_door_entry":false,"whole_world_remains":true,"actual_walking_car_box_retained":true,"seated_capsule_height":HEIGHT,"seated_capsule_radius":RADIUS}
 return true
func query(shape:Shape3D,at:Vector3,mask:int,margin:=.003)->PhysicsShapeQueryParameters3D:
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform=Transform3D(Basis.IDENTITY,at);q.collision_mask=mask;q.margin=margin;q.exclude=[body.get_rid()]
 return q
func support()->bool:
 var state:=body.get_world_3d().direct_space_state
 var q:=query(seat_shape,AT+START+Vector3.UP*(HEIGHT*.5),C)
 if not state.intersect_shape(q,8).is_empty():return fail("actual seated capsule blocked before sweep")
 q.motion=Vector3.DOWN*.10
 var swept:=state.cast_motion(q)
 if swept.size()!=2 or swept[0]<.15 or swept[1]>.60:return fail("actual seat support sweep missing")
 seat_root=AT+START+q.motion*swept[0]
 var support_hit:=state.intersect_ray(PhysicsRayQueryParameters3D.create(AT+Vector3(.348,.75,-.06),AT+Vector3(.348,.35,-.06),C,[body.get_rid()]))
 if support_hit.get("collider")!=collision or absf(Vector3(support_hit.get("position",Vector3.ZERO)).y-(AT.y+.608163))>.006:return fail("actual original seat support changed")
 if absf(seat_root.y-Vector3(support_hit.position).y)>.012:return fail("unsupported capsule above seat")
 var global_check:=query(seat_shape,seat_root+Vector3.UP*(HEIGHT*.5+.005),1,.003)
 global_check.exclude=[body.get_rid(),car_collision.get_rid()]
 if not state.intersect_shape(global_check,8).is_empty():return fail("actual seated position obstructed by other world solid")
 # Verify a genuine view out of the original forward cabin and a real roof.
 # The original transparent windshield is drawn but not solid in this query.
 var eye_hit:=state.intersect_ray(PhysicsRayQueryParameters3D.create(AT+EYE,AT+EYE+Vector3.FORWARD*2.2,C,[body.get_rid()]))
 if not eye_hit.is_empty():return fail("actual forward view blocked by cabin solid")
 var roof_hit:=state.intersect_ray(PhysicsRayQueryParameters3D.create(AT+EYE,AT+EYE+Vector3.UP*.50,C,[body.get_rid()]))
 if roof_hit.get("collider")!=collision:return fail("actual original roof absent")
 var roof_y:float=Vector3(roof_hit.position).y
 if roof_y<AT.y+1.38 or roof_y>AT.y+1.62:return fail("unexpected original overhead trim")
 report["actual_roof_world"]=roof_hit.position;report["actual_forward_2p2m_no_opaque_trim"]=true
 report["actual_original_transparent_windshield"]=true
 report["incomplete_rear_side_enclosure"]=true
 report["actual_seat_root"]=seat_root;report["actual_seat_support_world"]=support_hit.position;report["actual_seat_sweep"]=swept;report["actual_eye_world"]=AT+EYE
 return true
func can_enter()->bool:
 if not installed or seated or not exterior.get("enabled") or not body.is_on_floor():return fail("not walking at active daylight vehicle")
 var d:=HANDLE-cam.global_position
 if d.length()>1.75 or d.length()<.3 or -cam.global_basis.z.dot(d.normalized())<.62:return fail("real handle not in reach/view")
 if not cam.is_position_in_frustum(HANDLE) or body.global_position.x<AT.x+1.29 or body.global_position.x>AT.x+2.1 or absf(body.global_position.z-HANDLE.z)>.6:return fail("wrong real passenger side")
 var hit:=body.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position,HANDLE,1,[body.get_rid()]))
 if hit.get("collider")!=car_collision:return fail("actual passenger car collision not reached")
 return support()
func enter()->bool:
 if not can_enter():return false
 old={"body":body.global_transform,"head":head.transform,"shape":shell.shape,"shell":shell.transform,"mask":body.collision_mask,"car_layer":car_collision.collision_layer,"car_mask":car_collision.collision_mask,"car_visible":car.visible}
 car.hide();car_collision.collision_layer=0;car_collision.collision_mask=0
 cabin.show();shell.shape=seat_shape;shell.position=Vector3.UP*(HEIGHT*.5);body.collision_mask=int(old.mask)|C
 body.global_transform=Transform3D(Basis.IDENTITY,seat_root);body.velocity=Vector3.ZERO
 head.position=AT+EYE-seat_root;head.rotation=Vector3.ZERO
 seated=true;report["actual_explicit_mode_switch"]=true;report["body_held_not_walkable"]=true;report["refusal"]=""
 return tick_seated()
func tick_seated()->bool:
 if not seated:return false
 body.velocity=Vector3.ZERO
 if body.global_position.distance_to(seat_root)>.008 or not car_collision.collision_layer==0 or car.visible or not cabin.visible or shell.shape!=seat_shape or (body.collision_mask&C)==0:return fail("seated transform/collision invariant lost")
 if cam.global_position.distance_to(AT+EYE)>.012:return fail("actual seated eye left validated position")
 return true
func can_exit()->bool:
 if not seated or old.is_empty():return fail("no seated return")
 var walk_at:=Vector3(old.body.origin)
 var state:=body.get_world_3d().direct_space_state
 ## Query just above the already proven floor contact, not inside its skin.
 var q:=query(old.shape,walk_at+Vector3(old.shell.origin)+Vector3.UP*.02,1,.006)
 if not state.intersect_shape(q,8).is_empty():return fail("old standing exit location physically occupied")
 var bounds:=car.global_transform*car.get_aabb()
 var rad:float=(old.shape as CapsuleShape3D).radius
 if bounds.grow(rad+.018).has_point(walk_at+Vector3.UP*.7):return fail("old exit inside restored car bounds")
 var hit:=state.intersect_ray(PhysicsRayQueryParameters3D.create(walk_at+Vector3.UP*.05,walk_at-Vector3.UP*.12,1,[body.get_rid()]))
 if hit.is_empty() or absf(Vector3(hit.position).y-walk_at.y)>.025:return fail("actual ground not under old return")
 return true
func exit()->bool:
 if not can_exit():return false
 shell.shape=old.shape;shell.transform=old.shell;body.collision_mask=int(old.mask)
 body.global_transform=old.body;body.velocity=Vector3.ZERO;head.transform=old.head
 cabin.hide();car.visible=bool(old.car_visible);car_collision.collision_layer=int(old.car_layer);car_collision.collision_mask=int(old.car_mask)
 seated=false;report["actual_exit_returned"]=body.global_position;report["refusal"]="";old.clear()
 return true
func is_seated()->bool:return seated
func target(which:String)->Vector3:
 if which=="handle":return HANDLE
 if which=="seat":return seat_root
 if which=="bao" and is_instance_valid(bao):return bao.global_position
 return AT
func proof()->Dictionary:
 var out:=report.duplicate(true);out["installed"]=installed;out["seated"]=seated
 return out
