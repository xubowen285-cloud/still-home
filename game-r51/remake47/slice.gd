extends "res://remake44b/slice.gd"
## Independent gameplay branch from the last verified ordinary-mode R44b.
## R46 visual candidate is deliberately not a dependency of this work.
## R47 will only persist a deliberate noncontact response; no replacement
## or identity may be inferred without the future actual authored touch.
const R47_TX=preload("res://remake47/portable_save_transaction.gd")
const R47_INTENT=preload("res://remake47/bedside_hand_intent.gd")
const R47_STORE_FIELDS:=["progress","r22","r28","r29","r30","r33","r34","r35","r37"]
const R47_FILE:="r47_first_night.cfg"
const R47_NEAR=preload("res://remake47/bedside_near_witness.gd")
const R47_HAND=preload("res://remake47/hero_arm_pose.gd")
const R47_FOLEY=preload("res://remake47/bedside_hand_foley.gd")
var r47_tx=R47_TX.new()
var r47_intent=R47_INTENT.new()
var r47_restore_refusal:=""
var r47_witness=R47_NEAR.new()
var r47_hand=R47_HAND.new()
var r47_foley=R47_FOLEY.new()
var r47_ready:=false
var r47_install_attempted:=false
var r47_hand_installed:=false
var r47_q:=false
var r47_e:=false
var r47_e_owned:=false
var r47_retracting:=false
var r47_save_retry_age:=0.
var r47_save_warned:=false
var r47_trace:Dictionary={}
func r47_portable_root()->String:
 return OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/")
func r47_final_path()->String:
 var safe:String=r47_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var dir:=DirAccess.open(safe.path_join("userdata"))
 if not dir or dir.is_link(R47_FILE) or dir.dir_exists(R47_FILE):return ""
 return safe.path_join("userdata").path_join(R47_FILE)
func portable_r28_path()->String:
 # Only all inherited writers inside an explicit synchronous transaction see
 # its stage. All normal reads/restore and catch checkpoints use final path.
 return r47_tx.staging_path if not r47_tx.staging_path.is_empty() else r47_final_path()
func restore()->void:
 super.restore()
 var path:=r47_final_path();var cfg:=ConfigFile.new()
 if path.is_empty() or cfg.load(path)!=OK:return
 var stored:Variant=cfg.get_value("r47","intent_record",{})
 if stored is Dictionary and stored.is_empty():return
 if not stored is Dictionary or not r47_intent.restore_record(stored,stage=="r20_end" and memory_discovered and next_flow.message_acknowledged):
  r47_restore_refusal="invalid or unsupported prior intent; no replacement inferred"
func r47_write_snapshot(row:Dictionary)->bool:
 if not r47_tx.begin(r47_portable_root(),R47_FILE):return false
 # Every inherited writer resolves its path dynamically. The root writer
 # creates a new ConfigFile, successive inherited writers append to THAT
 # stage, and no writer is allowed to touch final until a complete rename.
 if not super.save():r47_tx.abort();return false
 if not r47_tx.commit("r47",{"intent_record":row},R47_STORE_FIELDS):return false
 var verify:=ConfigFile.new()
 return verify.load(r47_final_path())==OK and verify.get_value("r47","intent_record",{})==row
func save()->bool:
 if qa:return true
 # Old caught/retry logic reads its genuine prior final checkpoint; never
 # redirect this read towards a newly allocated but unwritten stage.
 if threat.failed:return super.save()
 var row:Dictionary=r47_intent.status().persisted_decision
 if r47_write_snapshot(row):return true
 say("保存失败，请确认游戏目录可写。",6.);return false
func label(top:float,bottom:float,size:int)->Label:
 var l:=super.label(top,bottom,size)
 var ft:=load("res://remake47/font/FirstNightR47.otf") as Font
 if ft:l.add_theme_font_override("font",ft)
 return l
func _ready()->void:
 super._ready()
 if not active or not rest_ready:return
 r47_ready=not dawn_installed and r39_ready
 record("r47_optional_noncontact_intent_controller_ready",{"available":r47_ready,"actual_portable":r47_final_path(),"restored_intent":r47_intent.status(),"restore_refusal":r47_restore_refusal,"no_replacement_or_identity_claim":true,"new_hero_resources_deferred_until_actual_bedside":true})
func r47_install_hand()->bool:
 if r47_install_attempted:return r47_hand_installed
 r47_install_attempted=true
 if r47_hand.install(self) and r47_foley.install(self,body):r47_hand_installed=true
 record("r47_actual_original_adult_hand_assets_installed" if r47_hand_installed else "r47_actual_original_adult_hand_assets_refused",{"actual":r47_hand.proof(),"old_quiet_route_retained":true,"no_fake_hands_or_fallback":true})
 return r47_hand_installed
func r47_live()->bool:return r47_intent.phase in ["offered","ready"]
func r47_end(reason:String)->void:
 if r47_intent.phase!="committed":r47_intent.cancel(reason)
 r47_hand.end();r47_q=false;r47_e=false;r47_e_owned=false;r47_retracting=false
func request_bedside_listen()->bool:
 var was:bool=bedside.active
 if not super.request_bedside_listen():return false
 if not r47_ready:return true
 if was:
  if r47_live() or r47_retracting:record("r47_actual_player_leaves_choice_without_forced_contact",{"actual_pose":r47_hand.proof(),"intention":r47_intent.status(),"free_egress":true})
  r47_end("player voluntarily stood at actual bedside")
 elif bedside.active and r47_intent.phase=="idle" and r47_install_hand():
  r47_intent.begin_session(director.actual_step_count)
 return true
func r47_key(key:int,pressed:bool)->bool:
 if not r47_live() or not key in [KEY_Q,KEY_E]:return false
 if key==KEY_Q:r47_q=pressed
 else:
  r47_e=pressed
  if pressed:r47_e_owned=true
  else:
   var short_exit:bool=r47_e_owned and r47_intent.phase=="offered" and r47_intent.held_seconds<1.45
   r47_e_owned=false
   # Original quick E stands, not a mistaken replacement. A fresh E hold
   # attempts a gesture only while an actual near-step opportunity exists.
   if short_exit:request_bedside_listen()
 return true
func _unhandled_input(event:InputEvent)->void:
 if not qa and r47_ready and event is InputEventKey and not event.echo:
  if r47_key(event.physical_keycode,event.pressed):return
  if event.pressed and event.physical_keycode in [KEY_F10,KEY_ESCAPE] and (r47_live() or r47_retracting):r47_end("player requests exit or releases mouse")
 super._unhandled_input(event)
func r47_accept_near(ev:Dictionary)->void:
 if ev.is_empty() or not r47_intent.session_active or r47_intent.phase!="idle":return
 if not r47_hand.begin(director.at):
  record("r47_actual_hand_stance_or_direction_refused",{"actual_step":ev,"actual_hand":r47_hand.proof(),"old_quiet_route_retained":true});return
 if not r47_intent.offer_near(ev):r47_hand.end();return
 r47_q=false;r47_e=false;r47_e_owned=false;r47_save_retry_age=0.;r47_save_warned=false
 record("r47_actual_near_step_offers_noncontact_hand_intent",{"actual_step":ev,"actual_hero_pose":r47_hand.proof(),"no_touch_or_replacement":true,"free_camera":true,"optional":true})
func r47_attempt_commit()->void:
 if r47_intent.phase!="ready":return
 var row:Dictionary=r47_intent.ready_record();var real_hand:Dictionary=r47_hand.proof()
 if not bool(real_hand.get("actual_pose_safe",false)) or not bool(real_hand.get("ready",false)) or str(real_hand.get("gesture",""))!=str(row.intention) or float(real_hand.get("actual_hand_delta_m",0.))<=.10:return
 if not r47_witness.still_valid(self):r47_end("actual near-source pose lost before commit");return
 # QA scripts may prove pose but do not implicitly write a user's save; only
 # normal game save commits. Use an independent actual-config QA fixture.
 if qa:return
 if r47_save_retry_age>0.:return
 if not r47_intent.valid_intent(row) or not r47_write_snapshot(row):
  r47_save_retry_age=.35
  if not r47_save_warned:r47_save_warned=true;say("保存失败，请确认游戏目录可写。",6.)
  return
 var f:=ConfigFile.new()
 if f.load(r47_final_path())!=OK or not r47_intent.commit_ready(f.get_value("r47","intent_record",{})):return
 # Audible only after a real arm displacement and durable story intent. No
 # palm/visitor contact clip is played by this non-contact branch.
 var played:Dictionary=r47_foley.play_own_motion(int(row.near_sequence),str(row.intention),real_hand.actual_hand_start,real_hand.actual_hand_current,true)
 if not played.is_empty():sound_events+=1
 record("r47_actual_noncontact_bedside_intent_committed",{"intent":r47_intent.status().persisted_decision,"actual_hero_pose":real_hand,"actual_performed_material_sound":played,"actual_portable_sha256":FileAccess.get_sha256(r47_final_path()),"no_touched_visitor_no_replacement":true,"old_risk_and_father_answer_retained":true})
 r47_retracting=true
func _physics_process(dt:float)->void:
 if r47_ready and r47_hand_installed:
  if r47_live() or r47_retracting:
   if not r47_witness.still_valid(self):r47_end("actual hidden source or bed context lost")
   elif rest_attempt.phase=="hold":rest_attempt.last_quiet=0.
  # One narrow optional hook; original director owns all real motion/audio.
  if r47_intent.phase=="idle" and r47_intent.session_active and rest_attempt.phase=="approach":r47_witness.before(self)
 super._physics_process(dt)
 if not r47_ready or not r47_hand_installed or not active:return
 if threat.failed or dawn_installed or not bedside.active:
  if r47_live() or r47_retracting:r47_end("actual rest encounter or dawn ended this opportunity")
  elif r47_intent.session_active:r47_intent.cancel("actual bedside left")
  return
 if r47_intent.phase=="idle" and r47_intent.session_active and r47_witness.frame==Engine.get_physics_frames() and director.actual_step_count>r47_witness.pre_steps:
  var event:Dictionary=r47_witness.after(self)
  if rest_attempt.phase=="hold":
   if event.is_empty():record("r47_real_near_optional_witness_refused",{"actual":r47_witness.report,"old_quiet_route_retained":true,"no_fabricated_touch":true})
   else:r47_accept_near(event)
   if r47_intent.phase=="idle":r47_intent.cancel("no safe witnessed voluntary gesture opportunity")
 if r47_live():
  if not qa:r47_q=Input.is_physical_key_pressed(KEY_Q);r47_e=Input.is_physical_key_pressed(KEY_E)
  var valid:bool=r47_witness.still_valid(self)
  r47_intent.tick(dt,r47_q,r47_e,valid)
  r47_save_retry_age=maxf(0.,r47_save_retry_age-dt)
  if not r47_live():r47_hand.end();r47_e_owned=false
  else:
   var held:=str(r47_intent.held_key)
   if r47_intent.phase=="ready":
    # A real held response must stay complete until save, or it is canceled.
    if not (held=="withdraw" and r47_q and not r47_e or held=="reach" and r47_e and not r47_q):r47_end("completed key released before real pose/save");held=""
   if r47_live() and not r47_hand.tick(dt,held,director.at):r47_end("actual hand sweep or pose invalid")
   if r47_intent.phase=="ready":r47_attempt_commit()
   if r47_live():prompt.text="长按 Q 收手　|　长按 E 伸手　|　轻按 E 起身"
 elif r47_retracting:
  if not r47_hand.tick(dt,"",director.at) or float(r47_hand.proof().progress)<=.000001:
   r47_hand.end();r47_retracting=false
 r47_foley.tick(cam.global_position,dt)
 r47_trace={"actual_intent":r47_intent.status(),"actual_hero_pose":r47_hand.proof(),"actual_near_receipt":r47_witness.report,"actual_sound":r47_foley.actual.duplicate(true),"no_replaced_written":true}
func _exit_tree()->void:
 if r47_hand_installed:r47_foley.close()
 r47_hand.end()
 if not r47_tx.staging_path.is_empty():r47_tx.abort()
 super._exit_tree()
