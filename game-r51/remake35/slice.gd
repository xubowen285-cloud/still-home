extends "res://remake34/slice.gd"
## First-night closure through freely playable real dawn-to-car contact.
## Exact original author text; no new voice recording, no identity claim.
const DAY_FLOW=preload("res://remake35/dawn_flow.gd")
const DAY_ART=preload("res://remake35/daylight.gd")
const OUTSIDE_WORLD=preload("res://remake35/dawn_exterior.gd")
const STAGED_PREFETCH=preload("res://remake35/staged_prefetch.gd")
var dawn_prefetch=STAGED_PREFETCH.new()
var scene_assets_installed:=false
var scene_install_us:=0
const INVITE:="爸：起来啦？上车吧，路上吃。"
const QUESTION:="我：爸，你是什么时候知道奶奶被换掉的？"
const ANSWER:="爸：她比我早来这个家几年。"
var dawn=DAY_FLOW.new()
var day_art=DAY_ART.new()
var day_world=OUTSIDE_WORLD.new()
var day_ready:=false
var dawn_installed:=false
var day_enabled:=false
var dawn_trace:Dictionary={}
var previous_day_phase:="night"
var actual_bird:=AudioStreamPlayer3D.new()
var bird_played:=false
var muted_night_source:AudioStreamPlayer3D
var old_pressure_db:=-60.
var old_rain_db:=-27.
var old_window_db:=-17.
var day_trace_delay:=0.
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r35_first_night.cfg")
func label(top:float,bottom:float,size:int)->Label:
 var l:=super.label(top,bottom,size)
 var font:=load("res://remake35/font/FirstNightR35-final.otf") as Font
 if font:l.add_theme_font_override("font",font)
 return l
func restore()->void:
 super.restore()
 var p:=portable_r28_path();var f:=ConfigFile.new()
 if not p.is_empty() and f.load(p)==OK:
  dawn.restore(rest_attempt.survived and bool(f.get_value("r35","daylight",false)),bool(f.get_value("r35","answered",false)))
func save()->bool:
 if qa:return true
 if not super.save():return false
 var p:=portable_r28_path();var f:=ConfigFile.new()
 if f.load(p)!=OK:return false
 f.set_value("r35","daylight",day_enabled)
 f.set_value("r35","answered",dawn.phase=="closed")
 return f.save(p)==OK
func _ready()->void:
 super._ready()
 if not active or not rest_ready:return
 if not day_art.install(self):stop("R35 actual daylight unavailable");return
 if not dawn_prefetch.configure(PackedStringArray(["res://remake35/exterior/courtyard.gltf","res://remake35/gate/gate.gltf","res://remake35/original/sedan_sedan.res","res://remake35/original/sedan.gdshader","res://remake35/original/father.glb","res://remake35/original/homestead_lacquered_cherry_wood_diff_2k.jpg","res://remake35/original/homestead_rough_linen_nor_gl_2k.jpg","res://remake35/original/homestead_scuffed_orm.jpg"])):
  stop("R35 exact authored exterior asset closure unavailable");return
 var bird:=load("res://remake35/audio/bird_01.wav") as AudioStream
 if not bird:stop("R35 original dawn bird source missing");return
 add_child(actual_bird);actual_bird.name="R35_ActualOriginalDawnBird"
 actual_bird.global_position=Vector3(-6.5,2.2,1.4)
 actual_bird.stream=bird;actual_bird.unit_size=1.4;actual_bird.max_distance=13.;actual_bird.volume_db=-18.
 day_ready=true
 # On actual dawn resume the world light can be restored immediately while
 # the usually quick bounded original assets finish. No fake daytime door.
 if dawn.phase!="night":
  if not begin_actual_dawn(true):stop("R35 actual saved daylight restore unavailable");return
  day_art.apply(1.)
 record("r35_actual_daylight_installed_assets_queued",{"actual_daylight":day_art.proof(),"original_bird":bird.resource_path,"portable":portable_r28_path()})
func actual_entity_hidden()->bool:
 if is_instance_valid(shadow_form) and shadow_form.visible and form_visible_at(shadow_form.global_position):return false
 if glimpse and is_instance_valid(glimpse.shape) and glimpse.shape.visible:return false
 return true
func request_dawn_wait(pressed:bool)->bool:
 if not day_ready or not scene_assets_installed:return false
 return dawn.request(pressed,rest_attempt.survived,bedside.active)
func begin_actual_dawn(restored_day:bool=false)->bool:
 if dawn_installed:return true
 if not restored_day and not actual_entity_hidden():return false
 # In the authored elapsed night, the unknown body and hidden source are
 # unobserved. No visible pop or new conclusion about what occupied the room.
 if is_instance_valid(shadow_form):
  shadow_form.hide();shadow_form.collision_layer=0;shadow_form.collision_mask=0
 if glimpse and is_instance_valid(glimpse.shape) and glimpse.shape.visible:glimpse.set_glimpse(false)
 muted_night_source=director.source
 if is_instance_valid(muted_night_source):muted_night_source.stop()
 director.source=null # existing director.tick now exits; don't emit night events in daytime
 if is_instance_valid(director.hush):old_pressure_db=director.hush.volume_db
 old_rain_db=rain.volume_db
 if is_instance_valid(rain_window):old_window_db=rain_window.volume_db
 if memory.active:memory.close()
 tape_sound.stop();pending_play=false
 next_flow.close_message();phone_label.text="";phone_label.set_meta("remaining",0.)
 dawn_installed=true
 record("r35_actual_player_chose_wait_for_daylight",{"restored":restored_day,"unobserved_night_form":true,"actual_bedside":bedside.proof(),"real_rest":rest_attempt.status(),"actual_tape_verified":memory_discovered,"identity_unresolved":true,"no_camera_lock_or_overlay":true})
 return true
func enable_day_world()->bool:
 if day_enabled:return true
 if not scene_assets_installed or not day_world.activate():return false
 day_enabled=true
 if is_instance_valid(director.hush):director.hush.stop()
 rain.stop()
 if is_instance_valid(rain_window):rain_window.stop()
 if not bird_played:
  bird_played=true;actual_bird.play();sound_events+=1
  record("r35_original_dawn_bird_actual_world_source",{"actual_source":str(actual_bird.global_position),"original_source":actual_bird.stream.resource_path})
 record("r35_actual_daylight_reached",{"native_daylight":day_art.proof(),"actual_original_outside":day_world.proof(),"no_teleport":true});save()
 return true
func tick_form(dt:float)->void:
 if not dawn_installed:super.tick_form(dt)
func tick_flame(dt:float)->void:
 if not dawn_installed:super.tick_flame(dt)
 else:oil.set_flame_factor(.22*(1.-dawn.light_fraction()))
func tick_altar_glimpse(dt:float)->void:
 if not dawn_installed:super.tick_altar_glimpse(dt)
func request_bedside_listen()->bool:
 if dawn_installed:
  if not bedside.active:return false
  bedside.stand()
  record("r35_actual_player_rises_in_same_house",{"physical":bedside.proof(),"daylight":day_art.proof()});return true
 return super.request_bedside_listen()
func request_dawn_contact()->bool:
 if not day_enabled or not day_world.father_contact():return false
 if dawn.contact(true):
  record("r35_actual_original_father_invitation",{"physical":day_world.proof(),"author_text":INVITE,"original_subtitle_only":true});return true
 if dawn.ask(true):
  record("r35_actual_player_asks_original_unresolved_question",{"physical":day_world.proof(),"author_text":QUESTION,"not_identity_claim":true});return true
 if dawn.finish(true):
  record("r35_actual_original_answer_acknowledged_first_night_closed",{"physical":day_world.proof(),"author_text":ANSWER,"no_identity_resolution":true,"player_free_to_leave":true});save();return true
 return true
func interact()->void:
 if not dawn_installed:super.interact();return
 if request_bedside_listen():return
 if day_enabled:
  if day_world.can_open():
   if day_world.request_open():record("r35_actual_player_opens_real_external_door",{"physical":day_world.proof()})
   return
  if request_dawn_contact():return
func _unhandled_input(event:InputEvent)->void:
 if not qa and event is InputEventKey and not event.echo and event.physical_keycode==KEY_Q:
  if request_dawn_wait(event.pressed):return
 super._unhandled_input(event)
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active or not day_ready:return
 if not scene_assets_installed and prefetch_ready:
  if dawn_prefetch.poll():
   var before:=Time.get_ticks_usec()
   if not day_world.install(self):stop("R35 actual original exterior assembly failed");return
   scene_install_us=Time.get_ticks_usec()-before;scene_assets_installed=true
   record("r35_actual_original_dawn_assets_ready",{"actual_resource_prefetch":dawn_prefetch.proof(),"assembly_us":scene_install_us,"physical":day_world.proof()})
  elif not dawn_prefetch.error.is_empty():stop(dawn_prefetch.error);return
 var actual_still:bool=bedside.active and Vector2(body.velocity.x,body.velocity.z).length()<.07 and not next_flow.message_open
 dawn.tick(dt,actual_still,actual_entity_hidden() if dawn.phase=="waiting" else true)
 if dawn.take_dawn_commit():
  if not begin_actual_dawn():stop("R35 actual hidden-time transition refused");return
 if not dawn_installed:
  if rest_attempt.survived and bedside.active:prompt.text="按住 Q　等天亮　|　E　起身" if scene_assets_installed else "E　起身"
  dawn_trace={"dawn":dawn.status(),"real_prior_rest":rest_attempt.status()}
  return
 var f:=dawn.light_fraction()
 day_art.apply(f)
 if scene_assets_installed:day_world.tick(dt)
 if not day_enabled:
  rain.volume_db=lerpf(old_rain_db,-60.,f)
  if is_instance_valid(rain_window):rain_window.volume_db=lerpf(old_window_db,-60.,f)
  if is_instance_valid(director.hush):director.hush.volume_db=lerpf(old_pressure_db,-60.,minf(f*3.,1.))
  if scene_assets_installed and dawn.phase in ["morning","closed"]:
   if not enable_day_world():stop("R35 real original dawn area activation failed");return
 var actual_contact:bool=day_enabled and day_world.father_contact()
 dawn.conversation_tick(dt,actual_contact)
 if dawn.phase!=previous_day_phase:
  if dawn.phase=="answer":record("r35_actual_original_father_ambiguous_answer",{"physical":day_world.proof(),"author_text":ANSWER,"no_identity_resolution":true})
  previous_day_phase=dawn.phase
 # Text represents the original source's intentionally subtitle-only speech.
 # Actual proximity and visible contact, not a forced cinematic, drive dwell.
 if actual_contact and dawn.phase in ["contact","question","answer"]:
  subtitle.text=INVITE if dawn.phase=="contact" else QUESTION if dawn.phase=="question" else ANSWER
  subtitle_time=.26
 elif actual_contact and dawn.phase=="closed":
  subtitle.text="";subtitle_time=0.
 if bedside.active:prompt.text="E　起身"
 elif not day_enabled:prompt.text=""
 elif day_world.can_open():prompt.text="E　推开门"
 elif actual_contact:
  prompt.text="E　和爸爸说话" if dawn.phase=="morning" else "E　追问" if dawn.phase=="contact" and dawn.conversation_age>=DAY_FLOW.INVITE_DWELL else "E　结束谈话" if dawn.phase=="answer" and dawn.conversation_age>=DAY_FLOW.ANSWER_DWELL else ""
 elif dawn.phase=="morning":prompt.text="去屋外找爸爸。"
 elif dawn.phase!="closed":prompt.text=""
 else:prompt.text=""
 day_trace_delay-=dt
 if day_trace_delay<=0.:
  day_trace_delay=.25
  dawn_trace={"dawn":dawn.status(),"actual_daylight":day_art.proof(),"actual_world":day_world.proof() if scene_assets_installed else {}, "actual_resource_prefetch":dawn_prefetch.proof(),"actual_father_contact":actual_contact,"free_player":str(body.global_position),"no_identity_resolution":true}
