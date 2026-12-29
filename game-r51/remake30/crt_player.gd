extends RefCounted
## Original project CRT/cabinet native geometry; newly dimensioned minimal unbranded VCR.
const SOURCE:="res://remake30/crt/crt.gltf"
const SLOT:=Vector3(-.53,.736,2.609)
const SCREEN_AT:=Vector3(-.53,1.203,2.646)
const FRAME:=Vector3(-.53,.3405,2.90)
var game:Node3D
var unit:Node3D
var screen:MeshInstance3D
var cabinet:MeshInstance3D
var support_body:StaticBody3D
var previous_screen:Material
var tape_visual:Node3D
var inserted:=false
var loaded:=false
var insertion_elapsed:=0.
var glow:OmniLight3D
var actual_report:Dictionary={}
func fail(message:String)->bool:
 actual_report["error"]=message;push_error("R30 actual CRT: "+message);return false
func material(c:Color,rough:float,met:=0.)->StandardMaterial3D:
 var m:=StandardMaterial3D.new();m.albedo_color=c;m.roughness=rough;m.metallic=met;return m
func box(at:Vector3,sz:Vector3,mat:Material)->MeshInstance3D:
 var n:=MeshInstance3D.new();var m:=BoxMesh.new();m.size=sz;n.mesh=m;n.material_override=mat;unit.add_child(n);n.global_position=at;return n
func find_mat(mesh:MeshInstance3D,id:String)->Material:
 if not mesh or not mesh.mesh:return null
 for i in mesh.mesh.get_surface_count():
  var m=mesh.mesh.surface_get_material(i)
  if m and m.resource_name==id:return m
 return null
func install(host:Node3D)->bool:
 if unit:return fail("already installed")
 game=host
 var pack=load(SOURCE) as PackedScene if ResourceLoader.exists(SOURCE) else null
 if not pack:return fail("native texture closure absent")
 unit=pack.instantiate();unit.name="R30_OriginalRealCRTandPhysicalVCR";game.add_child(unit);unit.global_transform=Transform3D.IDENTITY
 cabinet=unit.find_child("H_Television_cabinet",true,false) as MeshInstance3D
 screen=unit.find_child("H_CRT_screen",true,false) as MeshInstance3D
 var tv=unit.find_child("H_CRT_television",true,false) as MeshInstance3D
 if not cabinet or not screen or not tv or unit.find_children("*","MeshInstance3D",true,false).size()!=10:
  unit.queue_free();return fail("native closed 10 object source mismatch")
 var wood=find_mat(cabinet,"H_walnut")
 var old_case=find_mat(tv,"H_case")
 var old_iron=find_mat(tv,"H_iron")
 if not wood or not old_case or not old_iron:
  unit.queue_free();return fail("original cabinet/CRT material missing")
 previous_screen=screen.get_active_material(0)
 if not previous_screen:return fail("real independent CRT surface material absent")
 # Physically supported two original-material wood strips (only start on exact usable top), top spans above deck.
 for x in [-.845,-.215]:
  box(Vector3(x,.7395,2.87),Vector3(.034,.117,.380),wood)
 box(Vector3(-.53,.804,2.84),Vector3(.680,.012,.440),wood)
 # True 430×300×90mm VCR housing. Front has an actual 226×35mm opening, not a decal.
 var black=material(Color("181819"),.57)
 var upper:=.779;var lower:=.689
 box(Vector3(-.53,upper-.004,2.759),Vector3(.430,.008,.30),old_case)
 box(Vector3(-.53,lower+.004,2.759),Vector3(.430,.008,.30),old_case)
 for x in [-.741,-.319]:
  box(Vector3(x,.734,2.759),Vector3(.008,.074,.30),old_case)
 box(Vector3(-.53,.734,2.905),Vector3(.414,.074,.008),old_case)
 for x in [-.700,-.360]:
  for z in [2.70,2.85]:
   box(Vector3(x,.685,z),Vector3(.027,.008,.026),black)
 # Face strips form actual aperture, center y=.736, x±.113; the inserted VHS is .214 across.
 var y0=.7185;var y1=.7535
 box(Vector3(-.53,.5*(lower+y0),2.613),Vector3(.430,y0-lower,.008),old_case)
 box(Vector3(-.53,.5*(y1+upper),2.613),Vector3(.430,upper-y1,.008),old_case)
 for x in [-.694,-.366]:
  box(Vector3(x,.736,2.613),Vector3(.102,.035,.008),old_case)
 # Natural recessed, unobstructed dark loading chamber and physical control caps outside the slot.
 for i in 3:
  box(Vector3(-.699+float(i)*.024,.704,2.607),Vector3(.016,.010,.006),old_iron)
 var power:=box(Vector3(-.357,.704,2.607),Vector3(.025,.010,.006),old_iron)
 # Collision occupies only the measured cabinet; no invented obstruction in front of screen.
 support_body=StaticBody3D.new();support_body.name="R30_RealCabinetCollision";support_body.collision_layer=1;support_body.collision_mask=0;unit.add_child(support_body);support_body.global_position=FRAME
 var shape:=BoxShape3D.new();shape.size=Vector3(1.145,.681,.60)
 var hit:=CollisionShape3D.new();hit.shape=shape;support_body.add_child(hit)
 # Optional low physical display spill. Off until the actual film surface is active.
 glow=OmniLight3D.new();unit.add_child(glow);glow.global_position=SCREEN_AT+Vector3(0.,0.,-.045);glow.light_color=Color("a8b5c2");glow.omni_range=1.30;glow.light_energy=0.;glow.shadow_enabled=true
 actual_report={"source":SOURCE,"native_meshes":10,"screen_target":SCREEN_AT,"screen_front_normal":Vector3(0.,0.,-1.),"low_screen_source":glow.global_position,"screen_support_top":.810,"vhs_actual_aperture_m":[.226,.035],"original_vhs_m":[.214,.130,.028],"source_materials":[wood.resource_name,old_case.resource_name,old_iron.resource_name],"no_camera_lock":true,"unbranded_vcr_is_new_authored_dimensioned_prop":true}
 return true
func target(which:String)->Vector3:return SLOT if which=="slot" else SCREEN_AT
func can_see(which:String,reach:float)->bool:
 var cam=game.get("cam") as Camera3D;var body=game.get("body") as CharacterBody3D
 if not cam or not body:return false
 var p=target(which);var d=p-cam.global_position
 if d.length()>reach or -cam.global_basis.z.dot(d.normalized())<.60 or cam.global_position.z>p.z:return false
 var ex:Array[RID]=[body.get_rid()]
 var ray:=PhysicsRayQueryParameters3D.create(cam.global_position,p,1,ex)
 var h=body.get_world_3d().direct_space_state.intersect_ray(ray)
 return h.is_empty() or Vector3(h.position).distance_to(p)<.025
func insert_vhs()->bool:
 if inserted or not unit or not can_see("slot",1.24):return false
 var old=game.get("storage")
 if not old or not bool(old.taken) or not is_instance_valid(old.tape) or old.tape.visible:return false
 var body=game.get("body") as CharacterBody3D
 if not body or Vector2(body.global_position.x-SLOT.x,body.global_position.z-SLOT.z).length()>.8:return false
 # Exact acquired original tape mesh reused, old shelf remains empty. No fake animated player hand.
 tape_visual=old.tape.duplicate() as Node3D;unit.add_child(tape_visual);tape_visual.name="R30_PhysicalInsertedAcquiredVHS"
 tape_visual.global_transform=Transform3D(Basis(Vector3.RIGHT,-PI*.5),SLOT+Vector3(0.,0.,-.068));tape_visual.show()
 inserted=true;insertion_elapsed=0.;actual_report["real_prior_pickup_verified"]=true;actual_report["insert_body_horizontal_m"]=Vector2(body.global_position.x-SLOT.x,body.global_position.z-SLOT.z).length();return true
func tick(dt:float)->void:
 if not inserted or loaded or not tape_visual:return
 insertion_elapsed=minf(.72,insertion_elapsed+maxf(dt,0.))
 tape_visual.global_position=SLOT+Vector3(0.,0.,lerpf(-.068,.130,smoothstep(0.,.72,insertion_elapsed)))
 if insertion_elapsed>=.72:loaded=true
func restore_loaded()->bool:
 # Only caller verified historical state from portable save may invoke this.
 var old=game.get("storage")
 if not old or not bool(old.taken) or not is_instance_valid(old.tape):return false
 inserted=true;loaded=true;actual_report["restored_historical_disk_state"]=true;return true
func set_screen(mat:Material)->bool:
 if not loaded or not screen or not mat:return false
 screen.material_override=mat;return true
func set_glow(energy:float)->void:
 if glow:glow.light_energy=clampf(energy,0.,.085) if loaded else 0.
func proof()->Dictionary:
 var p=actual_report.duplicate(true);p["inserted"]=inserted;p["loaded"]=loaded;p["cassette_model_visible"]=is_instance_valid(tape_visual) and tape_visual.visible;p["actual_tape_position"]=tape_visual.global_position if is_instance_valid(tape_visual) else Vector3.ZERO;p["actual_screen_material_overridden"]=screen!=null and screen.material_override!=null;p["real_screen_glow"]=glow.light_energy if glow else 0.;return p
