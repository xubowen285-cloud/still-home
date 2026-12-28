extends SceneTree
var g
var seconds:=0.
var reached:=false
func _initialize():call_deferred('run')
func run():
	var sandbox='StillHome_Tape023_walk_'+str(OS.get_process_id())+'_'+str(Time.get_ticks_usec())
	ProjectSettings.set_setting('application/config/custom_user_dir_name',sandbox)
	if not OS.get_user_data_dir().ends_with(sandbox) or DirAccess.dir_exists_absolute(OS.get_user_data_dir()):quit(2);return
	if DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())!=OK:quit(7);return
	g=load('res://main.tscn').instantiate()
	root.add_child(g)
func _process(dt):
	seconds+=dt
	if g and g.chapter_id==5 and not reached:
		if g.trace.get('old_tape',false) and g.trace.get('rewatched',false) and g.part.phase=='phone':
			print('PASS real night walk from cabinet to chapter five, elapsed ',seconds)
			reached=true
		else:quit(4)
	elif seconds>125. and not reached:
		print('FAIL walk timeout');quit(3)
	return false


