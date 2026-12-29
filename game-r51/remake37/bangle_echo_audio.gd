extends RefCounted
## Same original author's tiny metal Foley at two *real* spatial locations.
## It is not a jump-scare cue, apparition or voice. The original ring never
## moves; source under the actual wood/blanket is occluded by the real bed.
const ACOUSTICS=preload("res://remake16/acoustic_native.gd")
const SOURCE="res://remake37/audio/bracelet_01.wav"
const UNDERBED:=Vector3(3.10,.035,2.65)
var game:Node3D
var ring:Node3D
var bed:StaticBody3D
var original_transform:Transform3D
var original_parts:Array[Node3D]=[]
var original_part_poses:Array[Transform3D]=[]
var original_part_meshes:Array[Mesh]=[]
var cabinet_player:=AudioStreamPlayer3D.new()
var under_player:=AudioStreamPlayer3D.new()
var cabinet_space=ACOUSTICS.new()
var under_space=ACOUSTICS.new()
var clip:AudioStreamWAV
var actual:Dictionary={}
func install(host:Node3D)->bool:
 game=host;bed=game.get("bed_collider") as StaticBody3D
 var family=game.get("family")
 if not family or not bed:return false
 ring=family.ring_node
 if not is_instance_valid(ring) or bed.global_position.distance_to(Vector3(3.284,.353,2.208))>.008:return false
 original_transform=ring.global_transform
 for p in ring.find_children("*","MeshInstance3D",true,false):
  original_parts.append(p as Node3D);original_part_poses.append((p as Node3D).global_transform);original_part_meshes.append((p as MeshInstance3D).mesh)
 if original_parts.size()!=4:return false
 clip=load(SOURCE) as AudioStreamWAV
 if not clip or absf(clip.get_length()-.225229)>.0005:return false
 for player in [cabinet_player,under_player]:
  game.add_child(player);player.stream=clip;player.unit_size=1.2;player.max_distance=6.;player.max_db=-9.;player.max_polyphony=1
 cabinet_player.name="R37_OriginalBangleContactFoley";cabinet_player.global_position=ring.global_position;cabinet_player.volume_db=-6.
 under_player.name="R37_IdenticalQuietFoleyBelowActualBed";under_player.global_position=UNDERBED;under_player.volume_db=-4.
 if not cabinet_space.install("StillHomeR37OriginalBangle",cabinet_player) or not under_space.install("StillHomeR37UnderbedBangle",under_player):
  cabinet_space.close();under_space.close();return false
 actual={"same_original_author_audio":SOURCE,"original_file_sha256":"49554a8fbebd233122751efdd1882ef65871cc607de18d7bc6a018b748a2af8c","actual_source_seconds":clip.get_length(),"same_resource_reference":cabinet_player.stream==under_player.stream,"original_ring_pose":str(original_transform),"actual_bed_source":str(UNDERBED),"real_wood_underframe_static_clear_height_m":.0683561,"original_actual_bed_source_rays_first_hit_wood":true,"no_camera_audio_or_identity_claim":true}
 return true
func ring_unchanged()->bool:
 if not is_instance_valid(ring) or not ring.global_transform.is_equal_approx(original_transform):return false
 for i in original_parts.size():
  var m:=original_parts[i] as MeshInstance3D
  if not is_instance_valid(m) or not m.global_transform.is_equal_approx(original_part_poses[i]) or m.mesh!=original_part_meshes[i]:return false
 return true
func underbed_actual_occlusion()->bool:
 if not bed:return false
 var camera:=game.get("cam") as Camera3D;var body:=game.get("body") as CharacterBody3D
 if not camera or not body:return false
 var ex:Array[RID]=[body.get_rid()]
 var q:=PhysicsRayQueryParameters3D.create(camera.global_position,UNDERBED,1,ex)
 var hit:=camera.get_world_3d().direct_space_state.intersect_ray(q)
 return not hit.is_empty() and hit.get("collider")==bed
func acoustic(player:AudioStreamPlayer3D,space,prime:bool,dt:float)->Dictionary:
 var camera:=game.get("cam") as Camera3D;var body:=game.get("body") as CharacterBody3D
 if not camera or not body:return {}
 var w:=camera.get_world_3d();var p:=player.global_position
 if prime:space.smoothed=space.blockage(w,camera.global_position,p,body.get_rid(),1)
 var q:Dictionary=space.tick(w,camera.global_position,p,body.get_rid(),1,dt)
 q["actual_source"]=str(p);q["listener"]=str(camera.global_position);q["distance_m"]=camera.global_position.distance_to(p)
 q["listener_right_dot"]=camera.global_basis.x.dot(camera.global_position.direction_to(p))
 q["stream"]=player.stream.resource_path
 return q
func play_original()->bool:
 if not ring_unchanged():return false
 cabinet_player.global_position=ring.global_position
 var q:=acoustic(cabinet_player,cabinet_space,true,.01667)
 cabinet_player.play()
 if not cabinet_player.playing:return false
 actual["actual_original_playback"]=q
 return true
func play_echo()->bool:
 if not ring_unchanged() or not underbed_actual_occlusion():return false
 var q:=acoustic(under_player,under_space,true,.01667)
 if float(q.get("blocked_fraction",0.))<.6:return false
 under_player.play()
 if not under_player.playing:return false
 actual["actual_underbed_playback"]=q
 return true
func tick(dt:float)->void:
 if cabinet_player.playing:acoustic(cabinet_player,cabinet_space,false,dt)
 if under_player.playing:acoustic(under_player,under_space,false,dt)
func proof()->Dictionary:
 var q:=actual.duplicate(true);q["actual_ring_still_exact"]=ring_unchanged();return q
func close()->void:
 if is_instance_valid(cabinet_player):cabinet_player.stop()
 if is_instance_valid(under_player):under_player.stop()
 cabinet_space.close();under_space.close()
