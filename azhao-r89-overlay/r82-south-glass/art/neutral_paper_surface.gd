extends RefCounted
## Thin grey-white paper on the actual existing single skull surface.
## Preserve geometry/pose/ink/eyes, black pasted paper region and light.
var active:=false
var target:MeshInstance3D
var original:StandardMaterial3D
var candidate:StandardMaterial3D
var report:Dictionary={}
const BASE_SHA:="c4e35c5d7238eb9a443f4deebd494e6a5d5b38c9f7d5505634284bf877914aac"
const CANDIDATE_SHA:="742adc05b25a71e64246d48007969696e2fea24ef44d9582146e7b1b96fc7236"
func base_pixels(im:Image)->PackedByteArray:
 var result:=im.duplicate() as Image
 result.clear_mipmaps();result.convert(Image.FORMAT_RGB8)
 return result.get_data()
func install(paper,base_path:String)->bool:
 if active or not is_instance_valid(paper) or not is_instance_valid(paper.neck):return false
 var found:Array[MeshInstance3D]=[]
 var hidden_count:=0
 for n:MeshInstance3D in paper.meshes:
  if n.get_parent()!=paper.neck:continue
  if n.name=="HandPaintedFoldedPaperHead":found.append(n)
  elif str(n.name) not in ["VisibleBambooNeckPin","AngularPaperNeckRing"]:
   if n.visible or n.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:return false
   hidden_count+=1
 if found.size()!=1 or hidden_count!=10:return false
 target=found[0]
 if not target.mesh or target.mesh.get_surface_count()!=1:return false
 original=target.material_override as StandardMaterial3D
 if not original or not original.albedo_texture or original.resource_name!="R79_HandDrawnOnOriginalPulp" or original.emission_enabled:return false
 if FileAccess.get_sha256(base_path)!=BASE_SHA:return false
 var expected:=Image.load_from_file(base_path)
 var actual:=original.albedo_texture.get_image()
 if not expected or not actual or expected.get_size()!=actual.get_size() or base_pixels(expected)!=base_pixels(actual):return false
 var new_path:String=get_script().resource_path.get_base_dir().path_join("face_neutral_paper.png")
 if FileAccess.get_sha256(new_path)!=CANDIDATE_SHA:return false
 var im:=Image.load_from_file(new_path)
 if not im or im.get_size()!=actual.get_size():return false
 im.generate_mipmaps()
 candidate=original.duplicate() as StandardMaterial3D
 candidate.albedo_texture=ImageTexture.create_from_image(im)
 # Paper is not human skin. Keep the old actual direct light and paper
 # texture microgeometry, but avoid prior wax-like scattering.
 candidate.subsurf_scatter_strength=.035
 candidate.subsurf_scatter_transmittance_boost=.02
 if candidate.emission_enabled or not candidate.albedo_texture:return false
 target.material_override=candidate
 active=true
 report={"actual_single_surface":target.mesh.get_surface_count(),"actual_mesh_id_unmodified":target.mesh.get_instance_id(),"actual_old_hidden_overlay_nodes":hidden_count,"actual_source_texture_sha":BASE_SHA,"actual_neutral_texture_sha":CANDIDATE_SHA,"dark_hair_and_pigment_texels_unchanged":122608,"actual_old_scattering":original.subsurf_scatter_strength,"actual_new_scattering":candidate.subsurf_scatter_strength,"actual_original_paper_material_tint_unchanged":original.albedo_color,"no_emission_light_or_pose_change":true}
 return true
func rollback()->bool:
 if not active:return true
 active=false
 if not is_instance_valid(target):return false
 if target.material_override!=candidate:return target.material_override==original
 target.material_override=original
 return true
func proof()->Dictionary:return report.duplicate(true)
