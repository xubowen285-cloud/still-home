extends "res://remake59/slice.gd"
const R60_FILE:="r60_first_night.cfg"
const MEMORIAL_DOORS=preload("res://remake60/memorial_doors.gd")
const R60_DAWN=preload("res://remake60/dawn_exterior.gd")
const R60_MEAL=preload("res://remake60/meal_actor.gd")
var r60_doors=MEMORIAL_DOORS.new()
var r60_door_attempted:=false
var r60_door_ready:=false
func _init()->void:
 super._init()
 r51_tx.target_filename=R60_FILE
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R60_FILE) or d.dir_exists(R60_FILE):return ""
 return safe.path_join("userdata").path_join(R60_FILE)

func _ready()->void:
 super._ready()
 if not active or not day_ready:return
 if scene_assets_installed:stop("R60 original dawn assembly already started");return
 day_world=R60_DAWN.new()
 if not meal_restored_complete:
  var next_actor=R60_MEAL.new()
  if not next_actor.adopt(performer):stop("R60 unable to adopt the installed original meal actor");return
  performer=next_actor
  record("r60_actual_existing_meal_actor_adopted_no_duplicate",performer.proof())
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if not active:return
 if r59_ready and not dawn_installed:
  # The second inherited reflected patch must consume exactly the same
  # modified original wick after R59, not its pre-cue value.
  if art_b_ready:art_b.accents.refresh()
  if not r60_door_attempted:
   r60_door_attempted=true
   if not r60_doors.install(self):stop("R60 original night door geometry/material refused "+str(r60_doors.proof()));return
   r60_door_ready=true
   record("r60_actual_original_wood_doors_installed",r60_doors.proof())
func begin_actual_dawn(restored_day:bool=false)->bool:
 # Do not change a still-night door if the production hidden gate is refused.
 if not dawn_installed and (restored_day or actual_entity_hidden()) and r60_door_ready:
  if not r60_doors.restore_west_for_dawn():stop("R60 actual west door failed restore before R36 dawn");return false
  record("r60_actual_west_restored_before_original_dawn",r60_doors.proof())
 return super.begin_actual_dawn(restored_day)


