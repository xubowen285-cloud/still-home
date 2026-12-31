extends "../r93-experience/entry.gd"
const R96_ECHO=preload("door_phone_echo.gd")
var r96_door_echo=R96_ECHO.new()
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if active:r96_door_echo.tick(self,dt)
func _exit_tree()->void:
 if r96_door_echo:r96_door_echo.close()
 super._exit_tree()
