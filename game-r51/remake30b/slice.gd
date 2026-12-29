extends "res://remake29b/slice.gd"
## After actual key and physical VHS, the authored original 1988 memory runs
## in-world on the original real curved CRT, not a locked cinematic. The
## player can turn, step away, pause or rewind. No external film or voice.
const CRT=preload("res://remake30/crt_player.gd")
const MEMORY=preload("res://remake30/memory_host.gd")
var crt=CRT.new()
var memory=MEMORY.new()
var crt_ready:=false
var tape_inserted_saved:=false
var memory_discovered:=false
var memory_started_once:=false
var memory_trace:Dictionary={}
var memory_trace_delay:=0.
# Strong references keep exactly the requested resources alive until the film is destroyed.
# Only one independent request is outstanding, and get is called only after LOADED.
const EARLY_RESOURCES:PackedStringArray=[
 "res://remake30/memory_assets/homestead_linen.jpg",
 "res://remake30/memory_assets/homestead_limewall.jpg",
 "res://remake30/memory_assets/homestead_cement.jpg",
 "res://remake30/memory_assets/homestead_wood.jpg",
 "res://remake30/memory_assets/homestead_fine_grained_wood_col_2k.jpg",
 "res://remake28/meal_actor/assets/grandma_calico.png",
 "res://remake28/meal_actor/assets/grandma.glb",
 "res://remake30/memory_assets/hero_hero_detail.png",
 "res://remake30/memory_assets/hero_short01_diffuse.png",
 "res://remake30/memory_assets/child_face.res",
 "res://remake30/memory_assets/child_shirt.res",
 "res://remake30/memory_assets/child_hand.res",
 "res://remake30/memory_assets/child_quilt.res",
 "res://remake30/memory_assets/tape_01.wav",
 "res://remake30/memory_assets/vhs_load_01.wav"]
var prefetch_refs:Array[Resource]=[]
var prefetch_index:=0
var prefetch_inflight:=false
var pending_play:=false
var prefetch_ready:=false
func poll_prefetch()->bool:
 if prefetch_ready:return true
 if prefetch_index>=EARLY_RESOURCES.size():
  prefetch_ready=true
  return true
 var path:=EARLY_RESOURCES[prefetch_index]
 if not prefetch_inflight:
  var err:=ResourceLoader.load_threaded_request(path,"",false)
  if err!=OK:stop("R30 prefetch request failed: "+path);return false
  prefetch_inflight=true
  return false
 var status:=ResourceLoader.load_threaded_get_status(path)
 if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return false
 if status!=ResourceLoader.THREAD_LOAD_LOADED:stop("R30 prefetch load failed: "+path);return false
 var resource:=ResourceLoader.load_threaded_get(path)
 if not resource:stop("R30 prefetch resource absent: "+path);return false
 prefetch_refs.append(resource)
 prefetch_index+=1;prefetch_inflight=false
 return false
var tape_sound:=AudioStreamPlayer3D.new()
var loading_sound:=AudioStreamPlayer3D.new()
var door_resonance:=AudioStreamPlayer3D.new()
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r30b_first_night.cfg")
func label(top:float,bottom:float,size:int)->Label:
 var l:=super.label(top,bottom,size)
 var font:=load("res://remake30/font/FirstNightR30.otf") as Font
 if font:l.add_theme_font_override("font",font)
 return l
func restore()->void:
 super.restore()
 var path:=portable_r28_path()
 if path.is_empty():return
 var f:=ConfigFile.new()
 if f.load(path)!=OK:return
 if meal_restored_complete and storage_tape_saved:
  tape_inserted_saved=bool(f.get_value("r30","tape_inserted",false))
  memory_discovered=tape_inserted_saved and bool(f.get_value("r30","memory_discovered",false))
func save()->bool:
 if qa:return true
 if not super.save():return false
 var path:=portable_r28_path();var f:=ConfigFile.new()
 if f.load(path)!=OK:return false
 f.set_value("r30","tape_inserted",crt_ready and crt.loaded and storage_finished)
 f.set_value("r30","memory_discovered",memory_discovered)
 if f.save(path)!=OK:say("保存失败，请确认游戏目录可写。",6.);return false
 return true
func _ready()->void:
 super._ready()
 if not active:return
 if not crt.install(self):stop("R30 actual physical original CRT/VCR unavailable");return
 crt_ready=true
 for p in [tape_sound,loading_sound,door_resonance]:
  add_child(p);p.unit_size=1.;p.max_distance=7.;p.volume_db=-18.
 tape_sound.name="R30_OriginalVHSPhysicalPlayback";loading_sound.name="R30_RealVHSSlotLoading";door_resonance.name="R30_OriginalDoorwayFoleyAfterMemory"
 tape_sound.global_position=crt.target("screen");loading_sound.global_position=crt.target("slot")
 # Earlier R20 native actual physical adjacent-door source, not a camera sound.
 door_resonance.global_position=Vector3(-1.55,1.12,.96)
 if tape_inserted_saved and not crt.restore_loaded():stop("R30 invalid saved historical VHS");return
 record("r30_real_original_crt_installed",{"physical":crt.proof(),"actual_camera_not_locked":true})
func actual_audio(p:AudioStreamPlayer3D,path:String,tag:String,looped:bool=false)->bool:
 var source:=load(path) as AudioStreamWAV
 if not source:return false
 if looped:
  var independent:=source.duplicate() as AudioStreamWAV
  independent.loop_mode=AudioStreamWAV.LOOP_FORWARD;independent.loop_end=int(independent.get_length()*independent.mix_rate)
  p.stream=independent
 else:p.stream=source
 p.play();sound_events+=1;record(tag,{"actual_source":str(p.global_position),"original_file":path,"duration":p.stream.get_length(),"spatial":true})
 return true
func start_real_tape()->bool:
 if not crt_ready or not crt.loaded or not storage_finished or memory.active:return false
 if not memory.start(self,crt.screen,Vector3.FORWARD,crt):return false
 if not actual_audio(tape_sound,"res://remake30/memory_assets/tape_01.wav","r30_original_hiss_from_physical_crt",true):return false
 memory_started_once=true
 record("r30_actual_1988_3d_memory_starts",{"physical_vhs":crt.proof(),"actual_film":memory.proof(),"camera_unlocked":true})
 return true
func interact()->void:
 if not active:return
 if crt_ready and stage=="r20_end" and storage_finished:
  if not crt.inserted and crt.can_see("slot",1.24):
   if crt.insert_vhs():
    if not actual_audio(loading_sound,"res://remake30/memory_assets/vhs_load_01.wav","r30_physical_vhs_loaded_foley"):stop("R30 missing original VCR load Foley")
    record("r30_player_inserts_actual_retrieved_vhs",{"actual":crt.proof()})
   return
  if crt.loaded and crt.can_see("screen",2.0):
   if not memory.active:
    pending_play=true
   else:
    memory.toggle();record("r30_player_controlling_physical_tape",{"playing":memory.clock.playing,"actual_seconds":memory.clock.seconds})
   return
 super.interact()
func request_rewind(pressed:bool)->bool:
 if not memory.active:return false
 if pressed and not crt.can_see("screen",2.0):return false
 memory.rewind(pressed)
 record("r30_player_rewinds_actual_tape",{"pressed":pressed,"actual_seconds":memory.clock.seconds})
 return true
func _unhandled_input(event:InputEvent)->void:
 if not qa and event is InputEventKey and event.physical_keycode==KEY_R and not event.echo:
  if request_rewind(event.pressed):return
 super._unhandled_input(event)
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active or not crt_ready:return
 var was_loaded:bool=crt.loaded
 crt.tick(dt)
 # Begin while the player is still elsewhere; never block on an unfinished resource.
 poll_prefetch()
 if not was_loaded and crt.loaded:pending_play=true
 if pending_play and prefetch_ready and not memory.active:
  pending_play=false
  if not start_real_tape():stop("R30 exact original tape playback failed");return
  save()
 if memory.active:
  memory.tick(dt);tape_sound.stream_paused=not memory.clock.playing
  tape_sound.pitch_scale=1.75 if memory.clock.reversing else 1.
  if memory.clock.seconds>=19.50 and not memory_discovered:
   var evidence:Dictionary=memory.clock.evidence()
   if evidence.gesture_observed and evidence.second_hand_observed and evidence.ending_observed:
    memory_discovered=true
    actual_audio(door_resonance,"res://remake22/audio/wood_tick_01.wav","r30_actual_adjacent_doorway_foley")
    # Original author's V09 line at living-room doorway outside recording.
    # Public original dialogue remains unvoiced; no surrogate actor recording.
    say("门口｜长大了，就想起来了？",3.6)
    record("r30_player_witnesses_actual_memory_and_doorway",{"evidence":evidence,"voice_original_public_muted":true});save()
 if stage=="r20_end" and storage_finished:
  if not crt.inserted:
   prompt.text="E　放入录像带" if crt.can_see("slot",1.24) else ""
  elif crt.loaded and crt.can_see("screen",2.):
   if not memory.active:prompt.text="录像带…" if pending_play else "E　播放录像"
   elif memory.clock.seconds>=19.50:prompt.text="E　重播　R 倒带"
   else:prompt.text=("E　暂停" if memory.clock.playing else "E　继续")+"　R 倒带"
  else:prompt.text=""
 memory_trace_delay-=dt
 if memory_trace_delay<=0.:
  memory_trace_delay=.25;memory_trace={"actual_crt":crt.proof(),"film":memory.proof() if memory.active else {},"observed_memory":memory_discovered}
func _exit_tree()->void:
 if memory.active:memory.close()
 for p in [tape_sound,loading_sound,door_resonance]:
  if is_instance_valid(p):p.stop()
 super._exit_tree()
