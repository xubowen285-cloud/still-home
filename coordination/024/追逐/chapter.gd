extends "../../023/追逐/probe.gd"
# Reuse the original chapter-one runner. Its tuning_script field replaces the
# secret object at unlock in the test scene, before movement to the dial point.
const Module=preload('village_pursuit.gd')
var thrown=false
func sample():
	super.sample()
	if active and label=='decoy' and stage=='corner' and not thrown and g.body.position.z>51.72:
		thrown=true
		key(KEY_Q)
		note('Q landing='+vec(s.lure_pos))
func scenario():
	thrown=false
	tuning_script=Module
	await start()
	check(s.get_script()==Module,'module installed before F')
	if label in ['west','east']:
		await hide()
	else:
		var site='shelter' if label=='decoy' else label
		var route={
			'shop':[39.5,2.5,34.,[Vector2(7.5,39.5),Vector2(7.5,36.5),Vector2(6.25,36.5),Vector2(6.25,34.55),Vector2(8.5,34.55)]],
			'repair':[20.45,1.6,18.,[Vector2(-9,20.45),Vector2(-9,17.5),Vector2(-10.4,17.5),Vector2(-10.4,18.9)]],
			'shelter':[50.,2.9,45.,[Vector2(-4.94,50.),Vector2(-4.94,53.65)]]
		}[site]
		stage='road';var begin=g.elapsed
		while g.body.position.z<route[0]-.39 and g.elapsed-begin<28. and s.mode!='caught':
			drive(Vector2.DOWN,g.elapsed-begin<route[1] or g.body.position.z>route[2]);await process_frame
		stop();await wait(.24);note('turn');check(s.alert and s.mode!='caught','still pursued at turn')
		for p in route[3]:
			if s.mode=='caught':break
			if site=='shelter' and p.y>52.:
				# Back away behind the end wall looking north, same turn in both trials.
				await aim(Vector3(-3.05,0,44.88))
			await go(p.x,p.y,'corner',true,5.)
		stage='hide'
		if not s.crouch and s.mode!='caught':key(KEY_C)
		check(s.cover_at(g.body.position)==site,'arrived at cover')
		note('hide')
		await until(func():return s.mode=='caught' or not s.alert,30.)
		check(not s.alert or s.mode=='caught','resolved chase')
		if s.mode=='caught':check(s.visible_player(),'caught with line of sight')
		else:check(s.escapes==1,'escape counted')
		if label=='decoy':check(thrown and s.escapes==1 and s.lead.z<48.,'stone draws pursuit north')
		if label=='shelter':check(s.mode=='caught' and s.remembered_site=='shelter','unassisted hiding exposed around wall')
		if label in ['shop','repair']:check(s.escapes==1 and s.remembered_site=='','unseen cover stays unknown')
	note('end');print('RESULT ',label,' mode=',s.mode,' escapes=',s.escapes,' min_stamina=%.2f'%low,' t=%.3f'%(g.elapsed-zero),' last=',vec(s.lead),' memory=',s.remembered_site,' checks=',s.revisits,' answered=',g.answered)
	active=false;log_file.flush();s=null;stride=null;g.queue_free();await process_frame;await process_frame
func run():
	var args=OS.get_cmdline_user_args();fps=int(args[2]);out=ProjectSettings.globalize_path('res://../coordination/024/追逐/'+args[4]).simplify_path()
	if DisplayServer.get_name()!='headless' or not '--night-test' in args or not DirAccess.dir_exists_absolute(out):quit(3);return
	print('VERSION ',Engine.get_version_info().string,' fps=',fps,' physics=',Engine.physics_ticks_per_second,' out=',out)
	log_file=FileAccess.open(out.path_join('curve.csv'),FileAccess.WRITE)
	log_file.store_line('case,stage,t,game_s,x,z,speed,meters,shift,sprint,stamina,crouch,mode,nx,nz,npc_meters,gap,visible,lx,lz,source,gate,call,answered,lost,confidence,alert,sight_x,sight_z,tired')
	process_frame.connect(sample)
	for test in args[3].split(','):
		if test not in ['west','east','repair','shop','shelter','decoy']:quit(3);return
		label=test;await scenario()
	log_file.close();print('DONE failures=',failures);quit(1 if failures else 0)
