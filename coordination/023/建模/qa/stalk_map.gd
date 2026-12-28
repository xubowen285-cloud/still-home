extends RefCounted
# Chapter one uses level, axis-aligned rooms and two short sloped entrances.
# Project the active collision shapes, keeping full height for visibility.
const RADIUS:=.23
const CLEARANCE:=RADIUS+.010
const CELL:=.08
const OFFSET:=Vector2(-5.04,-4.8)
const SIZE:=Vector2i(127,216)
var grid:=AStarGrid2D.new()
var walls:Array[AABB]=[]
var _signature:Array=[]
var _bodies:Array[StaticBody3D]=[]

func _init(house:StaticBody3D,gate_open:StaticBody3D,gate_closed:StaticBody3D):
	_bodies=[house,gate_open,gate_closed]
	grid.region=Rect2i(Vector2i.ZERO,SIZE)
	grid.cell_size=Vector2.ONE*CELL
	grid.offset=OFFSET
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()

func _bounds(c:CollisionShape3D)->AABB:
	var size:Vector3
	if c.shape is BoxShape3D:
		size=c.shape.size
	elif c.shape is CylinderShape3D:
		size=Vector3(c.shape.radius*2.,c.shape.height,c.shape.radius*2.)
	else:return AABB()
	return AABB(size*-.5,size)

func _block(rect:Rect2):
	# The exact segment check below is performed against the same boxes.
	var safe:=rect.grow(CLEARANCE)
	walls.append(AABB(Vector3(safe.position.x,-1,safe.position.y),Vector3(safe.size.x,2,safe.size.y)))
	var low:=Vector2i(((safe.position-OFFSET)/CELL).ceil())
	var high:=Vector2i(((safe.end-OFFSET)/CELL).floor())
	var area:=Rect2i(low,high-low+Vector2i.ONE).intersection(grid.region)
	if area.has_area():grid.fill_solid_region(area,true)

func _refresh():
	# A turned chair or a newly opened gate changes the actual obstacles.
	var current:Array=[]
	for body in _bodies:
		if body.collision_layer==0:continue
		for c:CollisionShape3D in body.get_children():
			if c.disabled or c.shape is ConvexPolygonShape3D:continue
			var box:AABB=c.global_transform*_bounds(c)
			if box.end.y>.181 and box.position.y<1.70:current.append(box)
	if current==_signature:return
	_signature=current
	grid.fill_solid_region(grid.region,false)
	walls.clear()
	for box:AABB in current:
		_block(Rect2(box.position.x,box.position.z,box.size.x,box.size.z))
	# No vertical step off either side of the raised porch. Use the ramp.
	for side in [-4.03,4.03]:_block(Rect2(side-.001,-4.78,.002,6.42))

func _clear(a:Vector2,b:Vector2)->bool:
	var start:=Vector3(a.x,0,a.y)
	var end:=Vector3(b.x,0,b.y)
	for wall in walls:
		if wall.intersects_segment(start,end)!=null:return false
	return true

func _cell(p:Vector2)->Vector2i:
	return Vector2i(((p-OFFSET)/CELL).round()).clamp(Vector2i.ZERO,SIZE-Vector2i.ONE)

func _start(p:Vector2)->Vector2i:
	var near:=_cell(p)
	if not grid.is_point_solid(near) and _clear(p,grid.get_point_position(near)):return near
	var best:=Vector2i(-1,-1)
	var distance:=INF
	for z in range(-2,3):
		for x in range(-2,3):
			var cell:=near+Vector2i(x,z)
			if not grid.region.has_point(cell) or grid.is_point_solid(cell):continue
			var at:=grid.get_point_position(cell)
			var d:=p.distance_squared_to(at)
			if d<distance and _clear(p,at):
				distance=d
				best=cell
	return best

static func _ground(p:Vector2)->Vector3:
	var y:=0.
	if absf(p.x)<=4.03:y=.18*clampf((1.65-p.y)/.57,0.,1.)
	if p.x< -1.91 and p.y>.89 and p.y<5.61:y=maxf(y,.08)
	elif p.y>2.59 and p.y<3.91:y=.08*clampf((-1.58-p.x)/.33,0.,1.)
	return Vector3(p.x,y,p.y)

func _segment(result:PackedVector3Array,a:Vector2,b:Vector2):
	# Retain both edges of each ramp when string-pulling across many cells.
	var factors:=PackedFloat32Array()
	if not is_equal_approx(a.x,b.x):
		for x in [-1.91,-1.58]:
			var t:=inverse_lerp(a.x,b.x,x)
			var z:=lerpf(a.y,b.y,t)
			if t>.0001 and t<.9999 and z>2.59 and z<3.91:factors.append(t)
	if not is_equal_approx(a.y,b.y):
		for z in [1.65,1.08]:
			var t:=inverse_lerp(a.y,b.y,z)
			if t>.0001 and t<.9999 and absf(lerpf(a.x,b.x,t))<=4.03:factors.append(t)
	factors.sort()
	for t in factors:result.append(_ground(a.lerp(b,t)))
	if a.distance_squared_to(b)>.00000001:result.append(_ground(b))

func route(start:Vector3,target:Vector3)->PackedVector3Array:
	var result:=PackedVector3Array()
	if not start.is_finite() or not target.is_finite():return result
	_refresh()
	var a:=Vector2(start.x,start.z)
	var b:=Vector2(target.x,target.z)
	if _clear(a,b):
		_segment(result,a,b)
		return result
	var first:=_start(a)
	if first.x<0:return result
	# Partial paths end on the closest reachable cell, including at a shut gate.
	var path:=grid.get_point_path(first,_cell(b),true)
	if path.is_empty():return result
	if _clear(path[-1],b):path.append(b)
	var index:=0
	while index<path.size():
		var far:=path.size()-1
		while far>=index and not _clear(a,path[far]):far-=1
		if far<index:break
		_segment(result,a,path[far])
		a=path[far]
		index=far+1
	return result

func clear_sight(a:Vector3,b:Vector3)->bool:
	if not a.is_finite() or not b.is_finite():return false
	# Intersect the live environment in each collider's coordinates. This
	# also works on the same frame as a gate switch, outside the physics tick.
	for body in _bodies:
		if body.collision_layer==0:continue
		for c:CollisionShape3D in body.get_children():
			if c.disabled or c.shape is ConvexPolygonShape3D:continue
			var inv:=c.global_transform.affine_inverse()
			var p:=inv*a
			var q:=inv*b
			if _bounds(c).intersects_segment(p,q)==null:continue
			if c.shape is BoxShape3D:return false
			if c.shape is CylinderShape3D:
				var half:float=.5*c.shape.height
				var low:=0.
				var high:=1.
				if absf(p.y-q.y)>.000001:
					var y0:=inverse_lerp(p.y,q.y,-half)
					var y1:=inverse_lerp(p.y,q.y,half)
					low=maxf(low,minf(y0,y1))
					high=minf(high,maxf(y0,y1))
				var origin:=Vector2(p.x,p.z)
				var delta:=Vector2(q.x,q.z)-origin
				var t:=clampf(-origin.dot(delta)/maxf(.0000001,delta.length_squared()),low,high)
				if (origin+t*delta).length()<=c.shape.radius:return false
	return true
