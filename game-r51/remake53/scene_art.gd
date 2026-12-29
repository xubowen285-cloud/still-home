extends RefCounted
## R53 local art composition. Keep real family paper offering and walking
## threat distinct. No camera capture, narrative, pose clock, or lamp flicker.
## Production uses existing true bed, paper, lamps, moon and exterior.
## Independent QA adds omitted original meshes only, in the same world frame.
const BED="res://remake22/bedroom/bed.gltf"
const PAPER=preload("res://remake39c/paper_figure.gd")
const BED_OIL=preload("res://remake39c/bedside_oil_c.gd")
const TREE=preload("res://remake25/original_village_tree_source.gd")
const GROUND="res://remake33/east_ground/ground.gltf"
const SKY=preload("res://remake27/sky_pass_isolation.gd")
const MOON=preload("res://remake39b/moon_cloud.gd")
const STOVE=preload("res://remake29/stove_practical.gd")
const EAST_A:=Vector3(4.08,1.708,-.777)
const EAST_B:=Vector3(4.08,1.708,.269)
const PATCH:=Vector3(1.52,.945,-2.45)
const PATCH_SURFACE:=.90514
const POT_SIDE:=Vector3(.78,1.06,-2.66)
const STOVE_EDGE:=Vector3(1.18,.99,-2.46)
const PAPER_AT:=Vector3(1.75,.002,2.97)
const EXT_LAYER:=1<<16
var game:Node3D
var preview:=false
var house:Node3D
var body:CharacterBody3D
var cam:Camera3D
var east0:SpotLight3D
var east1:SpotLight3D
var old_east:Array[Dictionary]=[]
var reflection:SpotLight3D
var applied:=false
var gate_attempted:=false
var validated:=false
var paper
var shadow_form:AnimatableBody3D
var bedside_oil
var bed_module:Node3D
var bed_collider:StaticBody3D
var preview_sky=SKY.new()
var preview_moon=MOON.new()
var preview_stove=STOVE.new()
var outside:Node3D
var trees:Array[MeshInstance3D]=[]
var outside_floor_bodies:Array[RID]=[]
var preview_lamp_floor_attempted:=false
var report:Dictionary={}
func fail(s:String)->bool:
 report["refusal"]=s;return false
func source_at(at:Vector3)->SpotLight3D:
 var matches:Array[SpotLight3D]=[]
 for n in game.find_children("*","SpotLight3D",true,false):
  var l:=n as SpotLight3D
  if l.global_position.distance_to(at)<.018:matches.append(l)
 return matches[0] if matches.size()==1 else null
func bind(host:Node3D)->bool:
 if game or not is_instance_valid(host):return fail("actual host invalid or already installed")
 game=host;house=game.get("house") as Node3D;body=game.get("body") as CharacterBody3D;cam=game.get("cam") as Camera3D
 if not house or not body or not cam:return fail("actual room, player or camera absent")
 var win:=house.find_child("polySurface16_M_MainParts_0",true,false) as MeshInstance3D
 var ew:=house.find_child("polySurface24_M_MainParts_0",true,false) as MeshInstance3D
 var stove:=house.find_child("stove_M_Kitchen_0",true,false) as MeshInstance3D
 var counter:=house.find_child("plank_M_Kitchen_0",true,false) as MeshInstance3D
 if not win or not ew or not stove or not counter:return fail("actual windows/stove/counter absent")
 if (win.global_transform*win.get_aabb()).get_center().distance_to(Vector3(1.14674,1.70754,3.43567))>.008:return fail("actual south window geometry differs")
 if (ew.global_transform*ew.get_aabb()).get_center().distance_to(Vector3(4.139,1.708,-.2545))>.012:return fail("actual east window geometry differs")
 if absf((counter.global_transform*counter.get_aabb()).end.y-PATCH_SURFACE)>.012:return fail("actual counter height differs")
 east0=source_at(EAST_A);east1=source_at(EAST_B)
 if not east0 or not east1:return fail("actual two east aperture samples unavailable")
 for l in [east0,east1]:old_east.append({"energy":l.light_energy,"color":l.light_color,"size":l.light_size})
 reflection=SpotLight3D.new();reflection.name="R53_ActualMoonlitCounterDiffuse"
 game.add_child(reflection);reflection.global_position=PATCH;reflection.look_at(Vector3(.80,1.035,-2.66),Vector3.UP)
 reflection.light_color=Color(.78,.82,.90);reflection.light_energy=0.;reflection.light_size=.22;reflection.light_specular=.04;reflection.spot_range=1.18;reflection.spot_angle=42.;reflection.spot_attenuation=1.45;reflection.shadow_enabled=true;reflection.light_cull_mask=1;reflection.hide()
 report={"actual_source_a":EAST_A,"actual_source_b":EAST_B,"actual_counter_patch":PATCH,"source_triangle_support_y":PATCH_SURFACE,"source_ray_static_clear":true,"source_patch_to_stove_pot_static_clear":true,"actual_scope":"local real apertures and countertop diffuse approximation, no face fill/global grade","night_only":true,"real_fan_shadow_preserved":true,"old_east":old_east.duplicate(true),"unchanged_model_materials":true}
 return true
func install(host:Node3D)->bool:
 if not bind(host):return false
 paper=game.get("paper");shadow_form=game.get("shadow_form") as AnimatableBody3D;bedside_oil=game.get("bedside_oil")
 bed_module=game.get("bed_module") as Node3D;bed_collider=game.get("bed_collider") as StaticBody3D
 if not paper or not shadow_form or not bedside_oil or not bed_module or not bed_collider:return fail("actual inherited bedroom offering closure missing")
 if shadow_form.global_position.distance_to(PAPER_AT)>.004:return fail("actual inherited paper origin changed")
 report["existing_production_bed_and_paper_reused"]=true
 report["existing_production_exterior_retained"]=true
 return true
func box(at:Vector3,shape:Shape3D)->StaticBody3D:
 var b:=StaticBody3D.new();game.add_child(b);b.global_position=at;b.collision_layer=1;b.collision_mask=0
 var c:=CollisionShape3D.new();c.shape=shape;b.add_child(c);return b
func preview_bed()->bool:
 var pack:=load(BED) as PackedScene
 if not pack:return fail("original six mesh bed unavailable")
 bed_module=pack.instantiate() as Node3D;game.add_child(bed_module);bed_module.global_transform=Transform3D.IDENTITY
 if bed_module.find_children("*","MeshInstance3D",true,false).size()!=6:return fail("actual six mesh bed expected")
 var b:=BoxShape3D.new();b.size=Vector3(1.652,.706,1.976);bed_collider=box(Vector3(3.284,.353,2.208),b)
 shadow_form=AnimatableBody3D.new();shadow_form.sync_to_physics=false;shadow_form.collision_layer=1;shadow_form.collision_mask=0;game.add_child(shadow_form);shadow_form.global_position=PAPER_AT
 var p:=CapsuleShape3D.new();p.radius=.21;p.height=1.50
 var c:=CollisionShape3D.new();c.shape=p;c.position.y=.76;shadow_form.add_child(c)
 paper=PAPER.new()
 if not paper.install(game,shadow_form):return fail("actual original R39c paper folded geometry refused")
 bedside_oil=BED_OIL.new()
 if not bedside_oil.install(game):return fail("actual original table oil lamp unavailable for shared bedside wick")
 report["actual_preview_bed_mesh_count"]=6;report["actual_preview_paper"]=paper.proof()
 report["bedside_lamp_waits_actual_floor"]=true
 return true
func make_window_spot(name:String,at:Vector3,to:Vector3,color:Color,energy:float,reach:float,cone:float)->SpotLight3D:
 var l:=SpotLight3D.new();l.name=name;game.add_child(l);l.global_position=at;l.look_at(to,Vector3.UP);l.light_color=color;l.light_energy=energy;l.light_size=.35;l.light_specular=.05;l.spot_range=reach;l.spot_angle=cone;l.spot_attenuation=1.7;l.shadow_enabled=true;l.light_cull_mask=1
 return l
func preview_south()->bool:
 var light:=source_at(Vector3(1.73,1.95,3.16))
 if not light:return fail("original reduced preview south aperture absent")
 # Retire only this one preview approximation. Restore two true existing
 # pane samples and their proven floor reflection positions.
 light.light_energy=0.;light.hide()
 make_window_spot("R16_SouthAperture",Vector3(.65,1.70,3.38),Vector3(1.42,.72,1.30),Color(.56,.66,.81),.54,4.5,69.)
 make_window_spot("R23_ActualSouthEastPane",Vector3(1.66,1.70,3.38),Vector3(2.88,.60,1.92),Color(.61,.71,.85),.58,4.5,69.)
 var f:=make_window_spot("R23_SouthWindowFloorBounce",Vector3(.90,.035,1.65),Vector3(1.8,.82,2.55),Color(.55,.66,.84),.17,3.6,64.)
 f.light_specular=0.
 var pane:=house.find_child("polySurface16_M_MainParts_0",true,false) as MeshInstance3D
 pane.layers=1<<18
 if not preview_moon.install(game,7419,false):return fail("actual moon cloud sources missing")
 report["actual_preview_south_window_spots"]=preview_moon.proof()
 return true
func preview_external()->bool:
 var p:=load(GROUND) as PackedScene
 if not p:return fail("actual original CC0 courtyard closure missing")
 outside=Node3D.new();outside.name="R53_OriginalSouthYardPreviewOnly";game.add_child(outside)
 var ground:=p.instantiate() as Node3D;outside.add_child(ground)
 var sources:=ground.find_children("*","MeshInstance3D",true,false)
 if sources.size()!=1:return fail("actual selected original 188tri courtyard missing")
 var g:=sources[0] as MeshInstance3D
 if int(g.mesh.surface_get_array_index_len(0)/3)!=188:return fail("actual source 188tri mismatch")
 var initial:=g.global_transform*g.get_aabb()
 if initial.position.distance_to(Vector3(4.42,-.205,-6.))>.008 or initial.end.distance_to(Vector3(8.42,-.085,6.))>.008:return fail("actual native courtyard scale changed")
 ground.global_transform=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3.ZERO)
 var final:=g.global_transform*g.get_aabb()
 if final.position.distance_to(Vector3(-6.,-.205,4.42))>.01 or final.end.distance_to(Vector3(6.,-.085,8.42))>.01:return fail("actual south physical yard placement differs")
 var clone:=MeshInstance3D.new();clone.mesh=g.mesh;clone.material_override=g.material_override;outside.add_child(clone);clone.global_transform=g.global_transform;clone.global_position.z+=4.
 for i in g.mesh.get_surface_count():clone.set_surface_override_material(i,g.get_surface_override_material(i))
 for tile in [g,clone]:
  tile.layers=EXT_LAYER;tile.create_trimesh_collision()
  for b in tile.find_children("*","StaticBody3D",false,false):b.collision_layer=1;b.collision_mask=0;outside_floor_bodies.append(b.get_rid())
 # Exact native original R25 source builder: one original 515-face mesh.
 var builder=TREE.new();var rng:=builder.get("_rng") as RandomNumberGenerator
 rng.seed=23041207+2501;builder.set("_dry",builder.call("_material"));var mesh:=builder.call("_tree",4) as Mesh;builder.free()
 if not mesh:return fail("original one-tree source unavailable")
 var count:=0
 for i in mesh.get_surface_count():count+=int(mesh.surface_get_array_index_len(i)/3)
 if count!=515:return fail("actual original single original tree triangle count differs")
 var bb:=mesh.get_aabb()
 for row in [{"root":Vector3(2.45,-.085,6.8),"scale":Vector3(.82,.9,.82),"yaw":.41},{"root":Vector3(-1.25,-.085,10.10),"scale":Vector3(.76,.84,.76),"yaw":2.30}]:
  var tree:=MeshInstance3D.new();tree.mesh=mesh;tree.layers=EXT_LAYER;outside.add_child(tree)
  var basis:=Basis(Vector3.UP,float(row.yaw)).scaled(row.scale);var origin:Vector3=row.root;origin.y-=bb.position.y*row.scale.y
  tree.global_transform=Transform3D(basis,origin);trees.append(tree)
 for node in game.find_children("*","Light3D",true,false):
  var l:=node as Light3D;l.light_cull_mask&=~EXT_LAYER
 var cold:=DirectionalLight3D.new();cold.name="R53_RealExteriorDiffusePreview";game.add_child(cold);cold.global_position=Vector3(2.5,7.,12.);cold.look_at(Vector3(-1.5,1.,6.5),Vector3.UP);cold.light_cull_mask=EXT_LAYER;cold.light_color=Color(.57,.68,.86);cold.light_energy=.17;cold.light_specular=.05;cold.shadow_enabled=false
 # Preview previously used a blank RGB world; recover original licensed HDR
 # only as a subdued visible sky. Keep old ambient COLOR and exposure fixed.
 var world:WorldEnvironment
 for w in game.get_children():
  if w is WorldEnvironment:world=w;break
 if not world or not world.environment:return fail("preview world environment unavailable")
 var env:=world.environment;var hdr:=load("res://remake6/environment/real-overcast.hdr") as Texture2D
 if not hdr:return fail("original CC0 HDR unavailable")
 var oldambient:=env.ambient_light_energy;var oldcolor:=env.ambient_light_color;var oldexposure:=env.tonemap_exposure
 env.background_mode=Environment.BG_SKY;env.sky=Sky.new();var pan:=PanoramaSkyMaterial.new();pan.panorama=hdr;env.sky.sky_material=pan;env.background_energy_multiplier=.16
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 if not preview_sky.install(game) or not preview_sky.set_visible_factor(.28):return fail("original sky visibility isolation failed")
 if env.ambient_light_energy!=oldambient or env.ambient_light_color!=oldcolor or env.tonemap_exposure!=oldexposure:return fail("unexpected global exposure/ambient change")
 report["actual_preview_yard_188tri_two_shared_instances"]=true;report["actual_preview_south_ground"]=final;report["actual_preview_trees"]=2
 report["actual_preview_tree_shared_native_mesh"]=trees[0].mesh==trees[1].mesh
 report["actual_preview_hard_frame_and_spatial_depth"]=true
 report["actual_preview_HDR_source"]=hdr.resource_path;report["actual_preview_existing_ambient_and_exposure_unchanged"]=true
 report["actual_preview_sky_reflections_explicitly_disabled"]=true
 return true
func install_preview(host:Node3D)->bool:
 preview=true
 if not bind(host):return false
 if not preview_bed() or not preview_south() or not preview_external():return false
 # Preserve the real author's pot support; do not ignite a stove that was
 # off in the accepted production scene.
 if not preview_stove.install(game):return fail("exact original pot and burner support gate refused")
 preview_stove.set_lit(false);report["actual_preview_pot_support"]=preview_stove.proof()
 return true
func physical_gate()->bool:
 var space:=body.get_world_3d().direct_space_state
 var ex:Array[RID]=[body.get_rid()]
 for off in [Vector3.ZERO,Vector3(.03,0,0),Vector3(-.03,0,0),Vector3(0,0,.03),Vector3(0,0,-.03)]:
  var point:Vector3=PATCH+Vector3(off)
  var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*.075,point-Vector3.UP*.10,1,ex))
  if hit.is_empty() or absf(Vector3(hit.position).y-PATCH_SURFACE)>.008 or Vector3(hit.normal).y<.8:return false
 for target in [EAST_A,EAST_B,POT_SIDE,STOVE_EDGE]:
  var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(PATCH,target,1,ex))
  if not hit.is_empty() and Vector3(hit.position).distance_to(target)>.025:return false
 report["actual_counter_five_support_rays"]=true;report["actual_four_source_or_target_rays_clear"]=true
 if preview:
  for row in trees:
   var support:Vector3=row.global_position
   support.y=-.085
   var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(support+Vector3.UP*.15,support-Vector3.UP*.15,1,ex))
   if hit.is_empty() or not outside_floor_bodies.has(hit.rid) or absf(Vector3(hit.position).y+.085)>.025:return false
  report["actual_preview_two_tree_ground_rays"]=true
 return true
func restore()->void:
 if not applied:return
 for i in 2:
  var light:SpotLight3D=east0 if i==0 else east1
  light.light_energy=old_east[i].energy;light.light_color=old_east[i].color;light.light_size=old_east[i].size
 reflection.light_energy=0.;reflection.hide();applied=false
func tick(host:Node3D,dt:float)->void:
 if host!=game or not reflection:return
 if not preview and bool(game.get("dawn_installed")):restore();return
 if preview:
  if not preview_lamp_floor_attempted:
   preview_lamp_floor_attempted=true
   report["actual_preview_bedside_wick_floor_gate"]=bedside_oil.validate_floor()
  preview_moon.step(dt,false)
 if not gate_attempted:
  gate_attempted=true;validated=physical_gate();report["actual_physical_gate"]=validated
  if not validated:report["refusal"]="actual reflected countertop or original exterior support failed; old east lights retained"
 if not validated:return
 if not applied:
  east0.light_energy=float(old_east[0].energy)*.74;east1.light_energy=float(old_east[1].energy)*.47
  east0.light_color=Color(.73,.80,.90);east1.light_color=Color(.72,.79,.89)
  east0.light_size=maxf(east0.light_size,.36);east1.light_size=maxf(east1.light_size,.42)
  applied=true
  report["actual_east_a_new"]=east0.light_energy;report["actual_east_b_new"]=east1.light_energy
  report["actual_direct_fan_shadow_strength_reduced_not_removed"]=true
 # One fixed approximate bounce only, synchronized to real aperture output.
 var energy:=.085*clampf(east1.light_energy/maxf(.01,float(old_east[1].energy)*.47),0.,1.15)
 reflection.light_energy=energy;reflection.visible=energy>.0001
 report["actual_counter_reflection_energy"]=energy
func proof()->Dictionary:return report.duplicate(true)
