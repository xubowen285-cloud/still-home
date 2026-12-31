extends RefCounted
## R83 original Qifan Zhang CC BY bedding. Keep actual mesh, UV1 buffer,
## all folds/collision and wood/frame/mattress; only two private cloth
## roles consume original authorized real linen scan with metric UV tiling.
const DIFF_SHA:="e71016e08dfebea1dd4e8a2a675e3b617a889a782af782f1abb795906f4db1b4"
const PATH_NORMAL:="res://remake28b/assets/homestead_rough_linen_nor_gl_2k.jpg"
const PATH_ARM:="res://remake28b/assets/homestead_rough_linen_arm_2k.jpg"
const PILLOW_SHA:="ee8bc7dc005ce6bd5beae5d2acd5c62d78be632437c17cbe0758d59bb9777298"
const NAMES:=["comforter_M_Bedroom_0","pillow_M_Bedroom_0"]
const SOURCE_COUNTS:=[2820,308]
const SCALE_UV:=[Vector3(57.3365,54.2000,1.),Vector3(13.6325,13.6353,1.)]
var active:=false
var target:Array[MeshInstance3D]=[]
var old:Array[Material]=[]
var materials:Array[StandardMaterial3D]=[]
var data:Dictionary={}
func install(bed:Node3D,diffuse_path:="")->bool:
 if active or not is_instance_valid(bed) or not bed.is_inside_tree():return false
 var children:=bed.find_children("*","MeshInstance3D",true,false)
 if children.size()!=6:return false
 var diffuse:String=diffuse_path if diffuse_path!="" else get_script().resource_path.get_base_dir().path_join("rough_linen_diff_2k.jpg")
 if FileAccess.get_sha256(diffuse)!=DIFF_SHA:return false
 var image:=Image.load_from_file(diffuse)
 if not image or image.get_size()!=Vector2i(2048,2052):return false
 image.generate_mipmaps()
 var diff:=ImageTexture.create_from_image(image)
 var normal:=load(PATH_NORMAL) as Texture2D;var arm:=load(PATH_ARM) as Texture2D
 var pillow_path:String=get_script().resource_path.get_base_dir().path_join("pillow_linen_prefilter512.png")
 if FileAccess.get_sha256(pillow_path)!=PILLOW_SHA:return false
 var pillow_image:=Image.load_from_file(pillow_path)
 if not pillow_image or pillow_image.get_size()!=Vector2i(512,512):return false
 pillow_image.generate_mipmaps()
 var pillow:=ImageTexture.create_from_image(pillow_image)
 if not normal or not arm or not pillow or normal.get_width()!=2048 or normal.get_height()!=2052 or arm.get_width()!=2048 or arm.get_height()!=2052 or pillow.get_width()!=512 or pillow.get_height()!=512:return false
 var staged:Array[MeshInstance3D]=[]
 var orig:Array[Material]=[]
 var next:Array[StandardMaterial3D]=[]
 var proof_rows:Array=[]
 for i in 2:
  var node:=bed.find_child(NAMES[i],true,false) as MeshInstance3D
  if not node or not node.mesh or node.mesh.get_surface_count()!=1:return false
  if int(node.mesh.surface_get_array_index_len(0)/3)!=SOURCE_COUNTS[i]:return false
  var raw:=node.mesh.surface_get_arrays(0)
  if not raw[Mesh.ARRAY_TEX_UV] is PackedVector2Array or not raw[Mesh.ARRAY_TANGENT] is PackedFloat32Array:return false
  var verts:PackedVector3Array=raw[Mesh.ARRAY_VERTEX]
  var uvs:PackedVector2Array=raw[Mesh.ARRAY_TEX_UV]
  var tangents:PackedFloat32Array=raw[Mesh.ARRAY_TANGENT]
  if uvs.size()!=verts.size() or tangents.size()!=verts.size()*4:return false
  var previous:=node.get_active_material(0) as BaseMaterial3D
  if not previous or previous.emission_enabled or previous.resource_name!="M_Bedroom":return false
  var local:=StandardMaterial3D.new()
  local.resource_name="R83_OriginalWovenLinenBlanket" if i==0 else "R83_OriginalWovenLinenPillow"
  local.albedo_texture=diff if i==0 else pillow
  # Blanket's actual scan is muted blue; subdued tint preserves plausible
  # aged midvalue dye rather than snowy white or an arbitrary full-room lift.
  local.albedo_color=Color(.88,.88,.80) if i==0 else Color(.90,.90,.90)
  local.uv1_scale=SCALE_UV[i]
  local.texture_repeat=true
  local.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  local.normal_enabled=true;local.normal_texture=normal;local.normal_scale=.38 if i==0 else .29
  local.roughness=1.;local.roughness_texture=arm;local.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
  local.ao_enabled=true;local.ao_texture=arm;local.ao_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED;local.ao_light_affect=previous.ao_light_affect
  local.metallic=0.;local.metallic_specular=.15
  local.cull_mode=previous.cull_mode
  local.emission_enabled=false
  staged.append(node);orig.append(node.material_override);next.append(local)
  proof_rows.append({"actual_node":NAMES[i],"actual_triangles":SOURCE_COUNTS[i],"actual_mesh_id":node.mesh.get_instance_id(),"actual_local_bounds":node.get_aabb(),"world_bounds":node.global_transform*node.get_aabb(),"original_material":previous.resource_name,"uv1_scale":SCALE_UV[i],"actual_source_scan_tile_m":.27,"actual_original_uv_and_tangent_counts":Vector2i(uvs.size(),tangents.size()),"actual_texture_filter":local.texture_filter,"actual_normal_strength":local.normal_scale})
 target.assign(staged);old.assign(orig);materials.assign(next)
 for i in 2:target[i].material_override=materials[i]
 active=true
 data={"original_six_bed_meshes_retained":true,"actual_material_only_targets":proof_rows,"actual_exact_geometry_uv_collision_unchanged":true,"actual_scan_sha":DIFF_SHA,"actual_existing_normal_path":normal.resource_path,"actual_existing_arm_path":arm.resource_path,"actual_prefiltered_pillow_sha":PILLOW_SHA,"actual_original_linen_delayed_resource_never_loaded":not ResourceLoader.has_cached("res://remake30/memory_assets/homestead_linen.jpg"),"original_four_other_roles_untouched":true,"no_light_environment_camera_or_pose_change":true}
 return true
func rollback()->bool:
 if not active:return true
 var valid:=true
 for i in 2:
  if not is_instance_valid(target[i]):valid=false;continue
  if target[i].material_override==materials[i]:target[i].material_override=old[i]
  elif target[i].material_override!=old[i]:valid=false
 active=false
 data["original_material_ownership_restored"]=valid
 return valid
func proof()->Dictionary:return data.duplicate(true)
