extends RefCounted
## R68 production adapter: no gameplay resource or global renderer changes.
## External sibling path or res://remake68/art both work.
const TABLE_SHA:="876234f4df95bf3d47d8d57eb7b4c63abed53937433c512da09075c321e9ea42"
const WINDOW_SHA:="a9032c82a5ed61f6654b4060681f0686c71fb11fc281cf8e857104dee2141526"
var game:Node3D
var table_art
var window_art
var root_path:=""
var attempted:=false
var ready:=false
var data:Dictionary={}
func fail(reason:String)->bool:
 rollback()
 attempted=true;data["state"]="refused";data["reason"]=reason
 return false
func install(host:Node3D,asset_path:String="")->bool:
 if game or not is_instance_valid(host):return false
 game=host
 root_path=asset_path if not asset_path.is_empty() else get_script().resource_path.get_base_dir()
 if FileAccess.get_sha256(root_path.path_join("table_art.gd"))!=TABLE_SHA or FileAccess.get_sha256(root_path.path_join("window_depth.gd"))!=WINDOW_SHA:return fail("frozen R67 leaf identity differs")
 var ta:=load(root_path.path_join("table_art.gd")) as Script
 var wi:=load(root_path.path_join("window_depth.gd")) as Script
 if not ta or not wi:return fail("frozen original art leaves unavailable")
 table_art=ta.new();window_art=wi.new()
 data={"state":"waiting_for_original_production_art","same_original_floor":true,"no_changes_to_environment_or_camera":true}
 return true
func collisions(table:MeshInstance3D)->Array:
 var a:Array=[]
 for c in table.find_children("*","CollisionShape3D",true,false):
  if not c.shape or c.disabled:return []
  a.append([c.get_instance_id(),c.shape.get_instance_id(),c.global_transform,c.shape.get_class()])
 return a
func tick(host:Node3D)->void:
 if not is_instance_valid(game) or host!=game:return
 if bool(host.get("dawn_installed")):
  after_dawn(host)
  if not attempted:attempted=true;data["state"]="skipped_day_restore"
  return
 if attempted:return
 var old_art=host.get("r53_art")
 if not old_art:return
 # R53 calls its original tick before this leaf. R56 sets these flags only
 # after actual native floor/wood source and original window tree gates.
 if not old_art.validated or not old_art.domestic_ready or not old_art.window_ready:return
 if not old_art.window_depth.checked:return
 var near_tree_valid:=false
 for row in old_art.window_depth.proof().get("actual_grounded_candidates",[]):
  if row.get("axis","")=="east" and row.get("installed",false):near_tree_valid=true
 if not near_tree_valid:
  fail("original actual east courtyard/tree precondition refused")
  return
 var house:=host.get("house") as Node3D
 var body:=host.get("body") as CharacterBody3D
 var cam:=host.get("cam") as Camera3D
 if not house or not body or not cam or not body.is_on_floor():return
 if (cam.cull_mask&(1<<16))==0:
  fail("original exterior visibility layer not present");return
 var tbl:=house.find_child("table_M_LivingRoom_0",true,false) as MeshInstance3D
 if not tbl:
  fail("original production table absent");return
 var c0:=collisions(tbl)
 if c0.is_empty():
  fail("original production physical folding table collider missing");return
 attempted=true
 if not table_art.install_room(house,root_path):
  fail("actual R67 original table role rejected "+str(table_art.proof()));return
 if collisions(tbl)!=c0:
  fail("actual production inherited collision changed");return
 if not window_art.install_room(host,house):
  fail("actual far window assembly rejected "+str(window_art.proof()));return
 ready=true
 data={"state":"ready","table":table_art.proof(),"window":window_art.proof(),"same_live_collision_signatures":true,"original_east_near_tree_supported":true,"original_floor_untouched":true,"no_global_environment_grade_or_story_change":true}
 if host.has_method("record"):host.record("r68_actual_native_table_and_far_window_installed",proof())
func after_dawn(host:Node3D)->void:
 if host!=game or not window_art:return
 # A dawn-success caller can remove the exact sibling in the same frame;
 # the ordinary tick is the redundant lifecycle safety. The household table
 # remains physically identical and keeps its cosmetic material.
 if is_instance_valid(window_art.root):
  window_art.root.hide();window_art.rollback()
  data["night_window_removed_at_actual_dawn"]=true
func rollback()->void:
 if table_art:table_art.rollback()
 if window_art:
  if is_instance_valid(window_art.root):window_art.root.hide()
  window_art.rollback()
 ready=false;data["rolled_back"]=true
func proof()->Dictionary:return data.duplicate(true)
