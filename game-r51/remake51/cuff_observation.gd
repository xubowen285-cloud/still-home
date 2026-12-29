extends RefCounted
## Player is seated at the already verified original car. Only a real own
## sleeve movement with actual source fabric sound and actual readable
## fold and reinspection observation earns the new narrative clue. Free camera remains.
const END=preload("res://remake51/unquiet_ending.gd")
const AUDIO=preload("res://remake51/cuff_audio.gd")
var audio=AUDIO.new()
var phase:="idle"
var game:Node3D
var driver
var seen:Dictionary={1:0,2:0}
var frames:Dictionary={1:0,2:0}
var motion:Dictionary={1:0.,2:0.}
var points:Dictionary={}
var second_sound:=false
var evidence:Dictionary={}
var last:Dictionary={}
func mm(p:Vector3)->Vector3i:return Vector3i(roundi(p.x*1000.),roundi(p.y*1000.),roundi(p.z*1000.))
func install(cabin:Node3D)->bool:return audio.install(cabin)
func begin(g:Node3D,actual_driver)->bool:
 if phase!="idle" or not is_instance_valid(g) or not is_instance_valid(actual_driver) or not g.r48_cabin.is_seated() or not actual_driver.has_method("proof"):return false
 game=g;driver=actual_driver;phase="observing"
 seen={1:0,2:0};frames={1:0,2:0};motion={1:0.,2:0.};points.clear();second_sound=false;evidence.clear()
 audio.reset()
 return true
func abort()->void:
 if phase=="observing":phase="aborted"
 audio.reset()
func sample()->bool:
 if phase!="observing" or not is_instance_valid(game) or not game.r48_cabin.is_seated():return false
 var real:Dictionary=driver.proof()
 var fold:Variant=real.get("fold_index",0)
 var p:Variant=real.get("cloth_target_world")
 # The driver owns real native father skeleton, sleeve skin/mesh deformation,
 # actual hand contact and pose/cabin checks. A requested fold isn't evidence.
 var actual:bool=fold is int and fold in [1,2] and p is Vector3 and p.is_finite() and real.get("actual_own_sleeve",false)==true and real.get("father_sha256","")==END.FATHER_SHA and real.get("actual_cabin_pose_safe",false)==true and float(real.get("actual_motion_m",0.))>=.006 and ((fold==1 and real.get("actual_cuff_contact",false)==true) or (fold==2 and real.get("actual_own_sleeve_recheck",false)==true))
 if actual:
  var cloth:Vector3=p
  if fold==1 and not audio.started:audio.begin(cloth,real)
  audio.follow(cloth,true)
  var current:=audio.current()
  if fold==2 and current.get("actual_playing_now",false):second_sound=true
  # Actual readable camera rays from production R48, not a forced view or
  # a subtitle timer. Require the real cuff patch not just father's face.
  var readable:bool=game.r48_readable(cloth,.58)
  if readable and audio.started:
   seen[fold]+=1
   if frames[fold]==0:frames[fold]=Engine.get_physics_frames()
   motion[fold]=maxf(float(motion[fold]),float(real.actual_motion_m))
   points[fold]=mm(game.r48_cabin.cabin.to_local(cloth))
  last={"actual_fold_index":fold,"actual_cloth_world":cloth,"actual_readable":readable,"seen":seen.duplicate(),"actual_driver":real,"actual_audio":current}
 if real.get("complete",false)!=true:return false
 if seen[1]<8 or seen[2]<8 or audio.actual.get("actual_original_sha256")!=END.AUDIO_SHA:
  phase="missed";return false
 evidence={"schema":1,"father_sha256":END.FATHER_SHA,"cuff_sound_sha256":END.AUDIO_SHA,"first_frame":frames[1],"second_frame":frames[2],"first_cabin_mm":points[1],"second_cabin_mm":points[2],"first_motion_mm":roundi(float(motion[1])*1000.),"second_motion_mm":roundi(float(motion[2])*1000.),"observed_first_ticks":int(seen[1]),"observed_second_ticks":int(seen[2]),"actual_own_sleeve":true,"second_kind":"own_cuff_recheck"}
 if not END.new().valid_cuff(evidence):phase="missed";return false
 phase="verified";return true
func proof()->Dictionary:return {"phase":phase,"seen":seen.duplicate(),"actual_second_sound_continuing":second_sound,"last":last.duplicate(true),"actual_audio":audio.current(),"cuff_receipt":evidence.duplicate(true)}
