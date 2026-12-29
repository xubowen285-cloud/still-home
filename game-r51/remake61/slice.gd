extends "res://remake60/slice.gd"
const R61_FILE:="r61_first_night.cfg"
const R61_BRANCH=preload("res://remake61/contact_branch.gd")
func _init()->void:
 super._init()
 r51_tx.target_filename=R61_FILE
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R61_FILE) or d.dir_exists(R61_FILE):return ""
 return safe.path_join("userdata").path_join(R61_FILE)
func _ready()->void:
 super._ready()
 if not active:return
 if not r50_branch.active() and not r50_branch.attempted:r50_branch=R61_BRANCH.new()
 else:stop("R61 must install before original contact branch begins")

func _exit_tree()->void:
 # F10/OS quit may occur while the optional live session still owns its
 # callback. Breaking the actual RefCounted cycle is teardown only.
 if r50_branch and r50_branch.has_method("release_runtime_bindings"):
  r50_branch.release_runtime_bindings()
 super._exit_tree()
