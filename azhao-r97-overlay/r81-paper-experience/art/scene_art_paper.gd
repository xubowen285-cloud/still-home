extends "res://remake56/scene_art.gd"
## Candidate R81 preserves the original exact light paths, environment and original-day handoff.
func refine_night()->bool:
 if not game.has_method("r81_paper_proof") or not bool(game.r81_paper_proof().get("ready",false)):return super.refine_night()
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
 # Same original optical/occlusion gate, but the actual new round handmade
 # paper head has its own reference-derived single-surface material, not the
 # older handpaint texture. Preserve that exact tested material instead of
 # pretending the old face texture signed gate passed or re-grading it.
 var source_dir:=String(paper.get_script().resource_path).get_base_dir()
 if FileAccess.get_sha256(source_dir.path_join("head_envelope.json"))!="b9727e521ca87a5510c59306df98fc1417cf86b7be0c4b5e31b2861467dd067b":return false
 face_parts.clear()
 for m in paper.meshes:
  if String(m.name)=="HandPaintedFoldedPaperHead":face_parts.append(m)
 if face_parts.size()!=1 or not face_parts[0].mesh or face_parts[0].mesh.get_surface_count()!=1:return false
 old_face=face_parts[0].material_override as StandardMaterial3D
 if not old_face or not old_face.albedo_texture or old_face.emission_enabled:return false
 new_face=old_face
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
 refinement={"applied":true,"sky_visible_before":old_sky_factor,"sky_visible_after":old_sky_factor*.36,"IBL_shader_branch_unchanged":true,"exterior_only_energy_before":old_exterior_energy,"exterior_only_energy_after":exterior.light_energy,"ambient_and_exposure_unchanged":true,"moon_base_before":old_bases.duplicate(),"moon_base_after":cloud.base.duplicate(),"actual_rim_inside_real_aperture":true,"actual_rim_target_ray_clear":true,"rim_source":RIM_AT,"rim_target":RIM_AIM,"rim_reach":.95,"actual_reference_paper_face":source_dir.path_join("face_single_paper.png"),"actual_reference_paper_face_sha":FileAccess.get_sha256(source_dir.path_join("face_single_paper.png")),"actual_face_material_retained_from_true_AB":true,"paper_face_tint_before":old_face.albedo_color,"paper_face_tint_after":new_face.albedo_color,"paper_fibre_robe_bamboo_unmodified":true,"all_geometry_camera_poses_unchanged":true,"lamp_clock_unchanged":true,"night_only":true}
 return true
