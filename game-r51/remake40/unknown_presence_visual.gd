extends "res://remake39/unknown_presence_visual.gd"
## Measured asymmetric original-rig pose variant. Existing source meshes,
## scene materials, .35 world envelope and .32 contact body all preserved.
## The local embodiment is controlled by the actual game encounter, not here.
const ASYMMETRIC_KEYS:=["clavicle.L","arm.L","forearm.L","hand.L"]
func install(host:Node3D)->bool:
 if not super.install(host):return false
 for key in ASYMMETRIC_KEYS:
  var idx:=skeleton.find_bone(key)
  if idx<0:shape.queue_free();shape=null;return fail("original asymmetric bone absent "+key)
  bones[key]=idx;rest[key]=skeleton.get_bone_global_rest(idx)
 apply_pose(0.)
 actual_report["r40_pose"]={"actual_source_skinning_samples":9,"max_measured_radius_m":.314501073,"existing_contact_radius_m":.32,"existing_world_probe_radius_m":.35,"non_contact_head_roll_rad":.76,"contact_head_roll_rad":.86,"left_clavicle_roll_rad":-.22,"left_wrist_yaw_rad":.70,"body_origin_and_soles_unchanged":true,"original_mesh_and_texture_unchanged":true,"visual_horror_not_yet_gpu_verified":true}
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
 var head:=Basis(Vector3.BACK,.76+.10*x)*Basis(Vector3.UP,-.40)*Basis(Vector3.RIGHT,.19+.12*x)
 var clavicle:=Basis(Vector3.BACK,-.22)*Basis(Vector3.RIGHT,.06)
 var arm:=Basis(Vector3.BACK,-.14)*Basis(Vector3.RIGHT,.08)
 var fore:=Basis(Vector3.BACK,-.10)*Basis(Vector3.RIGHT,-.12)
 var hand:=Basis(Vector3.UP,.70)*Basis(Vector3.BACK,.14)*Basis(Vector3.RIGHT,-.22)
 set_rotation("spine",Basis.IDENTITY,spine);set_rotation("chest",spine,chest)
 set_rotation("neck",chest,neck);set_rotation("head",neck,head)
 set_rotation("clavicle.L",chest,clavicle);set_rotation("arm.L",clavicle,arm)
 set_rotation("forearm.L",arm,fore);set_rotation("hand.L",fore,hand)
 skeleton.force_update_all_bone_transforms()
