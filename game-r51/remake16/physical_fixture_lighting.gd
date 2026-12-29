extends RefCounted
## Native fixture-derived downlights and daylight aperture approximation. Not a full radiosity solver.
## Existing WorldEnvironment/tonemap/IBL remains exact; the legacy direct lights are isolated A/B.
func canon(s:String)->String:
 var out:=''
 for i in s.length():
  var c:=s.to_lower().unicode_at(i)
  if (c>=97 and c<=122) or (c>=48 and c<=57):out+=String.chr(c)
 return out
func find_mesh(house:Node3D,name:String)->MeshInstance3D:
 var matches:Array[Node]=[]
 for item in house.find_children('*','MeshInstance3D',true,false):
  if canon(str(item.name))==canon(name):matches.append(item)
 return matches[0] as MeshInstance3D if matches.size()==1 else null
func spot(room:Node3D,name:String,at:Vector3,target:Vector3,up:Vector3,col:Color,energy:float,range_m:float,half_angle:float,size_m:float,spec:float)->SpotLight3D:
 var l:=SpotLight3D.new();l.name=name;room.add_child(l);l.global_position=at;l.look_at(target,up)
 l.light_color=col;l.light_energy=energy;l.spot_range=range_m;l.spot_angle=half_angle
 l.spot_attenuation=2.;l.spot_angle_attenuation=1.;l.light_size=size_m;l.light_specular=spec;l.shadow_enabled=true
 return l
func diffuser(room:Node3D,name:String,center:Vector3,radius_m:float,col:Color)->MeshInstance3D:
 var panel:=MeshInstance3D.new();panel.name=name;var cyl:=CylinderMesh.new();cyl.top_radius=radius_m;cyl.bottom_radius=radius_m;cyl.height=.003;cyl.radial_segments=48;panel.mesh=cyl
 var m:=StandardMaterial3D.new();m.resource_name='Physical warm fixture diffuser';m.albedo_color=Color(.85,.81,.73);m.roughness=.55;m.emission_enabled=true;m.emission=col;m.emission_energy_multiplier=1.;panel.material_override=m
 panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;room.add_child(panel);panel.global_position=center;return panel
func install(room:Node3D,house:Node3D)->bool:
 # Two real R10 native lamp housing disks, measured radius21.5cm, thickness4.4cm.
 var a:=find_mesh(house,'Ceiling light housing');var b:=find_mesh(house,'Ceiling light housing.001')
 var east:=find_mesh(house,'polySurface24_M_MainParts_0');var south:=find_mesh(house,'polySurface16_M_MainParts_0')
 if not a or not b or not east or not south:return false
 var centers:Array[Vector3]=[a.global_position,b.global_position]
 var expected:Array[Vector3]=[Vector3(.20,2.76,-2.16),Vector3(1.92,2.76,-1.04)]
 for i in 2:
  var n:=a if i==0 else b;var box:=n.mesh.get_aabb()
  if centers[i].distance_to(expected[i])>.002 or absf(box.size.x-.43)>.002 or absf(box.size.y-.044)>.002:return false
 var east_box:AABB=east.global_transform*east.get_aabb();var south_box:AABB=south.global_transform*south.get_aabb()
 var ep:=east_box.get_center();var sp:=south_box.get_center()
 if ep.distance_to(Vector3(4.13924,1.70754,-.25447))>.005 or sp.distance_to(Vector3(1.14674,1.70754,3.43567))>.005:return false
 # Remove only the three original direct-light Nodes; don't touch actual scene or environment.
 var old:Array[OmniLight3D]=[]
 for child in room.get_children():
  if child is OmniLight3D:old.append(child)
 if old.size()!=3:return false
 for l in old:room.remove_child(l);l.queue_free()
 var colors:Array[Color]=[Color(1.,.91,.80),Color(1.,.88,.73)];var energies:Array[float]=[1.5,1.05]
 for i in 2:
  var c:=centers[i];var panel_pos:=c+Vector3(0,-.023,0)
  diffuser(room,'R16_Diffuser_%d'%i,panel_pos,.202,colors[i])
  var at:=c+Vector3(0,-.052,0)
  spot(room,'R16_Downlight_%d'%i,at,at+Vector3.DOWN,Vector3.FORWARD,colors[i],energies[i],4.5,82.,.18,.30)
 # Actual 2-panel east window and separate south aperture. Emulate broad diffuse overcast
 # transmission locally; no original remote blue omni and no invented sun/strobe/fog.
 for i in 2:
  var at:=ep+Vector3(.16,0.,-.523 if i==0 else .523)
  spot(room,'R16_EastPane_%d'%i,at,at+Vector3(-2.1,-.38,0.),Vector3.UP,Color(.76,.84,.96),.55,7.,82.,.32,.20)
 var sat:=sp+Vector3(0.,0.,.15)
 spot(room,'R16_SouthAperture',sat,sat+Vector3(0.,-.38,-2.1),Vector3.UP,Color(.78,.86,.97),.55,7.,82.,.42,.20)
 return true
