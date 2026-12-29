extends "res://remake30/memory_host.gd"
## R32 actual original recording-camera composition, no player view change.
const DETAIL_FILM=preload("res://remake32/memory_film.gd")
var close_observation:=true
var softer_tape_noise:=false
func start(host:Node3D,actual_screen:MeshInstance3D,normal:Vector3,actual_crt)->bool:
 if active or not actual_screen or not host or normal.length()<.9 or not actual_crt or not actual_crt.loaded:return false
 game=host;screen=actual_screen;front_normal=normal.normalized();crt_adapter=actual_crt
 for n in ["hero_hero_detail.png","hero_short01_diffuse.png","child_face.res","child_shirt.res","child_hand.res","child_quilt.res"]:
  if not ResourceLoader.exists("res://remake30/memory_assets/"+n):return false
 if not setup_materials():return false
 film=DETAIL_FILM.new()
 film.close_observation=close_observation;film.softer_tape_noise=softer_tape_noise
 game.add_child(film)
 # Original script creates all actual props, rig, child and CRT shader here;
 # no actual player camera interaction and no external video/music download.
 if not film.setup(self):
  film.queue_free();film=null;return false
 old_material=screen.material_override
 if not crt_adapter.set_screen(film.crt):
  film.queue_free();film=null;return false
 var c:Vector3=(screen.global_transform*screen.get_aabb()).get_center()
 clock.insert();active=true
 actual_report={"original_3d_tape":true,"actual_screen":str(screen.name),"actual_screen_center":str(c),"actual_screen_glow":str(crt_adapter.glow.global_position),"no_forced_camera":true,"film_size":str(film.size),"actual_original_actor_source":"R28 verified original GLB","actual_original_child_source":"original project mesh resources","render_policy":"official Godot4.5 UPDATE_ONCE only actual visible 25fps request; hidden time still advances","real_gpu_acceptance_pending":true,"r32_local_recording_view":true}
 return true
func proof()->Dictionary:
 var p:Dictionary=super.proof()
 p["actual_memory_detail"]=film.proof_detail() if active and is_instance_valid(film) else {}
 return p
