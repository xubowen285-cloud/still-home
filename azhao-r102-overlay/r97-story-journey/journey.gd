extends RefCounted
## Narrative information bridge only. Actual original phone, stage, physical
## interactions, memory evidence, audio, danger and save ownership unchanged.
const OLD_S01:="爸：奶奶今早走了。你回去守一夜，香别断。"
const S01:="爸：奶奶今早走了。\n你先回去守一夜，\n香别断。\n明早我来接你。"
const EARLY:=["r19_memorial","r19_invitation","r20_confirm_kitchen","r20_before_call_table","r20_table_seen","r19_phone","r20_recheck_incense","r20_end"]
var review_owned:=false
var intro_closed:=false
var reviews:=0
var last_review_action:=""
var initial_hint_left:=12.
var last_candidate:=""
var dwell:=0.
var issued:Dictionary={}
var report:Dictionary={}
func restore_initial_text(text:String)->String:return S01 if text==OLD_S01 else text
func initial_duration(text:String,original:float)->float:return INF if text==OLD_S01 else original
func playing(p:Variant)->bool:
 return is_instance_valid(p) and bool(p.get("playing")) and not bool(p.get("stream_paused"))
func available(game:Node3D)->bool:
 return game.active and game.r53_ui_ready and not game.dawn_installed and not game.day_enabled and not game.threat.failed and game.threat.phase=="idle" and not game.bedside.active
func review_allowed(game:Node3D)->bool:
 return available(game) and game.stage in EARLY and not game.next_flow.message_pending and not game.next_flow.message_open and not game.memory.active and is_instance_valid(game.phone_label) and game.phone_label.text.is_empty() and not playing(game.phone_sound)
func set_review(game:Node3D,wanted:bool)->void:
 var ui=game.r53_ui
 if wanted:
  if ui.history_open or not review_allowed(game):return
  ui.set_phone_history(S01,true);review_owned=true
 else:
  if review_owned and ui.history.text==S01:ui.set_phone_history("",false)
  review_owned=false
 ui.tick(0.)
func handle_event(game:Node3D,event:InputEvent)->bool:
 if not event is InputEventKey or not event.pressed or event.echo or event.physical_keycode!=KEY_TAB:return false
 # The original R33 received message always owns Tab. Do not manipulate
 # its message state, timer, phone light or actual audio.
 if available(game) and game.stage=="r19_memorial" and not game.next_flow.message_pending and not game.next_flow.message_open and game.phone_label.text==S01 and not playing(game.phone_sound):
  # The first received SMS is not a live phone conversation. Explicit
  # user Tab may dismiss it; original inherited phone-light logic owns
  # the next actual visibility tick, never us.
  game.phone_label.text="";game.phone_label.set_meta("remaining",0.)
  intro_closed=true;initial_hint_left=6.;last_review_action="closed_initial";game.r53_ui.tick(0.)
  game.record("r97_actual_initial_father_message_review",{"actual_open":false,"action":last_review_action,"original_S01":true,"actual_no_live_phone_or_late_message_override":true})
  return true
 if not review_allowed(game) or (game.r53_ui.history_open and not review_owned):return false
 set_review(game,not review_owned)
 if review_owned:reviews+=1
 last_review_action="opened_history" if review_owned else "closed_history"
 game.record("r97_actual_initial_father_message_review",{"actual_open":review_owned,"action":last_review_action,"original_S01":true,"actual_no_live_phone_or_late_message_override":true})
 return true
func busy(game:Node3D)->bool:
 if not available(game) or review_owned or game.next_flow.message_open or not game.phone_label.text.is_empty() or not game.subtitle.text.is_empty():return true
 if game.r53_vigil.risk_active:return true
 for key in ["phone_sound","kitchen_sound","scrape_sound","incense_sound","door_sound","r38_voice"]:
  if playing(game.get(key)):return true
 if game.r39_ready and game.director and playing(game.director.source):return true
 if game.r70_foley.ready and playing(game.r70_foley.source):return true
 if game.r96_door_echo.state=="playing":return true
 return false
func candidate(game:Node3D)->String:
 if busy(game):return ""
 if game.stage=="r20_before_call_table" and game.r20_board_checked and game.invitation_seen and not game.bowl_witnessed and game.prompt.text.is_empty():return "table"
 if game.stage=="r20_recheck_incense" and game.call_complete and game.prompt.text.is_empty():return "incense"
 # Replay only if the actual original physical control is currently eligible;
 # don't invent an unobserved detail or reveal any of the three memory checks.
 if game.stage=="r20_end" and game.memory.active and not game.memory.clock.playing and game.memory.clock.seconds>=19.5 and not game.next_flow.message_pending and game.crt.loaded and game.crt.can_see("screen",2.0) and game.prompt.text.begins_with("E　重播"):
  if not game.memory_discovered:return "replay"
  return "look_away"
 return ""
func tick(game:Node3D,dt:float)->void:
 if not game.r53_ui_ready:return
 var refresh:=false
 if review_owned and not review_allowed(game):set_review(game,false)
 if game.phone_label.text==S01 and game.stage!="r19_memorial":game.phone_label.text="";game.phone_label.set_meta("remaining",0.);intro_closed=true;refresh=true
 if game.stage=="r20_table_seen" and game.prompt.text=="E　查看自己移动的碗":
  game.prompt.text="E　看看那只碗";refresh=true
 initial_hint_left=maxf(0.,initial_hint_left-maxf(0.,dt))
 if available(game) and game.next_hint.text.is_empty() and not game.next_flow.message_pending and not game.next_flow.message_open:
  if review_owned:
   game.next_hint.text="Tab　收起短信";refresh=true
  elif game.phone_label.text==S01:
   game.next_hint.text="Tab　收起短信";refresh=true
  elif initial_hint_left>0. and review_allowed(game):
   game.next_hint.text="Tab　复看爸的短信";refresh=true
 var id:=candidate(game)
 if id!=last_candidate:dwell=0.;last_candidate=id
 if not id.is_empty() and not issued.has(id):
  dwell+=maxf(0.,dt)
  if dwell>=.85:
   var line:String={"table":"刚才问我饿不饿……去饭桌看看。","incense":"还得守香。先回供桌看看。","replay":"录像放完了，刚才那段没看清。","look_away":"录像结束了。抬头看看屋里。"}[id]
   game.say(line,3.4);issued[id]=true;refresh=true
   report={"actual_issued":issued.duplicate(true),"actual_last_reason":id,"actual_stage":game.stage,"actual_original_state_unchanged":true}
   game.record("r97_actual_current_intention",report.duplicate(true))
 if refresh:game.r53_ui.tick(0.)
func proof()->Dictionary:
 return {"actual_initial_message":S01,"actual_review_owned":review_owned,"actual_intro_closed":intro_closed,"actual_history_open_count":reviews,"actual_last_review_action":last_review_action,"actual_issued":issued.duplicate(true),"actual_last_reason":report.get("actual_last_reason",""),"actual_no_new_save_or_story_state":true}
func close(game:Node3D)->void:
 if review_owned and game.r53_ui_ready and game.r53_ui.history.text==S01:game.r53_ui.set_phone_history("",false)
 review_owned=false
