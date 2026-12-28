extends SceneTree
var chop:=0
var spoke:=0
var errors=[]
func _initialize():call_deferred('run')
func check(v,label):
	if not v and errors.size()<12:errors.append(label)
func run():
	var c=load('res://grandma.gd').new()
	root.add_child(c)
	c.set_process(false)
	load('res://wardrobe.gd').fit(c.actor)
	var k=Node3D.new();root.add_child(k);k.name='F_菜刀'
	c.bind_kitchen(root)
	var greens=c.get_child(c.get_child_count()-1)
	var before=greens.global_transform
	c.chop.connect(func():chop+=1);c.speak.connect(func():spoke+=1)
	var dt:=1./float(OS.get_environment("STALK_FPS"))
	for name_ in ['thigh.R','shin.R','foot.R','foot.L','hand.R','hand.L']:print(name_,' ',c._point(name_))
	c.greet()
	for i in roundi(9.66/dt):c._update(dt)
	print('greeting ',c.turn,' spoken count ',spoke,' bowl ',c.bowl.global_position,' pos ',c.actor.global_position)
	var home:Vector3=c.BASE
	var first:Vector3=c.actor.global_position
	var quiet:Vector3=c.bowl.global_position
	c.stalk_at(home,Vector3.FORWARD,0.,'listen',0.);c.stalk_end()
	check(quiet.distance_to(c.bowl.global_position)<.01,'bowl pops on release')
	var peak:=0.
	for i in roundi(6./dt):
		c._update(dt)
		peak=maxf(peak,quiet.distance_to(c.bowl.global_position));quiet=c.bowl.global_position
	print('quiet max bowl step ',peak,' kitchen root ',c.global_position,' actor ',c.actor.global_position,' chops ',chop)
	check(chop>1 and c.spoken and c.requested and c.turn<0. and c.bowl.global_position.is_equal_approx(c.BOWL),'quiet did not resume')
	c.turn=7.8;c._update(0.)
	var baseline=chop
	var slips:=0.
	var pos_err:=0.
	var delta:=0.
	var heel:=0.
	var ankle:=0.
	var upsurge:=0.
	var blade
	var at:=first
	var max_angle:=0.
	var went:=0.
	var lastfoot=[Vector3.INF,Vector3.INF]
	var trace:=[]
	for part in [['listen',1.72,0.],['inspect',1.35,.57],['search',1.12,.0],['chase',1.55,2.18],['caught',1.05,0.],['return',5.,.9]]:
		var direction:=Vector3(.92,0,.38).normalized()
		for i in roundi(part[1]/dt):
			var prior:Transform3D=c.actor.global_transform
			if part[0]=='return':
				direction=at.direction_to(home)
				at=at.move_toward(home,part[2]*dt)
			else:at+=direction*part[2]*dt
			c.stalk_at(at,direction,part[2],part[0],dt)
			c._update(dt)
			if not blade:blade=k.global_transform
			check(blade.is_equal_approx(k.global_transform),'blade drift')
			check(greens.global_transform.is_equal_approx(before),'greens drift')
			check(c.global_position.is_equal_approx(at),'root mismatch')
			check(c.actor.global_transform.is_finite(),'bad actor')
			if part[0]!='listen':
				check(c.bowl.global_position.is_equal_approx(c.BOWL),'bowl drift')
				for leg in 2:
					var name_='foot.R' if leg==0 else 'foot.L'
					var actual:Vector3=c.actor.to_global(c.sk.get_bone_global_pose(c.joints[name_]).origin)
					var desired:Vector3=c.stalk.planted[leg]
					desired.y=at.y+c._point(name_).y
					if c.stalk.swing!=leg:
						pos_err=maxf(pos_err,actual.distance_to(desired))
						if lastfoot[leg].is_finite():slips=maxf(slips,lastfoot[leg].distance_to(actual))
						lastfoot[leg]=actual
					else:lastfoot[leg]=Vector3.INF
					heel=minf(heel,actual.y-desired.y)
					ankle=maxf(ankle,actual.y-desired.y)
				delta=maxf(delta,prior.origin.distance_to(c.actor.global_position))
				max_angle=maxf(max_angle,prior.basis.get_rotation_quaternion().angle_to(c.actor.global_basis.get_rotation_quaternion()))
		print(part[0],' ',at,' actor ',c.actor.global_position,' drift ',pos_err,' slide ',slips)
	check(chop==baseline,'cutting away from stove')
	c.stalk_end()
	for i in roundi(4.5/dt):c._update(dt)
	check(chop>baseline and spoke==1 and c.turn<0. and c.spoken and c.bowl.global_position.is_equal_approx(c.BOWL),'resume')
	print('return ',c.actor.global_position,' chops ',chop,' spoken ',spoke,' shoe error ',pos_err,' slide ',slips,' leg y range ',heel,' to ',ankle,' actor peak step ',delta,' peak angle ',max_angle)
	# Interrupt at maximum blade lift, then move and recover.
	c.beat=0;c.period=.39-.355*.34;c._update(0.)
	var raised=k.global_transform
	var prior_y=(raised*Vector3(0,.071,.014)).y
	for i in roundi(1.72/dt):
		c.stalk_at(home,Vector3.RIGHT,0.,'listen',dt)
		var h=(k.global_transform*Vector3(0,.071,.014)).y
		check(h<=prior_y+.0001,'knife rose while laying down');prior_y=h
	var blade_on_board=k.global_transform
	for i in roundi(1.33/dt):
		c.stalk_at(home+Vector3.RIGHT*i*dt,Vector3.RIGHT,1.,'inspect',dt)
		check(k.global_transform.is_equal_approx(blade_on_board),'knife moved when away')
		check(c.bowl.global_position.is_equal_approx(c.BOWL),'dish moved')
		check(greens.global_transform.is_equal_approx(before),'onions moved')
	c.stalk_end()
	check(c.actor.global_position.is_equal_approx(home),'respawn at stove')
	print('raised knife edge ',(raised*Vector3(0,.071,.014)).y,' resting ',prior_y)
	print('errors ',errors)
	quit(0 if errors.is_empty() else 1)

