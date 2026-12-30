extends SceneTree
## Real R89 standalone entry over the existing authorized R83b source project.
var game
func _initialize()->void:call_deferred("launch")
func launch()->void:
 var base:String=String(get_script().resource_path).get_base_dir()
 var portable:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 var data:=OS.get_user_data_dir().replace("\\","/").simplify_path()
 var smoke:=OS.get_cmdline_user_args().has("--r89-headless-smoke")
 if not portable.is_absolute_path() or not data.begins_with(portable.path_join("userdata")+"/"):
  push_error("R89 isolated save path refused");quit(2);return
 if smoke and DisplayServer.get_name().to_lower()!="headless":quit(2);return
 var e:=load(base.path_join("r89-readability-experience/entry.gd")) as Script
 if not e:push_error("R89 independent entry unavailable");quit(3);return
 game=e.new();game.name="StillHomeR89";root.add_child(game);current_scene=game
 if not smoke:return
 var ok:=false
 for i in 900:
  await physics_frame
  if not is_instance_valid(game) or not game.active:break
  var intro:=false
  for row in game.trace:
   if str(row.get("event",""))=="father_death_message":intro=true;break
  if game.r69_art_ready and game.r72_backturn_ready and game.r76_crt_attention.ready and game.r70_foley.ready and game.r70_foley.played_count==0 and absf(game.r70_foley.source.volume_db+4.)<.001 and game.r68_art.ready and game.r60_door_ready and game.r53_ui_ready and game.body.is_on_floor() and game.prefetch_index==0 and not game.prefetch_ready and not game.scene_assets_installed and game.r76b_budget_proof().get("actual_existing_night_west_collider_ray",false) and game.r76b_budget_proof().get("actual_grounded_night_trees",0)>=2 and absf(game.r76_crt_attention.source.volume_db+3.)<.001 and game.r81_paper_proof().get("ready",false) and game.r79_lamp_phase=="ready" and game.r82_reference_optics_proof().get("ready",false) and game.dawn_prefetch.index==0 and not game.dawn_prefetch.inflight and game.r83_bedding_proof().get("ready",false) and not game.r83_bedding_proof().get("deferred_pillow_before",true) and not game.r83_bedding_proof().get("deferred_pillow_after",true) and game.r88_proof().get("ready",false) and game.r89_proof().get("ready",false) and absf(game.r89_ambient.env.ambient_light_sky_contribution-.72)<.00001 and absf(game.r89_ambient.env.ambient_light_energy-.245)<.00001 and game.r89_ambient.actual_environment_owner() and intro:
   ok=true;break
 var proof:Dictionary={"pass":ok,"portable_user_data":data,"portable_actual_save":game.r47_final_path() if is_instance_valid(game) else "","stage":game.stage if is_instance_valid(game) else "","active":game.active if is_instance_valid(game) else false,"art":game.r68_art.proof() if is_instance_valid(game) else {},"foley":game.r70_foley.proof() if is_instance_valid(game) else {},"actual_budget":game.r76b_budget_proof() if is_instance_valid(game) else {},"actual_R82_reference_optics":game.r82_reference_optics_proof() if is_instance_valid(game) else {},"actual_R81_paper":game.r81_paper_proof() if is_instance_valid(game) else {},"actual_R79_stool_and_budget":game.r79_integrated_proof() if is_instance_valid(game) else {},"crt_attention":game.r76_crt_attention.proof() if is_instance_valid(game) else {},"backturn":game.r72_backturn_proof if is_instance_valid(game) else {},"paper":game.r69_art_proof if is_instance_valid(game) else {},"actual_R83_bedding":game.r83_bedding_proof() if is_instance_valid(game) else {},"actual_R88_art":game.r88_proof() if is_instance_valid(game) else {},"actual_R89_night":game.r89_proof() if is_instance_valid(game) else {},"actual_source_project_config_present":FileAccess.file_exists("res://project.godot"),"scope":"actual native independent new game startup via original R83b source project, Dummy CPU, no full route"}
 var f:=FileAccess.open(portable.path_join("userdata/overlay-startup.json"),FileAccess.WRITE)
 if f:f.store_string(JSON.stringify(proof,"  "));f.close()
 print("R89 actual overlay startup ",JSON.stringify(proof));quit(0 if ok else 8)
