extends SceneTree
func _initialize():
    var source = FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0])
    var script = GDScript.new()
    script.source_code = source
    if script.reload() != OK:
        quit(2)
        return
    for fps in [30, 60, 120]:
        for meters in [4.5, 0.45, 0.0]:
            var model = script.new()
            for i in range(fps):
                model.speed(Vector2.RIGHT, true, false, true, false)
                model.commit(meters / fps, 1.0 / fps)
            print("fps=",fps," distance_m=",meters," time_s=1 cost=",100.0-model.stamina)
    quit()
