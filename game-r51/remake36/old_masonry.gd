extends RefCounted
## Refinish the real lower course of existing physical courtyard masonry,
## not a floating decal or changed collision. Split each source triangle
## at world y=.76 exactly, preserve upper native UV and all original normals.
const HEIGHT:=.76
const SOURCE_BRICK_REPEAT:=.3185
var report:Array=[]
func side(p:Vector3,t:Transform3D)->float:return (t*p).y-HEIGHT
func interpolate(a:Dictionary,b:Dictionary,t:float)->Dictionary:
 return {"p":(a.p as Vector3).lerp(b.p,t),"n":(a.n as Vector3).lerp(b.n,t).normalized(),"uv":(a.uv as Vector2).lerp(b.uv,t)}
func clip(poly:Array,xf:Transform3D,lower:bool)->Array:
 var out:Array=[]
 for i in poly.size():
  var a:Dictionary=poly[i];var b:Dictionary=poly[(i+1)%poly.size()]
  var da:=side(a.p,xf);var db:=side(b.p,xf)
  var ina:=da<=0. if lower else da>=0.;var inb:=db<=0. if lower else db>=0.
  if ina:out.append(a)
  if ina!=inb and absf(da-db)>.0000001:out.append(interpolate(a,b,clampf(da/(da-db),0.,1.)))
 return out
func brick_uv(p:Vector3,n:Vector3)->Vector2:
 var k:=n.abs()
 if k.y>maxf(k.x,k.z):return Vector2(p.x,-p.z)*SOURCE_BRICK_REPEAT
 if k.x>k.z:return Vector2(-p.z,-p.y)*SOURCE_BRICK_REPEAT
 return Vector2(p.x,-p.y)*SOURCE_BRICK_REPEAT
func emit(st:SurfaceTool,poly:Array,xf:Transform3D,lower:bool)->Vector2:
 var result:=Vector2.ZERO
 if poly.size()<3:return result
 for k in range(1,poly.size()-1):
  var a:Dictionary=poly[0];var b:Dictionary=poly[k];var c:Dictionary=poly[k+1]
  var pa:Vector3=xf*a.p;var pb:Vector3=xf*b.p;var pc:Vector3=xf*c.p
  var world_normal:Vector3=(pc-pa).cross(pb-pa);var area:=world_normal.length()*.5
  if area<.00000001:continue
  world_normal=world_normal.normalized()
  for q in [a,b,c]:
   st.set_normal(q.n);st.set_uv(brick_uv(xf*q.p,world_normal) if lower else q.uv);st.add_vertex(q.p)
  result+=Vector2(1.,area)
 return result
func split(wall:MeshInstance3D,brick:BaseMaterial3D)->bool:
 if not wall or not wall.mesh or wall.mesh.get_surface_count()!=1 or wall.material_override:return false
 var old:=wall.get_active_material(0) as BaseMaterial3D
 if not old or not old.albedo_texture or not old.normal_texture:return false
 var a:Array=wall.mesh.surface_get_arrays(0);var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var norm:PackedVector3Array=a[Mesh.ARRAY_NORMAL];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var ind:PackedInt32Array=a[Mesh.ARRAY_INDEX]
 if ind.size()%3!=0 or ind.is_empty() or verts.size()!=norm.size() or verts.size()!=uv.size():return false
 var xf:=wall.global_transform;var upper:=SurfaceTool.new();var lower:=SurfaceTool.new()
 upper.begin(Mesh.PRIMITIVE_TRIANGLES);lower.begin(Mesh.PRIMITIVE_TRIANGLES);upper.set_material(old);lower.set_material(brick)
 var old_area:=0.;var up:=Vector2.ZERO;var low:=Vector2.ZERO
 for i in range(0,ind.size(),3):
  var poly:Array=[]
  for k in 3:
   var p:=ind[i+k];poly.append({"p":verts[p],"n":norm[p],"uv":uv[p]})
  var x:Vector3=xf*poly[0].p;var y:Vector3=xf*poly[1].p;var z:Vector3=xf*poly[2].p
  old_area+=(y-x).cross(z-x).length()*.5
  up+=emit(upper,clip(poly,xf,false),xf,false);low+=emit(lower,clip(poly,xf,true),xf,true)
 if low.x<1. or up.x<1. or absf(old_area-low.y-up.y)>maxf(.00005,old_area*.00002):return false
 var before:=wall.find_children("*","CollisionShape3D",true,false)
 if before.is_empty():return false
 upper.generate_tangents();lower.generate_tangents()
 var candidate:=upper.commit();lower.commit(candidate)
 if not candidate or candidate.get_surface_count()!=2:return false
 var bb0:=wall.mesh.get_aabb();var bb1:=candidate.get_aabb()
 if bb0.position.distance_to(bb1.position)>.00005 or bb0.size.distance_to(bb1.size)>.00005:return false
 wall.mesh=candidate
 var after:=wall.find_children("*","CollisionShape3D",true,false)
 if before!=after:return false
 report.append({"actual_node":str(wall.name),"original_triangles":ind.size()/3,"new_actual_upper_tri":int(up.x),"new_actual_brick_tri":int(low.x),"exact_original_world_surface_area":old_area,"same_area_error":absf(old_area-low.y-up.y),"same_local_aabb":true,"same_existing_collision_node":true,"upper_exact_source_albedo":old.albedo_texture.resource_path,"lower_original_bluebrick_source":brick.albedo_texture.resource_path,"actual_mortar_repeat_per_m":SOURCE_BRICK_REPEAT})
 return true
func apply(exterior:Node3D)->bool:
 var brick:BaseMaterial3D
 for n in exterior.find_children("*","MeshInstance3D",true,false):
  var m:=n as MeshInstance3D
  if not m.mesh:continue
  for i in m.mesh.get_surface_count():
   var x:=m.get_active_material(i) as BaseMaterial3D
   if x and x.resource_name=="Y_bluebrick":brick=x;break
  if brick:break
 if not brick or not brick.albedo_texture or not brick.normal_texture or not brick.roughness_texture:return false
 var desired:Array[MeshInstance3D]=[]
 for n in exterior.find_children("*","MeshInstance3D",true,false):
  var m:=n as MeshInstance3D;var key:=str(m.name).to_lower().replace("_"," ")
  if key.begins_with("courtyard gate return") or key.begins_with("courtyard return wall") or key.begins_with("r7 enclosed side porch return"):desired.append(m)
 if desired.size()!=6:return false
 for m in desired:
  if not split(m,brick):return false
 return true
func proof()->Array:return report.duplicate(true)
