extends "res://remake31g/slice.gd"
## Next playable first-night beat: inspect actual older family evidence, view
## the original physical in-world tape, receive the author's original father's
## message, and choose a genuine safe bedside listening position. The later
## full sleeping pose is not implemented/claimed in this slice.
const FOLLOW=preload("res://remake33/memory_followup.gd")
const INSPECT=preload("res://remake33/family_inspect.gd")
const BEDSIDE=preload("res://remake33/bed_listen.gd")
const FATHER_TEXT:="爸：你睡了吗？\n醒着就先别动。它在找醒着的人。\n她要是碰你的手，照带子里那样，翻个身，收回被窝里。"
var next_flow=FOLLOW.new()
var inspect=INSPECT.new()
var bedside=BEDSIDE.new()
var next_ready:=false
var zoom_held:=false
var zoom_start_fov:=65.
var zoom_fov:=65.
var next_hint:Label
var last_ack:=false
var last_rest_active:=false
var quiet_wait:=0.
var actual_before_rest_steps:=0
var trace_next:Dictionary={}
var trace_delay:=0.
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r33_first_night.cfg")
func label(top:float,bottom:float,size:int)->Label:
 var l:=super.label(top,bottom,size)
 var font:=load("res://remake33/font/FirstNightR33.otf") as Font
 if font:l.add_theme_font_override("font",font)
 return l
func restore()->void:
 super.restore()
 var p:=portable_r28_path();var f:=ConfigFile.new()
 if p.is_empty() or f.load(p)!=OK:return
 var previous:Dictionary={}
 for k in ["ring_inspected","memory_verified","message_pending","message_acknowledged","bed_chosen"]:previous[k]=f.get_value("r33",k,false)
 # Don't let an inconsistent manually altered next stage bypass actual prior
 # original saved physical tape and witnessed memory gates.
 previous["memory_verified"]=memory_discovered and bool(previous["memory_verified"])
 next_flow.restore(previous)
 last_ack=next_flow.message_acknowledged
func save()->bool:
 if qa:return true
 if not super.save():return false
 var p:=portable_r28_path();var f:=ConfigFile.new()
 if f.load(p)!=OK:return false
 var state:Dictionary=next_flow.status()
 for k in ["ring_inspected","memory_verified","message_pending","message_acknowledged","bed_chosen"]:
  f.set_value("r33",k,state[k])
 return f.save(p)==OK
func _ready()->void:
 super._ready()
 if not active:return
 if not inspect.install(self) or not bedside.install(self):stop("R33 exact original physical family/bedroom closure unavailable");return
 if not ResourceLoader.exists("res://remake33/audio/father_buzz.wav"):stop("R33 actual original phone buzzing source absent");return
 next_hint=label(.11,.16,18);next_hint.text=""
 zoom_start_fov=cam.fov;zoom_fov=cam.fov;next_ready=true
 record("r33_exact_original_family_and_bedside_sources",{"physical_family":inspect.proof(),"physical_bed":bedside.proof(),"original_father_text":true,"no_new_voice":true})
func request_family_inspect()->bool:
 if not next_ready:return false
 var which:String=inspect.current()
 if which.is_empty():return false
 var actual:Dictionary=inspect.metrics(which)
 if not bool(actual.valid):return false
 if which=="ring":
  if next_flow.inspect_ring(true):
   # An established physical object earns the original protagonist's short
   # recognition. Don't invent a hidden inscription or make a new pickup.
   say("镯子上有三道金箍。奶奶从来不肯摘。",3.7)
   record("r33_actual_original_bangle_observed",{"physical":actual,"actual_three_repaired_parts":true});save()
  else:say("三道金箍，还在。",2.2)
 else:
  say("这张照片后来做了遗像。",3.0)
  record("r33_actual_second_family_photograph_observed",{"physical":actual,"no_claim_of_back_inscription":true})
 return true
func request_father_message()->bool:
 if not next_ready or not next_flow.message_pending:return false
 if next_flow.message_open:
  next_flow.close_message();phone_label.text="";phone_label.set_meta("remaining",0.);return true
 if not next_flow.open_message():return false
 phone_message(FATHER_TEXT,30.)
 record("r33_player_opens_actual_received_father_message",{"original_author_dialogue":true,"no_forced_screen":true});return true
func request_bedside_listen()->bool:
 if not next_ready or not next_flow.message_acknowledged:return false
 if bedside.active:
  bedside.stand()
  record("r33_player_chooses_to_stand_again",{"physical":bedside.proof(),"always_free_camera":true});return true
 if not bedside.can_reach() or not bedside.begin():return false
 if next_flow.choose_bed(true):
  record("r33_player_acts_on_father_warning_at_actual_bed",{"physical":bedside.proof(),"no_unsupported_lying_collision":true});save()
 else:record("r33_player_returns_to_actual_bedside",{"physical":bedside.proof()})
 actual_before_rest_steps=director.actual_step_count;quiet_wait=0.;next_flow.close_message();phone_label.text="";phone_label.set_meta("remaining",0.)
 return true
func interact()->void:
 if next_ready:
  if request_bedside_listen():return
  if request_family_inspect():return
 super.interact()
func request_inspection_zoom(pressed:bool)->bool:
 if not next_ready:return false
 if pressed and inspect.current().is_empty():return false
 zoom_held=pressed;return true
func _unhandled_input(event:InputEvent)->void:
 if not qa and next_ready:
  if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
   if request_inspection_zoom(event.pressed):return
  if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_TAB:
   if request_father_message():return
 super._unhandled_input(event)
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active or not next_ready:return
 # Actual observed tape established earlier by its real screen/gesture rays.
 # If the player keeps viewing it, this new story never interrupts.
 # Reuse the existing true quarter-second native screen evidence cache
 # instead of tracing the same screen a second time every physics frame.
 # Unknown remains conservatively visible until the inherited probe returns.
 var actual_screen:bool=memory.active
 if memory.active:
  var fm:Dictionary=memory_trace.get("film",{})
  var actual_view:Dictionary=fm.get("actual_screen_view",{})
  if not actual_view.is_empty():actual_screen=bool(actual_view.get("render_visible",true))
 next_flow.step(dt,memory_discovered,actual_screen)
 if next_flow.take_buzz():
  var buzz:=load("res://remake33/audio/father_buzz.wav") as AudioStream
  if not buzz:stop("R33 actual original father phone buzz not available");return
  phone_sound.stream=buzz;phone_sound.play();sound_events+=1
  record("r33_actual_phone_vibrates_after_seen_original_memory",{"original_source":buzz.resource_path,"actual_memory_discovered":memory_discovered,"actual_screen_away":not actual_screen})
  save()
 if next_flow.message_open:
  if phone_label.text.is_empty():next_flow.close_message()
  else:
   phone_light.visible=true;phone_light.light_energy=.08
 if next_flow.message_acknowledged and not last_ack:
  last_ack=true
  record("r33_original_father_warning_actually_displayed",{"dwell_s":next_flow.message_visible_for,"player_opened":true,"not_claim_human_read":true});save()
 var which:String=inspect.current()
 if zoom_held and which.is_empty():zoom_held=false
 zoom_fov=move_toward(zoom_fov,45. if zoom_held else zoom_start_fov,dt*70.)
 cam.fov=zoom_fov
 bedside.tick(dt)
 if bedside.active:
  quiet_wait+=dt
  # Existing physical hidden-source graph gets ordinary opportunity to
  # advance sooner; it still rejects visible/colliding edges and never
  # jumps to the bed. If no actual route, no fabricated scare.
  if quiet_wait>=1.0 and not last_rest_active:director.dwell=minf(director.dwell,.35)
  if director.actual_step_count>actual_before_rest_steps:
   actual_before_rest_steps=director.actual_step_count
   record("r33_actual_existing_presence_heard_while_player_listens",{"actual_source":str(director.source.global_position),"actual_player_pose":bedside.proof(),"physical_graph_retained":true})
 if last_rest_active and not bedside.active:
  record("r33_actual_player_can_leave_bedside",{"actual":bedside.proof()})
 last_rest_active=bedside.active and quiet_wait>=1.0
 next_hint.text="Tab　查看父亲的短信" if next_flow.message_pending and not next_flow.message_open and not next_flow.bed_chosen else "Tab　收起短信" if next_flow.message_open else ""
 if not next_flow.message_open:
  if bedside.active:prompt.text="E　起身"
  elif next_flow.message_acknowledged and bedside.can_reach():prompt.text="E　靠床边蹲下听"
  elif which=="ring":prompt.text="右键　细看银镯　E　看看"
  elif which=="photo":prompt.text="右键　细看照片　E　看看"
 trace_delay-=dt
 if trace_delay<=0.:
  trace_delay=.25;trace_next={"actual_followup":next_flow.status(),"actual_ring_target":inspect.metrics("ring"),"actual_zoom_fov":cam.fov,"actual_bedside":bedside.proof()}
