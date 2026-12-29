extends "res://remake53/slice.gd"
const R54_FILE:="r54_first_night.cfg"
const R54_TX=preload("res://remake54/checkpoint_transaction.gd")
const R54_RETURN=preload("res://remake54/bowl_return.gd")
const R54_AUDIO=preload("res://remake54/audio_ui.gd")
const R54_DINING=preload("res://remake54/dining_art.gd")
const R54_WALL=preload("res://remake54/wall_trim.gd")
var r54_bowl=R54_RETURN.new()
var r54_audio=R54_AUDIO.new()
var r54_dining=R54_DINING.new()
var r54_wall=R54_WALL.new()
var r54_wall_ready:=false
var r54_dining_ready:=false
var r54_dining_logged:=false
var r54_bowl_ready:=false
var r54_audio_ready:=false
var r54_saved_return:=false
var r54_event_index:=0
var r54_return_save_pending:=false
var r54_return_saved:=false
func _init()->void:
 r51_tx=R54_TX.new();r51_tx.target_filename=R54_FILE
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R54_FILE) or d.dir_exists(R54_FILE):return ""
 return safe.path_join("userdata").path_join(R54_FILE)
func restore()->void:
 super.restore()
 var cfg:=ConfigFile.new();var f:=r47_final_path()
 if not f.is_empty() and cfg.load(f)==OK:
  var row:Variant=cfg.get_value("r47","r54_bowl_returned",false)
  r54_saved_return=row is bool and row and stage in ["r20_recheck_incense","r20_end"]
func save()->bool:
 r51_tx.bowl_returned=r54_saved_return or (r54_bowl_ready and r54_bowl.state.complete)
 return super.save()
func r53_art_path()->String:
 return "res://remake54/scene_art.gd" if ResourceLoader.exists("res://remake54/scene_art.gd") else super.r53_art_path()
func _ready()->void:
 super._ready()
 if not active:return
 var table:=house.find_child("table_M_LivingRoom_0",true,false) as MeshInstance3D
 r54_bowl_ready=r54_bowl.install(second,table,body,cam,scrape_sound,original_r19_bowl,second_rest_rotation)
 if r54_bowl_ready and r54_saved_return:
  r54_bowl.restore(true);second_point=(second.global_transform*second.get_aabb()).get_center();r54_return_saved=true
 if not dawn_installed:
  r54_audio_ready=r54_audio.install(self)
  r54_dining_ready=r54_dining.install(self)
  r54_wall_ready=r54_wall.install(self)
  record("r54_actual_wall_trim",r54_wall.proof())
 record("r54_actual_modules",{"bowl":r54_bowl_ready,"audio":r54_audio_ready,"same_original_rest_position":str(original_r19_bowl),"same_actual_portable":r47_final_path()})
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active:return
 if r54_bowl_ready and not dawn_installed:
  if r53_vigil.heard and not r54_bowl.state.armed and stage=="r20_recheck_incense" and not r52_private_echo_active:
   r54_bowl.arm(bowl_witnessed and second_seen,true,r53_checkpoint_verified)
  r54_bowl.tick(dt,stage=="r20_recheck_incense" and not threat.failed and not r52_private_echo_active)
  if r54_bowl.state.started:second_point=(second.global_transform*second.get_aabb()).get_center()
  while r54_event_index<r54_bowl.events.size():
   var e:Dictionary=r54_bowl.events[r54_event_index];r54_event_index+=1
   record("r54_"+str(e.tag),e)
   if e.tag=="actual_bowl_returned":r54_return_save_pending=true
  if r54_return_save_pending and not r54_return_saved and not threat.failed:
   if save():r54_return_saved=true;r54_return_save_pending=false;record("r54_actual_return_durably_saved",{"bowl":r54_bowl.proof(),"actual_cfg":r47_final_path()})
 if r54_dining_ready and not dawn_installed:
  r54_dining.tick(self,dt)
  if r54_dining.attempted and not r54_dining_logged:
   r54_dining_logged=true;record("r54_actual_dining_place_setting",r54_dining.proof())
 if r54_audio_ready:r54_audio.tick(dt)
func _exit_tree()->void:
 if r54_audio_ready:r54_audio.close()
 super._exit_tree()
