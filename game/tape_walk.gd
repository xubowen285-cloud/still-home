# Night walk test. Drive normal inputs at the CRT, using reference-frame
# coordinates rather than reading the answer from the runtime hit test.
extends RefCounted

func solve(runner,p)->bool:
	runner.mark('tape compare')
	var q=p.puzzle
	var g=runner.g
	while not q.played and runner.since<22.:
		await runner.wait(.075)
	if not q.played or p.state!='hall' or g.locked or not is_equal_approx(p.tvglow.light_energy,.006):
		runner.bad('first tape blackout');return false
	if p._target()!='tv':
		await runner.approach(Vector3(-1.88,.19,-2.2),p.TV)
	runner.tap()
	if p.state!='film' or not p.paused:
		runner.bad('return to CRT');return false
	for item in [[14.25,KEY_3,Vector2(301,254)],[10.4,KEY_2,Vector2(397,369)],[5.32,KEY_1,Vector2(287,190)]]:
		runner.key(KEY_R)
		while p.state=='film' and p.seconds>item[0]+.075 and runner.since<38.:
			await runner.get_tree().process_frame
		runner.key(KEY_R,false)
		await runner.wait(.12)
		if p.state!='film' or not p.paused or absf(item[0]-p.seconds)>.35:
			runner.bad('seek to '+str(item[0]));return false
		var motion:=InputEventMouseMotion.new()
		motion.relative=(item[2]-q.pointer)*q.FRAME.x/q.IMAGE.x/g.sensitivity
		g._input(motion)
		runner.tap(item[1])
		await runner.wait(.49)
		if item[1]==KEY_3:await runner.shot('tape_wrist')
	if q.pins.size()!=3 or not q.compared:
		runner.bad('tape comparison');return false
	await runner.shot('tape_evidence')
	runner.tap(KEY_F)
	if not q.solved or p.state!='after' or g.locked or q.mistakes>0:
		runner.bad('tape deduction');return false
	print('PASS TAPE three marks, meaningful rewind, V09 and release')
	return true
