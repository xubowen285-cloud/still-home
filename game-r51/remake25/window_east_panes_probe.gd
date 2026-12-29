extends RefCounted
## R25a single-factor native A/B. No material or exposure change.
## Exclude only the two actual transmitted east panes from their own glass. Keep every
## other lamp/camera original intersection semantics with all original geometry.
const RESERVED:=1<<17
var actual_report:Dictionary={}
var error_message:=""
func fail(message:String)->bool:
 error_message=message;push_error("R25a east window panes: "+message);return false
func apply(game:Node3D)->bool:
 if not actual_report.is_empty():return fail("already applied")
 var house:=game.get("house") as Node3D
 if not house:return fail("missing original house")
 var glass:=house.find_child("polySurface24_M_MainParts_0",true,false) as MeshInstance3D
 var north_pane:=game.get_node_or_null("R16_EastPane_0") as SpotLight3D
 var south_pane:=game.get_node_or_null("R16_EastPane_1") as SpotLight3D
 if not glass or not north_pane or not south_pane:return fail("need actual R25 east pane lights and original glass")
 var box:AABB=glass.global_transform*glass.get_aabb()
 if box.get_center().distance_to(Vector3(4.13924,1.70754,-0.25447))>.006:return fail("incorrect actual window")
 var old_layers:=glass.layers
 if old_layers<=0:return fail("actual glass has no initial geometry visibility layer")
 var geometry_count:=0
 for n in game.find_children("*","GeometryInstance3D",true,false):
  var geometry:=n as GeometryInstance3D
  geometry_count+=1
  if geometry.layers&RESERVED:return fail("reserved layer already in use: "+str(geometry.name))
 var lamps:Array=[];var cameras:Array=[]
 for node in game.find_children("*","Light3D",true,false):
  var lamp:=node as Light3D;var mask:=lamp.light_cull_mask
  var used:=bool(mask&old_layers)
  var after:=mask|RESERVED if used and lamp!=north_pane and lamp!=south_pane else mask&~RESERVED
  lamps.append([lamp,mask,after,used])
 for node in game.find_children("*","Camera3D",true,false):
  var view:=node as Camera3D;var mask:=view.cull_mask
  var used:=bool(mask&old_layers)
  var after:=mask|RESERVED if used else mask&~RESERVED
  cameras.append([view,mask,after,used])
 if lamps.is_empty() or cameras.is_empty() or not bool(north_pane.light_cull_mask&old_layers) or not bool(south_pane.light_cull_mask&old_layers):return fail("baseline selected light/camera not present")
 glass.layers=RESERVED
 var light_rows:Array=[];var view_rows:Array=[]
 for row in lamps:
  var lamp:Light3D=row[0];lamp.light_cull_mask=int(row[2])
  var actual:=bool(lamp.light_cull_mask&glass.layers)
  if actual!=(bool(row[3]) and lamp!=north_pane and lamp!=south_pane):return fail("lamp visibility mismatch: "+str(lamp.name))
  if (int(row[1])&~RESERVED)!=(lamp.light_cull_mask&~RESERVED):return fail("nonreserved lamp mask changed")
  light_rows.append({"name":str(lamp.name),"mask_before":row[1],"mask_after":lamp.light_cull_mask,"lit_before":row[3],"lit_after":actual})
 for row in cameras:
  var view:Camera3D=row[0];view.cull_mask=int(row[2])
  var actual:=bool(view.cull_mask&glass.layers)
  if actual!=bool(row[3]):return fail("camera visibility mismatch")
  if (int(row[1])&~RESERVED)!=(view.cull_mask&~RESERVED):return fail("nonreserved camera mask changed")
  view_rows.append({"name":str(view.name),"mask_before":row[1],"mask_after":view.cull_mask,"sees_before":row[3],"sees_after":actual})
 actual_report={"glass_name":str(glass.name),"geometry_before_layer":old_layers,"geometry_after_layer":glass.layers,"actual_geometry_count":geometry_count,"exclusive_reserved_layer":RESERVED,"all_light_masks":light_rows,"all_camera_masks":view_rows,"single_changed_intersection":"R16_EastPane_0 + R16_EastPane_1 -> actual east glass","no_material_change":true,"no_exposure_change":true}
 return true
