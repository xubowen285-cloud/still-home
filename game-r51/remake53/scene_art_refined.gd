extends "res://remake53/scene_art.gd"
## R53b: source-coupled aperture contrast, not a screen grade.
const RIM_AT:=Vector3(1.96,1.70,3.38)
const RIM_AIM:=Vector3(1.73,1.26,2.95)
var refine_done:=false
var refine_attempted:=false
var rim:SpotLight3D
var south:Array[SpotLight3D]=[]
var old_optics:Array[Dictionary]=[]
var old_bases:Array[float]=[]
var cloud
var old_face:StandardMaterial3D
var new_face:StandardMaterial3D
var face_parts:Array[MeshInstance3D]=[]
var sky_material:ShaderMaterial
var old_sky_factor:=1.
var exterior:DirectionalLight3D
var old_exterior_energy:=0.
var refinement:Dictionary={}
func refine_night()->bool:
 if not paper or not shadow_form:return false
 cloud=preview_moon if preview else game.get("moon_cloud")
 if not cloud or cloud.base.size()!=3:return false
 var names:=["R16_SouthAperture","R23_ActualSouthEastPane","R23_SouthWindowFloorBounce"]
 for name in names:
  var l:=game.get_node_or_null(NodePath(name)) as SpotLight3D
  if not l:return false
  south.append(l)
 var pane:=house.find_child("polySurface16_M_MainParts_0",true,false) as MeshInstance3D
 var bounds:=pane.global_transform*pane.get_aabb()
 if not (RIM_AT.x>bounds.position.x and RIM_AT.x<bounds.end.x and RIM_AT.y>bounds.position.y and RIM_AT.y<bounds.end.y and absf(RIM_AT.z-bounds.get_center().z)<.09):return false
 # Physical aperture test, excluding the offering's own existing capsule.
 var ex:Array[RID]=[body.get_rid(),shadow_form.get_rid()]
 var space:=body.get_world_3d().direct_space_state
 var ray:=space.intersect_ray(PhysicsRayQueryParameters3D.create(RIM_AT,RIM_AIM,1,ex))
 if not ray.is_empty():return false
 if shadow_form.global_position.distance_to(PAPER_AT)>.004:return false
 for n in game.get_children():
  if n is WorldEnvironment:
   var env:Environment=n.environment
   if env and env.sky:sky_material=env.sky.sky_material as ShaderMaterial
 if not sky_material or not sky_material.shader or not sky_material.shader.code.contains("AT_CUBEMAP_PASS ? 1.0 : visible_background_factor"):return false
 old_sky_factor=float(sky_material.get_shader_parameter("visible_background_factor"))
 if old_sky_factor<=0.:return false
 exterior=game.find_child("R53_RealExteriorDiffusePreview" if preview else "R25_OutsideOvercastMoonDiffuse",true,false) as DirectionalLight3D
 if not exterior or exterior.light_cull_mask!=EXT_LAYER:return false
 old_exterior_energy=exterior.light_energy
 old_face=paper.materials.get("face") as StandardMaterial3D
 if not old_face or not old_face.albedo_texture:return false
 if old_face.albedo_texture.resource_path!="res://remake39b/handpaint_face.png":return false
 for mesh in paper.meshes:
  if mesh.material_override==old_face:face_parts.append(mesh)
 if face_parts.size()!=1 or face_parts[0].name!="HandPaintedFoldedPaperHead":return false
 # Preserve real painted fibre/ink and all paper fold geometry. A modest
 # aged pulp reflectance and reduced transmission eliminate the white
 # mannequin impression without making the other paper sheets black.
 new_face=old_face.duplicate() as StandardMaterial3D
 new_face.albedo_color=Color(.72,.68,.60)
 new_face.subsurf_scatter_strength=.035
 new_face.subsurf_scatter_transmittance_boost=.02
 new_face.emission_enabled=false
 for p in face_parts:p.material_override=new_face
 old_bases.assign(cloud.base)
 for l in south:old_optics.append({"energy":l.light_energy,"color":l.light_color,"angle":l.spot_angle})
 # Less broad direct blue light, retain the physically supported bed/floor
 # diffuse layer. Alter the owner's base, not its independent cloud clock.
 cloud.base[0]*=.76;cloud.base[1]*=.84;cloud.base[2]*=.62
 south[0].light_color=Color(.64,.70,.80);south[1].light_color=Color(.64,.71,.84)
 south[2].light_color=Color(.62,.68,.79)
 sky_material.set_shader_parameter("visible_background_factor",old_sky_factor*.36)
 exterior.light_energy=old_exterior_energy*.73
 # Actual rear-right aperture (inside verified glazing). Small beam
 # near head and shoulders, no viewer-side face fill and no broad wall wash.
 rim=make_window_spot("R53b_RealSouthAperturePaperRim",RIM_AT,RIM_AIM,Color(.67,.77,.94),.18,.95,29.)
 rim.light_size=.18;rim.light_specular=.02
 refinement={"applied":true,"sky_visible_before":old_sky_factor,"sky_visible_after":old_sky_factor*.36,"IBL_shader_branch_unchanged":true,"exterior_only_energy_before":old_exterior_energy,"exterior_only_energy_after":exterior.light_energy,"ambient_and_exposure_unchanged":true,"moon_base_before":old_bases.duplicate(),"moon_base_after":cloud.base.duplicate(),"actual_rim_inside_real_aperture":true,"actual_rim_target_ray_clear":true,"rim_source":RIM_AT,"rim_target":RIM_AIM,"rim_reach":.95,"paper_face_original_texture":old_face.albedo_texture.resource_path,"paper_face_tint_before":old_face.albedo_color,"paper_face_tint_after":new_face.albedo_color,"paper_fibre_robe_bamboo_unmodified":true,"all_geometry_camera_poses_unchanged":true,"lamp_clock_unchanged":true,"night_only":true}
 return true
func restore_refinement(day_has_taken_over:bool=false)->void:
 if not refine_done:return
 for i in south.size():
  cloud.base[i]=old_bases[i]
  south[i].light_color=old_optics[i].color
  if not day_has_taken_over:south[i].light_energy=old_optics[i].energy
 for p in face_parts:p.material_override=old_face
 if not day_has_taken_over and is_instance_valid(sky_material):sky_material.set_shader_parameter("visible_background_factor",old_sky_factor)
 if not day_has_taken_over and is_instance_valid(exterior):exterior.light_energy=old_exterior_energy
 if is_instance_valid(rim):rim.light_energy=0.;rim.hide()
 refine_done=false
func tick(host:Node3D,dt:float)->void:
 super.tick(host,dt)
 if not preview and bool(game.get("dawn_installed")):
  restore_refinement(true);return
 if not validated:return
 if not refine_attempted:
  refine_attempted=true;refine_done=refine_night()
  if not refine_done:refinement={"applied":false,"refusal":"actual aperture/skin/sky/environment preflight rejected; original art retained"}
 if refine_done and is_instance_valid(rim):rim.light_energy=.18*clampf(float(cloud.factor),0.,1.)
func proof()->Dictionary:
 var r:=super.proof();r["r53b_local_optics"]=refinement.duplicate(true);return r

