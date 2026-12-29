extends "res://remake48/slice.gd"
## R49 independent Q quiet branch, stable R48 origin, no E inference.
const R49_TX=preload("res://remake49/checkpoint_transaction.gd")
const R49_END=preload("res://remake49/quiet_ending.gd")
const R49_PHYSICAL=preload("res://remake49/exit_witness.gd")
const R49_FILE:="r49_first_night.cfg"
var r49_tx=R49_TX.new()
var r49_ending=R49_END.new()
var r49_exit_attempt:=false
var r49_restore_refusal:=""
func r49_bind()->void:
 r49_tx.cabin_story=r48_story;r49_tx.ending=r49_ending;r47_tx=r49_tx
func r47_final_path()->String:
 var safe:String=r49_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R49_FILE) or d.dir_exists(R49_FILE):return ""
 return safe.path_join("userdata").path_join(R49_FILE)
func restore()->void:
 super.restore();r49_bind()
 var path:=r47_final_path()
 if path.is_empty() or not FileAccess.file_exists(path):return
 var cfg:=ConfigFile.new()
 if cfg.load(path)!=OK:r49_restore_refusal="unreadable R49 save";return
 if not r47_restore_refusal.is_empty() or not r48_restore_refusal.is_empty():r49_restore_refusal="invalid inherited choice or cabin state";return
 var stored:Variant=cfg.get_value("r47","r49_ending",null)
 if not stored is Dictionary or not r49_ending.restore(stored,r47_intent.status().persisted_decision,rest_attempt.survived,r48_story.snapshot(),dawn.phase=="closed"):
  r49_restore_refusal="invalid R49 ending; original bytes preserved"
func _ready()->void:
 super._ready();r49_bind()
 if not r49_restore_refusal.is_empty():say("存档校验失败，原文件未修改。",6.)
func r47_write_snapshot(row:Dictionary)->bool:
 if not r49_restore_refusal.is_empty():return false
 r49_bind()
 return super.r47_write_snapshot(row)
func save()->bool:
 if qa:return true
 if threat.failed:return super.save()
 if not r49_restore_refusal.is_empty():return false
 var before:Dictionary=r49_ending.snapshot()
 var intent:Dictionary=r47_intent.status().persisted_decision
 var cabin:Dictionary=r48_story.snapshot()
 var closed:bool=dawn.phase=="closed" and day_enabled
 r49_ending.collect_quiet(intent,rest_attempt.status(),cabin)
 r49_ending.collect_answer(intent,cabin,rest_attempt.survived,closed)
 if r49_exit_attempt and not r48_story.seated:
  r49_ending.collect_exit(intent,cabin,rest_attempt.survived,closed,R49_PHYSICAL.new().inspect(r48_cabin))
 if not super.save():
  r49_ending.row=before;return false
 var cfg:=ConfigFile.new()
 if cfg.load(r47_final_path())!=OK or cfg.get_value("r47","r49_ending",{})!=r49_ending.snapshot():
  r49_ending.row=before;say("保存失败，请确认游戏目录可写。",6.);return false
 if before!=r49_ending.snapshot():
  record("r49_quiet_route_durable_progress",{"actual":r49_ending.snapshot(),"no_identity_or_replacement_inference":true})
 return true
func r48_leave()->bool:
 var prior:bool=r49_ending.snapshot().phase=="finished"
 r49_exit_attempt=r48_story.seated and r48_story.answer_acknowledged
 var ok:bool=super.r48_leave()
 r49_exit_attempt=false
 if ok and not prior and r49_ending.snapshot().phase=="finished":
  say("天亮了。这一夜已结束。",4.)
 return ok
