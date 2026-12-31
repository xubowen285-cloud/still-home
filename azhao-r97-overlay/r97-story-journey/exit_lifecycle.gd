extends RefCounted
## Teardown only. Do not free a live/installed R39 collider or bypass
## the existing in-world R93 rollback on the transition to actual dawn.
static func release_never_mounted_dawn_body(game:Node3D)->bool:
 if not game.dawn_installed or game.r39_ready:return false
 var b:=game.r39_entity_body as AnimatableBody3D
 var s:=game.r39_entity_collider as CollisionShape3D
 if not is_instance_valid(b) or not is_instance_valid(s) or b.get_parent()!=null or s.get_parent()!=null or b.is_inside_tree() or s.is_inside_tree() or b.get_child_count()!=0:return false
 s.free();b.free()
 game.r39_entity_collider=null;game.r39_entity_body=null
 return true
static func drop_departing_foreground(game:Node3D)->bool:
 # Caller is only the actual root _exit_tree, never gameplay. Godot sends
 # children exit notification first. Still-owned descendants are about to
 # be disposed with the departing root; reading global/world now is invalid.
 if not game.r97_dispose_expected and not game.is_queued_for_deletion():return false
 if not game.r93_art_ready or not game.r93_art:return false
 var art=game.r93_art
 var group:=art.get("group") as Node3D;var wall:=art.get("wall") as MeshInstance3D
 if not is_instance_valid(group) or not is_instance_valid(wall) or group.is_inside_tree() or wall.is_inside_tree() or not game.is_ancestor_of(group) or not game.is_ancestor_of(wall):return false
 game.r93_art_ready=false;game.r93_art=null
 return true
