extends SceneTree
func _initialize()->void:call_deferred("launch")
func launch()->void:
 var home:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 var data:=OS.get_user_data_dir().replace("\\","/").simplify_path()
 if not home.is_absolute_path() or not data.begins_with(home.path_join("userdata")+"/"):push_error("R90 isolated portable root refused");quit(2);return
 var leaf:=load(String(get_script().resource_path).get_base_dir().path_join("menu_shell.gd")) as Script
 if not leaf or not leaf.can_instantiate():quit(3);return
 var shell=leaf.new();root.add_child(shell)
 if not shell.setup(home):push_error("R90 actual title source or local directory refused");quit(8)
