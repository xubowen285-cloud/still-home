extends RefCounted
## Real existing folding table: replace only signed material roles.
const ROOT:="res://remake67/table_art"
var table:MeshInstance3D
var source:Mesh
var source_overrides:Array[Material]=[]
var applied:=false
var receipt:Dictionary={}
func fail(s:String)->bool:
 rollback();receipt["reason"]=s;return false
func tex(f:String,h:String)->Texture2D:
 if FileAccess.get_sha256(f)!=h:return null
 if f.begins_with("res://") and ResourceLoader.exists(f):return load(f) as Texture2D
 var im:=Image.load_from_file(f)
 if not im or im.is_empty() or im.get_width()!=2048 or im.get_height()!=2048:return null
 im.generate_mipmaps();return ImageTexture.create_from_image(im)
func support(mesh:Mesh,at:Vector3)->Vector3:
 var best:=Vector3.INF;var d:=INF;var fs:=mesh.get_faces()
 var a:=at+Vector3.UP*.25;var b:=at-Vector3.UP*.35
 for i in range(0,fs.size(),3):
  var h:Variant=Geometry3D.segment_intersects_triangle(a,b,table.to_global(fs[i]),table.to_global(fs[i+1]),table.to_global(fs[i+2]))
  if h!=null and a.distance_to(h)<d:best=h;d=a.distance_to(h)
 return best
func append_part(out:ArrayMesh,input:Array,ids:PackedInt32Array,mat:Material)->void:
 var arr:=input.duplicate()
 arr[Mesh.ARRAY_INDEX]=ids
 out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
 out.surface_set_material(out.get_surface_count()-1,mat)
func install(host:Node3D,path:String=ROOT)->bool:return install_room(host.get("house") as Node3D,path)
func install_room(house:Node3D,path:String=ROOT)->bool:
 if applied or not house:return false
 table=house.find_child("table_M_LivingRoom_0",true,false) as MeshInstance3D
 if not table or not table.mesh or table.mesh.get_surface_count()!=2:return fail("signed original table missing")
 source=table.mesh
 for i in 2:source_overrides.append(table.get_surface_override_material(i))
 var body:=table.get_active_material(0) as BaseMaterial3D
 var top:=table.get_active_material(1) as BaseMaterial3D
 if not body or not top or body.resource_name!="M_LivingRoom" or top.resource_name!="Real old wood countertop and dining surface":return fail("original exact material roles differ")
 if not top.albedo_texture or not top.albedo_texture.resource_path.ends_with("de4e21a05282a1c6a2ef057ededb80d93f68022776cc0e49d260cc6fce59db64.jpg"):return fail("old real tabletop source differs")
 if not body.albedo_texture or not body.albedo_texture.resource_path.ends_with("a2a0c827050116da23642946bd128755f0dd8c3cf80196c7bbd7ea242d2e1dc8.png"):return fail("original legs/edge atlas identity differs")
 var a:Array=source.surface_get_arrays(0);var b:Array=source.surface_get_arrays(1)
 var pos:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX]
 var tpos:PackedVector3Array=b[Mesh.ARRAY_VERTEX];var tidx:PackedInt32Array=b[Mesh.ARRAY_INDEX]
 if pos.size()!=674 or idx.size()!=1398 or tpos.size()!=12 or tidx.size()!=30:return fail("original signed table native array counts differ")
 var border:=PackedInt32Array();var under:=PackedInt32Array();var legs:=PackedInt32Array()
 for k in range(0,idx.size(),3):
  var aa:=pos[idx[k]];var bb:=pos[idx[k+1]];var cc:=pos[idx[k+2]]
  var hi:=maxf(aa.y,maxf(bb.y,cc.y));var lo:=minf(aa.y,minf(bb.y,cc.y))
  var radius:=maxf(maxf(absf(aa.x),absf(aa.z)),maxf(maxf(absf(bb.x),absf(bb.z)),maxf(absf(cc.x),absf(cc.z))))
  var dest:=legs
  # Exact connected board component source indices 160..209; geometry criterion
  # avoids assuming native importer triangle ordering. Original other hardware remains.
  if lo>.7504 and radius>.505:
   dest=border if hi>.76 else under
  dest.append(idx[k]);dest.append(idx[k+1]);dest.append(idx[k+2])
  # Packed arrays have value semantics: store the explicit returned copy.
  if lo>.7504 and radius>.505:
   if hi>.76:border=dest
   else:under=dest
  else:legs=dest
 if border.size()!=96 or under.size()!=54 or legs.size()!=1248:return fail("actual material partition 32/18/416 differs "+str([border.size(),under.size(),legs.size()]))
 var d:=tex(path+"/veneer/oak_veneer_01_diff_2k.jpg","0718c2e1a209afe6138ccb41d70e1a18cd825d1e73db33ad7cf80806fa9ce5a4")
 var n:=tex(path+"/veneer/oak_veneer_01_nor_gl_2k.jpg","e74a9d3ddcd86473a21815a28464f4dac4ceb8f86e7f170226dede8ed70d8eb9")
 var orm:=tex(path+"/veneer/oak_veneer_01_arm_2k.jpg","c1a3453f517fe566ca01f431c72b0ab29120ffce33922f88f3b1100a720b17ce")
 if not d or not n or not orm:return fail("exact official veneer CC0 maps missing")
 var edge:=body.duplicate() as BaseMaterial3D
 edge.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED;edge.albedo_color=Color(.55,.66,.70)
 edge.metallic=0.;edge.metallic_texture=null;edge.roughness_texture=null;edge.roughness=.49;edge.normal_scale=.30
 edge.resource_name="R67 thin original black edge, retained original atlas"
 var back:=body.duplicate() as BaseMaterial3D
 back.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED
 back.resource_name="R67 signed original board underside atlas"
 var frame:=body.duplicate() as BaseMaterial3D
 frame.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED
 frame.metallic=0.;frame.metallic_texture=null;frame.roughness=.95
 frame.metallic_specular=.45;frame.normal_scale=.55
 frame.resource_name="R67 original folding painted metal legs and rods"
 var surface:=top.duplicate() as BaseMaterial3D
 surface.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED
 surface.albedo_texture=d;surface.albedo_color=Color(.76,.61,.48)
 surface.normal_enabled=true;surface.normal_texture=n;surface.normal_scale=.16
 surface.roughness=1.;surface.roughness_texture=orm;surface.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
 surface.ao_enabled=true;surface.ao_texture=orm;surface.ao_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
 surface.metallic=0.;surface.metallic_texture=null;surface.metallic_specular=.40
 surface.uv1_scale=Vector3.ONE;surface.uv1_offset=Vector3.ZERO
 surface.resource_name="R67 actual 1.8m scanned wood veneer tabletop, smooth thin finish"
 # Only the new laminate top uses new planar physically scaled UV and corresponding
 # tangent; original atlas UVs/indices/normal positions of all other parts unchanged.
 var uv:=PackedVector2Array();var tan:=PackedFloat32Array()
 var sx:=table.global_basis.x.length();var sz:=table.global_basis.z.length()
 var nrm:PackedVector3Array=b[Mesh.ARRAY_NORMAL]
 for i in tpos.size():
  if absf(tpos[i].y-.8081886)>.0001 or nrm[i].dot(Vector3.UP)<.98:return fail("actual tabletop planar normal/source differs")
  uv.append(Vector2(.5+tpos[i].x*sx/1.8,.5+tpos[i].z*sz/1.8))
  var tangent:Vector3=(Vector3.RIGHT-nrm[i]*nrm[i].dot(Vector3.RIGHT)).normalized()
  tan.append(tangent.x);tan.append(tangent.y);tan.append(tangent.z);tan.append(-1.)
 var top_arr:=b.duplicate();top_arr[Mesh.ARRAY_TEX_UV]=uv;top_arr[Mesh.ARRAY_TANGENT]=tan
 var new:=ArrayMesh.new()
 append_part(new,a,border,edge);append_part(new,a,under,back);append_part(new,a,legs,frame);append_part(new,top_arr,tidx,surface)
 if new.get_faces().size()!=source.get_faces().size() or new.get_aabb()!=source.get_aabb():return fail("exact triangle/AABB conservation failed")
 var max_normal_error:=0.0
 for i in 4:
  var q:Array=new.surface_get_arrays(i)
  var original:Array=a if i<3 else b
  if q[Mesh.ARRAY_VERTEX]!=original[Mesh.ARRAY_VERTEX]:return fail("true native vertex positions changed")
  var qn:PackedVector3Array=q[Mesh.ARRAY_NORMAL];var on:PackedVector3Array=original[Mesh.ARRAY_NORMAL]
  if qn.size()!=on.size():return fail("normal vertex counts changed")
  for k in qn.size():max_normal_error=maxf(max_normal_error,qn[k].distance_to(on[k]))
  if max_normal_error>.00025:return fail("native normal re-encoding exceeds tiny quantization "+str(max_normal_error))
  if i<3 and q[Mesh.ARRAY_TEX_UV]!=a[Mesh.ARRAY_TEX_UV]:return fail("original edge/leg UV changed")
 var samples:Array=[]
 for p in [Vector3(2.590026,.956755,-1.650006),Vector3(2.750026,.956755,-1.650006)]:
  var old:=support(source,p);var fresh:=support(new,p)
  if not old.is_finite() or not fresh.is_finite() or old.distance_to(fresh)>.0001 or absf(fresh.y-.956755)>.004:return fail("actual original displaced/returned bowls lost table support")
  samples.append({"point":p,"old":old,"new":fresh})
 var bowl:=house.find_child("R10_Grandma_Bowl",true,false) as MeshInstance3D
 if not bowl:return fail("actual original second household bowl absent")
 var bc:Vector3=(bowl.global_transform*bowl.get_aabb()).get_center()
 var oldb:=support(source,bc);var newb:=support(new,bc)
 if not oldb.is_finite() or not newb.is_finite() or oldb.distance_to(newb)>.0001:return fail("original grandmother bowl support changed")
 samples.append({"point":bc,"old":oldb,"new":newb})
 table.mesh=new
 for i in 4:table.set_surface_override_material(i,null)
 applied=true
 receipt={"installed":true,"actual_original_triangles":476,"actual_new_roles":[32,18,416,10],"actual_original_vertex_positions_equal":true,"actual_native_normal_reencoding_max":max_normal_error,"edge_leg_unchanged_original_atlas_uv":true,"top_only_new_physical_uv_width_m":1.8,"actual_world_scale":[sx,sz],"original_collision_untouched":true,"exact_bowl_supports":samples,"source_wood_normal_before":top.normal_scale,"new_veneer_normal":surface.normal_scale,"actual_original_materials_untouched":true,"no_global_light_or_story_change":true}
 return true
func rollback()->void:
 if applied and is_instance_valid(table):
  table.mesh=source
  for i in source_overrides.size():table.set_surface_override_material(i,source_overrides[i])
  applied=false;receipt["restored"]=table.mesh==source
func proof()->Dictionary:return receipt.duplicate(true)


