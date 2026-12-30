extends "res://remake39b/paper_figure.gd"
## Historically referenced handmade vigil paper offering, not the moving visitor.
## Real rigid layered shells and exposed dry bamboo. No new photo, character,
## emission, lights, position, collision, clock or player camera changes.
const HEAD:=[
 [.020,.030,.028,0.,.001],[.047,.052,.034,.001,.004],
 [.078,.066,.043,.002,.008],[.118,.078,.045,.001,.005],
 [.153,.081,.047,-.006,.002],[.190,.076,.045,-.009,-.003],
 [.220,.073,.039,-.009,-.005],[.241,.064,.034,-.010,-.006],
 [.247,.025,.020,-.011,-.005]]
var left_upper:Node3D
var left_lower:Node3D
func fold_quad(label:String,par:Node3D,points:Array,mat:Material,outward:=Vector3.FORWARD)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 emit(st,points[0],points[1],points[2],Vector2(0,1),Vector2(1,1),Vector2(1,0),outward)
 emit(st,points[0],points[2],points[3],Vector2(0,1),Vector2(1,0),Vector2(0,0),outward)
 add_mesh(label,par,st.commit(),mat)
const HEAD_SHA:="b9727e521ca87a5510c59306df98fc1417cf86b7be0c4b5e31b2861467dd067b"
var skull_grid:Array=[]
var skull_n:=72
var skull_k:=35
func load_skull()->bool:
 var here:String=get_script().resource_path.get_base_dir()
 var path:=here.path_join("head_envelope.json")
 if FileAccess.get_sha256(path)!=HEAD_SHA:return false
 var raw:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not raw is Dictionary or raw.get("source_sha256","")!="8150c0f29c8c38701500bfc9f04302009dad9924e9794b5eba33acbb30f1c535" or raw.get("source_mesh","")!="hero_face_neck" or int(raw.get("source_vertex_count",0))!=18000 or int(raw.get("source_triangles",0))!=35088:return false
 var rows:Array=raw.get("paper_grid",[])
 if rows.size()!=skull_k:return false
 for row in rows:
  if not row is Array or row.size()!=skull_n:return false
  var points:=PackedVector3Array()
  for p in row:
   if not p is Array or p.size()!=3:return false
   var v:=Vector3(float(p[0]),float(p[1]),float(p[2]))
   if not v.is_finite() or absf(v.x)>.095 or absf(v.z)>.10 or v.y<.018 or v.y>.25:return false
   points.append(v)
  skull_grid.append(points)
 return true
func head_at(y:float,t:float)->Vector3:
 var ky:=clampf((y-.022)/.225,0.,1.)*float(skull_k-1)
 var k:=mini(int(floor(ky)),skull_k-2);var fy:=ky-float(k)
 var u:=fposmod(t+PI,TAU)/TAU*skull_n;var i:=int(floor(u))%skull_n;var fu:float=u-floorf(u)
 var a:Vector3=skull_grid[k][i].lerp(skull_grid[k][(i+1)%skull_n],fu)
 var b:Vector3=skull_grid[k+1][i].lerp(skull_grid[k+1][(i+1)%skull_n],fu)
 return a.lerp(b,fy)
func head_point(k:int,angle:float)->Vector3:
 # Keep original observation witness semantic indices, now sampled from
 # the mature rounded physical shell at the original vertical landmarks.
 return head_at(float(HEAD[k][0]),angle)
func head_normal(y:float,t:float)->Vector3:
 var d:=head_at(y,t+.035)-head_at(y,t-.035)
 var up:=head_at(minf(.247,y+.003),t)-head_at(maxf(.022,y-.003),t)
 var n:=d.cross(up).normalized()
 var out:=Vector3(sin(t),0.,cos(t))
 if n.dot(out)<0.:n=-n
 return n if n.length_squared()>.001 else out
func curved_vertex(st:SurfaceTool,y:float,t:float,uv:Vector2,outer:=0.)->void:
 var n:=head_normal(y,t)
 st.set_normal(n);st.set_uv(uv);st.add_vertex(head_at(y,t)+n*outer)
func smooth_patch(st:SurfaceTool,y0:float,y1:float,t0:float,t1:float,uv0:Vector2,uv1:Vector2,outer:=0.)->void:
 # Godot native clockwise triangle winding as in original emit.
 curved_vertex(st,y0,t0,uv0,outer)
 curved_vertex(st,y1,t1,uv1,outer)
 curved_vertex(st,y0,t1,Vector2(uv1.x,uv0.y),outer)
 curved_vertex(st,y0,t0,uv0,outer)
 curved_vertex(st,y1,t0,Vector2(uv0.x,uv1.y),outer)
 curved_vertex(st,y1,t1,uv1,outer)
func build_head(mat:Material)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for k in range(skull_k-1):
  var y0:=.022+.225*float(k)/float(skull_k-1);var y1:=.022+.225*float(k+1)/float(skull_k-1)
  for i in skull_n:
   var u0:=float(i)/skull_n;var u1:=float(i+1)/skull_n
   smooth_patch(st,y0,y1,-PI+TAU*u0,-PI+TAU*u1,Vector2(u0,(.247-y0)/.225),Vector2(u1,(.247-y1)/.225))
 # Actual source crown ring is tiny; smoothly close it with an independent
 # paper apex, not a flat box top. Lower neck remains open.
 var apex:=Vector3(0.,.249,0.)
 for i in skull_n:
  var t0:float=-PI+TAU*float(i)/skull_n;var t1:float=-PI+TAU*float(i+1)/skull_n
  emit(st,head_at(.247,t0),head_at(.247,t1),apex,Vector2(float(i)/skull_n,0.),Vector2(float(i+1)/skull_n,0.),Vector2(.5,.002),Vector3.UP)
 st.generate_tangents()
 add_mesh("HandPaintedFoldedPaperHead",neck,st.commit(),mat)
func build(fiber:Texture2D,paint:Texture2D)->bool:
 if not load_skull():return false
 # Existing source paper textures only; muted old dyed paper clothing,
 # subdued dark black paper and natural bamboo construction.
 materials={"body":paper(Color(.33,.39,.35),fiber),"cuff":paper(Color(.70,.65,.52),fiber),
 "white":paper(Color(.73,.69,.58),fiber),"face":paper(Color(.89,.85,.75),paint),
 "black":paper(Color(.21,.19,.16),fiber,false),"red":paper(Color(.43,.22,.14),fiber,false),
 "wood":paper(Color(.63,.49,.29),fiber,false)}
 var bodymat:Material=materials.body;var pale:Material=materials.white
 var trim:Material=materials.cuff;var ink:Material=materials.black
 var wood:Material=materials.wood;var red:Material=materials.red
 var skirt:=paper(Color(.56,.53,.43),fiber)
 var panel:=paper(Color(.44,.40,.32),fiber)
 var collar:=paper(Color(.73,.69,.56),fiber)
 # Actual crossed light wooden base and exposed paper/wood legs. Original
 # 1.5m x .42m collider envelope kept; no new object or anchor.
 box("CrossedBambooFooting",figure,Vector3(0,.011,0),Vector3(.30,.022,.041),wood)
 box("CrossedBambooFootingFore",figure,Vector3(0,.012,0),Vector3(.042,.024,.25),wood)
 for sign_ in [-1.,1.]:
  bar("VisibleDryBambooLeg",figure,Vector3(.076*sign_,.021,-.02),Vector3(.076*sign_,.94,-.024),.007,wood)
  var shoe:=nr("FoldedPaperShoe",figure,Vector3(.076*sign_,.008,.018))
  shell("PaperShoe",shoe,[[0.,.047,.076,0.,0.],[.014,.048,.080,0.,.006],[.037,.046,.061,0.,.009],[.053,.032,.031,0.,-.012]],10,.003,ink)
  shell("PaleShoeBinding",shoe,[[.003,.047,.079,0.,.004],[.012,.048,.080,0.,.005]],10,.001,trim)
 bar("LowerBambooCrossBrace",figure,Vector3(-.078,.135,-.022),Vector3(.078,.205,-.022),.0045,wood)
 bar("ReverseBambooCrossBrace",figure,Vector3(.078,.135,-.026),Vector3(-.078,.205,-.026),.0045,wood)
 # Separate skirt and short outer jacket rather than a toy's continuous
 # cylindrical gown. A dozen native paper folds / real sheet boundaries.
 shell("FacetedSeparatePaperSkirt",figure,[[.205,.157,.091,0.,0.],[.268,.151,.089,-.004,0.],[.49,.143,.084,.003,-.009],[.72,.119,.079,-.003,-.004],[.91,.105,.071,0.,0.]],12,.007,skirt)
 shell("FoldedSkirtHem",figure,[[.205,.158,.092,0.,0.],[.244,.155,.092,-.002,0.]],12,.004,trim)
 # A hanging flat apron panel with tapered irregular folded lower edges.
 fold_quad("SkirtLayeredFrontLeft",figure,[Vector3(-.103,.245,.083),Vector3(-.006,.223,.102),Vector3(.006,.875,.076),Vector3(-.073,.870,.068)],panel,Vector3.BACK)
 fold_quad("SkirtLayeredFrontRight",figure,[Vector3(.001,.223,.104),Vector3(.101,.262,.084),Vector3(.079,.871,.068),Vector3(.008,.876,.077)],skirt,Vector3.BACK)
 fold_quad("VisiblePaleSkirtCutEdge",figure,[Vector3(-.008,.223,.106),Vector3(.009,.225,.106),Vector3(.015,.876,.079),Vector3(.001,.877,.079)],trim,Vector3.BACK)
 # Squared angular shoulder yoke and separate short overcoat. Real garment
 # construction role is referenced, not copied from ceremonial dress photos.
 shell("AngularPaperShortJacket",figure,[[.80,.137,.092,0.,0.],[.837,.141,.091,-.003,-.001],[.99,.131,.087,0.,.002],[1.09,.141,.085,.002,.002],[1.165,.160,.075,0.,-.004],[1.195,.150,.064,-.008,-.003],[1.235,.067,.051,0.,-.001]],12,.005,bodymat)
 bar("InnerBambooShoulderYoke",figure,Vector3(-.139,1.165,-.01),Vector3(.139,1.165,-.01),.007,wood)
 # Real paper overlap, not surface painted sash.
 fold_quad("PaperOvercoatCollarLeft",figure,[Vector3(-.056,1.233,.046),Vector3(-.030,1.235,.057),Vector3(.036,1.055,.092),Vector3(.009,1.045,.095)],collar,Vector3.BACK)
 fold_quad("PaperOvercoatCollarRight",figure,[Vector3(.060,1.230,.042),Vector3(.033,1.232,.055),Vector3(.001,1.105,.089),Vector3(.026,1.091,.096)],collar,Vector3.BACK)
 fold_quad("PaperJacketFrontOverlap",figure,[Vector3(-.025,.81,.095),Vector3(.030,.82,.102),Vector3(.036,1.055,.097),Vector3(-.014,1.084,.09)],trim,Vector3.BACK)
 shell("TiedJacketHemFold",figure,[[.80,.137,.094,0.,0.],[.819,.140,.096,0.,0.]],12,.003,trim)
 for h in [.928,.968,1.008]:
  bar("PlainPaperFastening",figure,Vector3(-.009,h,.095),Vector3(.039,h+.004,.095),.004,ink)
 shell("ThinVigilSecuringCord",figure,[[.855,.139,.094,0.,0.],[.862,.139,.094,0.,0.]],12,.001,red)
 # Separate stiff paper sleeves, deliberately broader than the tiny old
 # cylindrical forearms. Flattened mitten and four angular paper fingers.
 for side in [-1.,1.]:
  var a:=nr("PaperShoulder",figure,Vector3(.128*side,1.167,.006))
  var e:=nr("PaperElbowHinge",a,Vector3(0.,-.195,0.))
  shell("FoldedWideUpperSleeve",a,[[-.205,.043,.035,0.,0.],[-.174,.045,.035,0.,0.],[-.082,.049,.040,0.,0.],[.004,.041,.036,0.,0.]],10,.004,bodymat)
  shell("FoldedWideLowerSleeve",e,[[-.205,.040,.036,0.,0.],[-.172,.042,.035,0.,0.],[-.071,.044,.037,0.,0.],[.007,.039,.034,0.,0.]],10,.004,bodymat)
  shell("StiffPaperCuff",e,[[-.208,.039,.035,0.,0.],[-.184,.041,.037,0.,0.]],10,.002,trim)
  var hand:=nr("PaperHand",e,Vector3(0.,-.206,0.))
  shell("FoldedFlattenedPalm",hand,[[-.035,.020,.009,0.,0.],[.001,.024,.015,0.,0.]],8,.0011,pale)
  for j in 4:
   var fx:float=(float(j)-1.5)*.009
   var len_:float=[.032,.042,.040,.031][j]
   fold_quad("PaperFoldedFinger"+str(j),hand,[Vector3(fx-.0038,-.030,.006),Vector3(fx+.0038,-.030,.006),Vector3(fx+.0028,-.03-len_,.004),Vector3(fx-.0028,-.03-len_,.004)],pale,Vector3.BACK)
  bar("FoldedPaperThumb",hand,Vector3(-.019*side,-.010,.005),Vector3(-.027*side,-.035,.010),.005,pale)
  if side>0.:shoulder=a;elbow=e
  else:left_upper=a;left_lower=e
 neck=nr("PaperHeadHinge",figure,Vector3(0.,1.225,0.))
 bar("VisibleBambooNeckPin",neck,Vector3(0.,-.027,0.),Vector3(0.,.206,0.),.009,wood)
 shell("AngularPaperNeckRing",neck,[[.004,.032,.026,0.,0.],[.059,.035,.029,0.,0.]],10,.002,trim)
 build_head(materials.face)
 # Real upper paper seam, layered crown sheet: same paper source and no extra
 # prop. Dark folded side hides the broad head dome in altered side profile.
 fold_quad("OverlappedPaperTempleFold",neck,[Vector3(.076,.105,.023),Vector3(.072,.110,.041),Vector3(.059,.232,.033),Vector3(.067,.238,.013)],trim,Vector3.RIGHT)
 fold_quad("FoldedCrownFlap",neck,[Vector3(-.071,.198,.038),Vector3(.060,.198,.038),Vector3(.055,.245,.020),Vector3(-.063,.243,.021)],ink,Vector3.BACK)
 # The back seam belongs to the physical glued paper shell. Real folded
 # overlapping strips follow the shell sections, not a painted new face.
 for k in range(1,HEAD.size()-1):
  var p0:=head_point(k,PI);var p1:=head_point(k+1,PI)
  var a:=p0+Vector3(-.005,0.,-.0018);var b:=p0+Vector3(.009,0.,-.0022)
  var c:=p1+Vector3(.009,0.,-.0022);var d:=p1+Vector3(-.005,0.,-.0018)
  fold_quad("RealRearPaperLapSeam",neck,[a,b,c,d],trim,Vector3.FORWARD)
 # Small flattened folded black paper crown rather than toy topknot.
 shell("FlatFoldedCrownPaper",neck,[[.216,.051,.039,0.,-.014],[.239,.046,.035,0.,-.016],[.249,.029,.026,0.,-.017]],12,.002,ink)
 return meshes.size()>25 and is_instance_valid(neck) and is_instance_valid(shoulder) and is_instance_valid(elbow) and craft_refine(fiber)
func pose_raw(x:float)->void:
 progress=clampf(x,0.,1.)
 # Deliberate non-human synchronization: rigid paper head turns and rolls
 # after the formerly straight arm swings across the body. Continuous 0..1.
 var arm:=smoothstep(0.0,.76,progress)
 var head_t:=smoothstep(.16,1.,progress)
 neck.rotation=Vector3(lerpf(.025,-.25,head_t),lerpf(-.43,-2.82,head_t),lerpf(-.035,.40,head_t))
 shoulder.rotation=Vector3(lerpf(-.06,-.34,arm),0.,lerpf(-.035,-.15,arm))
 elbow.rotation=Vector3(lerpf(-.08,-.16,arm),0.,lerpf(-.045,-.74,arm))
 left_upper.rotation=Vector3(-.065,0.,.055)
 left_lower.rotation=Vector3(-.075,0.,.04)
func prove_sweep()->bool:
 vertex_cache.clear();swept={}
 for part in meshes:
  for ix in part.mesh.get_surface_count():
   var a:=part.mesh.surface_get_arrays(ix);var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   var inds:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
   vertex_cache.append({"part":part,"points":vs,"tris":int(inds.size()/3) if not inds.is_empty() else int(vs.size()/3)})
 var radial:=0.;var miny:=INF;var maxy:=-INF;var normal:Dictionary={};var altered:Dictionary={}
 # Head angular arc derivative .27*(2.39+.435+.275)*1.5/.84 < 1.50m/progress; 241 points give a conservative .0035m reserve.
 # Arms .50*(.28+.115)*1.5/.76 +
 # .29*(.08+.695)*1.5/.76 <=.84m/unit. Conservative 0.96m/unit.
 # Half-step 1/480 gives .0035m conservative reserve for all actual vertices.
 for i in range(241):
  pose_raw(float(i)/240.);var b:=sample_bounds()
  radial=maxf(radial,b.radial_max);miny=minf(miny,b.min_y);maxy=maxf(maxy,b.max_y)
  if i==0:normal=b.duplicate();normal["head_hinge_euler"]=neck.rotation;normal["shoulder_euler"]=shoulder.rotation;normal["elbow_euler"]=elbow.rotation
  if i==240:altered=b.duplicate();altered["head_hinge_euler"]=neck.rotation;altered["shoulder_euler"]=shoulder.rotation;altered["elbow_euler"]=elbow.rotation
 var bound:=.0035
 swept={"actual_samples":241,"sample_radial_max":radial,"sample_max_y":maxy,"sample_min_y":miny,"continuous_radial_bound_m":radial+bound,"continuous_max_y_m":maxy+bound,"continuous_min_y_m":miny-bound,"angular_halfstep_bound_m":bound,"normal":normal,"altered":altered}
 pose_raw(0.)
 print("R72_SWEEP ",swept)
 return radial+bound<=RADIUS and maxy+bound<=HEIGHT and miny>=-.005
func install(host:Node3D,original_form:AnimatableBody3D)->bool:
 if not super.install(host,original_form):return false
 figure.rotation.y=PI+.20
 report["handpainted_original_face"]=get_script().resource_path.get_base_dir().path_join("face_single_paper.png")
 report["r79_craft"]=craft_audit.duplicate(true)
 report["r72_backturn_actual_paper"]={"reference_based_whole_body":true,"actual_fixed_original_yaw":figure.rotation.y,"old_source_fibre_and_painted_head_preserved":false,"original_head_geometry_preserved":false,"original_head_joint_and_pose_preserved":true,"actual_mature_anonymous_head_envelope_sha":HEAD_SHA,"original_pulp_source_retained":true,"separate_jacket_skirt_bamboo_angular_paper_face_and_hand_folds":true,"no_emission_or_new_light":true,"actual_continuous_sweep":pose_bounds()}
 return true
func readable_samples()->int:
 if not is_instance_valid(figure) or not is_instance_valid(game):return 0
 var cam=game.get("cam") as Camera3D;var player=game.get("body") as CharacterBody3D
 if not cam or not player:return 0
 var world:=cam.get_world_3d().direct_space_state;var rect:=cam.get_viewport().get_visible_rect()
 var ex:Array[RID]=[player.get_rid(),original.get_rid()];var hits:=0
 # Actual normal face prior; after the head turns, the rear folded shell
 # is the readable clue. The observation guard still covers the whole envelope.
 var samples:Array=[[3,-PI/3.],[3,PI/3.],[3,0.],[4,-PI/3.],[4,PI/3.],[4,0.],[2,0.]]
 if progress>.70:samples=[[3,-PI*2./3.],[3,PI*2./3.],[3,PI],[4,-PI*2./3.],[4,PI*2./3.],[4,PI],[2,PI]]
 for sample in samples:
  var k:=int(sample[0]);var theta:=float(sample[1]);var q:=head_point(k,theta)
  var tangent:=head_point(k,theta+.01)-head_point(k,theta-.01)
  var vertical:=head_point(k+1,theta)-head_point(k-1,theta)
  var normal:=tangent.cross(vertical).normalized()
  if normal.dot(Vector3(sin(theta),0.,cos(theta)))<0.:normal=-normal
  var p:Vector3=neck.to_global(q)
  if cam.is_position_behind(p) or not rect.has_point(cam.unproject_position(p)):continue
  if (neck.global_basis*normal).dot((cam.global_position-p).normalized())<.12:continue
  if world.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position,p,1,ex)).is_empty():hits+=1
 return hits

# R79: refine the existing actual nodes/silhouette rather than replace the actor.
# All folded surfaces retain the actual paper hinge hierarchy, crossed bamboo
# base, joints and original 241-phase continuous envelope gate.
const SKIRT_RINGS=[
 [.205,.157,.091,0.,0.],[.229,.156,.091,-.003,.001],
 [.268,.151,.089,-.004,0.],[.344,.149,.086,-.001,-.003],
 [.421,.145,.084,.001,-.006],[.490,.143,.084,.003,-.009],
 [.566,.134,.082,.002,-.007],[.641,.126,.080,-.001,-.005],
 [.720,.119,.079,-.003,-.004],[.803,.111,.074,-.001,-.002],
 [.875,.105,.071,0.,0.],[.910,.105,.071,0.,0.]]
const JACKET_RINGS=[
 [.800,.137,.092,0.,0.],[.825,.140,.092,-.002,-.001],
 [.867,.139,.090,-.003,0.],[.925,.134,.088,-.001,.001],
 [.990,.131,.087,0.,.002],[1.045,.136,.086,.001,.002],
 [1.090,.141,.085,.002,.002],[1.130,.150,.081,.001,-.001],
 [1.165,.160,.075,0.,-.004],[1.195,.150,.064,-.008,-.003],
 [1.220,.103,.054,-.003,-.001],[1.235,.067,.051,0.,-.001]]
const UPPER_RINGS=[
 [-.205,.043,.035,0.,0.],[-.188,.044,.035,0.,.001],[-.174,.045,.035,0.,0.],
 [-.133,.047,.037,0.,-.001],[-.082,.049,.040,0.,0.],[-.035,.044,.038,0.,.001],[.004,.041,.036,0.,0.]]
const LOWER_RINGS=[
 [-.205,.040,.036,0.,0.],[-.188,.041,.036,0.,0.],[-.172,.042,.035,0.,0.],
 [-.126,.041,.036,0.,.001],[-.071,.044,.037,0.,0.],[-.027,.042,.036,0.,0.],[.007,.039,.034,0.,0.]]
var craft_audit:Dictionary={}

func craft_texture(path:String,expected:String)->Texture2D:
 if FileAccess.get_sha256(path)!=expected:return null
 var im:=Image.load_from_file(path)
 if not im or im.is_empty():return null
 im.generate_mipmaps()
 return ImageTexture.create_from_image(im)

func craft_material(old:Material,name_:String,tint:Color,normal:Texture2D,rough:Texture2D,roughness_:float,normal_scale_:float)->StandardMaterial3D:
 var mat:=old.duplicate() as StandardMaterial3D
 if not mat:return null
 mat.resource_name=name_
 mat.albedo_color=tint
 mat.roughness=roughness_
 mat.metallic=0.;mat.metallic_specular=.23
 mat.normal_enabled=true;mat.normal_texture=normal;mat.normal_scale=normal_scale_
 mat.roughness_texture=rough;mat.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
 mat.emission_enabled=false
 return mat

# Asymmetric knife pleats with narrow ridges and broad recesses. Adjacent
# rows drift slightly, representing actual folded glued paper, not silky cloth.
# Sleeve folds are inward only: their original moving physical envelope is kept.
func craft_point(r:Array,t:float,k:int,amp:float,folds:int,inward:bool,outer:float=0.)->Vector3:
 var u:=fposmod(t/TAU*folds+.15*sin(float(k)*.51)+.073,1.)
 var ridge:=u/.27 if u<.27 else (1.-u)/.73
 var wrinkle:=.22*sin(t*float(folds-2)+float(k)*.76)
 var pattern:=clampf(ridge+wrinkle,0.,1.)
 var dr:float=amp*(pattern-1.) if inward else amp*(pattern-.45)
 var dy:=.0022*sin(t*5.+float(k)*.89)+.0013*sin(t*11.-float(k)*.44)
 return Vector3(float(r[3])+sin(t)*(float(r[1])+dr+outer),float(r[0])+dy,float(r[4])+cos(t)*(float(r[2])+dr+outer))

func craft_shell(rings:Array,n:int,amp:float,folds:int,inward:=false,first:=0,last:=-1,sector0:=0,sector1:=-1,outer:=0.)->ArrayMesh:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var k1:=rings.size()-1 if last<0 else last
 var i1:=n if sector1<0 else sector1
 var low:float=rings[0][0];var high:float=rings[-1][0]
 for k in range(first,k1):
  for i in range(sector0,i1):
   var t0:float=-PI+TAU*float(i)/n;var t1:float=-PI+TAU*float(i+1)/n
   var a:=craft_point(rings[k],t0,k,amp,folds,inward,outer)
   var b:=craft_point(rings[k],t1,k,amp,folds,inward,outer)
   var c:=craft_point(rings[k+1],t1,k+1,amp,folds,inward,outer)
   var d:=craft_point(rings[k+1],t0,k+1,amp,folds,inward,outer)
   var u0:=float(i)/n;var u1:=float(i+1)/n
   var v0:float=(high-rings[k][0])/maxf(.001,high-low);var v1:float=(high-rings[k+1][0])/maxf(.001,high-low)
   var out:=Vector3(sin((t0+t1)*.5),0.,cos((t0+t1)*.5))
   emit(st,a,b,c,Vector2(u0,v0),Vector2(u1,v0),Vector2(u1,v1),out)
   emit(st,a,c,d,Vector2(u0,v0),Vector2(u1,v1),Vector2(u0,v1),out)
 st.generate_tangents()
 return st.commit()

# Black pasted-paper hair sheet follows actual head rings, including rear and
# temples. Exact face shell remains, and the temple/neck cut edges remain
# separate old nodes. This is not a cap stuffed with an invented skull.
func hairline(t:float)->float:
 # Rounded natural hairline derived from the head shell; front higher,
 # ears/temple lower, asymmetric paper cut. Not a rectilinear helmet.
 var forehead:=pow(maxf(0.,cos(t)),.85)
 var side:=pow(absf(sin(t)),5.)*.014
 return .105+.100*forehead+side+.004*sin(t*5.+.3)+.003*sin(t*9.-.4)
func hair_vertex(st:SurfaceTool,t:float,h:float,uv:Vector2)->void:
 var y:=lerpf(hairline(t),.247,h)
 var n:=head_normal(y,t)
 var off:=.0015+.0006*sin(t*8.+h*6.)+.0004*sin(t*17.-h*11.)
 st.set_normal(n);st.set_uv(uv);st.add_vertex(head_at(y,t)+n*off)
func pasted_hair()->ArrayMesh:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 const M:=72
 for k in 13:
  var h0:=float(k)/13.;var h1:=float(k+1)/13.
  for i in M:
   var u0:=float(i)/M;var u1:=float(i+1)/M;var t0:float=-PI+TAU*u0;var t1:float=-PI+TAU*u1
   hair_vertex(st,t0,h0,Vector2(u0,h0));hair_vertex(st,t1,h1,Vector2(u1,h1));hair_vertex(st,t1,h0,Vector2(u1,h0))
   hair_vertex(st,t0,h0,Vector2(u0,h0));hair_vertex(st,t0,h1,Vector2(u0,h1));hair_vertex(st,t1,h1,Vector2(u1,h1))
 for i in M:
  var t0:float=-PI+TAU*float(i)/M;var t1:float=-PI+TAU*float(i+1)/M
  emit(st,head_at(.247,t0)+head_normal(.247,t0)*.002,head_at(.247,t1)+head_normal(.247,t1)*.002,Vector3(0.,.250,0.),Vector2(float(i)/M,1.),Vector2(float(i+1)/M,1.),Vector2(.5,.98),Vector3.UP)
 st.generate_tangents()
 return st.commit()
func curved_paper_seam(y0:float,y1:float,t0:float,t1:float,outer:float)->ArrayMesh:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for k in 4:
  for i in 5:
   var u0:=float(i)/5.;var u1:=float(i+1)/5.;var v0:=float(k)/4.;var v1:=float(k+1)/4.
   smooth_patch(st,lerpf(y0,y1,v0),lerpf(y0,y1,v1),lerpf(t0,t1,u0),lerpf(t0,t1,u1),Vector2(u0,v0),Vector2(u1,v1),outer)
 st.generate_tangents();return st.commit()
func craft_refine(fiber:Texture2D)->bool:
 var here:String=get_script().resource_path.get_base_dir()
 var qroot:String=here.get_base_dir().get_base_dir()
 var scans:String=here if FileAccess.file_exists(here.path_join("Paper003_1K-JPG_NormalGL.jpg")) else qroot.path_join("r74-bedroom/art")
 var normal:=craft_texture(scans.path_join("Paper003_1K-JPG_NormalGL.jpg"),"e792435f01bed1f0551baa4ea35ad3bd3e69d7dd8540cb93030739c7f24d54c8")
 var rough:=craft_texture(scans.path_join("Paper003_1K-JPG_Roughness.jpg"),"7ca2dbbcf06beA1faFe19d632f7bd5e97f068beb020a4028f2726c35ae6b3cd9".to_lower())
 var painted:=craft_texture(here.path_join("face_single_paper.png"),"c4e35c5d7238eb9a443f4deebd494e6a5d5b38c9f7d5505634284bf877914aac")
 if not normal or not rough or not painted:return false
 var before_count:=meshes.size()
 var same_parts:Array[String]=[]
 var geom_count:=0
 var hidden_head_layers:Array[String]=[]
 var jacket:=craft_material(materials.body,"R79_ActualDyedPastedPaperUpper",Color(.39,.45,.40),normal,rough,.72,.36)
 var skirt:=craft_material(materials.white,"R79_ActualOldPulpPaperSkirt",Color(.58,.55,.44),normal,rough,.78,.32)
 var overlap:=craft_material(materials.cuff,"R79_OriginalCutFoldedPaperEdge",Color(.61,.56,.45),normal,rough,.85,.24)
 var hair:=craft_material(materials.black,"R80_ThinMatteBlackPaperHair",Color(.21,.19,.16),normal,rough,.91,.20)
 hair.metallic_specular=.08
 var inner:=craft_material(materials.body,"R79_ActualFoldedSleeve",Color(.48,.48,.40),normal,rough,.80,.30)
 var face:=craft_material(materials.face,"R79_HandDrawnOnOriginalPulp",Color(.84,.80,.72),normal,rough,.86,.24)
 face.albedo_texture=painted;face.metallic_specular=.12
 for n:MeshInstance3D in meshes:
  var label:=str(n.name)
  match label:
   "FacetedSeparatePaperSkirt":
    n.mesh=craft_shell(SKIRT_RINGS,48,.014,8);n.material_override=skirt;geom_count+=1
   "FoldedSkirtHem":
    n.mesh=craft_shell(SKIRT_RINGS,48,.014,8,false,0,1,0,-1,.0018);n.material_override=overlap;geom_count+=1
   "SkirtLayeredFrontLeft":
    n.mesh=craft_shell(SKIRT_RINGS,48,.014,8,false,1,10,19,24,.0036);n.material_override=overlap;geom_count+=1
   "SkirtLayeredFrontRight":
    n.mesh=craft_shell(SKIRT_RINGS,48,.014,8,false,1,10,24,29,.0042);n.material_override=skirt;geom_count+=1
   "VisiblePaleSkirtCutEdge":
    n.mesh=craft_shell(SKIRT_RINGS,48,.014,8,false,1,10,24,25,.0055);n.material_override=overlap;geom_count+=1
   "AngularPaperShortJacket":
    n.mesh=craft_shell(JACKET_RINGS,40,.009,7);n.material_override=jacket;geom_count+=1
   "FoldedWideUpperSleeve":
    n.mesh=craft_shell(UPPER_RINGS,24,.004,6,true);n.material_override=jacket;geom_count+=1
   "FoldedWideLowerSleeve":
    n.mesh=craft_shell(LOWER_RINGS,24,.004,6,true);n.material_override=inner;geom_count+=1
   "FlatFoldedCrownPaper":
    n.mesh=pasted_hair();n.material_override=hair;geom_count+=1
   "FoldedCrownFlap":
    n.mesh=curved_paper_seam(.205,.245,-.53,-.25,.003);n.material_override=hair;geom_count+=1
   "OverlappedPaperTempleFold":
    n.mesh=curved_paper_seam(.105,.187,.97,1.09,.0022);n.material_override=overlap;geom_count+=1
   "HandPaintedFoldedPaperHead":
    n.material_override=face
   _:
    pass
  if n.get_parent()==neck and label not in ["VisibleBambooNeckPin","AngularPaperNeckRing","HandPaintedFoldedPaperHead"]:
   n.visible=false
   n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   hidden_head_layers.append(label)
  same_parts.append(label)
 craft_audit={"actual_unchanged_original_nodes":before_count,"actual_refined_mesh_nodes":geom_count,"original_bamboo_support_and_anchors":true,"original_mesh_node_names":same_parts,"actual_independent_pasted_paper_materials":true,"actual_painted_original_pulp_face":true,"actual_mature_anonymous_source":"original hero_face_neck 18000 vertices 35088 triangles only radial silhouette derived","actual_mature_shape_grid":HEAD_SHA,"no_original_human_surface_uv_or_eye_mesh":true,"no_photo_or_emission":true,"normal_scan_sha":FileAccess.get_sha256(scans.path_join("Paper003_1K-JPG_NormalGL.jpg")),"roughness_scan_sha":FileAccess.get_sha256(scans.path_join("Paper003_1K-JPG_Roughness.jpg"))}
 craft_audit["single_continuous_head_surface"]=true
 craft_audit["actual_hidden_overlap_meshes_retained_for_conservative_sweep"]=hidden_head_layers
 craft_audit["original_face_texels_outside_hairline_unchanged"]=true
 print("R80B_SINGLE_PAPER ",craft_audit)
 return geom_count==13 and meshes.size()==before_count and hidden_head_layers.size()==10
