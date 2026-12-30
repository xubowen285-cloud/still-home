extends SceneTree
## Real R74 standalone entry over the exact immutable R61 parent pack.
var game
func _initialize()->void:call_deferred("launch")
func launch()->void:
 var base:String=String(get_script().resource_path).get_base_dir()
 var portable:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 var data:=OS.get_user_data_dir().replace("\\","/").simplify_path()
 var smoke:=OS.get_cmdline_user_args().has("--r74-headless-smoke")
 if not portable.is_absolute_path() or not data.begins_with(portable.path_join("userdata")+"/"):
  push_error("R74 isolated save path refused");quit(2);return
 if smoke and DisplayServer.get_name().to_lower()!="headless":quit(2);return
 var e:=load(base.path_join("r74-experience/entry.gd")) as Script
 if not e:push_error("R74 independent entry unavailable");quit(3);return
 game=e.new();game.name="StillHomeR74";root.add_child(game);current_scene=game
 if not smoke:return
 var ok:=false
 for i in 900:
  await physics_frame
  if not is_instance_valid(game) or not game.active:break
  var intro:=false
  for row in game.trace:
   if str(row.get("event",""))=="father_death_message":intro=true;break
  if game.r69_art_ready and game.r72_backturn_ready and game.r70_foley.ready and game.r70_foley.played_count==0 and absf(game.r70_foley.source.volume_db+4.)<.001 and game.r68_art.ready and game.r60_door_ready and game.r53_ui_ready and game.body.is_on_floor() and game.scene_assets_installed and intro:
   ok=true;break
 var proof:Dictionary={"pass":ok,"portable_user_data":data,"portable_actual_save":game.r47_final_path() if is_instance_valid(game) else "","stage":game.stage if is_instance_valid(game) else "","active":game.active if is_instance_valid(game) else false,"art":game.r68_art.proof() if is_instance_valid(game) else {},"foley":game.r70_foley.proof() if is_instance_valid(game) else {},"backturn":game.r72_backturn_proof if is_instance_valid(game) else {},"paper":game.r69_art_proof if is_instance_valid(game) else {},"actual_no_loose_project":not FileAccess.file_exists(portable.path_join("project.godot")),"scope":"actual native independent new game startup via unchanged mounted R61 PCK, no editor import, Dummy CPU, no full route"}
 var f:=FileAccess.open(portable.path_join("userdata/overlay-startup.json"),FileAccess.WRITE)
 if f:f.store_string(JSON.stringify(proof,"  "));f.close()
 print("R74 actual overlay startup ",JSON.stringify(proof));quit(0 if ok else 8)
