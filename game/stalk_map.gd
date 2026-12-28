extends RefCounted
# Chapter one uses level, axis-aligned rooms and two short sloped entrances.
# Project the active collision shapes, keeping full height for visibility.
const RADIUS:=.23
const CLEARANCE:=RADIUS+.010
const CELL:=.08
var _cell_size:=CELL
var _offset:=Vector2.ZERO
var _village_boxes:Array[AABB]=[]
var _posts:Array[AABB]=[]
var grid:=AStarGrid2D.new()
var walls:Array[AABB]=[]
var _signature:Array=[]
var _bodies:Array[StaticBody3D]=[]

func _init(house:StaticBody3D,gate_open:StaticBody3D,gate_closed:StaticBody3D,village:StaticBody3D=null):
	_bodies=[house,gate_open,gate_closed]
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	# The village is static. Cache its world bounds once, including sight-only shapes.
	if village:
		for c:CollisionShape3D in village.get_children():
			if c.disabled:continue
			var box:AABB=c.global_transform*_bounds(c)
			if box.end.y<=0.:continue
			if c.shape is CylinderShape3D:_posts.append(box)
			else:_village_boxes.append(box)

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

func _fill(box:AABB):
	var low:=Vector2i(((Vector2(box.position.x,box.position.z)-_offset)/_cell_size).ceil())
	var high:=Vector2i(((Vector2(box.end.x,box.end.z)-_offset)/_cell_size).floor())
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
	walls.clear()
	for set_of_boxes in [_village_boxes,_posts]:
		for box:AABB in set_of_boxes:
			if box.end.y>.181 and box.position.y<1.70:
				_block(Rect2(box.position.x,box.position.z,box.size.x,box.size.z))
	for box:AABB in current:
		_block(Rect2(box.position.x,box.position.z,box.size.x,box.size.z))
	# No vertical step off either side of the raised porch. Use the ramp.
	for side in [-4.03,4.03]:_block(Rect2(side-.001,-4.78,.002,6.42))
	_window=Rect2()

var _window:=Rect2()

func _prepare(a:Vector2,b:Vector2,padding:float):
	# Keep close pursuits at 8 cm resolution; no village-sized allocation per tick.
	# Align to 5.12 m chunks so an actor taking one step reuses the same grid.
	const CHUNK:=5.12
	var low:=((a.min(b)-Vector2.ONE*padding)/CHUNK).floor()*CHUNK
	var high:=((a.max(b)+Vector2.ONE*padding)/CHUNK).ceil()*CHUNK
	const LOT:=Rect2(-5.,-4.8,10.,12.9)
	var through_gate:=LOT.has_point(a)!=LOT.has_point(b)
	if through_gate:
		# Both entrances must stay in the search window even for distant
		# targets on the centre line, especially after the front gate closes.
		high=high.max(Vector2.ONE*2.*CHUNK)
		low=low.min(Vector2(-CHUNK,0.))
	var window:=Rect2(low,high-low)
	var scale:=CELL
	while maxf(window.size.x,window.size.y)>scale*448.:
		# The 0.16 m grid retains the approach between corn and tree.
		if through_gate and scale>=.16 and maxf(window.size.x,window.size.y)<=102.4:break
		scale*=2.
	if _window==window and _cell_size==scale:return
	_window=window
	_offset=low
	_cell_size=scale
	grid.region=Rect2i(Vector2i.ZERO,Vector2i((window.size/_cell_size).round())+Vector2i.ONE)
	grid.cell_size=Vector2.ONE*_cell_size
	grid.offset=_offset
	grid.update()
	grid.fill_solid_region(grid.region,false)
	for box in walls:_fill(box)

func _clear(a:Vector2,b:Vector2)->bool:
	var start:=Vector3(a.x,0,a.y)
	var end:=Vector3(b.x,0,b.y)
	for wall in walls:
		if wall.intersects_segment(start,end)!=null:return false
	return true

func _cell(p:Vector2)->Vector2i:
	return Vector2i(((p-_offset)/_cell_size).round()).clamp(Vector2i.ZERO,grid.region.size-Vector2i.ONE)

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
	if absf(p.x)<=4.03 and p.y>=-4.95:y=.18*clampf((1.65-p.y)/.57,0.,1.)
	if p.x>=-5.10 and p.x< -1.91 and p.y>.89 and p.y<5.61:y=maxf(y,.08)
	elif p.x>=-1.91 and p.x<=-1.58 and p.y>2.59 and p.y<3.91:y=.08*clampf((-1.58-p.x)/.33,0.,1.)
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
	var path:=PackedVector2Array()
	for padding:float in [5.12,12.8]:
		_prepare(a,b,padding)
		var first:=_start(a)
		if first.x<0:return result
		# A target on furniture uses a nearby cell rather than exhausting the map.
		var last:=_cell(b)
		if grid.is_point_solid(last):
			var best:=INF
			var near:=last
			for y in range(-4,5):
				for x in range(-4,5):
					var cell:=near+Vector2i(x,y)
					if not grid.region.has_point(cell) or grid.is_point_solid(cell):continue
					var d:=b.distance_squared_to(grid.get_point_position(cell))
					if d<best:
						last=cell
						best=d
		path=grid.get_point_path(first,last,true)
		if not path.is_empty() and path[-1].is_equal_approx(grid.get_point_position(last)):break
	if path.is_empty():return result
	if _clear(path[-1],b):path.append(b)
	var index:=0
	while index<path.size():
		# Binary pull to a reachable waypoint. Every accepted segment is swept.
		var far:=index-1
		var hi:=path.size()
		while hi-far>1:
			var mid:=(far+hi)>>1
			if _clear(a,path[mid]):far=mid
			else:hi=mid
		if far<index:break
		_segment(result,a,path[far])
		a=path[far]
		index=far+1
	return result

func clear_sight(a:Vector3,b:Vector3)->bool:
	if not a.is_finite() or not b.is_finite():return false
	for box in _village_boxes:
		if box.intersects_segment(a,b)!=null:return false
	for box in _posts:
		if box.intersects_segment(a,b)==null:continue
		var center:=box.get_center()
		if _hits_post(a-center,b-center,box.size.y*.5,box.size.x*.5):return false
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
			if c.shape is CylinderShape3D and _hits_post(p,q,c.shape.height*.5,c.shape.radius):return false
	return true

func _hits_post(p:Vector3,q:Vector3,half:float,radius:float)->bool:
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
	return (origin+t*delta).length()<=radius
