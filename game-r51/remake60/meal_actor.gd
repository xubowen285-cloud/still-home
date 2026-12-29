extends "res://remake28c/meal_actor.gd"
## R60: same original hand and bowl. Only one additional known physically
## restored bowl origin; no new bowl, fake contact, or looser legacy rim gate.
var pass_return_offset:=0.
var pass_expected_center:=2.59
var pass_origin_kind:=""
func adopt(original:RefCounted)->bool:
 if original==null or original.get_script().resource_path!="res://remake28c/meal_actor.gd":return false
 if original.shown or original.beat_name!="idle" or original.key_taken or not is_instance_valid(original.performer) or not is_instance_valid(original.sk) or not is_instance_valid(original.bowl) or not is_instance_valid(original.collider) or not is_instance_valid(original.keyring):return false
 # Keep installed native scene identities; no second rig or collision shell.
 const FIELDS=["game","performer","sk","collider","shell","keyring","rest","joints","bowl","shown","key_taken","beat_name","phase","clock","right_palm","palm_from","pass_started","pass_contact_phase","pass_wrist_at_contact","pass_bowl_start","pass_distance","pass_rim_error","actual_report","wrists","key_available","right_wrist","right_from","right_goal","right_grip","grip_from"]
 for field in FIELDS:set(field,original.get(field))
 actual_report["r60_adopted_existing_native_actor"]=performer==original.performer and sk==original.sk and bowl==original.bowl and shell==original.shell and keyring==original.keyring
 return bool(actual_report.r60_adopted_existing_native_actor)
func tick(dt:float,beat:String)->void:
 if shown and beat=="pass" and beat_name!="pass":
  var bm:=bowl as MeshInstance3D
  pass_origin_kind="";pass_return_offset=0.;pass_expected_center=2.59
  if bm:
   var a:=bm.global_transform*bm.get_aabb()
   var x:=a.get_center().x
   if absf(a.position.y-.956742)<=.004 and absf(a.get_center().z+1.65)<=.025:
    if absf(x-2.59)<=.045:
     pass_origin_kind="legacy_moved"
    elif absf(x-2.750026)<=.008:
     pass_origin_kind="actual_returned"
     pass_expected_center=2.750026
     var local_delta:=sk.global_basis.inverse()*Vector3(x-2.59,0.,0.)
     if absf(local_delta.x)>.002 or absf(local_delta.y)>.002 or absf(local_delta.z+.16)>.009:
      pass_origin_kind=""
     else:
      pass_return_offset=-local_delta.z
  actual_report["r60_pass_origin"]={"actual_kind":pass_origin_kind,"actual_center_x":pass_expected_center,"actual_wrist_offset_m":pass_return_offset}
 super.tick(dt,beat)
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
     target_w=Vector3(-.035,1.285-ROOT_DELTA,.406-pass_return_offset+advance)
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

func update_pass()->void:
 var bm=bowl as MeshInstance3D
 if not bm:return
 var world_box=bm.global_transform*bm.get_aabb();var center=world_box.get_center()
 # Reject unexpected scene or already moved bowl. Exact static source table
 # support proof covers x2.59 ->2.535 and the current .16m prior motion.
 if not pass_started and (pass_origin_kind.is_empty() or absf(center.x-pass_expected_center)>.045 or absf(world_box.position.y-.956742)>.004 or absf(center.z+1.65)>.025):
  actual_report["pass_rejected_bowl_bounds"]=world_box;return
 var wrist=sk.get_bone_global_pose(joints["hand.R"]).origin
 if not pass_started:
  if phase<.76:return
  var tip=fingertip("finger3-3.R",MIDDLE_TIP_REST)
  var radial=Vector2(tip.x-center.x,tip.z-center.z).length()
  var radius=maxf(world_box.size.x,world_box.size.z)*.5
  pass_rim_error=Vector2(radial-radius,tip.y-world_box.end.y).length()
  if tip.x<center.x or pass_rim_error>.060:return
  # Source actual fingertip was observed at the outer rim, then slide only
  # as far as the real native hand advances. No bowl motion before contact.
  pass_started=true;pass_contact_phase=phase;pass_wrist_at_contact=wrist
  actual_report["pass_real_contact"]={"tip":tip,"rim_error_m":pass_rim_error,"actual_bowl_start":world_box}
  var scrape=game.get("scrape_sound") as AudioStreamPlayer3D
  if scrape and game.has_method("play_file"):
   scrape.global_position=center;game.call("play_file",scrape,"table_drag_01","r28_real_bowl_contact_slide")
  return
 var actual_advance=clampf(wrist.z-pass_wrist_at_contact.z,0.,PASS_SHIFT)
 # Monotonic move when the real hand advances, preserve table Z and Y.
 pass_distance=maxf(pass_distance,actual_advance)
 bowl.global_position=pass_bowl_start+Vector3(-pass_distance,0.,0.)
 actual_report["pass_actual_displacement_m"]=bowl.global_position.distance_to(pass_bowl_start)
 actual_report["pass_bowl_settled_on_actual_table"]=absf((bm.global_transform*bm.get_aabb()).position.y-.956742)<.004


