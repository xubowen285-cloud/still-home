extends RefCounted
## R37 defaults allocate two Node audio players before R37b._ready replaces
## the entire service. Only the never-attached, silent defaults are ours.
static func release(old:RefCounted)->Dictionary:
 var result:Dictionary={"released":false,"reason":"original unused default ownership refused"}
 if not old or old.get_script().resource_path!="res://remake37/bangle_echo_audio.gd":return result
 var a:=old.get("cabinet_player") as AudioStreamPlayer3D
 var b:=old.get("under_player") as AudioStreamPlayer3D
 if not is_instance_valid(a) or not is_instance_valid(b) or a==b:return result
 if a.get_parent()!=null or b.get_parent()!=null or a.is_inside_tree() or b.is_inside_tree():return result
 if a.stream!=null or b.stream!=null or a.playing or b.playing:return result
 if old.cabinet_space.mounted or old.under_space.mounted:return result
 var ids:=[a.get_instance_id(),b.get_instance_id()]
 a.free();b.free()
 old.cabinet_player=null;old.under_player=null
 result={"released":not is_instance_id_valid(ids[0]) and not is_instance_id_valid(ids[1]),"actual_unused_original_ids":ids,"actual_old_parentless":true,"actual_no_stream_or_bus":true,"reason":""}
 return result
