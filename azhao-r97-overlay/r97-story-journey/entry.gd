extends "../r96-door-echo/entry.gd"
const R97_JOURNEY=preload("journey.gd")
const R97_EXIT=preload("exit_lifecycle.gd")
var r97_dispose_expected:=false
var r97_journey=R97_JOURNEY.new()
func phone_message(txt:String,duration:float)->void:
 var actual:String=r97_journey.restore_initial_text(txt)
 super.phone_message(actual,r97_journey.initial_duration(txt,duration))
func _unhandled_input(event:InputEvent)->void:
 if active and r97_journey.handle_event(self,event):return
 super._unhandled_input(event)
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if active:r97_journey.tick(self,dt)
func r97_prepare_dispose()->void:r97_dispose_expected=true
func _exit_tree()->void:
 R97_EXIT.release_never_mounted_dawn_body(self)
 R97_EXIT.drop_departing_foreground(self)
 if r97_journey:r97_journey.close(self)
 super._exit_tree()
