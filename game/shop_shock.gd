extends RefCounted
## Closed for the night. Capture source transforms before the two village
## builders batch them. No renderer readback, extra actor, camera or collision.
const SIGN := Vector3(3.82,1.36,38.77)
const BULB := Vector3(7.5,2.38,36.)
const LEAF := Vector3(6.755,1.13,37.89)
const HINGE := Vector3(6.755,1.13,38.64)
const BOARD := Vector3(7.5,1.98,33.78)
const SWEEP := Rect2(6.69,37.06,1.64,1.65)
const IMPACT := 1.37
const CRACK := 1.81
const FINISH := 4.15
var busy := false
var phase := 'unbound'
var age := 0.
var angle := 0.
var strikes := 0
var g
var _v
var _props
var _bulb: OmniLight3D
var _label: Label3D
var _ink: Transform3D
var _previous := Vector3.INF
var _read := false
var _delay := 0.
var _blocked := false
var _batches := {}
var _nodes := {}
var _sizes := {}
var _pieces := {}
var _loads := []
var _poses := {}
var _bound := false
var _level := 1.
var _voices := {}
var _cancel_age := 0.
var _cancel_angle := 0.
var _cancel_sign := Transform3D.IDENTITY
var _falling := 0

func _piece(group:String,key:String,index:int,t:Transform3D) -> void:
	if not _pieces.has(group): _pieces[group]=[]
	_pieces[group].append([key,index,t])

# Attach an entire tin (shell, two rolled rims, band and stripe) or a whole
# carton to one centre of mass. All five source transforms remain distinct.
func _goods() -> void:
	for i in 5:
		_loads.append([Vector3(6.97+.162*i,2.1235,33.83+.009*sin(i*2.)),.113,.064,0,.050*i])
	_loads.append([Vector3(7.97,2.161,33.818),.151,.11,0,.246])
	for k in 7:
		var c:=Vector3(8.44+.155*k,2.088,33.83+.012*cos(4.*k))
		_loads.append([c,.078,.072,1,.045*k])
		if k in [0,1,2,4]: _loads.append([c+Vector3.UP*.157,.078,.072,1,.045*k])

func _scan(key:String,items:Array,rounds:bool) -> void:
	for i in items.size():
		var t:Transform3D=items[i][0] if rounds else items[i]
		var p:=t.origin
		if p.y<2.005 or p.y>2.33 or p.z<33.75 or p.z>33.93: continue
		for n in _loads.size():
			if rounds != (n>=5): continue
			var d:Vector3=(p-_loads[n][0]).abs()
			if d.x<.005 and d.y<=_loads[n][1] and d.z<.07:
				_piece(str(n),key,i,t)
				break

func setup(v,props) -> bool:
	# Called once inside shop_props.build, just before _flush(). Keep unmodified
	# batches when the original closed sign, load pattern or store is absent.
	if phase!='unbound': return false
	phase='disabled'
	_v=v
	_props=props
	g=v.g
	for node in v.get_children():
		if node is OmniLight3D and node.position.distance_to(BULB)<.003: _bulb=node
		if node is Label3D and node.text.replace('\n','')=='夜间停业' and node.position.distance_to(SIGN)<.06: _label=node
	if not _label or not _bulb or not v.batches.has('wood'): return false
	_ink=_label.transform
	_goods()
	var wood:Array=v.batches.wood
	var plank:=-1
	for i in wood.size():
		var t:Transform3D=wood[i]
		if t.origin.distance_to(LEAF)<.003 and t.basis.get_scale().distance_to(Vector3(.095,2.26,1.5))<.003: _piece('door','wood',i,t)
		if t.origin.distance_to(SIGN)<.003: _piece('sign','wood',i,t)
		if t.origin.distance_to(BOARD)<.003 and t.basis.get_scale().distance_to(Vector3(7.44,.061,.43))<.003: plank=i
	if plank<0 or not _pieces.has('door') or not _pieces.has('sign'): return false
	for key in v.batches:
		_batches[key]=v.batches.keys().find(key)
		_scan(key,v.batches[key],false)
	for key in ['can','metal']:
		if not props._batches.has(key): return false
		_batches['@'+key]=props._batches.keys().find(key)
		_sizes['@'+key]=props._batches[key].size()
		_scan('@'+key,props._batches[key],true)
	for n in _loads.size():
		if _pieces.get(str(n),[]).size()!=5: return false
	# Divide the original top board at its existing iron supports. Narrow caps
	# above the brackets stay put, the two spans between them can give way.
	var edges:=[3.78,6.80,8.20,8.27,9.67,11.22]
	for i in 5:
		var size:=Vector3(edges[i+1]-edges[i],.061,.43)
		var t:=Transform3D(Basis.from_scale(size),Vector3((edges[i+1]+edges[i])*.5,BOARD.y,BOARD.z))
		if i==0: wood[plank]=t
		else: wood.append(t)
		if i in [1,3]: _piece('bay0' if i==1 else 'bay1','wood',wood.size()-1,t)
	phase='outside'
	return true

func _bind() -> bool:
	# Village._flush and shop_props._flush submit one MultiMesh per dictionary
	# key in insertion order. Validate each used slot before the first write.
	var boxes:=[]
	var cans:=[]
	for n in _v.get_children():
		if n is MultiMeshInstance3D and n.multimesh.mesh is BoxMesh: boxes.append(n.multimesh)
	for n in _props.get_children():
		if n is MultiMeshInstance3D: cans.append(n.multimesh)
	for items in _pieces.values():
		for entry in items:
			var key:String=entry[0]
			var round_item:=key.begins_with('@')
			var list:Array=cans if round_item else boxes
			var idx:int=_batches[key]
			if idx<0 or idx>=list.size(): return false
			var mm:MultiMesh=list[idx]
			if entry[1]>=mm.instance_count: return false
			if round_item:
				if mm.instance_count!=_sizes[key] or not mm.mesh is CylinderMesh: return false
			elif mm.mesh.material!=_v.materials.get(key): return false
			_nodes[key]=mm
	_bound=true
	return true

func _move(id:String,offset:Transform3D) -> void:
	if _poses.has(id) and _poses[id]==offset: return
	_poses[id]=offset
	for piece in _pieces[id]:
		_nodes[piece[0]].set_instance_transform(piece[1],offset*piece[2])
	if id=='sign' and is_instance_valid(_label): _label.transform=offset*_ink

func _pivot(origin:Vector3,axis:Vector3,radians:float) -> Transform3D:
	var rot:=Basis(axis,radians)
	return Transform3D(rot,origin-rot*origin)

func _sound(id:String,at:Vector3,db:float,pitch:float) -> void:
	if not g.sound.loaded: return
	var opt:={'group':'fx','db':db-(8. if g.calm else 0.),'pitch':pitch,'priority':47,'index':0}
	if id=='gate_meet': opt.index=2
	var slot:int=g.sound.play_at(id,_v.to_global(at),opt)
	if slot>=0: _voices[slot]=g.sound.slots[slot].order

func _distance(p:Vector3) -> float:
	var pt:=Vector2(p.x,p.z)
	return pt.distance_to(pt.clamp(SWEEP.position,SWEEP.end))

func _clearance(p:Vector3) -> float:
	var gap:=_distance(p)
	if g.secret: gap=minf(gap,_distance(_v.to_local(g.secret.feet)))
	return gap

func _quiet(other:bool) -> bool:
	if other or g.calling or g.locked or g.opening or g.hud.sub_left>0.: return false
	if g.secret and (g.secret.alert or g.secret.mode in ['caught','chase']): return false
	if g.sound.loaded and (g.sound.duck>.01 or g.sound.elapsed-g.sound.last<g.sound.RECOVERY): return false
	return true

func _visit(p:Vector3) -> void:
	var old:=_previous
	_previous=p
	if not old.is_finite() or old.distance_to(p)>.95 or absf(p.y)>.26 or absf(old.y)>.26:
		# Discontinuous checkpoint restores do not count as passages.
		if phase in ['enter','leave']: phase='outside' if phase=='enter' else 'inside'
		return
	var inward:=old.z>=38.61 and p.z<38.61
	var outward:=old.z<38.61 and p.z>=38.61
	if inward or outward:
		var x:=lerpf(old.x,p.x,(38.61-old.z)/(p.z-old.z))
		if x>=7. and x<=8.05:
			# A blocked second entry is a miss. Never arm a third pass.
			if inward and phase in ['armed','approach']: phase='spent'
			elif inward and phase=='outside': phase='enter'
			elif outward and phase=='inside': phase='leave'
			elif outward and phase=='enter': phase='outside'
			elif inward and phase=='leave': phase='inside'
	if phase=='enter' and p.z<38.08: phase='inside'
	if phase=='leave' and p.z>39.02: phase='departed'
	# Hysteresis is measured from the whole frontage, including the projecting
	# sign. A normal walk back from the counter to the lane is still visit one.
	var near:=Vector2(p.x-clampf(p.x,SIGN.x,8.28),p.z-38.8).length()
	if phase=='departed' and near>=5.15: phase='armed'
	if phase=='armed' and near<4.35 and (p.z>38.77 or (p.x<3.46 and p.z>37.85)): phase='approach'
	if phase=='approach' and near>5.05: phase='spent'

func tick(dt:float,other_busy:=false) -> void:
	if phase in ['unbound','disabled','spent'] or dt<=0.: return
	if g.chapter_id!=1 or g.changing:
		_finish()
		return
	if g.mode!='play' or g.hud.phone: return
	if not _bound and not _bind():
		phase='disabled'
		return
	var p:Vector3=_v.to_local(g.body.global_position)
	if phase=='settling':
		_settle(dt,p)
		return
	if not busy:
		_visit(p)
		if phase!='approach': return
		if not is_instance_valid(_bulb) or not _bulb.is_visible_in_tree() or _bulb.light_energy<=.02: return
		if not _quiet(other_busy) or _clearance(p)<1.12: return
		_read=g.visited.get('lane_shop',false)
		_delay=.16 if _read else 0.
		_level=.58 if g.calm else 1.
		busy=true
		phase='running'
		age=0.
		if g.testing: print('SHOP024 armed read=',_read,' player=',p)
	# Check priority BEFORE crossing any cue, including the exact impact frame.
	if not _quiet(other_busy):
		busy=false
		phase='settling'
		_cancel_age=age
		_cancel_angle=angle
		_cancel_sign=_poses.get('sign',Transform3D.IDENTITY)
		_falling=int(age>CRACK+_delay)+int(age>CRACK+.28+_delay)
		for index in _voices:
			var slot:Dictionary=g.sound.slots[index]
			if slot.get('order',-1)==_voices[index]: g.sound._drop(slot)
		_settle(dt,p)
		return
	var prev:=age
	age+=dt
	_perform(prev-_delay,age-_delay,_clearance(p))
	if age>=FINISH+_delay: _finish()

func _settle(dt:float,p:Vector3) -> void:
	# Release the director immediately. Only return the existing leaf and
	# finish loads whose board has already tipped. Never start a fresh cue.
	age+=dt
	var u:=smoothstep(0.,.23,age-_cancel_age)
	angle=minf(angle,_cancel_angle*(1.-u)*smoothstep(.44,1.12,_clearance(p)))
	_move('door',_pivot(HINGE,Vector3.UP,-angle))
	_move('sign',_cancel_sign.interpolate_with(Transform3D.IDENTITY,u))
	if _falling>0: _rack(minf(age-_delay,FINISH)-CRACK,_falling)
	if u>=1. and (_falling==0 or age>=FINISH+_delay): _finish()

func _finish() -> void:
	if busy or phase=='settling':
		_move('sign',Transform3D.IDENTITY)
		_move('door',Transform3D.IDENTITY)
		angle=0.
		if busy and age>=CRACK+_delay: _rack(FINISH-CRACK)
	busy=false
	phase='spent'

func _perform(prev:float,t:float,gap:float) -> void:
	# A loose board knocks once. The slight inward pull relaxes, as though
	# nothing is coming. The bulb remains on through the second, violent pull.
	var swing:=sin(age*7.9)*exp(-2.6*age)*(.15 if _read else .105)
	if t>IMPACT: swing+=.109*sin((t-IMPACT)*12.)*exp(-3.*(t-IMPACT))
	_move('sign',_pivot(SIGN+Vector3.UP*.51,Vector3.RIGHT,swing*_level))
	if prev<.18 and t>=.18: _sound('wood_tick',SIGN,-8.,.79)
	var pull:=.17*smoothstep(.19,.52,t)*(1.-smoothstep(.52,.74,t))
	var wind:=.40 if g.calm else .254
	var stroke:=pow(clampf((t-IMPACT+wind)/wind,0.,1.),2.)
	if t>IMPACT:
		var u:=t-IMPACT
		stroke=1.-smoothstep(.045,.425,u)+.09*absf(sin(maxf(0.,u-.425)*16.))*exp(-8.*maxf(0.,u-.425))
	# Keep the entire sector clear of both capsules. Never slam late after
	# somebody crosses through it. A partial swing cannot hit the jamb.
	var safe:=smoothstep(.44,1.12,gap)
	if t>=IMPACT-wind and safe<=.001: _blocked=true
	angle=(pull*_level+1.535*stroke)*safe if not _blocked and t<2.33 else 0.
	_move('door',_pivot(HINGE,Vector3.UP,-angle))
	if prev<IMPACT and t>=IMPACT and not _blocked and angle>1.515:
		strikes+=1
		var edge:=HINGE+Basis(Vector3.UP,-angle)*Vector3(0.,0.,-1.46)
		_sound('gate_meet',edge,-.8,.94)
	if prev<1.795 and t>=1.795 and strikes>0: _sound('cupboard',LEAF,-6.,.86)
	if t<CRACK: return
	_rack(t-CRACK)
	if prev<CRACK: _sound('wood_tick',BOARD,-2.,.68)
	if prev<2.405 and t>=2.405: _sound('brass_ring',Vector3(8.56,1.86,34.1),-6.,1.18)
	if prev<3.0 and t>=3.0: _sound('mug',Vector3(7.21,.1,34.52),-2.,.83)
	if prev<3.45 and t>=3.45: _sound('basin',Vector3(9.12,.1,34.58),-5.,1.12)

func _rack(t:float,count:=2) -> void:
	var tilt:=[]
	for n in count:
		var u:=maxf(0.,t-.28*n)
		var a:=.307*smoothstep(0.,.225,u)
		if u>.225: a-=.05*absf(sin((u-.225)*19.))*exp(-8.*(u-.225))
		var pose:=_pivot(Vector3(0.,1.98,33.565),Vector3.RIGHT,a)
		tilt.append(pose)
		_move('bay'+str(n),pose)
	for i in _loads.size():
		var item:Array=_loads[i]
		var bay:int=item[3]
		if bay>=count: continue
		var u:float=t-.28*bay-.214-item[4]
		_move(str(i),_fall(i,u,tilt[bay]))

func _fall(i:int,u:float,tilt:Transform3D) -> Transform3D:
	if u<=0.: return tilt
	# Paired tins on the right shelf tumble end over end together. The top
	# one lands a can length further forward, never inside the bottom tin.
	if _loads[i][0].y>2.22: return _poses[str(i-1)]
	var item:Array=_loads[i]
	var base:Vector3=item[0]
	var half:float=item[1]
	var radius:float=item[2]
	# Travel down the board before losing support. Launch from the measured
	# shelf lip with the downhill speed, then fall under gravity behind the till.
	var slide:=.395
	var run:=34.049-base.z
	var slide_t:=minf(1.,u/slide)
	var center:Vector3=tilt*(base+Vector3.BACK*run*slide_t*slide_t)
	if u<=slide: return Transform3D(tilt.basis,center-tilt.basis*base)
	var flight:=u-slide
	var speed:=2.*run/slide
	var drop:=speed*sin(.307)
	var hit:=(sqrt(drop*drop+19.62*(center.y-radius))-drop)/9.81
	var air:=minf(hit,flight)
	var after:=maxf(0.,flight-hit)
	var turn:=lerpf(.307,PI*.5,smoothstep(0.,hit,air))
	var travel:=speed*cos(.307)
	center.z+=travel*air*.76+.035*(1.-exp(-after*7.))
	center.y-=air*(drop+4.905*air)
	if after>0.:
		turn+=.26*absf(sin(after*20.))*exp(-after*7.)*(-1. if i>=6 else 1.)
		center.y=absf(cos(turn))*half+absf(sin(turn))*radius+.048*absf(sin(after*16.))*exp(-after*6.)
	var rot:=Basis(Vector3.RIGHT,turn)
	return Transform3D(rot,center-rot*base)
