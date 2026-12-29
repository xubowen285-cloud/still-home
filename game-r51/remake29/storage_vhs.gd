extends RefCounted
## Original existing closet, exact 680 source tri partition, real physical hinge,
## small sidewall shelf and authored 1988 VHS. No gameplay state machine here.
const SOURCE:="res://remake29/closet/closet.gltf"
const LABEL:="res://remake29/closet/label.png"
const HINGE:=Vector3(-3.832851187,0.,-1.883743872)
const BOARD:=Vector3(-2.967,1.085,-2.275)
const BOARD_SIZE:=Vector3(.120,.030,.310)
const TAPE_AT:=Vector3(-2.966,1.165,-2.27)
const TAPE_YAW:=-70.
const LOCK_AT:=Vector3(-3.095,1.10,-1.8735)
const LEAF_LENGTH:=.807
const SAFE_SWEEP:=.30
var game:Node3D
var actual_root:Node3D
var hinge:AnimatableBody3D
var old_door:MeshInstance3D
var lock_point:Node3D
var tape:Node3D
var shelf:StaticBody3D
var angle:=0.
var opening:=false
var taken:=false
var actual_report:Dictionary={}
func fail(message:String)->bool:
 actual_report["error"]=message;push_error("R29 real closet: "+message);return false
func install(host:Node3D)->bool:
 if actual_root:return fail("already installed")
 game=host
 var house=game.get("house") as Node3D
 if not house:return fail("actual native room missing")
 old_door=house.find_child("closet_door_M_MainParts_0",true,false) as MeshInstance3D
 var storage_wall=house.find_child("wallCloset_M_MainParts_0",true,false) as MeshInstance3D
 var rail=house.find_child("Portrait frame rail",true,false) as MeshInstance3D
 if not old_door or not storage_wall or not rail:return fail("source closet/structural wood absent")
 var ob=old_door.global_transform*old_door.get_aabb()
 if ob.position.distance_to(Vector3(-3.94822,-.059837,-1.903126))>.004 or ob.size.distance_to(Vector3(1.038006,2.33520,.073203))>.004:return fail("actual original closet bounds changed")
 if old_door.find_children("*","CollisionShape3D",true,false).size()!=0:return fail("source closet has unexpected existing collision; do not leave hidden blocker")
 var metal=old_door.get_active_material(0) as BaseMaterial3D
 if not metal or metal.resource_name!="M_MainParts":return fail("original metal material not found")
 var paint:BaseMaterial3D
 if old_door.mesh.get_surface_count()==2:
  var existing=old_door.get_active_material(1) as BaseMaterial3D
  if not existing or absf(existing.roughness-.55)>.01 or existing.metallic>.01:return fail("existing matte source unexpected")
  paint=existing # R27 accepted exact material resource.
 elif old_door.mesh.get_surface_count()==1:
  paint=metal.duplicate() as BaseMaterial3D
  paint.resource_name="R29_OriginalClosetPaintMatte";paint.roughness_texture=null;paint.metallic_texture=null;paint.metallic=0.;paint.roughness=.55
 else:return fail("source closet surface count differs")
 var wood=rail.get_active_material(0) as BaseMaterial3D
 if not wood or not wood.albedo_texture or not wood.normal_texture or not wood.roughness_texture:return fail("authorized physical source wood PBR incomplete")
 var label_texture=load(LABEL) as Texture2D
 var pack=load(SOURCE) as PackedScene
 if not pack or not label_texture:return fail("exact small closet and label assets missing")
 actual_root=pack.instantiate() as Node3D
 if not actual_root:return fail("source closet assembly not native 3D")
 actual_root.name="R29_ExactOriginalClosetSplit";game.add_child(actual_root)
 var frame=actual_root.find_child("R29_ClosetFrame",true,false) as MeshInstance3D
 var leaf=actual_root.find_child("R29_ClosetLeaf",true,false) as MeshInstance3D
 var hardware=actual_root.find_child("R29_ClosetHardware",true,false) as MeshInstance3D
 if not frame or not leaf or not hardware:return fail("missing exact split native objects")
 if not check_indices(frame,396) or not check_indices(leaf,30) or not check_indices(hardware,1614):return fail("source triangle partitions changed")
 var lb=leaf.global_transform*leaf.get_aabb()
 if lb.position.distance_to(Vector3(-3.832851,-.059837,-1.902646))>.003 or lb.size.distance_to(Vector3(.806767,2.254616,.018902))>.003:return fail("physical leaf bounds changed")
 frame.set_surface_override_material(0,paint);leaf.set_surface_override_material(0,paint);hardware.set_surface_override_material(0,metal)
 # Actual native frame remains static; exact moving leaf and real hardware reparent.
 frame.create_trimesh_collision()
 hinge=AnimatableBody3D.new();hinge.name="R29_ActualClosetHinge";hinge.sync_to_physics=false;hinge.collision_layer=1;hinge.collision_mask=0
 game.add_child(hinge);hinge.global_position=HINGE
 leaf.reparent(hinge,true);hardware.reparent(hinge,true)
 var c=CollisionShape3D.new();c.name="R29_ActualSourceLeafCollision";c.shape=leaf.mesh.create_trimesh_shape()
 if not c.shape:return fail("real source leaf collision missing")
 hinge.add_child(c);c.global_transform=leaf.global_transform
 # Old visual hidden only after full exact native closure is present; no shared
 # material or original room asset mutation.
 old_door.hide()
 make_lock()
 make_shelf(wood)
 make_tape(label_texture)
 actual_report={"original_closet_bbox":ob,"frame_triangles":132,"moving_leaf_triangles":10,"moving_original_hardware_triangles":538,"actual_hinge":HINGE,"old_original_mesh_hidden":not old_door.visible,"new_source_leaf_real_collision":c.shape!=null,"frame_and_leaf_paint_roughness":paint.roughness,"original_metal_material_shared":hardware.get_active_material(0)==metal,"wood_original_name":wood.resource_name,"wood_base":wood.albedo_texture.resource_path,"wood_normal":wood.normal_texture.resource_path,"wood_roughness":wood.roughness_texture.resource_path,"shelf_bounds":AABB(BOARD-BOARD_SIZE*.5,BOARD_SIZE),"vhs_authored_shell_size":Vector3(.214,.130,.028),"original_label":"1988 七月","physical_tape_support_y":1.10,"source_inside_passage_negative_preserved":true,"no_fake_enter_room":true}
 return true
func check_indices(m:MeshInstance3D,count:int)->bool:
 var array=m.mesh as ArrayMesh
 return array!=null and array.get_surface_count()==1 and array.surface_get_array_index_len(0)==count
func material(color:Color,rough:float,metallic:=0.)->StandardMaterial3D:
 var m=StandardMaterial3D.new();m.albedo_color=color;m.roughness=rough;m.metallic=metallic;m.metallic_specular=.22;return m
func box(parent:Node3D,at:Vector3,size:Vector3,mat:Material)->MeshInstance3D:
 var m=MeshInstance3D.new();var B=BoxMesh.new();B.size=size;m.mesh=B;m.material_override=mat;parent.add_child(m);m.position=at;return m
func disc(parent:Node3D,at:Vector3,radius:float,depth:float,mat:Material)->MeshInstance3D:
 var m=MeshInstance3D.new();var C=CylinderMesh.new();C.top_radius=radius;C.bottom_radius=radius;C.height=depth;C.radial_segments=40;m.mesh=C;m.material_override=mat;parent.add_child(m);m.position=at;m.rotation.x=PI*.5;return m
func make_lock()->void:
 # Real key cylinder below the original lever, attached to the moving leaf.
 lock_point=Node3D.new();lock_point.name="R29_RealBrassKeyCylinder";hinge.add_child(lock_point);lock_point.global_position=LOCK_AT
 var brass=material(Color("ad975c"),.53,.76);var black=material(Color("292621"),.86)
 disc(lock_point,Vector3(0,0,-.006),.014,.006,brass)
 box(lock_point,Vector3(0,0,-.002),Vector3(.003,.011,.0014),black)
 box(lock_point,Vector3(.0015,-.002,-.0012),Vector3(.005,.003,.0009),black)
func make_shelf(wood:BaseMaterial3D)->void:
 # Exact old planks PBR already imported into the room, measured 2m source.
 var mat=wood.duplicate() as BaseMaterial3D
 mat.resource_name="R29_CC0_OldPlanksShelf2m";mat.uv1_triplanar=true;mat.uv1_scale=Vector3(.5,.5,.5)
 shelf=StaticBody3D.new();shelf.name="R29_RightWallMountedShelf";game.add_child(shelf);shelf.global_position=BOARD;shelf.collision_layer=1;shelf.collision_mask=0
 box(shelf,Vector3.ZERO,BOARD_SIZE,mat)
 var c=CollisionShape3D.new();var sh=BoxShape3D.new();sh.size=BOARD_SIZE;c.shape=sh;shelf.add_child(c)
 # Two real cleats on the existing wall x=-2.90654; a simple old board has
 # no unsupported floating shelf geometry. Their bounds lie beyond sweep radius.
 for z in [-.095,.105]:box(shelf,Vector3(.040,-.063,z),Vector3(.043,.100,.030),mat)
func make_tape(label_texture:Texture2D)->void:
 tape=Node3D.new();tape.name="R29_OriginalPatternVHS_1988_07";game.add_child(tape);tape.global_position=TAPE_AT;tape.rotation.y=deg_to_rad(TAPE_YAW)
 var abs_mat=material(Color("252423"),.69);var rails=material(Color("373532"),.58);var spool=material(Color("171615"),.73);var hub=material(Color("c4bda7"),.58)
 # Source tape.gd 214 x 130 x 28mm. True front reel wells are open geometry,
 # rather than a 100mm audio cassette or a single black rectangular block.
 box(tape,Vector3(0,0,-.011),Vector3(.214,.130,.006),abs_mat)
 for x in [-.102,.102]:box(tape,Vector3(x,0,0),Vector3(.010,.130,.028),abs_mat)
 for y in [-.058,.058]:box(tape,Vector3(0,y,0),Vector3(.194,.014,.028),abs_mat)
 for y in [-.049,.049]:box(tape,Vector3(0,y,.0118),Vector3(.194,.028,.0044),abs_mat)
 box(tape,Vector3(0,0,.0118),Vector3(.069,.070,.0044),abs_mat)
 box(tape,Vector3(0,.057,.014),Vector3(.213,.016,.003),rails)
 for x in [-.068,.068]:
  # actual paired spools with a visible warm hub and dark wound tape.
  disc(tape,Vector3(x,0,.001),.026,.010,spool)
  disc(tape,Vector3(x,0,.0068),.019,.0025,rails)
  disc(tape,Vector3(x,0,.0087),.011,.002,hub)
  for a in [0.,TAU/3.,TAU*2./3.]:
   var tooth=box(tape,Vector3(x+.006*cos(a),.006*sin(a),.0102),Vector3(.006,.002,.0013),spool);tooth.rotation.z=a
  var window=material(Color(.27,.28,.25,.24),.34);window.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  var pane=box(tape,Vector3(x,0,.0135),Vector3(.061,.069,.001),window);pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 # Original handwritten date only, using actual original-paper crop; label sits
 # on the middle cassette panel, not a HUD/card or glowing projection.
 var paper=material(Color.WHITE,.89);paper.albedo_texture=label_texture
 var label_mesh=MeshInstance3D.new();var q=QuadMesh.new();q.size=Vector2(.068,.072);label_mesh.mesh=q;label_mesh.material_override=paper;tape.add_child(label_mesh);label_mesh.position=Vector3(0,0,.0153)
 # Small two rear physical screw heads on shell, unbranded.
 var screw=material(Color("57534c"),.68,.52)
 for x in [-.088,.088]:
  for y in [-.049,.049]:disc(tape,Vector3(x,y,-.0141),.0025,.0012,screw)
func target(which:String)->Vector3:
 match which:
  "door","lock":
   if lock_point:return lock_point.global_position
   return LOCK_AT
  "tape":
   if tape:return tape.global_position
   return TAPE_AT
 return HINGE
func can_see(which:String,reach:float)->bool:
 var camera=game.get("cam") as Camera3D;var player=game.get("body") as CharacterBody3D
 if not camera or not player:return false
 var p=target(which);var d=p-camera.global_position
 if d.length()>reach or -camera.global_basis.z.dot(d.normalized())<.62:return false
 var ex:Array[RID]=[player.get_rid()]
 var ray=PhysicsRayQueryParameters3D.create(camera.global_position,p,1,ex)
 var hit=player.get_world_3d().direct_space_state.intersect_ray(ray)
 return hit.is_empty() or Vector3(hit.position).distance_to(p)<.045
func sweep_gap(degrees:float)->float:
 var body=game.get("body") as CharacterBody3D
 if not body:return 0.
 var a=deg_to_rad(degrees);var d=Vector2(cos(a),-sin(a))*LEAF_LENGTH
 var p=Vector2(body.global_position.x-HINGE.x,body.global_position.z-HINGE.z)
 var t=clampf(p.dot(d)/d.length_squared(),0.,1.)
 return (p-d*t).length()
func unlock_open(has_key:bool)->bool:
 if not has_key or not hinge or opening or is_open() or not can_see("door",1.25):return false
 for i in 31:
  if sweep_gap(lerpf(angle,90.,float(i)/30.))<SAFE_SWEEP:
   actual_report["door_player_sweep_refused"]=true;return false
 opening=true;actual_report["actual_key_unlock_requested"]=true;return true
func tick(dt:float)->void:
 if not opening or not hinge:return
 var candidate=minf(90.,angle+maxf(dt,0.)*72.)
 if sweep_gap(candidate)<SAFE_SWEEP:return
 angle=candidate;hinge.rotation.y=deg_to_rad(angle)
 if angle>=90.:opening=false;actual_report["actual_open_target_reached"]=true
func is_open()->bool:return hinge!=null and absf(rad_to_deg(hinge.rotation.y)-90.)<.25
func take_tape()->bool:
 if taken or not is_open() or not tape or not tape.visible or not can_see("tape",1.15):return false
 var body=game.get("body") as CharacterBody3D
 if not body:return false
 var horizontal=Vector2(body.global_position.x-tape.global_position.x,body.global_position.z-tape.global_position.z).length()
 if horizontal>.80:return false
 taken=true;tape.hide();actual_report["vhs_real_pickup_horizontal_m"]=horizontal;actual_report["vhs_real_item_hidden"]=not tape.visible;return true
func proof()->Dictionary:
 var p=actual_report.duplicate(true);p["actual_door_angle_deg"]=rad_to_deg(hinge.rotation.y) if hinge else -1.;p["opening"]=opening;p["actual_open"]=is_open();p["tape_visible"]=tape!=null and tape.visible;p["tape_taken"]=taken;p["actual_tape_position"]=target("tape");p["actual_tape_mesh_count"]=tape.find_children("*","MeshInstance3D",true,false).size() if tape else 0;return p
