extends "res://remake33/slice.gd"
const REST_ATTEMPT=preload("res://remake34/false_sleep.gd")
const REST_PRESENCE=preload("res://remake34/rest_presence.gd")
var rest_attempt=REST_ATTEMPT.new()
const RING_LEAN=preload("res://remake34/ring_lean.gd")
var ring_lean=RING_LEAN.new()
var rest_ready:=false
var last_lean_active:=false
var last_lean_full:=false
var previous_rest_phase:="idle"
var sleep_trace:Dictionary={}
var previous_move_number:=0
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r34_first_night.cfg")
func label(top:float,bottom:float,size:int)->Label:
 var l:=super.label(top,bottom,size)
 var font:=load("res://remake34/font/FirstNightR34.otf") as Font
 if font:l.add_theme_font_override("font",font)
 return l
func restore()->void:
 super.restore()
 var f:=ConfigFile.new();var p:=portable_r28_path()
 if not p.is_empty() and f.load(p)==OK:rest_attempt.restore(next_flow.message_acknowledged and bool(f.get_value("r34","passed",false)))
func save()->bool:
 if qa:return true
 if not super.save():return false
 var f:=ConfigFile.new();var p:=portable_r28_path()
 if f.load(p)!=OK:return false
 f.set_value("r34","passed",rest_attempt.survived)
 return f.save(p)==OK
func _ready()->void:
 director=REST_PRESENCE.new();director.attempt=rest_attempt
 super._ready()
 rest_ready=active and next_ready
 if rest_ready and not ring_lean.install(self):stop("R34 actual close bangle geometry unavailable");rest_ready=false
func request_inspection_zoom(pressed:bool)->bool:
 if not rest_ready:return super.request_inspection_zoom(pressed)
 if not pressed and ring_lean.engaged():return ring_lean.request(false)
 if pressed and inspect.current()=="ring":
  zoom_held=false
  return ring_lean.request(true)
 return super.request_inspection_zoom(pressed)
func request_family_inspect()->bool:
 if not rest_ready or inspect.current()!="ring":return super.request_family_inspect()
 if ring_lean.progress<.85:
  say("在柜前蹲下细看。",2.0);return true
 var actual:Dictionary=inspect.metrics("ring")
 if not bool(actual.valid):return false
 if next_flow.inspect_ring(true):
  say("奶奶从来不肯摘。",2.5)
  record("r34_actual_close_original_ring_observed",{"physical":actual,"lean":ring_lean.proof(),"no_claim_player_counted_the_bands":true});save()
 return true
func _unhandled_input(event:InputEvent)->void:
 super._unhandled_input(event)
 if rest_ready and event is InputEventMouseMotion:ring_lean.sync_after_look()
func request_bedside_listen()->bool:
 var was:bool=bedside.active
 if not super.request_bedside_listen():return false
 if rest_ready:
  if was:rest_attempt.abort()
  elif rest_attempt.begin(next_flow.message_acknowledged,bedside.active,director.actual_step_count):
   previous_move_number=director.actual_move_count
   record("r34_player_chooses_to_keep_still_at_physical_bed",{"actual_bedside":bedside.proof(),"real_father_warning":true,"not_full_lie":true,"free_camera_and_egress":true})
 return true
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not rest_ready or not active:return
 var actual_motion:bool=director.actual_move_count>previous_move_number
 previous_move_number=director.actual_move_count
 var cue:Dictionary=director.audible_last.duplicate(true)
 var source_at:=director.at as Vector3
 # Horizontal distance avoids misinterpreting the player's voluntary lowered
 # eye as movement of the real hidden source. Existing acoustic 3D unchanged.
 var d:float=director.distance_to_player(self,source_at)
 var raw:Array=cue.get("source",[])
 if raw.size()==3:cue["sleep_distance"]=director.distance_to_player(self,Vector3(float(raw[0]),float(raw[1]),float(raw[2])))
 rest_attempt.step(dt,bedside.active,next_flow.message_open,d,director.actual_step_count,cue,actual_motion,not director.observed_now)
 if previous_rest_phase!=rest_attempt.phase:
  record("r34_actual_rest_phase",{"from":previous_rest_phase,"to":rest_attempt.phase,"state":rest_attempt.status(),"actual_source":director.trace.duplicate(true),"physical_floor_posture":bedside.proof()})
  previous_rest_phase=rest_attempt.phase
 if rest_attempt.take_pass():
  record("r34_actual_hidden_approach_and_withdrawal_complete",{"state":rest_attempt.status(),"real_source":director.trace.duplicate(true),"free_egress":true,"not_identity_claim":true});save()
 if bedside.active:
  prompt.text="E　起身" if rest_attempt.phase=="passed" else "保持安静　E　离开床边"
 elif inspect.current()=="ring":
  prompt.text="E　看看银镯" if ring_lean.progress>=.85 else "按住右键　蹲下细看" if ring_lean.eligible() else "靠近柜前，再细看银镯"
 ring_lean.tick(dt)
 if last_lean_active!=ring_lean.active:
  last_lean_active=ring_lean.active
  record("r34_actual_ring_lean_state",{"proof":ring_lean.proof()})
 var full:bool=ring_lean.progress>=.98
 if full and not last_lean_full:record("r34_actual_ring_close_eye_pose",{"proof":ring_lean.proof(),"actual_ring_visible":inspect.metrics("ring")})
 last_lean_full=full
 sleep_trace={"actual_rest":rest_attempt.status(),"physical_source":str(source_at),"actual_distance":d,"actual_motion":actual_motion,"actual_hidden":not director.observed_now,"physical_posture":bedside.proof()}
