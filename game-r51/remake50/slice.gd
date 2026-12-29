extends "res://remake49/slice.gd"
## Independent candidate, no override of deployed R48 or verified R49.
## R50 adds one optional actual original-skin E contact event, not a declared
## replacement/alternate ending. Q quiet path remains the verified R49 core.
const DIR50=preload("res://remake50/contact_presence.gd")
const BR50=preload("res://remake50/contact_branch.gd")
const TX50=preload("res://remake50/checkpoint_transaction.gd")
const RECEIPT50=preload("res://remake50/contact_receipt.gd")
const FILE50:="r50_first_night.cfg"
var r50_tx=TX50.new()
var r50_branch=BR50.new()
var r50_contact_record:Dictionary={}
var r50_ready:=false
func r47_final_path()->String:
 var safe:String=r50_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(FILE50) or d.dir_exists(FILE50):return ""
 return safe.path_join("userdata").path_join(FILE50)
func r49_bind()->void:
 r50_tx.cabin_story=r48_story;r50_tx.ending=r49_ending;r50_tx.actual_contact=r50_contact_record;r47_tx=r50_tx
func restore()->void:
 super.restore()
 var path:=r47_final_path();var cfg:=ConfigFile.new()
 if path.is_empty() or not FileAccess.file_exists(path):return
 if cfg.load(path)!=OK:r49_restore_refusal="R50 actual checkpoint unreadable";return
 var row:Variant=cfg.get_value("r47","r50_actual_contact",null)
 if not row is Dictionary or not RECEIPT50.new().valid(row,r47_intent.status().persisted_decision) or (not row.is_empty() and r49_ending.snapshot().phase!="none"):
  r49_restore_refusal="R50 actual contact contradicts prior intent";return
 r50_contact_record=row.duplicate(true);r49_bind()
func save()->bool:
 if not super.save():return false
 if qa or threat.failed:return true
 var cfg:=ConfigFile.new()
 return cfg.load(r47_final_path())==OK and cfg.get_value("r47","r50_actual_contact",null)==r50_contact_record
func _ready()->void:
 super._ready()
 if not active or not r39_ready or dawn_installed:return
 var d=DIR50.new()
 if not d.adopt(director,rest_attempt,entity):return
 director=d;r50_ready=true
func r47_attempt_commit()->void:
 var old:bool=r47_intent.phase=="ready"
 super.r47_attempt_commit()
 if old and r50_ready and r47_intent.phase=="committed" and r47_intent.status().persisted_decision.get("intention")=="reach":
  if r50_branch.begin(self):r47_retracting=false
func r39_record_visual(dt:float)->void:
 if r50_branch.active():
  r50_branch.visible_update();return
 super.r39_record_visual(dt)
func _physics_process(dt:float)->void:
 if r50_branch.active() and rest_attempt.phase=="hold":rest_attempt.last_quiet=0.
 super._physics_process(dt)
 if active and r50_branch.active():r50_branch.tick(dt)
