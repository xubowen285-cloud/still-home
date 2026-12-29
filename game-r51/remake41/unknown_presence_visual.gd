extends "res://remake40/unknown_presence_visual.gd"
## Exact source bind/pose and current physical view showed old fixed head
## yaw hid most eye samples. Preserve original real skin, body, support,
## source heading, .32 contact and .35 world envelope; no player tracking.
func install(host:Node3D)->bool:
 if not super.install(host):return false
 actual_report["r41_fixed_head_yaw"]={"actual_source_bind_head_yaw_rad":.25,"actual_original_source_max_radius_m":.314501073,"five_contact_geometry_samples":true,"actual_body_root_and_soles_preserved":true,"no_live_player_face_target":true,"native_visual_still_to_be_checked":true}
 return true
func apply_pose(contact:float)->void:
 if not is_instance_valid(skeleton):return
 if not bones.has("clavicle.L"):
  # Base install invokes its virtual method before these four additional
  # exact existing skeletal bones have been registered.
  super.apply_pose(contact);return
 var x:=clampf(contact,0.,1.)
 var spine:=Basis(Vector3.RIGHT,.045+.025*x)
 var chest:=Basis(Vector3.BACK,-.08)*Basis(Vector3.RIGHT,.10+.09*x)
 var neck:=Basis(Vector3.BACK,.13+.025*x)*Basis(Vector3.RIGHT,.08+.04*x)
 var head:=Basis(Vector3.BACK,.76+.10*x)*Basis(Vector3.UP,.25)*Basis(Vector3.RIGHT,.19+.12*x)
 var clavicle:=Basis(Vector3.BACK,-.22)*Basis(Vector3.RIGHT,.06)
 var arm:=Basis(Vector3.BACK,-.14)*Basis(Vector3.RIGHT,.08)
 var fore:=Basis(Vector3.BACK,-.10)*Basis(Vector3.RIGHT,-.12)
 var hand:=Basis(Vector3.UP,.70)*Basis(Vector3.BACK,.14)*Basis(Vector3.RIGHT,-.22)
 set_rotation("spine",Basis.IDENTITY,spine);set_rotation("chest",spine,chest)
 set_rotation("neck",chest,neck);set_rotation("head",neck,head)
 set_rotation("clavicle.L",chest,clavicle);set_rotation("arm.L",clavicle,arm)
 set_rotation("forearm.L",arm,fore);set_rotation("hand.L",fore,hand)
 skeleton.force_update_all_bone_transforms()
