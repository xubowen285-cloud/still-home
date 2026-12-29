extends RefCounted
## Original handmade funeral paper figure. Existing physical bedside anchor,
## old collision, cold window, and room are untouched. Only paper hinges move.
## No imported character, screen overlay, luminous eyes or hidden teleport.
const FIBER:="res://remake39b/pulp_fiber.png"
const PAINT:="res://remake39b/handpaint_face.png"
const RADIUS:=.21
const HEIGHT:=1.50
var game:Node3D
var original:AnimatableBody3D
var figure:Node3D
var neck:Node3D
var shoulder:Node3D
var elbow:Node3D
var progress:=0.
var meshes:Array[MeshInstance3D]=[]
var report:Dictionary={}
var materials:Dictionary={}
var vertex_cache:Array[Dictionary]=[]
var swept:Dictionary={}
var actual_anchor:=Vector3.ZERO
var birth_frame:=-1
var birth_physics:=-1
var restore_used:=false
func paper(tint:Color,texture:Texture2D,trans:=true)->StandardMaterial3D:
 var mat:=StandardMaterial3D.new()
 mat.albedo_texture=texture;mat.albedo_color=tint;mat.roughness=.96
 mat.metallic=0.;mat.metallic_specular=.08;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 # Godot forward+ thin-paper approximation, not simulated fibre transport. 
 # No emission. Compatibility may not use transmittance, so visible paper
 # material still has proper albedo and real lighting response there.
 if trans:
  mat.subsurf_scatter_enabled=true;mat.subsurf_scatter_strength=.12
  mat.subsurf_scatter_transmittance_enabled=true
  mat.subsurf_scatter_transmittance_color=Color(.82,.74,.58)
  mat.subsurf_scatter_transmittance_depth=.008
  mat.subsurf_scatter_transmittance_boost=.08
 return mat
func nr(name:String,par:Node3D,at:Vector3)->Node3D:
 var n:=Node3D.new();n.name=name;par.add_child(n);n.position=at;return n
func add_mesh(name:String,par:Node3D,mesh:Mesh,mat:Material,at:=Vector3.ZERO)->MeshInstance3D:
 var n:=MeshInstance3D.new();n.name=name;n.mesh=mesh;n.material_override=mat;par.add_child(n);n.position=at
 n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 meshes.append(n);return n
func bar(name:String,par:Node3D,a:Vector3,b:Vector3,r:float,mat:Material)->MeshInstance3D:
 var m:=CylinderMesh.new();m.top_radius=r;m.bottom_radius=r*.93;m.height=a.distance_to(b);m.radial_segments=7;m.rings=0
 var n:=add_mesh(name,par,m,mat,(a+b)*.5)
 n.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
 return n
func box(name:String,par:Node3D,at:Vector3,size:Vector3,mat:Material)->MeshInstance3D:
 var m:=BoxMesh.new();m.size=size
 return add_mesh(name,par,m,mat,at)
# Shape from explicit elliptical section rings: [y, rx, rz, x_offset,z_offset].
# Real irregular facets rather than cubes; open cuff/hem rings preserve the
# thin-paper cavity. UV seam on back; front is u=.5, top is v=0.
func section(r:Array,theta:float,k:int,fold:float)->Vector3:
 var wave:=fold*(.61*sin(theta*5.+k*.82)+.39*cos(theta*11.-k*.57))
 return Vector3(float(r[3])+sin(theta)*(float(r[1])+wave),float(r[0])+.0017*sin(theta*7.+k*.95),float(r[4])+cos(theta)*(float(r[2])+wave))
func emit(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,ua:Vector2,ub:Vector2,uc:Vector2,outward:Vector3)->void:
 var normal:Vector3=(c-a).cross(b-a).normalized()
 if normal.dot(outward)<0.:
  var tmp:=b;b=c;c=tmp;var t:=ub;ub=uc;uc=t;normal=-normal
 for i in range(3):
  st.set_normal(normal);st.set_uv([ua,ub,uc][i]);st.add_vertex([a,b,c][i])
func shell(name:String,par:Node3D,rings:Array,n:int,fold:float,mat:Material)->MeshInstance3D:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var high:float=rings[-1][0];var low:float=rings[0][0]
 for k in range(rings.size()-1):
  for i in n:
   var t0:float=-PI+TAU*i/n;var t1:float=-PI+TAU*(i+1)/n
   var a:=section(rings[k],t0,k,fold);var b:=section(rings[k],t1,k,fold)
   var c:=section(rings[k+1],t1,k+1,fold);var d:=section(rings[k+1],t0,k+1,fold)
   var u0:=float(i)/n;var u1:=float(i+1)/n
   var v0:float=(high-rings[k][0])/maxf(.001,high-low);var v1:float=(high-rings[k+1][0])/maxf(.001,high-low)
   var out:=Vector3(sin((t0+t1)*.5),0.,cos((t0+t1)*.5))
   emit(st,a,b,c,Vector2(u0,v0),Vector2(u1,v0),Vector2(u1,v1),out)
   emit(st,a,c,d,Vector2(u0,v0),Vector2(u1,v1),Vector2(u0,v1),out)
 return add_mesh(name,par,st.commit(),mat)
func build(fiber:Texture2D,paint:Texture2D)->bool:
 materials={"body":paper(Color(.30,.37,.40),fiber),"cuff":paper(Color(.47,.45,.39),fiber),
 "white":paper(Color(.86,.80,.67),fiber),"face":paper(Color(.90,.88,.83),paint),
 "black":paper(Color(.14,.14,.13),fiber,false),"red":paper(Color(.42,.15,.11),fiber,false),
 "wood":paper(Color(.58,.40,.23),fiber,false)}
 var bodymat:Material=materials.body;var trim:Material=materials.cuff;var light:Material=materials.white
 var red:Material=materials.red;var black:Material=materials.black;var wood:Material=materials.wood
 # Real lightweight cross slats under bamboo vertical frame. No extra lamp.
 box("CrossedBambooFooting",figure,Vector3(0,.012,0),Vector3(.30,.024,.046),wood)
 box("CrossedBambooFootingFore",figure,Vector3(0,.013,0),Vector3(.046,.026,.26),wood)
 for s in [-1.,1.]:
  bar("BambooLegStave",figure,Vector3(.074*s,.02,-.02),Vector3(.075*s,.92,-.025),.006,wood)
  # Recessed folded cloth-paper shoes, flat bottom at actual source floor.
  var shoe:=nr("FoldedPaperShoe",figure,Vector3(.074*s,.008,.018))
  shell("PaperShoe",shoe,[[0.,.052,.077,0.,0.],[.018,.053,.079,0.,.004],[.045,.048,.064,0.,.004],[.066,.033,.041,0.,-.012],[.080,.026,.029,0.,-.015]],14,.002,black)
  shell("PaleShoeBinding",shoe,[[.004,.054,.079,0.,.001],[.012,.054,.079,0.,.001]],14,.001,trim)
 # Long old ink-blue paper robe. The hem is OPEN; actual hollow cavity,
 # rib bands just within bottom opening, not a solid cylinder primitive.
 shell("FoldedLongPaperRobe",figure,[[.17,.155,.094,0.,0.],[.20,.158,.096,-.004,0.],[.34,.149,.093,.003,-.008],[.54,.139,.094,-.005,.002],[.73,.133,.091,.004,-.006],[.88,.121,.084,-.002,0.],[1.00,.126,.082,0.,0.],[1.10,.143,.079,.002,.005],[1.18,.151,.070,0.,-.006],[1.24,.082,.058,0.,-.002]],24,.0044,bodymat)
 shell("FoldedHemBand",figure,[[.168,.158,.098,0.,0.],[.193,.158,.098,0.,0.],[.207,.154,.094,0.,0.]],24,.0034,trim)
 shell("ChestFold",figure,[[.972,.131,.088,0.,0.],[.995,.132,.087,0.,0.]],24,.002,trim)
 shell("WaistRedCord",figure,[[.868,.126,.089,0.,0.],[.881,.125,.090,0.,0.]],24,.0015,red)
 # Real bamboo shoulder yoke and folded lapel strips. Seam follows robe.
 bar("BambooShoulderYoke",figure,Vector3(-.13,1.17,0),Vector3(.13,1.17,0),.007,wood)
 bar("PaleFoldedLapelA",figure,Vector3(-.067,1.229,.046),Vector3(.039,1.049,.086),.010,light)
 bar("PaleFoldedLapelB",figure,Vector3(.069,1.23,.045),Vector3(.039,1.049,.086),.010,light)
 for h in [1.043,1.007,.969]:
  var knot:=bar("PalePaperFastening",figure,Vector3(.020,h,.088),Vector3(.062,h+.008,.088),.005,trim)
  knot.rotation.z+=.04
 # A pair of thin red binding ends, folded not elastic ribbons.
 bar("RobeCordEndLeft",figure,Vector3(-.012,.881,.092),Vector3(-.033,.787,.097),.004,red)
 bar("RobeCordEndRight",figure,Vector3(.016,.881,.091),Vector3(.051,.804,.102),.0035,red)
 # Hinged shoulder/elbow segments. Whole paper cuffs + folded mittens,
 # upper arms never leave the original fixed .21m collision envelope.
 for side in [-1.,1.]:
  var a:=nr("PaperShoulder",figure,Vector3(.127*side,1.175,.01))
  var e:=nr("PaperElbowHinge",a,Vector3(0.,-.215,0.))
  shell("PaperSleeveUpper",a,[[-.227,.040,.039,0.,0.],[-.18,.042,.041,0.,0.],[-.105,.047,.041,0.,0.],[-.030,.047,.043,0.,0.],[.008,.036,.035,0.,0.]],16,.0029,bodymat)
  shell("PaperSleeveLower",e,[[-.207,.033,.031,0.,0.],[-.165,.038,.036,0.,0.],[-.083,.043,.037,0.,0.],[.008,.041,.038,0.,0.]],16,.0023,bodymat)
  shell("ContrastingCuff",e,[[-.209,.035,.033,0.,0.],[-.181,.036,.035,0.,0.]],16,.0017,trim)
  var hand:=nr("PaperHand",e,Vector3(0.,-.205,0.))
  shell("FoldedPaperMitten",hand,[[-.078,.013,.009,0.,0.],[-.062,.020,.012,0.,0.],[-.032,.025,.014,0.,0.],[.001,.022,.015,0.,0.]],12,.0015,light)
  # Folded thumb, paper not claws.
  bar("PaperThumbFold",hand,Vector3(-.019*side,-.016,.006),Vector3(-.028*side,-.036,.011),.008,light)
  if side>0.:shoulder=a;elbow=e
  else:a.rotation.z=.07;e.rotation.x=-.07
 # Head spindle under the hollow wrapped head. Real paint is a curved
 # paper surface, not a plane, original asymmetry fixed in texture.
 neck=nr("PaperHeadHinge",figure,Vector3(0.,1.225,0.))
 bar("BambooNeckPin",neck,Vector3(0.,-.022,0.),Vector3(0.,.205,0.),.010,wood)
 shell("PaperNeckRim",neck,[[0.,.035,.030,0.,0.],[.058,.038,.034,0.,0.]],18,.0016,light)
 shell("HandPaintedFoldedPaperHead",neck,[[.023,.037,.035,0.,0.],[.051,.062,.051,0.,.006],[.087,.079,.065,0.,.004],[.132,.087,.071,0.,.001],[.177,.083,.067,0.,-.002],[.213,.065,.052,0.,-.004],[.238,.038,.031,0.,-.003],[.248,.009,.010,0.,-.003]],36,.0019,materials.face)
 # Tiny tied black-paper crown fold and dry red securing thread.
 shell("BlackPaperHairKnot",neck,[[.232,.025,.023,0.,-.023],[.257,.025,.022,0.,-.021],[.267,.008,.009,0.,-.021]],14,.001,black)
 shell("PaperHeadBinding",neck,[[.247,.026,.024,0.,-.021],[.253,.026,.024,0.,-.021]],14,.001,red)
 return meshes.size()>20 and is_instance_valid(neck) and is_instance_valid(shoulder) and is_instance_valid(elbow)
func install(host:Node3D,original_form:AnimatableBody3D)->bool:
 if is_instance_valid(figure) or not is_instance_valid(original_form):return false
 game=host;original=original_form;actual_anchor=original.global_position;birth_frame=Engine.get_process_frames();birth_physics=Engine.get_physics_frames()
 var fiber:=load(FIBER) as Texture2D;var paint:=load(PAINT) as Texture2D
 if not fiber or not paint:return false
 var old:Array[Node3D]=[]
 for n in original.get_children():
  if n is Node3D and not n is CollisionShape3D:old.append(n)
 figure=nr("R39b_OriginalHandmadeFuneralPaperOffering",original,Vector3.ZERO)
 # Body fixed in this physically supported pose, initially in profile
 # looking away from the normal player corridor. Only paper hinges change.
 figure.rotation.y=PI-.43
 if not build(fiber,paint):figure.queue_free();return false
 # Check whole constrained two poses and intermediate values before replacing
 # old renderer. Actual original collider stays exactly where it was.
 if not prove_sweep():figure.queue_free();return false
 pose_raw(0.)
 for n in old:n.hide()
 report={"original_anchor_unchanged":original.global_position,"original_collision_unchanged":true,"handmade_pulp_texture":FIBER,"handpainted_original_face":PAINT,"total_mesh_parts":meshes.size(),"transmittance_requested":true,"no_emission":true,"actual_bounds":pose_bounds(),"no_new_lamp_or_camera":true}
 return true
func pose_raw(x:float)->void:
 progress=clampf(x,0.,1.)
 neck.rotation=Vector3(lerpf(.06,-.12,progress),lerpf(-.36,.32,progress),lerpf(-.06,.27,progress))
 shoulder.rotation=Vector3(lerpf(-.06,-.35,progress),0.,lerpf(-.03,-.20,progress))
 elbow.rotation=Vector3(lerpf(-.06,-.02,progress),0.,lerpf(-.028,-.55,progress))
func root_supported()->bool:
 if not game or not original or original.global_position.distance_to(actual_anchor)>.006:return false
 var player=game.get("body") as CharacterBody3D
 if not player:return false
 var world:=player.get_world_3d().direct_space_state
 var ex:Array[RID]=[player.get_rid(),original.get_rid()]
 for off in [Vector3.ZERO,Vector3(.13,0.,0.),Vector3(-.13,0.,0.),Vector3(0.,0.,.12),Vector3(0.,0.,-.12)]:
  var pt:Vector3=figure.to_global(off)
  var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(pt+Vector3(0.,.10,0.),pt-Vector3(0.,.06,0.),1,ex))
  if hit.is_empty() or absf(float(hit.position.y)-actual_anchor.y)>.018 or float(hit.normal.y)<.8:return false
 return true
func restore_pose(x:float)->bool:
 if restore_used or Engine.get_process_frames()!=birth_frame or Engine.get_physics_frames()!=birth_physics or swept.is_empty() or not is_finite(x) or x<0. or x>1.:return false
 # First frame only, before any displayed animation. Full certified sweep
 # already bounds every valid progress; actual root cannot change.
 if original.global_position.distance_to(actual_anchor)>.006:return false
 pose_raw(x);restore_used=true;report["progress"]=progress;report["first_frame_restored"]=true;return true
func set_pose(x:float)->bool:
 if not is_instance_valid(figure) or swept.is_empty() or not is_finite(x) or x<0. or x>1.:return false
 if absf(x-progress)<.0001:return true
 # Never permit a changed pose while either pose can be observed. Parent
 # chooses the real event and increments gradually; this guards each call.
 if would_be_observed() or not root_supported():return false
 var old:=progress;pose_raw(x)
 if would_be_observed():
  pose_raw(old);return false
 report["actual_bounds"]=pose_bounds();report["progress"]=progress
 return true
func sample_bounds()->Dictionary:
 var lo:=Vector3(INF,INF,INF);var hi:=Vector3(-INF,-INF,-INF);var radial:=0.;var points:=0;var tris:=0
 if not is_instance_valid(figure):return {"radial_max":INF,"max_y":INF,"min_y":-INF}
 var inv:=figure.global_transform.affine_inverse()
 for row in vertex_cache:
  var part:MeshInstance3D=row.part;var t:=inv*part.global_transform
  tris+=int(row.tris)
  for v:Vector3 in row.points:
   var q:=t*v;lo=lo.min(q);hi=hi.max(q);radial=maxf(radial,Vector2(q.x,q.z).length());points+=1
 return {"min":lo,"max":hi,"min_y":lo.y,"max_y":hi.y,"radial_max":radial,"native_points":points,"triangles":tris,"pose_progress":progress}
func prove_sweep()->bool:
 vertex_cache.clear();swept={}
 for part in meshes:
  for ix in part.mesh.get_surface_count():
   var a:=part.mesh.surface_get_arrays(ix)
   var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   var inds:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
   vertex_cache.append({"part":part,"points":vs,"tris":int(inds.size()/3) if not inds.is_empty() else int(vs.size()/3)})
 var radial:=0.;var miny:=INF;var maxy:=-INF;var normal:Dictionary={};var altered:Dictionary={}
 # 61 actual vertex sweeps + .40m/unit conservative angular arc bound
 # (head .28*(.68+.33+.18)=.333m; upper/lower arm .50*(.29+.17)
 # +.28*(.04+.522)=.387m). Half sampling step .008333* .40=.00334m.
 for i in range(61):
  pose_raw(float(i)/60.);var b:=sample_bounds();radial=maxf(radial,b.radial_max);miny=minf(miny,b.min_y);maxy=maxf(maxy,b.max_y)
  if i==0:normal=b.duplicate();normal["head_hinge_euler"]=neck.rotation;normal["shoulder_euler"]=shoulder.rotation;normal["elbow_euler"]=elbow.rotation
  if i==60:altered=b.duplicate();altered["head_hinge_euler"]=neck.rotation;altered["shoulder_euler"]=shoulder.rotation;altered["elbow_euler"]=elbow.rotation
 var bound:=.00334
 swept={"actual_samples":61,"sample_radial_max":radial,"sample_max_y":maxy,"sample_min_y":miny,"continuous_radial_bound_m":radial+bound,"continuous_max_y_m":maxy+bound,"continuous_min_y_m":miny-bound,"angular_halfstep_bound_m":bound,"normal":normal,"altered":altered}
 pose_raw(0.)
 return radial+bound<=RADIUS and maxy+bound<=HEIGHT and miny>=-.005
func pose_bounds()->Dictionary:
 var out:=swept.duplicate(true);out["current_progress"]=progress;return out
func readable_samples()->int:
 if not is_instance_valid(figure) or not is_instance_valid(game):return 0
 var cam=game.get("cam") as Camera3D;var player=game.get("body") as CharacterBody3D
 if not cam or not player:return 0
 var world:=cam.get_world_3d().direct_space_state;var rect:=cam.get_viewport().get_visible_rect()
 var ex:Array[RID]=[player.get_rid(),original.get_rid()]
 var hits:=0
 # Actual points on the curved painted front of the shell, transformed
 # by the paper hinge. Not an empty projected bounding-box fake.
 for local in [Vector3(-.035,.132,.063),Vector3(.035,.132,.063),Vector3(0.,.132,.072),Vector3(0.,.177,.065),Vector3(0.,.087,.069)]:
  var p:Vector3=neck.to_global(local)
  if cam.is_position_behind(p) or not rect.has_point(cam.unproject_position(p)):continue
  if neck.global_basis.z.dot((cam.global_position-p).normalized())<.12:continue
  if world.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position,p,1,ex)).is_empty():hits+=1
 return hits
func would_be_observed()->bool:
 if not is_instance_valid(figure) or not is_instance_valid(game):return true
 var cam=game.get("cam") as Camera3D;var player=game.get("body") as CharacterBody3D
 if not cam or not player:return true
 var origin:=original.global_position
 if player.global_position.distance_to(origin)<.80:return true
 var dims:=cam.get_viewport().get_visible_rect().size
 if dims.x<2 or dims.y<2:return true
 var world:=cam.get_world_3d().direct_space_state
 var ex:Array[RID]=[player.get_rid(),original.get_rid()]
 # Full body guard, shared bounding envelope for both poses. More conservative
 # than exact silhouette, avoids visible edge-pose pop or hand movement.
 for h in [.025,.40,.82,1.18,1.49]:
  for i in 9:
   var off:=Vector3.ZERO if i==8 else Vector3(cos(TAU*i/8.),0.,sin(TAU*i/8.))*RADIUS
   var at:=origin+Vector3(0.,h,0.)+off
   if cam.is_position_behind(at):continue
   var uv:=cam.unproject_position(at)/dims
   if uv.x<-.035 or uv.x>1.035 or uv.y<-.035 or uv.y>1.035:continue
   if world.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position,at,1,ex)).is_empty():return true
 return false
func proof()->Dictionary:return report.duplicate(true)
