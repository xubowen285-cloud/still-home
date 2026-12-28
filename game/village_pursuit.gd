extends "res://secret_call.gd"
## Chapter 1 extension of SecretCall. Keep the original call, motion,
## capture and physical Q throw. No registry of where the player actually hides.
const MEMORY_SECONDS := 65.0
const MEMORY_PATH := 8.0
const SEARCH_PAUSE := 1.5
const VILLAGE_Z := 12.5
# XZ bounds serve only as witnessed landmarks and as local player hints.
# Geometry and both head rays in SecretCall remain authoritative for visibility.
const COVERS := {
	'shop':Rect2(6.82,34.02,3.36,.95),
	'repair':Rect2(-11.3,18.14,1.30,1.28),
	'shelter':Rect2(-5.65,50.81,1.08,4.38),
}
var remembered_site := ''
var remembered_point := Vector3.INF
var remembered_at := -INF
var checked_memory := false
var cue := ''
var pending := Vector3.INF
var pending_kind := ''
var last_step_at := -INF
var stone_until := -INF
var revisits := 0

func cover_at(p:Vector3) -> String:
	for k in COVERS:
		if COVERS[k].has_point(Vector2(p.x,p.z)): return k
	return ''

func _forget():
	remembered_site='';remembered_point=Vector3.INF;remembered_at=-INF

func _drop_pending():
	pending=Vector3.INF;pending_kind=''

func retry():
	var before=retries
	super.retry()
	if before==retries:return
	_forget();_drop_pending();checked_memory=false;cue='';revisits=0
	stone_until=-INF;last_step_at=-INF

# StalkMap can return a partial path for an occupied or sealed cell. Check the
# endpoint AND the swept route length. Never append a straight line to a target.
func _reachable(p:Vector3, limit:float, tolerance:=.16) -> Vector3:
	if not p.is_finite() or _flat(p-feet).length()>limit:return Vector3.INF
	var dest=Vector3(p.x,0,p.z)
	if _flat(dest-feet).length()<.05:return feet
	var route:PackedVector3Array=g.physics.stalk_route(feet,dest)
	if route.is_empty() or _flat(route[-1]-dest).length()>tolerance:return Vector3.INF
	var length:=0.0
	var prev:Vector3=feet
	for point in route:
		length+=prev.distance_to(point);prev=point
		if length>limit:return Vector3.INF
	return route[-1]

# A muffled cue localizes only a first approach corner (or a coarse road cell).
# Sampling uses only the emitted sound, static map and listener's position.
func _sound_point(pos:Vector3, cut:bool, source:String) -> Vector3:
	var dest=Vector3(pos.x,0,pos.z)
	# The repair sound originates above the solid bench. Check its accessible lip.
	if source=='repair' and absf(pos.x+8.68)<.65 and absf(pos.z-16.49)<.5:
		dest.z=17.08
	if not cut:return _reachable(dest,24.,.42)
	var route:PackedVector3Array=g.physics.stalk_route(feet,dest)
	if route.is_empty() or _flat(route[-1]-dest).length()>.42:return Vector3.INF
	var length:=0.0
	var prev:Vector3=feet
	var bend:=Vector3.INF
	for pt in route:
		length+=prev.distance_to(pt);prev=pt
		if length>18.:return Vector3.INF
		if not bend.is_finite() and pt.distance_to(feet)>.55 and pt.distance_to(dest)>.5:
			bend=pt
	if bend.is_finite():return bend
	# Low obstacle, or listener already at the bend. Do not pinpoint the emitter.
	var coarse:=dest.snapped(Vector3(1.5,1.,1.5))
	return _reachable(coarse,18.,.36)

func _investigate(target:Vector3, kind:String):
	var changed = kind != last_source or _flat(target-lead).length() > .29
	lead=target;cue=kind;last_source=kind
	if kind=='stone':stone_until=elapsed+1.25
	if mode in ['home','return']:
		_state('listen',kind);warning=1.72
	elif mode in ['lost','search','chase']:
		_state('inspect',kind)
	elif mode=='inspect':
		# A change of source must cancel the old route even inside its cooldown.
		goal=Vector3.INF;cooldown=0.;path.clear()
		# The 34 s fail-safe measures time spent on this lead, not older leads.
		if changed:age=0.
	if g.testing:_log('investigate '+kind)

func noise(pos:Vector3,radius:float,source:String):
	if mode=='caught' or g.answered or not pos.is_finite() or radius<=0.:return
	if mode=='listen' and source=='step':return
	var village=pos.z>=VILLAGE_Z or feet.z>=VILLAGE_Z
	# Keep the existing gate and house rules. Also protect their accepted sounds
	# from the original 0.41 .. 0.42 s race in _lost().
	if not village and mode!='chase':
		super.noise(pos,radius,source)
		return
	if mode=='chase' and lost<.41 and (source!='stone' or lost<=0.):return
	var emitter:=pos+Vector3.UP*1.12
	if village:
		# Bench and impact positions already include height. Raising the
		# collision point again can make a wall strike audible above the wall.
		if source in ['stone','repair','breaker']:emitter.y=maxf(.06,pos.y)
		elif source in ['step','run']:emitter.y=pos.y+.10
	var cut=not g.physics.stalk_clear(feet+Vector3.UP*1.33,emitter)
	if feet.distance_to(pos)>radius*(.54 if cut else 1.):return
	if village and source in ['step','run']:
		if elapsed<stone_until or elapsed-last_step_at<.29:return
	var target:Vector3=_sound_point(pos,cut,source) if village else pos
	if not target.is_finite():return
	if village and source in ['step','run']:last_step_at=elapsed
	if mode=='chase':
		if pending_kind=='stone' and source in ['step','run']:return
		pending=target;pending_kind=source
		return
	_investigate(target,source)

func _lost():
	contact=0.
	if pending.is_finite():
		_investigate(pending,pending_kind);_drop_pending()
	else:
		cue='sight';super._lost()

func _sense(dt:float):
	super._sense(dt)
	if mode=='chase' and lost==0. and sight.is_finite():
		# Only a confirmed visual fix from the base class can write memory.
		_drop_pending();stone_until=-INF;cue='sight'
		var site:=cover_at(sight)
		if site!='':
			remembered_site=site;remembered_point=sight;remembered_at=elapsed
	if elapsed-remembered_at>MEMORY_SECONDS and remembered_site!='':_forget()

func tick(dt:float):
	super.tick(dt)
	if mode in ['home','return','caught'] or g.answered:
		checked_memory=false;_drop_pending();cue=''
		if g.answered:_forget()
		return
	if mode!='search' or not alert or age<SEARCH_PAUSE or checked_memory:return
	# First inspect the fresh lead. A stone can pull her away from an old hiding
	# place. At most one short return to a witnessed position per alert.
	if cue=='stone' or remembered_site=='' or feet.z<VILLAGE_Z:return
	checked_memory=true
	if _flat(feet-remembered_point).length()<.8:return
	var visit:=_reachable(remembered_point,MEMORY_PATH)
	if not visit.is_finite():return
	revisits+=1;lead=visit;cue='memory'
	_state('inspect','recheck '+remembered_site)

func hint()->String:
	if not alert or mode=='caught' or g.calling:return super.hint()
	# Local hints are UI only. No hidden flag, no change to the two sight rays.
	var p:Vector3=g.body.position
	if p.z<VILLAGE_Z:return super.hint()
	if signal_cooldown>0. and lure_time>0.:return '石子还没落地。先找遮挡。'
	if Rect2(3.6,33.3,7.8,5.6).has_point(Vector2(p.x,p.z)):
		return '柜台两头都能绕过来。' if crouch else '绕过柜台，按 C 蹲下。'
	if Rect2(-13.5,14.3,9.,5.6).has_point(Vector2(p.x,p.z)):
		return '门扇能挡住正面。别在她眼前拐进去。'
	if Rect2(-6.5,49.3,5.2,7.5).has_point(Vector2(p.x,p.z)):
		return '绕到候车棚背面。留意墙的两头。'
	if mode!='chase' and signal_cooldown<=0.:return 'Q　朝别处扔石子　　C　蹲下慢走'
	return '先绕过街角，别在村路上停下。'
