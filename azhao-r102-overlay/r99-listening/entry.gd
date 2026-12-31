extends "../r101-threshold-visual/entry.gd"
const R99_WARNING=preload("warned_risk.gd")
const R99_SILENCE=preload("rest_silence.gd")
var r99_silence=R99_SILENCE.new()
var r99_warning_installed:=false
func _ready()->void:
 super._ready()
 # R40 installs its final R39 subtype after R38/R38b initialization.
 # Rebind the sole rest owner, only before any live warning is armed.
 if active and r39_ready and threat.phase=="idle" and is_instance_valid(r38_voice):
  var adapted=R99_WARNING.new()
  adapted.bind_voice(r38_voice)
  threat=adapted;rest_attempt.threat=threat;r99_warning_installed=true
 if active and not dawn_installed and r54_audio_ready:r99_silence.install(self)
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if r99_warning_installed and threat.phase=="idle" and threat.outcome=="warning_audio_unavailable":
  # Aborted before confirmed warning: original rest interruption can release.
  # No forced animation/retreat, original physical path and save untouched.
  rest_attempt.release_interruption()
 if r99_silence:
  if active and dawn_installed:r99_silence.close()
  else:r99_silence.tick(self,dt)
func r99_suspend_listening()->void:
 if r99_silence:r99_silence.suspend()
func _exit_tree()->void:
 if r99_silence:r99_silence.close()
 r99_silence=null
 super._exit_tree()

func r99_listening_proof()->Dictionary:
 return {"warning_installed":r99_warning_installed,"silence":r99_silence.proof() if r99_silence else {},"risk":threat.status() if threat else {}}
