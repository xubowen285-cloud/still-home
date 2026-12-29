extends "res://remake39b/paper_figure.gd"
## Bounded material/real overlapping paper-sheet correction after actual
## near-black R39b GPU failure. No new light, texture, body collider or pose.
const ROBE_SECTIONS:=[
 [.17,.155,.094,0.,0.],[.20,.158,.096,-.004,0.],[.34,.149,.093,.003,-.008],
 [.54,.139,.094,-.005,.002],[.73,.133,.091,.004,-.006],[.88,.121,.084,-.002,0.],
 [1.00,.126,.082,0.,0.],[1.10,.143,.079,.002,.005],[1.18,.151,.070,0.,-.006],[1.24,.082,.058,0.,-.002]]
func raised_point(k:int,angle:float,lift:float)->Vector3:
 return section(ROBE_SECTIONS[k],angle,k,.0044)+Vector3(sin(angle),0.,cos(angle))*lift
func layered_sheet(name:String,lower:int,upper:int,left:Array,right:Array,lift:float,mat:Material)->void:
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 # Each added face follows the original exact robe ring coordinates.
 # 4mm lift is a real overlapping thin-paper sheet, not a surface decal.
 for k in range(lower,upper):
  var r:=k-lower
  for s in range(6):
   var t:=float(s)/6.;var u:=float(s+1)/6.
   var t0:=lerpf(left[r],right[r],t);var t1:=lerpf(left[r],right[r],u)
   var v0:=lerpf(left[r+1],right[r+1],t);var v1:=lerpf(left[r+1],right[r+1],u)
   var a:=raised_point(k,t0,lift);var b:=raised_point(k,t1,lift)
   var c:=raised_point(k+1,v1,lift);var d:=raised_point(k+1,v0,lift)
   var h0:float=(ROBE_SECTIONS[k][0]-.17)/1.07;var h1:float=(ROBE_SECTIONS[k+1][0]-.17)/1.07
   var dir:=Vector3(sin((t0+t1+v0+v1)*.25),0.,cos((t0+t1+v0+v1)*.25))
   emit(st,a,b,c,Vector2(t,h0),Vector2(u,h0),Vector2(u,h1),dir)
   emit(st,a,c,d,Vector2(t,h0),Vector2(u,h1),Vector2(t,h1),dir)
 add_mesh(name,figure,st.commit(),mat)
func build(fiber:Texture2D,paint:Texture2D)->bool:
 if not super.build(fiber,paint):return false
 # Gray pale-green dyed funeral paper (not fabric black); trim original
 # pulp warm bone-white. Source texture unchanged and not emitting.
 var body:StandardMaterial3D=materials.body;body.albedo_color=Color(.64,.69,.62)
 var trim:StandardMaterial3D=materials.cuff;trim.albedo_color=Color(.82,.79,.68)
 var face:StandardMaterial3D=materials.face;face.albedo_color=Color(.96,.94,.88)
 var bamboo:StandardMaterial3D=materials.wood;bamboo.albedo_color=Color(.76,.61,.40)
 var red:StandardMaterial3D=materials.red;red.albedo_color=Color(.57,.25,.17)
 var shoe:=paper(Color(.36,.31,.23),fiber,false)
 for piece in meshes:
  if piece.name=="R39c_Token":continue
  if str(piece.name).begins_with("PaperShoe"):piece.material_override=shoe
 var overlap:=paper(Color(.78,.78,.66),fiber)
 var edge:=paper(Color(.89,.84,.70),fiber)
 var under:=paper(Color(.54,.61,.54),fiber)
 # Folded central robe front labels and lapel sheets use real tapered width
 # appropriate to a hand-wrapped paper former. Slightly wandering seam
 # edges establish construction without random pasted-on decorations.
 layered_sheet("PaperJacketLeftOverlap",5,9,[-.60,-.55,-.54,-.43,-.35],[-.08,-.04,.03,.20,.55],.004,overlap)
 layered_sheet("PaperJacketRightInset",5,9,[.07,.10,.12,.28,.49],[.54,.56,.52,.48,.58],.0025,under)
 layered_sheet("FoldedLowerPaperFront",0,5,[-.55,-.52,-.57,-.54,-.53,-.52],[.18,.16,.14,.16,.12,.16],.004,overlap)
 layered_sheet("PaperOverlapPaleCutEdge",0,5,[.16,.14,.12,.14,.10,.14],[.23,.21,.19,.21,.17,.21],.006,edge)
 layered_sheet("PaperChestFoldCutEdge",5,9,[-.11,-.07,0.,.17,.52],[-.03,.01,.08,.25,.60],.006,edge)
 return true
func install(host:Node3D,original_form:AnimatableBody3D)->bool:
 if not super.install(host,original_form):return false
 # Fixed orientation toward the physical room and real new lamp position,
 # preserving unchanged hinge deltas, old collision and radial envelope.
 figure.rotation.y=PI+.20
 report["r39c_paper"]={"fixed_root_facing_yaw":figure.rotation.y,"real_layered_bonded_paper_sheets":5,"old_pulp_and_face_textures_unchanged":true,"no_added_light_or_emission":true,"source_body_color_old":Color(.30,.37,.40),"source_body_color_new":Color(.64,.69,.62),"actual_sweep":pose_bounds()}
 return true
