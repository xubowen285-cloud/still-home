extends "probe.gd"
# Same village-to-dial path, then inject extra time for turning to the door.
func scenario():
	await start()
	await go(0,9.17,'exit',true)
	var extra=label.to_float()/1000.
	stage='turn';await aim(g.GATE);await wait(extra)
	var request=g.elapsed-zero
	key(KEY_R);await wait(.55)
	var closed=not g.gate_open
	print('WINDOW ms=',label,' request=%.3f'%request,' closed=',closed,' note=',s.gate_note,' npc=',vec(s.feet),' player=',vec(g.body.position))
	check(not g.opening and (closed or s.gate_note!=''),'resolved turn')
	if not closed:
		stage='fallback'
		while s.mode!='caught' and g.body.position.z<50. and g.elapsed-zero<25.:
			drive(Vector2.DOWN,true);await process_frame
		stop();await until(func():return not s.alert or s.mode=='caught',25.)
		print('FALLBACK ms=',label,' mode=',s.mode,' escapes=',s.escapes,' pos=',vec(g.body.position))
	active=false;log_file.flush();s=null;stride=null;g.queue_free();await process_frame;await process_frame
