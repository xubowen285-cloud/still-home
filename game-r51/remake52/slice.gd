extends "res://remake51/slice.gd"
## R52: the private telephone tone is heard again in a room the player has
## already verified. The camera never cuts, and the altered event is optional.
const VIGIL52=preload("res://remake52/night_vigil.gd")
const ATMOS52=preload("res://remake52/atmosphere.gd")
const UI52=preload("res://remake52/ui_director.gd")
const FILE52:="r52_first_night.cfg"
var r52_vigil=VIGIL52.new()
var r52_private_echo_active:=false
var r52_old_kitchen_gain:=0.
var r52_atmos=ATMOS52.new()
var r52_ui=UI52.new()
var r52_atmos_ready:=false
var r52_ui_ready:=false
var r52_atmos_gate_reported:=false
func _init()->void:
 r51_tx.target_filename=FILE52
func _ready()->void:
 super._ready()
 if not active:return
 r52_atmos_ready=r52_atmos.install(self)
 r52_ui_ready=r52_ui.install(self)
 record("r52_integrated_actual_scene_modules",{"lighting":r52_atmos.proof(),"ui_installed":r52_ui_ready,"ui_failure":r52_ui.failure})
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(FILE52) or d.dir_exists(FILE52):return ""
 return safe.path_join("userdata").path_join(FILE52)
func r52_vigil_view()->bool:
 # A far but genuinely visible kitchen is still watched. No radius shortcut.
 if cam.is_position_behind(KITCHEN):return false
 var dims:=cam.get_viewport().get_visible_rect().size
 if dims.x<2 or dims.y<2:return true
 var uv:=cam.unproject_position(KITCHEN)/dims
 if uv.x<0. or uv.x>1. or uv.y<0. or uv.y>1.:return false
 var exclude:Array[RID]=[body.get_rid()]
 var ray:=PhysicsRayQueryParameters3D.create(cam.global_position,KITCHEN,1,exclude)
 return body.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
func r52_kitchen_line()->bool:
 var exclude:Array[RID]=[body.get_rid()]
 var ray:=PhysicsRayQueryParameters3D.create(KITCHEN_EYE,cam.global_position,1,exclude)
 return body.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
func timed_beat()->void:
 var original_stage:=stage
 var original_beat:=beat_index
 super.timed_beat()
 # The exact same real phone sound has just been played privately. Use the
 # authors' actual source waveform, never an unrelated musical stinger.
 if original_stage=="r19_call" and original_beat==4 and stage=="r20_recheck_incense" and call_complete:
  var armed:bool=r52_vigil.hangup()
  record("r52_vigil_after_actual_hangup",{"original_audio":AUDIO+"hangup.wav","actual":r52_vigil.proof(),"eligible":armed})
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active or not is_instance_valid(kitchen_sound):return
 if stage=="r19_call":
  r52_vigil.observe_call(dt,r52_kitchen_line(),r20_board_checked or r20_restored_bowl)
 if r52_private_echo_active and not kitchen_sound.playing:
  kitchen_sound.volume_db=r52_old_kitchen_gain;r52_private_echo_active=false
 if r52_vigil.armed and r52_vigil.tick(dt,stage=="r20_recheck_incense",r52_vigil_view(),kitchen_sound.playing):
  # Physical source and existing room acoustic bus; no global boost or text
  # telling the player what to conclude. They may investigate, or continue.
  r52_old_kitchen_gain=kitchen_sound.volume_db
  kitchen_sound.volume_db=-3.;kitchen_sound.global_position=KITCHEN
  play_file(kitchen_sound,"hangup","r52_the_private_tone_returns_from_empty_kitchen")
  r52_private_echo_active=true
  record("r52_private_tone_actual_source",{"source":str(kitchen_sound.global_position),"camera":str(cam.global_position),"real_view":r52_vigil_view(),"bus":kitchen_sound.bus,"proof":r52_vigil.proof(),"no_entity_identity_claim":true})
 if r52_atmos_ready:
  r52_atmos.tick(self,dt)
  if r52_atmos.attempted and not r52_atmos_gate_reported:
   r52_atmos_gate_reported=true
   record("r52_actual_local_light_path",r52_atmos.proof())
 if r52_ui_ready:r52_ui.tick(dt)
