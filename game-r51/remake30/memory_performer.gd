extends Node3D
## Minimal original project rig adapter for the 1988 in-world tape only.
## Exact original skeletal solve/fingers/material personalization below.
## Same actual source asset as already-verified R28; no new actor duplicate files.
var actor:Node3D
var sk:Skeleton3D
var face:MeshInstance3D
var iris:StandardMaterial3D
var rest:Dictionary={}
var joints:Dictionary={}
var valid:=false
func _ready()->void:
 var packed:=load("res://remake28/meal_actor/assets/grandma.glb") as PackedScene
 if not packed:return
 actor=packed.instantiate() as Node3D
 if not actor:return
 add_child(actor)
 var skeletons:=actor.find_children("*","Skeleton3D",true,false)
 if skeletons.size()!=1:return
 sk=skeletons[0] as Skeleton3D
 for i in sk.get_bone_count():
  var k:=String(sk.get_bone_name(i));joints[k]=i;rest[k]=sk.get_bone_global_rest(i)
 face=actor.find_child("grandma_face*",true,false) as MeshInstance3D
 if not face:return
 _personalize()
 valid=true

func _point(k: String) -> Vector3:
 return rest[k].origin

func _set_rotation(k: String, parent: Basis, delta: Basis) -> void:
 var i: int = joints[k]
 var r: Basis = rest[k].basis
 var local := sk.get_bone_rest(i).basis * r.transposed() * parent.transposed() * delta * r
 sk.set_bone_pose_rotation(i, local.orthonormalized().get_rotation_quaternion())

func _solve(upper: String, lower: String, end: String, suffix: String, a: Vector3, c: Vector3, pole: Vector3, parent: Basis) -> Basis:
 var u := _point(lower+suffix) - _point(upper+suffix)
 var v := _point(end+suffix) - _point(lower+suffix)
 var d := (c-a).normalized()
 var span := maxf(0.04,c.distance_to(a))
 # Soften elbow/knee extension near full reach to avoid a straight-arm pop.
 var soft := 0.026 if upper == "arm" else 0.004
 var limit := u.length()+v.length()-0.0002
 if span > limit - soft:
  span = limit - soft * exp((limit - soft - span)/soft)
 var along := 0.5 * (span + (u.length_squared()-v.length_squared())/span)
 var elbow := d*along + pole.slide(d).normalized()*sqrt(maxf(0,u.length_squared()-along*along))
 var first := Basis(Quaternion(u.normalized(),elbow.normalized()))
 var second := Basis(Quaternion((first*v).normalized(),(d*span-elbow).normalized())) * first
 _set_rotation(upper+suffix,parent,first)
 _set_rotation(lower+suffix,first,second)
 return second


func _fingers(suffix: String, side: float, grip: float) -> void:
 for finger in range(1,6):
  var total := Basis.IDENTITY
  for joint in 3:
   var k := "finger%d-%d%s" % [finger,joint+1,suffix]
   var axis := Vector3(0.06*(finger-3),-0.1,-side).normalized()
   var deg: float = [47.0,63.0,32.0][joint]
   if finger == 1:
    axis = Vector3(0,1,0.4*side).normalized() if joint == 0 else Vector3.RIGHT
    deg = 20.0
   var before := total
   total = total * Basis(axis,deg_to_rad(deg)*grip)
   _set_rotation(k,before,total)

func _personalize() -> void:
 # The material is shared with the packaged scene. Never tint the resource
 # itself, otherwise reloading the chapter progressively darkens the skin.
 for mask in ["grandma_face*", "grandma_hands*"]:
  var part := actor.find_child(mask,true,false) as MeshInstance3D
  if not part:
   continue
  var mat := part.get_active_material(0).duplicate() as StandardMaterial3D
  if mat:
   mat.normal_scale = 0.46
   mat.metallic_specular = 0.23
   mat.metallic = 0.0
   mat.roughness = 0.84
   mat.albedo_color = Color("f3f6f8")
   mat.vertex_color_use_as_albedo = part == face
   part.set_surface_override_material(0, mat)
 # Thin, light strands were flashing white under the kitchen bulb.
 for part: MeshInstance3D in actor.find_children("Comb strokes*", "MeshInstance3D", true, false):
  var hair := part.get_active_material(0).duplicate() as StandardMaterial3D
  if hair:
   hair.roughness = 0.83
   hair.metallic_specular = 0.13
   hair.albedo_color = hair.albedo_color.lerp(Color("555753"),0.67)
   part.set_surface_override_material(0,hair)
 var eyes := actor.find_child("grandma_eyes",true,false) as MeshInstance3D
 if not eyes:
  return
 iris = eyes.get_active_material(0).duplicate() as StandardMaterial3D
 if not iris:
  return
 # The UVs of the two irises were mirrored in Blender. Unmirror one side
 # so both pupils follow the same sightline instead of crossing.
 var arrays := eyes.mesh.surface_get_arrays(0)
 var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
 for i in points.size():
  var v := uv[i] - Vector2(0.5,0.5)
  v.x *= signf(points[i].x)
  uv[i] = v * 0.915 + Vector2(0.5,0.5)
 arrays[Mesh.ARRAY_TEX_UV] = uv
 var mesh := ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 iris.albedo_color = Color("b5aa9f")
 iris.roughness = 0.44
 iris.metallic_specular = 0.18
 mesh.surface_set_material(0,iris)
 eyes.mesh = mesh

