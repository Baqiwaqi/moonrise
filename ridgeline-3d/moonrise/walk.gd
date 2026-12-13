extends RefCounted
const Route=preload("res://route.gd")
const Footsteps=preload("res://moonrise/footsteps.gd")
var stride=.72
var planted=[Vector3.INF,Vector3.INF]
var stance:Callable
var powder=0.
var steering_rate=0.
var guide_turn=0.
var heading=Vector3.FORWARD
var ahead=Vector3.FORWARD
var footfalls=0
var voices=[]
var last_surface=-1
var last_boot=Vector3.ZERO
var packed=[]
var stone=[]
var deck=[]
var soft=[]
var samples=[]
var powder_bursts=[]

func build(g):
	stance=ground_contact.bind(g)
	for k in 4:
		packed.append(Footsteps.make(Footsteps.PACKED,k))
		soft.append(Footsteps.make(Footsteps.POWDER,k))
		deck.append(Footsteps.make(Footsteps.TIMBER,k))
		stone.append(Footsteps.make(Footsteps.COBBLES,k))
	samples=[packed,soft,deck,stone]
	# Keep the climbing and sky sounds independent of the last surface.
	g.sounds.steps=packed
	for i in 2:
		var voice=AudioStreamPlayer.new()
		g.sounds.add_child(voice)
		voices.append(voice)
		var dust=g.chalk.duplicate()
		dust.emitting=false
		dust.amount=14
		dust.lifetime=.4
		dust.explosiveness=.98
		dust.gravity=Vector3(0,-4.,0)
		dust.direction=Vector3(0,1.,.35)
		dust.spread=52.
		dust.initial_velocity_min=.28
		dust.initial_velocity_max=1.13
		dust.color_ramp=Gradient.new()
		dust.color_ramp.colors=PackedColorArray([Color("eefaffcf"),Color("accfff00")])
		g.add_child(dust)
		powder_bursts.append(dust)

func reset():
	planted.fill(Vector3.INF)
	stride=.72
	powder=0.
	steering_rate=0.
	guide_turn=0.
	heading=Vector3.FORWARD
	ahead=heading
	footfalls=0
	last_surface=-1
	quiet(true)
	for dust in powder_bursts: dust.emitting=false

# Match the snow coverage in powder.gdshader, including the paths
# through Pinewatch and Snowfinch and both cobbled lanes in the village.
func plaza(x,d):
	return (1.-smoothstep(4.,8.,absf(x)))*smoothstep(-3.,.5,-d)

func paving(x,d):
	var lane=minf(absf(x-.29*sin(d*.8)),absf(-d-4.-.46*x))
	return 1.-smoothstep(.72,1.43,lane)

func snow(g,x,d):
	if g.on_pier(x,d): return 0.
	var width=lerpf(6.7+.56*sin(d*.57),4.8,Route.exposure(d))
	var outside=absf(x-Route.center(d))/width
	if d>=4. and d<=133.: outside=minf(outside,absf(x-Route.path_x(Route.WEST,d))*.2)
	if d>=10. and d<=133.: outside=minf(outside,absf(x-Route.path_x(Route.EAST,d))*.2)
	var cover=smoothstep(.239,.5,outside)
	cover=minf(cover,1.-smoothstep(.03,.93,g.trails.woods.weight(x,d)))
	return lerpf(cover,1.-paving(x,d),plaza(x,d))

func steering(g):
	var steer=Vector3(g.key(KEY_D)-g.key(KEY_A),0,g.key(KEY_S)-g.key(KEY_W))
	if g.town.mode==g.town.RUSH:
		steer+=Vector3(g.key(KEY_RIGHT)-g.key(KEY_LEFT),0,g.key(KEY_DOWN)-g.key(KEY_UP))
	return steer

func step(g,dt):
	var trails=g.trails
	var steer=steering(g)
	var manual=steer.length_squared()>0.
	var start=g.hiker.position
	var p=Vector2(start.x,-start.z)
	var d=p.y
	var center=0. if d<0. else Route.center(d)
	var distance=absf(center-p.x)
	powder=lerpf(powder,snow(g,p.x,d),1.-exp(-dt*6.))
	var dir=steer.normalized().rotated(Vector3.UP,g.yaw)
	if manual or (trails.returning and g.follow.is_empty()): trails.stop()
	var follow=not g.follow.is_empty() and not manual and not g.at_launch()
	if follow and g.entered():
		trails.stop()
		g.begin_climb()
		return
	if follow and not trails.returning and distance>2.65: trails.rejoin(p,g.band)
	var using_path=trails.touring or trails.returning
	if using_path and p.distance_to(trails.path[-1])<.67:
		trails.stop()
		using_path=false
	if not g.guided or g.dragging or g.clock<=g.look_until: guide_turn=0.
	g.guided=follow or using_path
	if g.guided:
		var aim:Vector2
		var horizon:Vector2
		if using_path:
			aim=trails.aim(p,1.53)
			horizon=trails.aim(p,4.76)
		else:
			var goal=minf(-g.wall-1.6 if g.band<3 else Route.PEAK.y,d+1.32)
			aim=Vector2(0. if goal<0. else Route.center(goal),goal)
			horizon=Vector2(0. if d+5.<0. else Route.center(d+5.),d+5.)
		dir=Vector3(aim.x-p.x,0,d-aim.y).normalized()
		ahead=Vector3(horizon.x-p.x,0,d-horizon.y).normalized()
		if not g.dragging and g.clock>g.look_until and ahead.length_squared()>.01:
			var facing=atan2(-ahead.x,-ahead.z)
			if not using_path and not g.eyes:
				facing=lerp_angle(facing,.56,Route.exposure(d)*.72)
			var turn=angle_difference(g.yaw,facing)
			# Ramp into the turn when a walk starts behind the camera.
			var yaw_rate=clampf(turn*3.,-1.61,1.61)
			guide_turn=lerpf(guide_turn,yaw_rate,1.-exp(-dt*10.))
			g.yaw+=clampf(guide_turn*dt,minf(0.,turn),maxf(0.,turn))
			var view_point=start+ahead*2.25
			var hill=(g.walking_height(view_point.x,-view_point.z)-start.y)/2.25
			if g.on_pier(p.x,d): hill=0.
			var pitch_target=.078-.37*clampf(hill,-.5,.57)-.055*Route.exposure(d)
			g.pitch=lerpf(g.pitch,pitch_target,1.-exp(-dt*1.65))
	elif manual:
		ahead=dir
	var sample=start+dir*.53
	var grade=clampf((g.walking_height(sample.x,-sample.z)-start.y)/.53,-1.15,1.15)
	var rate=2.24 if not follow else 2.71
	# A held sprint against the pier edge shouldn't drain stamina.
	var running=Input.is_key_pressed(KEY_SHIFT) and not Input.is_key_pressed(KEY_CTRL)
	running=running and dir.length_squared()>.01 and g.velocity.length_squared()>.01
	var fast=g.story.exert(dt,running,19. if g.town.mode==g.town.RUSH else 11.,14. if manual else 22.)
	if fast: rate=4.82
	if Input.is_key_pressed(KEY_CTRL): rate=1.18
	if manual and steer.z>0.: rate*=.8
	if using_path:
		rate*=lerpf(.43,1.,smoothstep(.65,1.98,p.distance_to(trails.path[-1])))
	if using_path and not g.dragging and g.clock>g.look_until:
		rate*=lerpf(.29,1.,smoothstep(-.86,.62,dir.dot(Vector3.FORWARD.rotated(Vector3.UP,g.yaw))))
	rate*=clampf(1.-.53*maxf(0.,grade)-.32*maxf(0.,-grade-.34),.47,1.)*(1.-.23*powder)
	if g.town.mode==g.town.RUSH: rate=7.6 if fast else 5.8
	elif dir!=Vector3.ZERO:
		# Let the hips lead a reversal instead of running backwards
		# at full speed for the first two strides.
		var facing=-g.hiker.basis.z
		rate*=lerpf(.29,1.,smoothstep(-.86,.52,facing.dot(dir)))
	# Exponential response, with faster braking on release and reversals.
	var braking=dir==Vector3.ZERO or dir.dot(g.velocity)<0.
	var response=15.8 if braking else (9.4 if rate<3. else 6.7)
	g.velocity=g.velocity.lerp(dir*rate,1.-exp(-dt*response))
	if braking and g.velocity.length_squared()<.0009: g.velocity=Vector3.ZERO
	var target=start+g.velocity*dt
	if g.town.mode==g.town.RUSH:
		var origin=g.town.Sites.MEADOW
		target.x=origin.x+clampf(target.x-origin.x,-9.24,8.48)
		target.z=origin.z+clampf(target.z-origin.z,-1.89,11.38)
	for ob in g.nearby.get(g.cell(target),[]):
		var diff=Vector3(target.x-ob.x,0,target.z-ob.z)
		if diff.length_squared()>=ob.y*ob.y: continue
		var normal=diff.normalized()
		target+=normal*(ob.y-diff.length())
		if g.velocity.dot(normal)<0.: g.velocity=g.velocity.slide(normal)
	g.hiker.position=g.constrain(target)
	# The boundary at the end of the pier can stop a walk just like a
	# rock. Discard only the blocked component so sliding along it works.
	var push=g.hiker.position-target
	push.y=0.
	if push.length_squared()>.0000001 and push.dot(g.velocity)<0.:
		g.velocity=g.velocity.slide(push.normalized())
	var actual=g.hiker.position-start
	actual.y=0.
	var speed=actual.length()/dt
	g.trailed+=actual.length()
	if g.guided:
		trails.stalled=trails.stalled+dt if speed<.24 else 0.
		if trails.stalled>.74:
			if trails.touring: trails.stop()
			else: trails.rejoin(p,g.band)
	if speed>.06:
		heading=actual.normalized()
		var turn=angle_difference(g.hiker.rotation.y,atan2(-heading.x,-heading.z))
		var turn_limit=6.9 if g.guided else 9.
		steering_rate=lerpf(steering_rate,clampf(turn*10.,-turn_limit,turn_limit),1.-exp(-dt*(15. if g.guided else 22.)))
		g.hiker.rotation.y+=clampf(steering_rate*dt,minf(0.,turn),maxf(0.,turn))
		g.lean=lerpf(g.lean,clampf(turn,-.65,.65),1.-exp(-dt*7.))
	else:
		g.lean=move_toward(g.lean,0.,dt*3.)
		steering_rate=0.
	g.update_location()
	animate(g,dt,speed,grade)
	if manual or g.guided: g.home=false

func ground_contact(local_foot,index,swing,g):
	var h=g.hiker
	var world=h.transform*local_foot
	if swing>.39 or g.moving<.12: planted[index]=Vector3.INF
	elif planted[index]==Vector3.INF: planted[index]=world
	else:
		# Correct small lateral slips on bends. Release the contact
		# gradually at toe-off or when the player stops mid-stride.
		var correction=planted[index]-world
		correction.y=0.
		var weight=(1.-smoothstep(.0,.39,swing))*smoothstep(.12,.79,g.moving)
		world+=correction.limit_length(.135)*weight
	if g.on_pier(h.position.x,-h.position.z):
		world.x=maxf(world.x,g.Scenery.TIP+.082)
		world.z=clampf(world.z,-Route.LAKE.y-g.Scenery.HALF+.072,-Route.LAKE.y+g.Scenery.HALF-.072)
	var result=h.transform.affine_inverse()*world
	var side=2*index-1
	result.x=side*clampf(result.x*side,.066,.26)
	return result

func animate(g,dt,speed,grade):
	var old=floori(g.walk_cycle/PI)
	var p=g.hiker.position
	var steep=Route.scramble(p.x,-p.z)*smoothstep(.41,.89,grade)
	g.brace=lerpf(g.brace,steep,1.-exp(-dt*7.))
	g.moving=lerpf(g.moving,smoothstep(.03,1.05,speed),1.-exp(-dt*12.))
	g.slope=lerpf(g.slope,clampf(grade,-.54,.54)*g.moving,1.-exp(-dt*6.8))
	var reach=lerpf(.58,.8,smoothstep(.82,2.65,speed))+.51*smoothstep(2.65,4.8,speed)
	reach*=(1.-.18*absf(g.slope))*(1.-.27*g.brace)
	stride=lerpf(stride,reach,1.-exp(-dt*8.))
	g.walk_cycle=fposmod(g.walk_cycle+PI*dt*speed/stride,TAU)
	g.hiker.walk(g.clock,g.walk_cycle,g.moving,true,g.walking_height,stride,g.slope,g.lean,g.brace,stance)
	if old!=floori(g.walk_cycle/PI):
		land(g,old,speed)

func quiet(silent):
	if silent:
		for voice in voices: voice.stop()

func surface_at(g,boot):
	var x=boot.x
	var d=-boot.z
	if g.on_pier(x,d) and boot.y<g.Scenery.DECK+.035: return Footsteps.TIMBER
	if plaza(x,d)*paving(x,d)>.53: return Footsteps.COBBLES
	return Footsteps.POWDER if snow(g,x,d)>.50 else Footsteps.PACKED

func land(g,index,speed):
	var boot=g.hiker.boots[index].global_position
	last_boot=boot
	last_surface=surface_at(g,boot)
	footfalls+=1
	var pressure=smoothstep(.56,3.8,speed)
	if not g.sounds.muted:
		var voice=voices[index]
		var bank=samples[last_surface]
		# Vary the contact on each side so the pattern doesn't alternate
		# between just two samples. Pitch and volume are set before play().
		voice.stream=bank[(footfalls+(footfalls>>2))%bank.size()]
		voice.pitch_scale=.966+.066*pressure+.045*sin(footfalls*2.39)
		voice.volume_db=lerpf(-6.,1.,pressure)
		voice.play()
	if last_surface==Footsteps.TIMBER or last_surface==Footsteps.COBBLES: return
	var depth=snow(g,boot.x,-boot.z)
	g.winter.stamp(boot,-g.hiker.basis.z,lerpf(.52,1.,depth))
	var puff=powder_bursts[index]
	puff.position=boot+Vector3.UP*.04
	puff.scale_amount_max=(.49+depth*1.17)*(.64+.55*pressure)
	puff.restart()
	puff.emitting=true
