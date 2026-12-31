extends "../r82-art-experience/entry.gd"
## Whole-day household textile revision, built upon actual R82 gameplay.
## The original R22 bed, supports, collision and each mesh remain intact.
const R83_FILE:="r83_first_night.cfg"
const R83_ART=preload("../r82-art-experience/art/scene_art_r82.gd")
const R83_BED=preload("../r83b-bed-textile-budget/art/bed_textile.gd")
const R83_LAZY_PILLOW="res://remake30/memory_assets/homestead_linen.jpg"
var r83_bedding=R83_BED.new()
var r83_bed_data:Dictionary={"ready":false}
func _init()->void:
 super._init();r51_tx.target_filename=R83_FILE
func r47_final_path()->String:
 var safe:String=r51_tx.safe_root(r47_portable_root())
 if safe.is_empty():return ""
 var d:=DirAccess.open(safe.path_join("userdata"))
 if not d or d.is_link(R83_FILE) or d.dir_exists(R83_FILE):return ""
 return safe.path_join("userdata").path_join(R83_FILE)
func r83_sibling_root()->String:return String(get_script().resource_path).get_base_dir().get_base_dir()
func r53_art_path()->String:return r83_sibling_root().path_join("r82-art-experience/art/scene_art_r82.gd")
func _ready()->void:
 super._ready()
 if not active or not is_instance_valid(bed_module):return
 var before:=ResourceLoader.has_cached(R83_LAZY_PILLOW)
 var source_dir:=r83_sibling_root()
 var diffuse:=source_dir.path_join("r83-bed-textile/art/rough_linen_diff_2k.jpg")
 if not r83_bedding.install(bed_module,diffuse):
  r83_bed_data={"ready":false,"original_kept":true,"reason":"actual R22 six meshes or scanned linen source rejected","deferred_pillow_before":before,"deferred_pillow_after":ResourceLoader.has_cached(R83_LAZY_PILLOW)}
  record("r83_actual_reference_bedding_refused",r83_bed_data);return
 var after:=ResourceLoader.has_cached(R83_LAZY_PILLOW)
 if after!=before:
  r83_bedding.rollback()
  r83_bed_data={"ready":false,"original_kept":true,"reason":"actual deferred memory pillow unexpectedly loaded"};record("r83_actual_reference_bedding_refused",r83_bed_data);return
 r83_bed_data={"ready":true,"actual_textile":r83_bedding.proof(),"deferred_pillow_before":before,"deferred_pillow_after":after,"actual_unchanged_deferred_resource_policy":true,"actual_whole_day_existing_bed":true}
 record("r83_actual_reference_bedding_installed",r83_bed_data)
func r83_bedding_proof()->Dictionary:return r83_bed_data.duplicate(true)
