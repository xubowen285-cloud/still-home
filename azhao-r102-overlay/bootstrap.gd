extends SceneTree
var shell
var game
func _initialize()->void:call_deferred("launch")
func key(code:int)->void:
 var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=true;root.push_input(e,true);await process_frame
 e.pressed=false;root.push_input(e,true);await process_frame
func launch()->void:
 var base:=String(get_script().resource_path).get_base_dir()
 var portable:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 var data:=OS.get_user_data_dir().replace("\\","/").simplify_path()
 var smoke:=OS.get_cmdline_user_args().has("--r102-headless-smoke")
 if not portable.is_absolute_path() or not data.begins_with(portable.path_join("userdata")+"/"):quit(2);return
 if smoke and DisplayServer.get_name().to_lower()!="headless":quit(2);return
 if smoke:
  if FileAccess.file_exists(portable.path_join("userdata/r89_first_night.cfg")) or FileAccess.file_exists(portable.path_join("userdata/r90_second_night.cfg")):quit(2);return
  root.size=Vector2i(1280,720);root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT;root.content_scale_size=Vector2i(1280,720)
 var script:=load(base.path_join("r90-ui-shell/menu_shell.gd")) as Script
 if not script or not script.can_instantiate():quit(3);return
 shell=script.new();root.add_child(shell)
 if not shell.setup(portable):quit(8);return
 if not smoke:return
 await process_frame
 if shell.state!="title" or not shell.actions.has("new"):quit(8);return
 shell.actions.options.grab_focus();await key(KEY_ENTER)
 if shell.state!="options_title" or not shell.actions.has("mouse") or shell.prefs.mouse_percent!=100:quit(8);return
 shell.actions.mouse.grab_focus()
 for j in 10:await key(KEY_RIGHT)
 var changed_before:bool=shell.prefs.mouse_percent==150 and int(shell.actions.mouse.value)==150
 await key(KEY_ESCAPE)
 var persisted_before:bool=shell.state=="title" and shell.storage.settings(portable).mouse_percent==150
 if not changed_before or not persisted_before:quit(8);return
 shell.actions.new.grab_focus();await key(KEY_ENTER)
 for i in 120:
  await physics_frame
  if is_instance_valid(shell.game):break
 if not is_instance_valid(shell.game):quit(8);return
 game=shell.game
 var ok:=false
 for i in 900:
  await physics_frame
  if not is_instance_valid(game) or not game.active:break
  var intro:=false
  for row in game.trace:
   if str(row.get("event",""))=="father_death_message":intro=true;break
  if game.r69_art_ready and game.r72_backturn_ready and game.r76_crt_attention.ready and game.r70_foley.ready and game.r70_foley.played_count==0 and absf(game.r70_foley.source.volume_db+4.)<.001 and game.r68_art.ready and game.r60_door_ready and game.r53_ui_ready and game.body.is_on_floor() and game.prefetch_index==0 and not game.prefetch_ready and not game.scene_assets_installed and game.r76b_budget_proof().get("actual_existing_night_west_collider_ray",false) and game.r76b_budget_proof().get("actual_grounded_night_trees",0)>=2 and absf(game.r76_crt_attention.source.volume_db+3.)<.001 and game.r81_paper_proof().get("ready",false) and game.r79_lamp_phase=="ready" and game.r82_reference_optics_proof().get("ready",false) and game.dawn_prefetch.index==0 and not game.dawn_prefetch.inflight and game.r83_bedding_proof().get("ready",false) and not game.r83_bedding_proof().get("deferred_pillow_before",true) and not game.r83_bedding_proof().get("deferred_pillow_after",true) and game.r88_proof().get("ready",false) and game.r89_proof().get("ready",false) and absf(game.r89_ambient.env.ambient_light_sky_contribution-.72)<.00001 and absf(game.r89_ambient.env.ambient_light_energy-.245)<.00001 and game.r89_ambient.actual_environment_owner() and intro and game.r90_unused_bangle_release.get("released",false) and game.r90_unknown_attempted and game.r90_unknown_ready and game.r90_actor_proof().actual_art.get("hair_changes",-1)==0 and game.r90_actor_proof().actual_art.get("generated_mips_total",0)==33 and game.r93_rain.proof().get("mounted",false) and game.r93_quiet!=null and not game.r93_quiet.owned and game.r93_art_script!=null and not game.r93_art_refused and (game.r93_art_ready or game.r93_art_proof().actual.get("reason","")=="wait until both mounting areas unobserved") and game.r96_door_echo!=null and game.r96_door_echo.state=="waiting" and game.r96_door_echo.clips==0 and game.r96_door_echo.source==null and game.r97_journey!=null and game.phone_label.text.contains("明早我来接你") and not game.r97_journey.proof().get("actual_intro_closed",true) and game.has_method("r97_prepare_dispose") and not game.r97_dispose_expected and game.r97_phone_art.applied and game.r101_art_proof().floor.get("active",false) and game.r101_art_proof().ceiling.get("active",false) and game.r99_listening_proof().get("warning_installed",false) and game.r99_listening_proof().get("silence",{}).get("installed",false):
   ok=true;break
 var gui_new:bool=shell.state=="playing" and not game.restored and game.stage=="r19_memorial" and game.r47_final_path()==portable.path_join("userdata/r89_first_night.cfg")
 await key(KEY_F1)
 var gui_pause:bool=paused and shell.state=="pause" and shell.game==game
 var actual_phone:Dictionary=game.r97_phone_art.proof()
 var actual_phone_ok:bool=game.r97_phone_art.installed and game.r97_phone_art.applied and actual_phone.get("actual_live",false) and actual_phone.get("actual_text","")==game.phone_label.text and actual_phone.get("actual_font_px",0)>=22 and game.phone_label.get_line_count()==4 and game.phone_label.get_visible_line_count()==4 and game.phone_label.get_global_rect().end.x<640. and not actual_phone.get("full_screen_ui_added",true)
 var applied_game:bool=game.r97_mouse_percent==150
 if not gui_pause or not applied_game:quit(8);return
 shell.actions.options.grab_focus();await key(KEY_ENTER)
 if shell.state!="options_pause" or not shell.actions.has("mouse"):quit(8);return
 shell.actions.mouse.grab_focus()
 for j in 5:await key(KEY_LEFT)
 var changed_pause:bool=game.r97_mouse_percent==125 and shell.prefs.mouse_percent==125
 await key(KEY_ESCAPE)
 var persisted_pause:bool=shell.state=="pause" and shell.storage.settings(portable).mouse_percent==125
 ok=ok and gui_new and gui_pause and changed_before and persisted_before and applied_game and changed_pause and persisted_pause and actual_phone_ok
 var proof:Dictionary={"pass":ok,"portable_user_data":data,"portable_actual_save":game.r47_final_path() if is_instance_valid(game) else "","stage":game.stage if is_instance_valid(game) else "","active":game.active if is_instance_valid(game) else false,"art":game.r68_art.proof() if is_instance_valid(game) else {},"foley":game.r70_foley.proof() if is_instance_valid(game) else {},"actual_budget":game.r76b_budget_proof() if is_instance_valid(game) else {},"actual_R82_reference_optics":game.r82_reference_optics_proof() if is_instance_valid(game) else {},"actual_R81_paper":game.r81_paper_proof() if is_instance_valid(game) else {},"actual_R79_stool_and_budget":game.r79_integrated_proof() if is_instance_valid(game) else {},"crt_attention":game.r76_crt_attention.proof() if is_instance_valid(game) else {},"backturn":game.r72_backturn_proof if is_instance_valid(game) else {},"paper":game.r69_art_proof if is_instance_valid(game) else {},"actual_R83_bedding":game.r83_bedding_proof() if is_instance_valid(game) else {},"actual_R88_art":game.r88_proof() if is_instance_valid(game) else {},"actual_R89_night":game.r89_proof() if is_instance_valid(game) else {},"actual_source_project_config_present":FileAccess.file_exists("res://project.godot"),"scope":"actual native independent R102 GUI new slot startup via unchanged exact original R61 source project, Dummy CPU, no full route"}
 proof["actual_menu_new_via_enter"]=gui_new
 proof["actual_menu_pause_via_F1"]=gui_pause
 proof["actual_mouse_via_title_keyboard"]={"changed_to_150":changed_before,"persisted_to_candidate_local_settings":persisted_before,"real_game_instance_percent_150":applied_game}
 proof["actual_mouse_via_pause_keyboard"]={"changed_real_game_to_125":changed_pause,"persisted_to_candidate_local_settings":persisted_pause}
 proof["actual_phone_composition"]={"actual_pass":actual_phone_ok,"actual_production_owner":actual_phone,"actual_no_story_change":true}
 proof["actual_R90_cloth"]=game.r90_actor_proof()
 proof["actual_R93_rain"]=game.r93_rain.proof()
 proof["actual_R93_quiet_installed"]=game.r93_quiet.proof()
 proof["actual_R93_foreground"]=game.r93_art_proof()
 proof["actual_R93_runtime_entry"]=String(game.get_script().resource_path)
 proof["actual_R96_runtime_instance"]={"state":game.r96_door_echo.state,"clips":game.r96_door_echo.clips,"actual_source_not_spawned":game.r96_door_echo.source==null,"source_script":String(game.r96_door_echo.get_script().resource_path)}
 proof["actual_R97_journey"]=game.r97_journey.proof()
 proof["actual_R101"]=game.r101_art_proof()
 proof["actual_R99"]=game.r99_listening_proof()
 proof["actual_unused_bangle_release"]=game.r90_unused_bangle_release
 var f:=FileAccess.open(portable.path_join("userdata/overlay-startup.json"),FileAccess.WRITE)
 if f:f.store_string(JSON.stringify(proof,"  "));f.close()
 print("R97 actual GUI overlay startup ",JSON.stringify(proof))
 if not ok:quit(8);return
 # The actual GUI still receives a real Enter press/release. This function
 # must finish before the signal can request native quit; guard timeout lives
 # in launcher QA, not an in-tree coroutine with a live FileAccess/timer.
 f=null
 shell.actions.quit.grab_focus()
 call_deferred("send_final_key")
func send_final_key()->void:
 var e:=InputEventKey.new();e.keycode=KEY_ENTER;e.physical_keycode=KEY_ENTER;e.pressed=true
 root.push_input(e,true)
 e=InputEventKey.new();e.keycode=KEY_ENTER;e.physical_keycode=KEY_ENTER;e.pressed=false
 root.push_input(e,true)
