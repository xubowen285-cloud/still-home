extends "res://remake28/slice.gd"
## R28c independently approved optical composition and key placement candidate. R28 original native mechanics remain
## in the superclass. Real player response does not imply a physical arm
## crossing the full tabletop. Nearby natural route remains available.
const ACTOR_B=preload("res://remake28c/meal_actor.gd")
const SELECTED_ART=preload("res://remake27/selected_art.gd")
const MEAL_PRACTICAL=preload("res://remake28/meal_practical_light.gd")
const PHOTO_CORRECTION=preload("res://remake27c/portrait_receiver.gd")
var art_b=SELECTED_ART.new()
var photo_correction=PHOTO_CORRECTION.new()
var meal_practical=MEAL_PRACTICAL.new()
var art_b_ready:=false
var actual_meal_practical_active:=false
# Fixture can compare the same actual actor before/after isolated lighting.
# Default remains the prior proved independent optical components; table
# bounce is an unpromoted candidate until native image acceptance.
var selected_art_enabled:=true
var default_meal_practical_enabled:=false
func portable_r28_path()->String:
 var root:=OS.get_environment("SH_PORTABLE_ROOT").replace("\\","/").simplify_path()
 if root.is_empty() or not DirAccess.dir_exists_absolute(root):return ""
 return root.path_join("userdata").path_join("r28c_first_night.cfg")
func _ready()->void:
 performer=ACTOR_B.new()
 super._ready()
 if not active:return
 if selected_art_enabled:
  if not art_b.install(self):stop("R28b selected independent optical composition failed");return
  if not art_b.sky.set_visible_factor(.24):stop("R28c actual visible-only sky correction failed");return
  if not photo_correction.install(self) or not photo_correction.set_gain(4.):stop("R28c actual local portrait light failed");return
  art_b_ready=true
  record("r28c_true_photo_and_deep_background",{"photo":photo_correction.actual_report,"visible_sky_factor":.24,"interior_radiance_kept":true})
  record("r28c_selected_art_installed",{"actual":art_b.actual_report,"old_moon_sources_preserved":true})
func label(top:float,bottom:float,size:int)->Label:
 var l:=super.label(top,bottom,size)
 var font:=load("res://remake28b/font/FirstNightR28b.otf") as Font
 if font:l.add_theme_font_override("font",font)
 return l
func install_meal_practical()->bool:
 if actual_meal_practical_active:return true
 if meal.phase==MEAL_FLOW.WAIT or stage!="r20_end":return false
 if not meal_practical.install(self,.10):return false
 actual_meal_practical_active=true
 record("r28b_true_tabletop_reflection",{"actual":meal_practical.actual_report,"actual_switch_still_owns_source":true})
 return true
func interact()->void:
 var before:String=meal.phase
 super.interact()
 if before==MEAL_FLOW.GESTURE and meal.phase==MEAL_FLOW.RESPOND and meal.choice=="accepted_pinky":
  say("我：记得。",1.2)
  record("r28b_player_responds_instead_of_implied_physical_touch")
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active:return
 if art_b_ready:
  art_b.tick();photo_correction.refresh()
 if default_meal_practical_enabled and stage=="r20_end" and meal.phase!=MEAL_FLOW.WAIT and not actual_meal_practical_active:
  if not install_meal_practical():stop("R28b actual tabletop bounce could not install");return
 if actual_meal_practical_active:meal_practical.tick()
 if stage=="r20_end" and meal.phase==MEAL_FLOW.GESTURE and prompt.text=="E　回应她的小指":
  prompt.text="E　回应"
