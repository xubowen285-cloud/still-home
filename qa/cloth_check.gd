extends SceneTree
func _initialize():call_deferred('check')
func check():
 var actor=load('res://assets/grandma.glb').instantiate()
 root.add_child(actor)
 load('res://wardrobe.gd').fit(actor)
 var refs={}
 for obj in actor.find_children('*','MeshInstance3D',true,false):
  refs[obj]=[obj.mesh,obj.material_override,obj.skin,obj.skeleton]
 var lib=load('res://workcloth.gd')
 lib.fit(actor)
 var affected=[]
 for obj in refs:
  var orig=refs[obj]
  assert(orig[2]==obj.skin and orig[3]==obj.skeleton)
  if orig[0]==obj.mesh and orig[1]==obj.material_override:continue
  affected.append(obj.name)
  var m=obj.material_override
  assert(m is ShaderMaterial)
  var a=orig[0].surface_get_arrays(0)
  var b=obj.mesh.surface_get_arrays(0)
  for j in [Mesh.ARRAY_INDEX,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS,Mesh.ARRAY_TEX_UV]:assert(a[j]==b[j])
  if str(obj.name).begins_with('Quilted sleeve'):
   var max_offset=0.
   for i in b[0].size():
    var shift=a[0][i].distance_to(b[0][i]);max_offset=max(max_offset,shift)
    if b[Mesh.ARRAY_TEX_UV][i].y>.999:assert(shift<.00001)
    assert(b[1][i].is_finite() and b[1][i].length()>.98)
   print(obj.name,' max shift mm ',max_offset*1000.)
  if str(obj.name)=='Work apron':print('shader uniforms ',m.shader.get_shader_uniform_list().size())
  var mesh=obj.mesh
  lib.fit(actor)
  assert(mesh==obj.mesh)
 print('PASS WORKCLOTH ',affected, ' of ',refs.size())
 actor.queue_free();await process_frame;quit()
