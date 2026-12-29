extends "res://remake50/slice.gd"
## Independent second outcome: actual prior E contact, actual father folds
## his own sleeve and then deliberately inspects it, player can investigate/leave, original answer, F.
## Original story remains ambiguous. No replacement/identity claim.
const TX51=preload("res://remake51/checkpoint_transaction.gd")
const END51=preload("res://remake51/unquiet_ending.gd")
const OBS51=preload("res://remake51/cuff_observation.gd")
const CUFF_PATH:="res://remake51/father_cuff_driver.gd"
const FILE51:="r51_first_night.cfg"
const AUTHOR_INTERRUPTED:="爸：手上还有油，袖子别……"
var r51_tx=TX51.new()
var r51_unquiet=END51.new()
var r51_cuff=OBS51.new()
var r51_driver
var r51_ready:=false
var r51_phase:="idle"
var r51_exit_attempt:=false
var r51_subtitle:=0.
var r51_save_retry:=0.
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(FILE51) or d.dir_exists(FILE51):return ""
 return safe.path_join("userdata").path_join(FILE51)
func r49_bind()->void:
 r51_tx.cabin_story=r48_story;r51_tx.quiet=r49_ending;r51_tx.unquiet=r51_unquiet;r51_tx.contact=r50_contact_record;r47_tx=r51_tx
func restore()->void:
 super.restore();r49_bind()
 var path:=r47_final_path();var cfg:=ConfigFile.new()
 if path.is_empty() or not FileAccess.file_exists(path):return
 if cfg.load(path)!=OK:r49_restore_refusal="R51 actual checkpoint unreadable";return
 if not r49_restore_refusal.is_empty():return
 var intent:Dictionary=r47_intent.status().persisted_decision
 var old:Variant=cfg.get_value("r47","r51_unquiet_ending",null)
 var day:bool=dawn.phase!="night" and bool(cfg.get_value("r35","daylight",false))
 if old==null:
  # A legal original R50 checkpoint may be copied to an isolated new R51
  # directory. It earns only the already durable actual contact premise.
  if not r50_contact_record.is_empty() and not r51_unquiet.collect_contact(intent,r50_contact_record):
   r49_restore_refusal="invalid actual prior R50 contact";return
 else:
  if not old is Dictionary or not r51_unquiet.restore(old,intent,r50_contact_record,rest_attempt.survived,r48_story.snapshot(),dawn.phase=="closed",day):
   r49_restore_refusal="invalid R51 ending; prior bytes untouched";return
 if r51_unquiet.snapshot().phase in ["cuff_proved","answer_proved","finished"]:r51_phase="clue_ready"
 r49_bind()
func save()->bool:
 if qa:return true
 if threat.failed:return super.save()
 if not r49_restore_refusal.is_empty():return false
 var before:Dictionary=r51_unquiet.snapshot()
 var intent:Dictionary=r47_intent.status().persisted_decision
 var cabin:Dictionary=r48_story.snapshot()
 var closed:bool=dawn.phase=="closed" and day_enabled
 r51_unquiet.collect_contact(intent,r50_contact_record)
 if r51_cuff.phase=="verified":
  r51_unquiet.collect_cuff(intent,r50_contact_record,rest_attempt.survived,cabin,day_enabled,r51_cuff.evidence)
 r51_unquiet.collect_answer(intent,r50_contact_record,rest_attempt.survived,cabin,closed,day_enabled)
 if r51_exit_attempt and not r48_story.seated:
  r51_unquiet.collect_exit(intent,r50_contact_record,rest_attempt.survived,cabin,closed,day_enabled,R49_PHYSICAL.new().inspect(r48_cabin))
 if not super.save():r51_unquiet.row=before;return false
 var cfg:=ConfigFile.new()
 if cfg.load(r47_final_path())!=OK or cfg.get_value("r47","r51_unquiet_ending",null)!=r51_unquiet.snapshot():
  r51_unquiet.row=before;say("保存失败，请确认游戏目录可写。",6.);return false
 if r51_unquiet.snapshot()!=before:record("r51_actual_unquiet_route_durable_progress",{"actual":r51_unquiet.snapshot(),"no_identity_or_replacement_inference":true})
 return true
func r48_install()->void:
 super.r48_install()
 if not r48_ready or r50_contact_record.is_empty() or r51_unquiet.snapshot().phase!="contact_proved":return
 if not ResourceLoader.exists(CUFF_PATH):record("r51_original_cuff_candidate_unavailable",{"ordinary_original_answer_retained":true});return
 var s:=load(CUFF_PATH) as Script
 if not s:return
 r51_driver=s.new()
 r51_ready=r51_driver.install(r48_cabin.cabin,r48_actors) and r51_cuff.install(r48_cabin.cabin)
 record("r51_actual_father_own_cuff_ready" if r51_ready else "r51_actual_father_cuff_refused",{"actual_driver":r51_driver.proof(),"original_ordinary_question_retained":true})
func r51_cancel()->void:
 if r51_driver and r51_driver.has_method("cancel"):r51_driver.cancel()
 r51_cuff.abort()
 if r51_phase!="clue_ready":r51_phase="missed"
func r48_leave()->bool:
 var prior:bool=r51_unquiet.snapshot().phase=="finished"
 r51_exit_attempt=r48_story.seated and r48_story.answer_acknowledged
 var was:bool=r51_phase in ["withdraw","fold","save_clue"]
 var ok:bool=super.r48_leave()
 r51_exit_attempt=false
 if ok and was:r51_cancel()
 if ok and not prior and r51_unquiet.snapshot().phase=="finished":
  say("天亮了。这一夜已结束。",4.)
 return ok
func r48_tick_seated(dt:float)->void:
 if not r51_ready or r51_phase in ["missed","clue_ready"]:
  super.r48_tick_seated(dt);return
 var action:=r48_pending
 var potential:bool=r51_phase=="idle" and r48_story.phase=="offered" and not r48_offer_failed
 if potential and action==KEY_Q and r48_readable(r48_actors.father_target()) and bool(r48_actors.proof().get("actual_held",false)):
  # A first Q declines food, not a story question. Father's own unexpected
  # cuff motion then motivates the real original question, not the reverse.
  if r48_actors.withdraw_offer():
   r48_pending=0;r51_phase="withdraw";r51_subtitle=.85
   var wrist:Vector3=r48_actors.proof().get("actual_father_wrist_local",Vector3.INF)
   if r48_cloth_ready and wrist.is_finite():r48_cloth.begin(r48_cabin.cabin.to_global(wrist))
   record("r51_real_decline_bun_father_withdraws",{"actual_actor":r48_actors.proof(),"author_text":AUTHOR_INTERRUPTED})
 if r51_phase in ["withdraw","fold","save_clue"] and r48_pending in [KEY_Q,KEY_E]:r48_pending=0
 super.r48_tick_seated(dt)
 if not r48_cabin.is_seated():return
 match r51_phase:
  "idle":
   if r48_story.phase=="offered" and r48_readable(r48_actors.father_target()) and not r48_offer_failed:prompt.text="Q　先不接　|　F　下车"
  "withdraw":
   prompt.text="F　下车"
   if r51_subtitle>0.:
    r51_subtitle=maxf(0.,r51_subtitle-dt);subtitle.text=AUTHOR_INTERRUPTED;subtitle_time=.26
   else:subtitle.text="";subtitle_time=0.
   var p:Dictionary=r48_actors.proof()
   if bool(p.get("actual_supported_in_lap",false)):
    # The original actor's withdrawal has physically completed and no
    # longer ticks. Do not let base mark intentional ending as a failed offer.
    r48_offer_started=false
    if r51_driver.begin() and r51_cuff.begin(self,r51_driver):
     r51_phase="fold";record("r51_actual_father_own_sleeve_starts",{"actual_actor":p,"actual_driver":r51_driver.proof()})
    else:r51_cancel()
   elif r48_offer_failed:r51_cancel()
  "fold":
   prompt.text="F　下车";subtitle.text="";subtitle_time=0.
   if not r51_driver.tick(dt):
    record("r51_actual_cuff_driver_refused",{"actual":r51_driver.proof()});r51_cancel();return
   if r51_cuff.sample():
    r51_phase="save_clue";r51_save_retry=0.
   elif r51_cuff.phase=="missed":
    record("r51_actual_cuff_occurred_without_observation",r51_cuff.proof());r51_phase="missed"
  "save_clue":
   subtitle.text="";subtitle_time=0.
   r51_save_retry=maxf(0.,r51_save_retry-dt)
   if r51_save_retry<=0.:
    if save() and r51_unquiet.snapshot().phase=="cuff_proved":
     r51_phase="clue_ready"
     record("r51_actual_own_cuff_fold_and_recheck_observed",{"actual_cuff":r51_cuff.proof(),"original_ambiguity_retained":true})
    else:r51_save_retry=.35
   prompt.text="F　下车"
