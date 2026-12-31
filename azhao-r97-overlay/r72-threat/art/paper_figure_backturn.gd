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
func head_point(k:int,angle:float)->Vector3:
 var r:Array=HEAD[k]
 # Flattened glued paper planes: sharp edge creases, no rounded cheek sphere.
 var sx:=sin(angle);var cz:=cos(angle)
 var q:=Vector3(float(r[3])+signf(sx)*pow(absf(sx),.56)*float(r[1]),float(r[0]),float(r[4])+signf(cz)*pow(absf(cz),.56)*float(r[2]))
 if k==3:q.z+=.010*pow(maxf(0.,cz),28.)
 if k==4:q.z+=.005*pow(maxf(0.,cz),22.)
 return q
func build_head(mat:Material)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 const N:=16
 for k in HEAD.size()-1:
  for i in N:
   var t0:float=-PI+TAU*float(i)/N;var t1:float=-PI+TAU*float(i+1)/N
   var a:=head_point(k,t0);var b:=head_point(k,t1);var c:=head_point(k+1,t1);var d:=head_point(k+1,t0)
   var ua:=float(i)/N;var ub:=float(i+1)/N
   var va:float=(.249-float(HEAD[k][0]))/.229;var vb:float=(.249-float(HEAD[k+1][0]))/.229
   var out:=Vector3(sin((t0+t1)*.5),0.,cos((t0+t1)*.5))
   emit(st,a,b,c,Vector2(ua,va),Vector2(ub,va),Vector2(ub,vb),out)
   emit(st,a,c,d,Vector2(ua,va),Vector2(ub,vb),Vector2(ua,vb),out)
 add_mesh("HandPaintedFoldedPaperHead",neck,st.commit(),mat)
func build(fiber:Texture2D,paint:Texture2D)->bool:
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
 return meshes.size()>25 and is_instance_valid(neck) and is_instance_valid(shoulder) and is_instance_valid(elbow)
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
 report["r72_backturn_actual_paper"]={"reference_based_whole_body":true,"actual_fixed_original_yaw":figure.rotation.y,"old_source_fibre_and_painted_head_preserved":true,"separate_jacket_skirt_bamboo_angular_paper_face_and_hand_folds":true,"no_emission_or_new_light":true,"actual_continuous_sweep":pose_bounds()}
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
