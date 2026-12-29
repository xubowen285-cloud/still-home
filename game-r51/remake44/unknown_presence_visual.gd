extends "res://remake43b/unknown_presence_visual.gd"
## Source-derived serving-gesture misalignment. One real audible door event
## only; source root/camera/gameplay/light remain under the existing director.
const MIMIC_KEYS:=["clavicle.R","arm.R","forearm.R","hand.R"]
const MIMIC_HINGE:=Vector3(-1.50732133,1.31207692,1.31567321)
const MIMIC_AUDIO:="res://remake29/audio/door_open_01.wav"
const MIMIC_LENGTH:=1.45
var mimic_ready:=false
var mimic_used:=false
var mimic_running:=false
var mimic_elapsed:=0.
var mimic_sequence:=-1
var mimic_start_root:=Vector3.ZERO
func install(host:Node3D)->bool:
 if not super.install(host):return false
 if not candidate_ready:return fail("R44 requires actual R43b installed candidate")
 return register_mimic_rig()
func register_mimic_rig()->bool:
 if not is_instance_valid(skeleton) or skeleton.get_bone_count()!=49:return fail("R44 source rig count")
 for key in MIMIC_KEYS:
  var idx:=skeleton.find_bone(key)
  if idx<0:return fail("R44 original right-arm bone missing "+key)
  bones[key]=idx;rest[key]=skeleton.get_bone_global_rest(idx)
 mimic_ready=true
 actual_report["r44_original_rig_registered"]=true
 return true
func begin_mimic(evidence:Dictionary)->bool:
 if not mimic_ready or mimic_used or mimic_running or not is_shown():return false
 for key in ["actual_player_door_motion","actual_opening","audio_played","actual_audible","actual_occlusion_clear","actual_source_body_grounded"]:
  if evidence.get(key,false)!=true:return false
 if str(evidence.get("actual_raw_source_path",""))!=MIMIC_AUDIO:return false
 var source:Variant=evidence.get("actual_source_root");var ear:Variant=evidence.get("listener_ear");var position:Variant=evidence.get("position")
 if not source is Vector3 or not ear is Vector3 or not position is Vector3:return false
 if not source.is_finite() or not ear.is_finite() or not position.is_finite():return false
 if source.distance_to(shape.global_position)>.025 or ear.distance_to(source+Vector3(0,1.35,0))>.12 or position.distance_to(MIMIC_HINGE)>.03 or ear.distance_to(position)>2.3:return false
 if player_gap(source)<.59 or not can_fit_world_at(source,heading):return false
 var side:=wrapf(atan2(position.x-source.x,position.z-source.z)-heading,-PI,PI)
 # This measured one-sided performance is for the actual door-side context,
 # not a head tracker; reject unsupported directions, never aim at player.
 if side<.30 or side>1.65:return false
 var seq:int=int(evidence.get("sequence",-1))
 if seq<0:return false
 mimic_used=true;mimic_running=true;mimic_elapsed=0.;mimic_sequence=seq;mimic_start_root=source
 actual_report["r44_mimic_trigger"]={"actual_sequence":seq,"actual_hinge":position,"actual_source_root":source,"fixed_initial_heading":heading,"actual_hinge_relative_yaw":side,"actual_source_clip":MIMIC_AUDIO,"actual_player_live_tracking":false}
 return true
func sync(source_at:Vector3,dt:float,armed:bool,contact:=false)->bool:
 var old_elapsed:=mimic_elapsed
 if mimic_running:
  mimic_elapsed=minf(MIMIC_LENGTH,mimic_elapsed+clampf(dt,0.,.05))
  if MIMIC_LENGTH-mimic_elapsed<.000001:mimic_elapsed=MIMIC_LENGTH
 var ok:=super.sync(source_at,dt,armed,contact)
 if not ok:
  mimic_elapsed=old_elapsed
  if mimic_running:actual_report["r44_stop_reason"]="source sync refused; clock held: "+str(actual_report.get("last_refusal","unavailable"))
  return false
 if mimic_running:
  actual_report["r44_elapsed_s"]=mimic_elapsed
  actual_report["r44_source_travel_m"]=source_at.distance_to(mimic_start_root)
  if mimic_elapsed>=MIMIC_LENGTH or not is_shown():
   mimic_running=false;actual_report["r44_completed"]=mimic_elapsed>=MIMIC_LENGTH
   actual_report["r44_stop_reason"]="normal completed" if mimic_elapsed>=MIMIC_LENGTH else "actual source hidden by inherited gate"
 return true
func reset_hidden()->void:
 super.reset_hidden();mimic_running=false;mimic_used=false;mimic_elapsed=0.;mimic_sequence=-1
 actual_report["r44_stop_reason"]="explicit checkpoint reset"
 apply_pose(0.)
func apply_pose(contact:float)->void:
 if not mimic_ready or not is_instance_valid(skeleton):super.apply_pose(contact);return
 if not mimic_running:
  super.apply_pose(contact)
  # The inherited actor does not explicitly control these four bones; restore
  # their exact original parent-relative rest rotations after our one gesture.
  for key in MIMIC_KEYS:skeleton.set_bone_pose_rotation(bones[key],skeleton.get_bone_rest(bones[key]).basis.get_rotation_quaternion())
  skeleton.force_update_all_bone_transforms();return
 var t:=clampf(mimic_elapsed/MIMIC_LENGTH,0.,1.)*2.4
 var back:=smoothstep(1.65,2.4,t)
 var h:=smoothstep(.34,.85,t)*(1.-back)
 var g:=smoothstep(0.,.38,t)*(1.-back)
 var b:=smoothstep(.60,1.16,t)*(1.-back)
 var late:=smoothstep(.94,1.45,t)*(1.-back)
 var c:=clampf(contact,0.,1.)
 var spine:=Basis(Vector3.RIGHT,.045+.025*c-.025*b)
 var chest:=Basis(Vector3.BACK,-.08+.06*b)*Basis(Vector3.RIGHT,.10+.09*c-.05*b)
 var neck:=Basis(Vector3.BACK,.13+.025*c-.13*h)*Basis(Vector3.RIGHT,.08+.04*c+.05*h)
 var head:=Basis(Vector3.BACK,.76+.10*c-.53*h)*Basis(Vector3.UP,.25+.55*h)*Basis(Vector3.RIGHT,.19+.12*c+.15*h)
 var lcl:=Basis(Vector3.BACK,-.22)*Basis(Vector3.RIGHT,.06)
 var la:=Basis(Vector3.BACK,-.14)*Basis(Vector3.RIGHT,.08)
 var lf:=Basis(Vector3.BACK,-.10)*Basis(Vector3.RIGHT,-.12)
 var lh:=Basis(Vector3.UP,.70)*Basis(Vector3.BACK,.14)*Basis(Vector3.RIGHT,-.22)
 var ca:=-.08+.06*b;var cp:=.10+.09*c-.05*b
 var rcl:=Basis(Vector3.BACK,ca+.10*g)*Basis(Vector3.RIGHT,cp-.04*g)
 var ra:=Basis(Vector3.BACK,ca+.06*g)*Basis(Vector3.RIGHT,cp+.45*g)
 var rf:=Basis(Vector3.BACK,ca+.46*g)*Basis(Vector3.RIGHT,cp-.98*g)
 var rh:=Basis(Vector3.UP,.75*g)*Basis(Vector3.BACK,ca+.39*g)*Basis(Vector3.RIGHT,cp-.66*g+.60*late)
 set_rotation("spine",Basis.IDENTITY,spine);set_rotation("chest",spine,chest);set_rotation("neck",chest,neck);set_rotation("head",neck,head)
 set_rotation("clavicle.L",chest,lcl);set_rotation("arm.L",lcl,la);set_rotation("forearm.L",la,lf);set_rotation("hand.L",lf,lh)
 set_rotation("clavicle.R",chest,rcl);set_rotation("arm.R",rcl,ra);set_rotation("forearm.R",ra,rf);set_rotation("hand.R",rf,rh)
 skeleton.force_update_all_bone_transforms()
 actual_report["r44_pose_channels"]={"hand":g,"head":h,"torso":b,"palm_mismatch":late}

func mimic_trace()->Dictionary:
 var out:Dictionary={"ready":mimic_ready,"running":mimic_running,"used":mimic_used,"sequence":mimic_sequence,"elapsed_s":mimic_elapsed,"phase_s":mimic_elapsed/MIMIC_LENGTH*2.4,"channels":actual_report.get("r44_pose_channels",{}),"stop_reason":actual_report.get("r44_stop_reason",""),"root":shape.global_position if is_instance_valid(shape) else Vector3.ZERO,"source_root_displacement_m":shape.global_position.distance_to(mimic_start_root) if is_instance_valid(shape) and mimic_used else 0.,"shown":is_shown(),"joints":{}}
 if not mimic_ready or not is_instance_valid(skeleton):return out
 for key in ["chest","neck","head","arm.R","forearm.R","hand.R"]:
  var pose:=skeleton.global_transform*skeleton.get_bone_global_pose(bones[key])
  # Actual native bone bases, not assumed hand normal or character face axis.
  out.joints[key]={"origin":pose.origin,"basis_x":pose.basis.x,"basis_y":pose.basis.y,"basis_z":pose.basis.z}
 return out
