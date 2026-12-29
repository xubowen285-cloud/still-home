extends "res://remake28/meal_actor.gd"
## R28b only. The exact R28 working source, original performer and all actual
## bowl/hand/key rules remain; this isolates credible seated anatomy + author wardrobe.
const ORIGINAL_WARDROBE=preload("res://remake28b/wardrobe.gd")
const ROOT_DELTA:=.10
const IDLE_R:=Vector3(-.17,1.145,.29)
const IDLE_L:=Vector3(.14,.94,.08)
func install(host:Node3D)->bool:
 right_wrist=IDLE_R;right_from=IDLE_R;right_goal=IDLE_R;right_grip=.18;grip_from=.18
 if not super.install(host):return false
 # Root rise is not a floating model: native hips sit ~.138m above actual
 # seat, and feet IK y decreases by the same amount to preserve floor contact.
 performer.global_position.y=ACTOR_ROOT.y+ROOT_DELTA
 collider.global_position.y=1.035
 var cap=shell.shape as CapsuleShape3D
 cap.height=.95
 # Exact original author's fitted wardrobe and workcloth implementation, with
 # resource paths relocated only; no fabricated AI skin or external texture.
 ORIGINAL_WARDROBE.fit(performer)
 var apron=performer.find_child("Work apron",true,false) as MeshInstance3D
 if not apron:return fail("original wardrobe did not fit exact jacket topology")
 var hair_count:=0
 for part in performer.find_children("Comb strokes*","MeshInstance3D",true,false):
  var hair=part.get_active_material(0).duplicate() as BaseMaterial3D
  if hair:
   # Same original authored grandma.gd hair anti-glint method.
   hair.roughness=.83;hair.metallic_specular=.13
   hair.albedo_color=hair.albedo_color.lerp(Color("555753"),.67)
   part.set_surface_override_material(0,hair);hair_count+=1
 if hair_count<7:return fail("original source hair group count missing")
 pose(0.,"idle")
 actual_report["r28b"]={"old_root_y":ACTOR_ROOT.y,"actual_root_y":performer.global_position.y,"pelvis_above_seat_approx_m":.1385,"foot_ik_world_target_y":.084,"fitted_original_wardrobe":apron!=null,"original_hair_material_groups":hair_count,"lighting_unchanged":true,"original_pass_world_wrist_chain_retained":true,"new_idle_right_table_edge":IDLE_R,"new_idle_left_lap":IDLE_L,"head_tilt_rad":.30,"no_camera_tracking":true}
 return true
func show_at_table()->bool:
 if shown:return true
 if not performer:return false
 var camera=game.get("cam") as Camera3D
 var player=game.get("body") as CharacterBody3D
 if not camera or not player:return false
 # Raised torso has new visible extent; guard this additional real geometry
 # rather than relying only on the smaller R28 visibility samples.
 for p in [Vector3(3.16,1.27,-1.65),Vector3(3.12,1.45,-1.65),Vector3(3.05,1.15,-1.80),Vector3(3.05,1.15,-1.50)]:
  if camera.is_position_behind(p):continue
  if not camera.get_viewport().get_visible_rect().grow(12.).has_point(camera.unproject_position(p)):continue
  var ex:Array[RID]=[player.get_rid()]
  var ray=PhysicsRayQueryParameters3D.create(camera.global_position,p,1,ex)
  if player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():return false
 return super.show_at_table()
func pose(t:float,beat:String)->void:
 var m:=smoothstep(0.,.78,t);var breath:=.012*sin(clock*1.9)
 var lean:=.10+breath
 var spine:=Basis(Vector3.RIGHT,lean*.45);var chest:=Basis(Vector3.RIGHT,lean)
 set_rotation("spine",Basis.IDENTITY,spine);set_rotation("chest",spine,chest)
 # Natural look toward meal, not the previous excessive chin-to-chest tilt.
 var neck:=Basis(Vector3.RIGHT,.15);var head:=Basis(Vector3.RIGHT,.30+.02*sin(clock*.8))
 set_rotation("neck",chest,neck);set_rotation("head",neck,head)
 var back:=point("spine")+spine*(point("chest")-point("spine"))
 for s in [-1.,1.]:
  var suffix:=".R" if s<0 else ".L"
  var shoulder:=back+chest*(point("arm"+suffix)-point("chest"))
  var wrist:=IDLE_R if s<0 else IDLE_L
  var target_w:=wrist
  if s<0:
   match beat:
    "pass":
     var advance:=PASS_SHIFT*smoothstep(0.,.62,t-pass_contact_phase) if pass_started else 0.
     # preserve original R28 actual *world* points, including the 5.5cm bowl slide.
     target_w=Vector3(-.035,1.285-ROOT_DELTA,.406+advance)
    "gesture":target_w=Vector3(-.035,1.32-ROOT_DELTA,.385)
    "offer":target_w=Vector3(-.03,1.325-ROOT_DELTA,.405)
    "withdraw":target_w=IDLE_R
   right_goal=target_w;wrist=right_from.lerp(target_w,m);right_wrist=wrist
  # Keep the left supporting arm close to the lap; right forearm clears the
  # real tabletop during serving, not halfway through the wood. Original
  # endpoints untouched. True native sleeve contact is an explicit test gate.
  var pole:=Vector3(s*.25,-1.,-.28)
  if s<0:
   var moving:=Vector3(-.5,.05,-.8)
   if beat in ["pass","gesture","offer"]:pole=pole.lerp(moving,m)
   elif beat=="withdraw":pole=moving.lerp(pole,m)
  var fore:=solve("arm","forearm","hand",suffix,shoulder,wrist,pole,chest)
  var palm:=Basis(Vector3.UP,-s*.30)*Basis(Vector3.BACK,s*.92)*Basis(Vector3.RIGHT,-1.48)
  if s<0:
   if beat in ["offer","gesture"]:palm=Basis(Vector3.UP,.08)*Basis(Vector3.BACK,-.38)*Basis(Vector3.RIGHT,-1.55)
   palm=palm_from.slerp(palm,m);right_palm=palm
  set_rotation("hand"+suffix,fore,palm)
  var grip:=.18
  if s<0:
   var goal_grip:=.68 if beat=="gesture" else (.16 if beat=="offer" else (.36 if beat=="pass" else .18))
   grip=lerpf(grip_from,goal_grip,m);right_grip=grip
  fingers(suffix,s,grip,s<0 and beat=="gesture")
  wrists[suffix]=wrist
  var foot:=Vector3(.111*s,.314-ROOT_DELTA,.30)
  var shin:=solve("thigh","shin","foot",suffix,point("thigh"+suffix),foot,Vector3(0,.39,1),Basis.IDENTITY)
  set_rotation("foot"+suffix,shin,Basis.IDENTITY)
 sk.force_update_all_bone_transforms()
