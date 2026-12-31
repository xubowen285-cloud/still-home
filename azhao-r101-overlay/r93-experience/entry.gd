extends "../r93-quiet-step/entry.gd"
## Independent R93 cohesive early scene: a grounded domestic foreground,
## original rain perceptual arc, existing real risk plus player-owned quiet walk.
const R93_RAIN=preload("../r93-atmosphere-arc/rain_arc.gd")
var r93_rain=R93_RAIN.new()
var r93_art
var r93_art_script:Script
var r93_art_ready:=false
var r93_art_refused:=false
var r93_last_rain_context:=false
var r93_last_rain_cue:=false
var r93_last_rain_report_tick:=-1
func _ready()->void:
 super._ready()
 if active and not dawn_installed:
  var ok:bool=r93_rain.install(self)
  record("r93_actual_original_rain_arc_source" if ok else "r93_actual_rain_arc_refused",r93_rain.proof())
 var path:String=get_script().resource_path.get_base_dir().get_base_dir().path_join("r93-foreground/foreground_art.gd")
 if FileAccess.file_exists(path):
  var s:=load(path) as Script
  if s:r93_art_script=s;r93_art=s.new()
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active:return
 if r93_rain:
  r93_rain.tick(self,dt)
  var fact:Dictionary=r93_rain.proof()
  var stage_context:bool=fact.get("actual_context",false)
  var cue:bool=fact.get("actual_real_cue_playing",false)
  if stage_context!=r93_last_rain_context or cue!=r93_last_rain_cue:
   r93_last_rain_context=stage_context;r93_last_rain_cue=cue
   r93_last_rain_report_tick=Engine.get_physics_frames()
   record("r93_actual_spatial_rain_perceptual_arc",fact)
 if not r93_art:return
 if dawn_installed:
  if r93_art_ready and r93_art.rollback():r93_art_ready=false
  return
 if r93_art_ready or r93_art_refused or not r53_art or not r53_art.get("apron_ready") or not r53_art.get("plaster_ready"):return
 if Engine.get_physics_frames()%6!=0:return
 if r93_art_script:r93_art=r93_art_script.new()
 if r93_art.install(self,r53_art,false):
  r93_art_ready=true;record("r93_actual_original_domestic_foreground_installed",r93_art.proof())
 else:
  var why:String=str(r93_art.proof().get("reason",""))
  if why!="wait until both mounting areas unobserved":
   r93_art_refused=true;record("r93_actual_domestic_foreground_refused",r93_art.proof())
func r93_set_art_visible(wanted:bool)->bool:
 return r93_art_ready and r93_art.set_candidate_visible(wanted)
func r93_art_proof()->Dictionary:
 return {"ready":r93_art_ready,"refused":r93_art_refused,"actual":r93_art.proof() if r93_art else {}}
func _exit_tree()->void:
 if r93_rain:r93_rain.close();r93_rain=null
 if r93_art and r93_art_ready:r93_art.rollback()
 r93_art=null
 super._exit_tree()
