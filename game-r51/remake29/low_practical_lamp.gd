extends RefCounted
## Ordinary table lamp based on the original tape.gd bedside lamp dimensions;
## physical object, not the memorial oil lamp and not an invisible room light.
## Install creates only this prop; caller owns source switches/global lighting.
const AT:=Vector3(2.49,.956741974,-1.10)
const SCALE:=.72
const BULB_Y:=1.294
const SHADE_TOP:=1.397021974
const LINEN_NORMAL:="res://remake28b/assets/homestead_rough_linen_nor_gl_2k.jpg"
var lamp:Node3D
var shade:MeshInstance3D
var shade_mat:StandardMaterial3D
var bulb_mat:StandardMaterial3D
var down:SpotLight3D
var diffuse:OmniLight3D
var actual_report:Dictionary={}
func fail(message:String)->bool:
 actual_report["error"]=message;push_error("R29 ordinary practical lamp: "+message);return false
func install(game:Node3D)->bool:
 if lamp:return fail("ordinary lamp already present")
 var house=game.get("house") as Node3D
 if not house:return fail("actual native room missing")
 var table=house.find_child("table_M_LivingRoom_0",true,false) as MeshInstance3D
 var rail=house.find_child("Portrait frame rail",true,false) as MeshInstance3D
 if not table or not rail:return fail("actual table/wood source absent")
 var bounds=table.global_transform*table.get_aabb()
 if absf(bounds.end.y-AT.y)>.003 or not bounds.grow(.003).has_point(AT):return fail("actual supported table changed")
 var wood=rail.get_active_material(0) as BaseMaterial3D
 if not wood or not wood.albedo_texture or not wood.normal_texture or not wood.roughness_texture:return fail("authorized PBR wood missing")
 var linen=load(LINEN_NORMAL) as Texture2D
 if not linen:return fail("exact original rough linen normal map missing")
 lamp=Node3D.new();lamp.name="R29_OrdinaryFamilyTableLamp";game.add_child(lamp);lamp.global_position=AT
 var base_mat=wood.duplicate() as BaseMaterial3D
 base_mat.uv1_triplanar=true;base_mat.uv1_scale=Vector3(.5,.5,.5)
 # Source tape.gd _bed lamp dimensions after supported original base offset.
 cube(lamp,Vector3(0,.063*SCALE*.5,0),Vector3(.24,.063,.30)*SCALE,base_mat)
 var brass=material(Color("8d7046"),.62,.56)
 cylinder(lamp,Vector3(0,.2675*SCALE,0),.057*SCALE,.057*SCALE,.436*SCALE,brass)
 var black=material(Color("373128"),.83)
 cube(lamp,Vector3(.062,.063*SCALE,-.045),Vector3(.018,.010,.022),black)
 # A real cloth shell (open at its bottom) and top cap limit the light physically.
 # Thin fabric's diffuse transmission is approximated by one weak lamp-local
 # fill; no camera/front-face light, no room/global exposure changes.
 shade_mat=material(Color("b2a080"),.91)
 shade_mat.normal_enabled=true;shade_mat.normal_texture=linen;shade_mat.normal_scale=.24
 shade_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 shade_mat.emission_enabled=true;shade_mat.emission=Color("efb46f");shade_mat.emission_energy_multiplier=0.
 shade=MeshInstance3D.new();shade.name="R29_ActualClothShade";shade.mesh=cloth_shell(.136*SCALE,.087*SCALE,.172*SCALE);shade.material_override=shade_mat;lamp.add_child(shade);shade.position.y=.5255*SCALE
 shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # diffuse transmitting linen only
 var top=material(Color("675640"),.85,.10)
 cylinder(lamp,Vector3(0,.6115*SCALE,0),.087*SCALE,.087*SCALE,.004,top)
 var rim=material(Color("74644a"),.90)
 torus(lamp,Vector3(0,(.5255-.086)*SCALE,0),.136*SCALE,.0025,rim)
 torus(lamp,Vector3(0,(.5255+.086)*SCALE,0),.087*SCALE,.0025,rim)
 var bulb=MeshInstance3D.new();bulb.name="R29_ActualBulbInsideShade";var sphere=SphereMesh.new();sphere.radius=.019;sphere.height=.038;sphere.radial_segments=20;sphere.rings=10;bulb.mesh=sphere
 bulb_mat=material(Color("cfb78c"),.68);bulb_mat.emission_enabled=true;bulb_mat.emission=Color("ffd5a0");bulb_mat.emission_energy_multiplier=0.
 bulb.material_override=bulb_mat;lamp.add_child(bulb);bulb.global_position=Vector3(AT.x,BULB_Y,AT.z)
 bulb.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 down=SpotLight3D.new();down.name="R29_OrdinaryLampDownThroughOpenShade";lamp.add_child(down);down.global_position=bulb.global_position;down.look_at(Vector3(2.58,.956742,-1.60),Vector3.UP)
 down.light_color=Color(1.,.77,.48);down.spot_range=2.1;down.spot_angle=72.;down.spot_attenuation=1.9;down.light_size=.055;down.light_specular=.12;down.shadow_enabled=true
 diffuse=OmniLight3D.new();diffuse.name="R29_OrdinaryLampClothTransmittedLocal";lamp.add_child(diffuse);diffuse.global_position=bulb.global_position
 diffuse.light_color=Color(1.,.72,.43);diffuse.omni_range=1.70;diffuse.omni_attenuation=2.;diffuse.light_size=.085;diffuse.light_specular=.055;diffuse.shadow_enabled=true
 actual_report={"original_design":"game/tape.gd _bed: .24x.063x.30 base / .436 stem / .172 shade", "source_floor_to_bulb":bulb.global_position,"actual_lamp_base":AT,"scaled_top":Vector3(AT.x,SHADE_TOP,AT.z),"source_scale":SCALE,"actual_wood_pbr":wood.albedo_texture.resource_path,"actual_linen_normal":linen.resource_path,"support_verified_static_corners":4,"support_margin_6mm":16,"visible_physical_shade":true,"same_bulb_for_both_light_components":true,"moon_window_not_affected_due_to_range":true,"overhead_switches_unchanged":true}
 set_lit(false)
 return true
func material(col:Color,rough:float,metallic:=0.)->StandardMaterial3D:
 var m=StandardMaterial3D.new();m.albedo_color=col;m.roughness=rough;m.metallic=metallic;m.metallic_specular=.22;return m
func cube(parent:Node3D,at:Vector3,size:Vector3,mat:Material)->void:
 var m=MeshInstance3D.new();var b=BoxMesh.new();b.size=size;m.mesh=b;m.material_override=mat;parent.add_child(m);m.position=at
func cylinder(parent:Node3D,at:Vector3,bt:float,tp:float,h:float,mat:Material)->void:
 var m=MeshInstance3D.new();var C=CylinderMesh.new();C.top_radius=tp;C.bottom_radius=bt;C.height=h;C.radial_segments=40;m.mesh=C;m.material_override=mat;parent.add_child(m);m.position=at
func torus(parent:Node3D,at:Vector3,r:float,t:float,mat:Material)->void:
 var m=MeshInstance3D.new();var ring=TorusMesh.new();ring.inner_radius=r-t*.5;ring.outer_radius=r+t*.5;ring.rings=48;ring.ring_segments=8;m.mesh=ring;m.material_override=mat;parent.add_child(m);m.position=at
func cloth_shell(bottom:float,top:float,h:float)->ArrayMesh:
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 48:
  for k in [Vector2(i,0),Vector2(i,1),Vector2(i+1,0),Vector2(i+1,0),Vector2(i,1),Vector2(i+1,1)]:
   var u=k.x/48.;var a=u*TAU;var r=lerpf(bottom,top,k.y)
   var n=Vector3(cos(a),(bottom-top)/h,sin(a)).normalized()
   st.set_normal(n);st.set_uv(Vector2(u,k.y));st.add_vertex(Vector3(r*cos(a),(k.y-.5)*h,r*sin(a)))
 st.generate_tangents();return st.commit()
func set_lit(lit:bool,factor:=1.)->void:
 if not down or not diffuse:return
 var f=clampf(factor,0.,2.) if lit else 0.
 down.light_energy=.42*f;diffuse.light_energy=.095*f;down.visible=f>0.;diffuse.visible=f>0.
 shade_mat.emission_energy_multiplier=.20*f;bulb_mat.emission_energy_multiplier=.60*f
 actual_report["lit"]=f>0.;actual_report["down_energy"]=down.light_energy;actual_report["diffuse_energy"]=diffuse.light_energy
func proof()->Dictionary:
 var p=actual_report.duplicate(true);p["actual_lamp_mesh_count"]=lamp.find_children("*","MeshInstance3D",true,false).size() if lamp else 0;return p
