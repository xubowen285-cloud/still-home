extends RefCounted
# Drive only public keys, free look and the host's usual movement input.
func supper(t,p)->bool:
	var g=t.g
	var before:int=g.trace.get('suspicion',0)
	t.tap()
	await t.wait(.48)
	if p.trial.state.phase!='blocked' or p.busy or g.locked or p.loose.global_position.distance_to(p.DROP)>.001:
		t.bad('direct pickup not blocked '+str(p.trial.state));return false
	t.tap()
	if p.trial.state.misses!=1:t.bad('repeated pickup cost');return false
	await t.approach(p.spot(),p.trial.place())
	t.tap()
	if p.trial.state.phase!='ready':t.bad('withdraw hand '+str(p.trial.aim));return false
	if t.changed:
		await t.approach(Vector3(-2.48,.19,-1.39),p.trial.KNOB)
		t.tap()
		await t.wait(.56)
		if p.trial.state.phase!='tv' or p.turn_to_tv<.78:t.bad('retune '+str(p.trial.state));return false
		await t.approach(p.spot(),p.DROP)
	else:
		t.tap()
		await t.approach(p.spot(),p.granny.eyes)
		t.tap()
		await t.wait(.23)
		if p.trial.state.phase!='rim' or not p.trial.covered:t.bad('raised bowl '+str(p.trial.state));return false
		await t.shot('c2_bowl')
		await t.approach(p.spot(),p.DROP)
	if p.trial.focus()!='drop':t.bad('no chopsticks');return false
	t.tap()
	var route:='tv' if t.changed else 'bowl'
	if g.trace.get('supper_trial',{})!={'route':route,'misses':1} or int(g.trace.suspicion)!=before+1:
		t.bad('supper trial '+str(p.trial.state));return false
	print('PASS supper ',g.trace.supper_trial,' pressure +1, old clues preserved')
	return true

func walk(t,p)->bool:
	var g=t.g
	var e=p.escape
	if not e or p.step!=6 or not g.trace.get('burn',false):t.bad('no scar');return false
	var trace:Dictionary=g.trace.duplicate(true)
	t.tap(KEY_C)
	await t.wait(.4)
	if not e.crouch or g.head.position.y>.65:t.bad('no crouch');return false
	t.tap(KEY_C)
	if '--meal-risk' in t.args:
		while e.phase!='watch' and not t.failed:await t.wait(.06)
		var start:float=e.clock
		while e.phase=='watch' and e.clock-start<2.1:
			var flat=g.body.basis.inverse()*Vector3(-.68,0,.73)
			g.test_motion=Vector2(flat.x,flat.z)
			await g.get_tree().physics_frame
		g.test_motion=Vector2.ZERO
		if e.phase!='caught':t.bad('unwatched rush '+str(e.log_rows));return false
		t.tap(KEY_R)
		if e.phase!='caught':t.bad('early retry');return false
		await t.wait(1.1)
		t.tap(KEY_R)
		await t.wait(.78)
		if e.retries!=1 or e.phase!='scar' or g.locked or g.trace!=trace or g.body.position.distance_to(e.checkpoint.feet)>.02:
			t.bad('scar checkpoint');return false
		print('PASS caught, early R refused, checkpoint and trace restored')
	var index:=0
	var path:=[Vector2(.12,-1.24),Vector2(-1.36,-1.26)]
	while p.escape and not t.failed:
		if e.phase=='caught':t.bad('crossing failed '+str(e.log_rows));return false
		g.test_motion=Vector2.ZERO
		if index<path.size() and e.phase=='eat':
			var delta:Vector2=path[index]-Vector2(g.body.position.x,g.body.position.z)
			if delta.length()<.12:index+=1
			else:
				var dir:=delta.normalized()
				g.body.rotation.y=lerp_angle(g.body.rotation.y,atan2(-dir.x,-dir.y),.22)
				var v=g.body.basis.inverse()*Vector3(dir.x,0,dir.y)
				g.test_motion=Vector2(v.x,v.z)
		await g.get_tree().physics_frame
	g.test_motion=Vector2.ZERO
	if g.trace!=trace or g.locked or e.phase!='done':t.bad('escape cleanup');return false
	print('PASS vigil crossing cycles=',e.cycle,' retries=',e.retries,' feet=',g.body.position,' retained scar')
	return true
