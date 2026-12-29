extends "res://remake44/unknown_presence_visual.gd"
## Original grandma serves with right hand. The unknown body incorrectly
## mimics that gesture with its left hand. Existing door/audio and original
## R43b face, cloth, root, source physics and lighting remain unchanged.
func install(host:Node3D)->bool:
 if not super.install(host):return false
 actual_report["r44b_gesture_side"]="left";actual_report["r44b_original_serving_hand"]="right"
 return true
func suspend_hidden(at:Vector3,reason:String)->bool:
 if not super.suspend_hidden(at,reason):return false
 if mimic_running:
  mimic_running=false
  actual_report["r44_completed"]=false
  actual_report["r44_stop_reason"]="unseen suspension cancelled old door reaction: "+reason
  actual_report["r44_pose_channels"]={}
  apply_pose(contact_blend)
 return true
func apply_pose(contact:float)->void:
 if not mimic_ready or not is_instance_valid(skeleton) or not mimic_running:
  super.apply_pose(contact);return
 var t:=clampf(mimic_elapsed/MIMIC_LENGTH,0.,1.)*2.4
 var back:=smoothstep(1.65,2.4,t)
 var h:=smoothstep(.34,.85,t)*(1.-back)
 var g:=smoothstep(.13,.65,t)*(1.-back)
 var b:=smoothstep(.60,1.16,t)*(1.-back)
 var late:=smoothstep(.94,1.45,t)*(1.-back)
 var c:=clampf(contact,0.,1.)
 var spine:=Basis(Vector3.RIGHT,.045+.025*c-.025*b)
 var chest:=Basis(Vector3.BACK,-.08+.06*b)*Basis(Vector3.RIGHT,.10+.09*c-.05*b)
 var neck:=Basis(Vector3.BACK,.13+.025*c-.13*h)*Basis(Vector3.RIGHT,.08+.04*c+.05*h)
 var head:=Basis(Vector3.BACK,.76+.10*c-.53*h)*Basis(Vector3.UP,.25+.55*h)*Basis(Vector3.RIGHT,.19+.12*c+.15*h)
 var lcl:=Basis(Vector3.BACK,-.22-.10*g)*Basis(Vector3.RIGHT,.06-.04*g)
 var la:=Basis(Vector3.BACK,-.14-.06*g)*Basis(Vector3.RIGHT,.08+.52*g)
 var lf:=Basis(Vector3.BACK,-.10-.42*g)*Basis(Vector3.RIGHT,-.12-.72*g)
 var lh:=Basis(Vector3.UP,.70-.75*g)*Basis(Vector3.BACK,.14-.39*g)*Basis(Vector3.RIGHT,-.22-.27*g+.60*late)
 set_rotation("spine",Basis.IDENTITY,spine);set_rotation("chest",spine,chest);set_rotation("neck",chest,neck);set_rotation("head",neck,head)
 set_rotation("clavicle.L",chest,lcl);set_rotation("arm.L",lcl,la);set_rotation("forearm.L",la,lf);set_rotation("hand.L",lf,lh)
 # Right arm follows inherited real chest parent; not the original meal
 # actor nor additional fake prop. Restore exact unchanged relative rest.
 for key in MIMIC_KEYS:skeleton.set_bone_pose_rotation(bones[key],skeleton.get_bone_rest(bones[key]).basis.get_rotation_quaternion())
 skeleton.force_update_all_bone_transforms()
 actual_report["r44_pose_channels"]={"hand":g,"head":h,"torso":b,"palm_mismatch":late}
func mimic_trace()->Dictionary:
 var out:=super.mimic_trace()
 out["mimic_gesture_side"]="left";out["original_normal_serving_side"]="right"
 if not mimic_ready or not is_instance_valid(skeleton):return out
 for key in ["clavicle.L","arm.L","forearm.L","hand.L"]:
  var pose:=skeleton.global_transform*skeleton.get_bone_global_pose(bones[key])
  out.joints[key]={"origin":pose.origin,"basis_x":pose.basis.x,"basis_y":pose.basis.y,"basis_z":pose.basis.z}
 return out
