extends "res://remake28c/slice.gd"
## The first-night continuation connects the actual received key to a genuine
## physical cabinet and the author's original VHS memory. No invisible pickup,
## no teleport into too-narrow storage, no simulated film-as-entire-game.
const STORAGE=preload("res://remake29/storage_vhs.gd")
const LOW_NAV=preload("res://remake29/low_key_lighting.gd")
const LOW_PRACT=preload("res://remake29/low_practical_lamp.gd")
const STOVE=preload("res://remake29/stove_practical.gd")
var storage=STORAGE.new()
var low_nav=LOW_NAV.new()
var low_practical=LOW_PRACT.new()
var stove=STOVE.new()
var stove_ready:=false
# Diagnostic default until native A/B, then deliberately promote chosen.
var default_low_lighting_enabled:=false
var low_navigation_active:=false
var low_practical_active:=false
var cabinet_sound:=AudioStreamPlayer3D.new()
var hinge_sound:=AudioStreamPlayer3D.new()
var hinge_motion_started:=false
var storage_ready:=false
var storage_tape_saved:=false
var storage_open_saved:=false
var storage_finished:=false
var cabinet_open_logged:=false
var storage_trace:Dictionary={}
var storage_trace_delay:=0.
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r29_first_night.cfg")
func label(top:float,bottom:float,size:int)->Label:
 var l:=super.label(top,bottom,size)
 var font:=load("res://remake29/font/FirstNightR29.otf") as Font
 if font:l.add_theme_font_override("font",font)
 return l
func restore()->void:
 super.restore()
 var path:=portable_r28_path()
 if path.is_empty():return
 var f:=ConfigFile.new()
 if f.load(path)!=OK:return
 if meal_restored_complete and stage=="r20_end":
  storage_open_saved=bool(f.get_value("r29","cabinet_open",false))
  storage_tape_saved=storage_open_saved and bool(f.get_value("r29","tape_taken",false))
func save()->bool:
 if qa:return true
 if not super.save():return false
 var path:=portable_r28_path()
 var f:=ConfigFile.new()
 if f.load(path)!=OK:return false
 f.set_value("r29","cabinet_open",storage_ready and storage.is_open() and meal.key_taken)
 f.set_value("r29","tape_taken",storage_ready and storage.taken and meal.key_taken)
 if f.save(path)!=OK:say("保存失败，请确认游戏目录可写。",6.);return false
 return true
func _ready()->void:
 super._ready()
 if not active:return
 if not storage.install(self):stop("R29 actual physical cabinet source closure failed");return
 if not stove.install(self):stop("R29 actual physically supported pot could not install");return
 stove_ready=true
 record("r29_original_pot_supported_on_real_burner",{"physical":stove.proof(),"gas_optional_default_off":true})
 add_child(cabinet_sound);cabinet_sound.name="R29_ActualCabinetFoley";cabinet_sound.unit_size=1.;cabinet_sound.max_distance=8.;cabinet_sound.volume_db=-14.
 add_child(hinge_sound);hinge_sound.name="R29_ActualMovingHingeFoley";hinge_sound.unit_size=1.;hinge_sound.max_distance=8.;hinge_sound.volume_db=-14.
 storage_ready=true
 # Restoration is only an already-verified stable historical key/tape state;
 # no active animation/partially open door is written to a checkpoint.
 if meal_restored_complete and storage_open_saved:
  storage.angle=90.;storage.hinge.rotation.y=PI*.5;storage.opening=false;cabinet_open_logged=true
  if storage_tape_saved:
   storage.tape.hide();storage.taken=true;storage_finished=true
 record("r29_actual_cabinet_installed",{"physical":storage.proof(),"portable_path":portable_r28_path(),"actual_story_requires_key":true})
 if default_low_lighting_enabled and not enable_low_lighting():stop("R29 actual low-light setup failed");return
func enable_low_navigation()->bool:
 if not active:return false
 if low_navigation_active:return true
 if not low_nav.install(self,.23,.22):return false
 low_navigation_active=true
 record("r29_high_ceiling_lights_only_navigation",{"native_audit":low_nav.proof()})
 return true
func enable_low_practical()->bool:
 if not active or not low_navigation_active:return false
 if low_practical_active:return true
 if not low_practical.install(self):return false
 low_practical.set_lit(true)
 low_practical_active=true
 record("r29_actual_below_eye_practical",{"physical_practical":low_practical.proof(),"native_sources":low_nav.proof()})
 return true
func enable_low_lighting()->bool:return enable_low_navigation() and enable_low_practical()
func set_optional_stove_fire(lit:bool,factor:float=1.)->bool:
 if not active or not stove_ready:return false
 stove.set_lit(lit,factor)
 record("r29_optional_real_low_gas_source",{"physical":stove.proof()})
 return true
func cabinet_foley(at:Vector3,resource:String,event:String)->void:
 var s:=load(resource) as AudioStream
 if not s:stop("R29 original Foley absent: "+resource);return
 cabinet_sound.global_position=at;cabinet_sound.stream=s;cabinet_sound.play();sound_events+=1
 record(event,{"source":str(at),"file":resource,"duration":s.get_length()})
func interact()->void:
 if not active:return
 if storage_ready and stage=="r20_end" and meal.key_taken and not storage_finished:
  if not storage.is_open():
   if storage.can_see("door",1.25):
    if storage.unlock_open(true):
     cabinet_foley(storage.target("door"),"res://remake28/audio/keys_01.wav","r29_real_received_key_unlocks_cabinet")
    elif not storage.opening:
     say("往后退一点。",1.8)
    return
  elif storage.can_see("tape",1.15):
   if storage.take_tape():
    storage_finished=true
    cabinet_foley(storage.target("tape"),"res://remake29/audio/pickup_01.wav","r29_real_1988_vhs_picked_up")
    say("一九八八年，七月。好像是爸拍的。",4.1);save()
    record("r29_new_knowledge_father_recorded_family_memory",{"actual_physical_tape":storage.proof(),"no_fake_full_film":true})
   return
 super.interact()
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active or not storage_ready:return
 var was_open:bool=storage.is_open()
 var before_angle:float=storage.angle
 storage.tick(dt)
 if storage.angle>before_angle+.001 and not hinge_motion_started:
  hinge_motion_started=true
  var stream:=load("res://remake29/audio/door_open_01.wav") as AudioStream
  if not stream:stop("R29 expected actual opening sound missing");return
  hinge_sound.global_position=storage.hinge.global_position;hinge_sound.stream=stream;hinge_sound.play();sound_events+=1
  record("r29_actual_hinge_sound_on_motion",{"true_angle":storage.angle,"before_angle":before_angle,"source":str(hinge_sound.global_position)})
 if not was_open and storage.is_open() and not cabinet_open_logged:
  cabinet_open_logged=true
  record("r29_key_reveals_actual_storage",{"actual":storage.proof()});save()
 if stage=="r20_end" and meal.key_taken and not storage_finished:
  if not storage.is_open():
   prompt.text="E　用钥匙开柜门" if not storage.opening and storage.can_see("door",1.25) else ""
  else:
   prompt.text="E　取录像带" if storage.can_see("tape",1.15) else ""
 elif storage_finished:
  prompt.text="F10 保存退出"
 storage_trace_delay-=dt
 if storage_trace_delay<=0.:
  storage_trace_delay=.25
  storage_trace={"key_received":meal.key_taken,"vhs_taken":storage_finished,"actual":storage.proof()}
func _exit_tree()->void:
 if is_instance_valid(cabinet_sound):cabinet_sound.stop()
 if is_instance_valid(hinge_sound):hinge_sound.stop()
 super._exit_tree()
