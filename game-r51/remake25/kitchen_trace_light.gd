extends RefCounted
## R25b: local source-confirmed readability of real wet/dust footprints.
## Existing physical kitchen fixture, not a global exposure or painted white mark.
## Actual tile sampled around both real footprint UVs: roughness medians .579/.560;
## original weak decal blended only to .517/.503 (actual material audit).
var wet_orm:ImageTexture
var actual_report:Dictionary={}
func apply(game:Node3D)->bool:
 if not actual_report.is_empty():return false
 var kitchen:=game.get_node_or_null("R16_Downlight_0") as SpotLight3D
 var shade:=game.get_node_or_null("R16_Diffuser_0") as MeshInstance3D
 if not kitchen or not shade or absf(kitchen.light_energy-.24)>.001:return false
 if kitchen.global_position.distance_to(Vector3(.20,2.708,-2.16))>.01:return false
 var oldshade:=shade.get_active_material(0) as BaseMaterial3D
 if not oldshade or not oldshade.emission_enabled:return false
 var old_energy:=kitchen.light_energy
 # Original fixture on-state was 1.5. A real occupied kitchen's dim but legible
 # .90 keeps warm/cool source hierarchy while remaining 60% of original rating.
 # Actual lamp direction to camera half-angle on the two real soles 12.5/19.3°;
 # unlike the distant east pane, it can express damp roughness difference.
 kitchen.light_energy=.90
 var due:=oldshade.duplicate() as BaseMaterial3D
 due.emission_energy_multiplier=.61;shade.material_override=due
 # Same physical 1px ORM representation, lower but not polished-mirror
 # target roughness .24 (original dry tile .56–.58). No metal/emission.
 var im:=Image.create(1,1,false,Image.FORMAT_RGBA8)
 im.fill(Color(1.,.24,0.,1.));wet_orm=ImageTexture.create_from_image(im)
 actual_report={"kitchen_energy_before":old_energy,"kitchen_energy_after":kitchen.light_energy,"original_fixture_full_energy":1.5,"kitchen_shade_after":due.emission_energy_multiplier,"source_position":[kitchen.global_position.x,kitchen.global_position.y,kitchen.global_position.z],"actual_tile_roughness_medians":[.579,.560],"wet_target_roughness":.24,"no_global_exposure_change":true,"enhanced_actual_marks":0}
 return true
func enhance_mark(mark:Decal)->bool:
 if not mark or not wet_orm or not mark.texture_albedo or not mark.texture_orm:return false
 if absf(mark.size.x-.12)>.001 or absf(mark.size.z-.25)>.001 or mark.cull_mask!=(1<<19):return false
 if mark.has_meta("r25_trace_art_applied"):return false
 # Preserve original source-derived shape and alpha/noise. Increased blend is
 # still translucent; darker damp dust, not white paint. ORM uses object alpha,
 # albedo additionally uses mix; old effective albedo peak ~.124 now ~.28.
 mark.texture_orm=wet_orm
 mark.albedo_mix=.70
 mark.modulate=Color(.78,.78,.78,1.)
 mark.emission_energy=0.
 mark.set_meta("r25_trace_art_applied",true)
 if actual_report.has("enhanced_actual_marks"):actual_report["enhanced_actual_marks"]=int(actual_report["enhanced_actual_marks"])+1
 return true
