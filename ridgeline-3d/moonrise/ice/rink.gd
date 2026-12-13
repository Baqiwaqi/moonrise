extends Node3D

const Host=preload("res://moonrise/town/host.gd")
const CENTRE=Vector3(-25.25,.65,-28.)
const LIMIT=7.04
const COURSE=[Vector2(3.9,-4.3),Vector2(-1.3,-5.65),Vector2(-5.65,-1.7),Vector2(-2.8,3.8),Vector2(1.46,1.),Vector2(3.,5.),Vector2(6.12,.35)]
const START=Vector2(5.96,.4)
var people=[]
var lanes=[]
var passing=[0,0,0]
var swerve=[0.,0.,0.]
var drive=0.
var snowplough=0.
var companion=-1
var skates=[]
var traces
var skaters=PackedVector4Array()
var head=0
var last=[]
var gates=[]
var offset=START
var speed=Vector2.ZERO
var pace=0.
var racing=false
var elapsed=0.
var started=false
var count=0
var finished=false
var local_time=0.
var finish_age=0.
var steering=0.
var focus=Vector3.ZERO
var course_view=0.
var preview
var shavings=[]
var sparks=[]
var chat_time=0.
var shot=Transform3D.IDENTITY
var return_blend=0.
var best=false

func world(p):
	return CENTRE+Vector3(p.x,.079,p.y)

func blades(h):
	var pair=[]
	for shoe in h.boots:
		var steel=h.part(shoe,"box","a8deef",Vector3(0,-.045,-.06),Vector3(.026,.08,.374))
		h.part(steel,"box","223154",Vector3(0,.35,0),Vector3(2.4,.42,.8))
		pair.append(steel)
	return pair

func build(g):
	var s=g.town.square
	s.add_child(self)
	for i in 3:
		var h=Host.new()
		add_child(h)
		h.dress(i)
		blades(h)
		people.append(h)
		lanes.append(i*2.15)
	skates=blades(g.hiker)
	for blade in skates:
		blade.hide()
		var chips=g.chalk.duplicate()
		chips.amount=16
		chips.lifetime=.32
		chips.explosiveness=.74
		chips.spread=35.
		chips.gravity=Vector3.DOWN*8.2
		chips.initial_velocity_min=.64
		chips.initial_velocity_max=2.1
		chips.color_ramp=Gradient.new()
		chips.color_ramp.colors=PackedColorArray([Color("efffff"),Color("92d6ff00")])
		add_child(chips)
		shavings.append(chips)
	for i in 4:
		last.append(Vector3.INF)
		last.append(Vector3.INF)
		skaters.append(Vector4(1000.,1000.,0.,0.))
	shadow_player(false)
	var field=MultiMeshInstance3D.new()
	add_child(field)
	traces=MultiMesh.new()
	traces.transform_format=MultiMesh.TRANSFORM_3D
	var mark=BoxMesh.new()
	mark.size=Vector3(.018,.002,1.)
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color("c4ffff5a")
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mark.material=mat
	traces.mesh=mark
	traces.instance_count=320
	field.multimesh=traces
	field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in COURSE.size():
		var marker=Node3D.new()
		add_child(marker)
		marker.position=world(COURSE[i])
		var ring=TorusMesh.new()
		ring.inner_radius=1.01
		ring.outer_radius=1.093
		ring.rings=40
		ring.ring_segments=6
		s.obj(marker,ring,Vector3.ZERO,Color("ffd575"),true)
		var orb=Node3D.new()
		marker.add_child(orb)
		for j in 3:
			var ray=BoxMesh.new()
			ray.size=Vector3(.055,.56,.055)
			s.obj(orb,ray,Vector3.ZERO,Color("fff6b0"),true).rotation.z=j*PI/3.
		s.Spirit.halos(orb,[[Vector3.ZERO,2.42,Color("ff902e")]],.66)
		gates.append([marker,orb])
		marker.hide()
	# A broken silver arc previews just the exit of the current turn.
	preview=Node3D.new()
	add_child(preview)
	for i in 12:
		var angle=i*TAU/12.
		var arc=BoxMesh.new()
		arc.size=Vector3(.34,.026,.046)
		s.obj(preview,arc,Vector3(sin(angle),0,cos(angle)),Color("95e6ff"),true).rotation.y=angle
	for i in 6:
		sparks.append(s.bulb(preview,Vector3.ZERO,.058,Color("d1f6ff")))
	preview.hide()
	neighbors(g,0.)

func shadow_player(on):
	for blade in skates: blade.visible=on
	for chips in shavings: chips.emitting=false
	skaters[3]=Vector4(1000.,1000.,0.,0.)
	last[6]=Vector3.INF
	last[7]=Vector3.INF

func reset(g,race):
	racing=race
	course_view=float(race)
	return_blend=0.
	shadow_player(true)
	finished=false
	best=false
	count=0
	elapsed=0.
	started=false
	finish_age=0.
	pace=0.
	drive=0.
	snowplough=0.
	companion=-1
	steering=0.
	offset=START
	speed=Vector2.ZERO
	g.hiker.position=world(offset)
	g.hiker.rotation=Vector3(0,.54,0)
	pose(g.hiker,0.,0.,0.)
	focus=g.hiker.position
	frame(g,0.)
	markers(g.clock)

func free_skate():
	# Ending a lap never moves the player, stops a glide or refills stamina.
	racing=false
	started=false
	finished=false
	elapsed=0.
	count=0
	markers(0.)

func leave():
	shadow_player(false)
	free_skate()

func pose(h,phase,power,lean,stop=0.):
	var feet=[]
	var hands=[]
	var sway=.079*sin(phase)*power
	for side in [-1,1]:
		var f=sin(phase)*side
		# The outside blade pushes along the ice and lifts on its return.
		var push=maxf(0.,f)*power
		var lift=maxf(0.,-cos(phase)*side)*push
		feet.append(Vector3(side*(.132+.337*push+.168*stop),.235*lift,.36*push-.11*power-.12*stop))
		hands.append(Vector3(side*(.43+.195*power+.25*stop)+sway,.972+.23*power+.13*side*lean,-.17-.245*f*power-.17*stop))
	h.pose(Vector3(-sway-.111*lean,.87-.104*power+.027*power*cos(phase*2.)-.128*stop,.068*stop),feet,hands,.22*lean+.09*sway,false,.008*sin(phase),true)
	h.chest.rotation.x=-.1-.27*power-.16*stop
	h.chest.rotation.y=-.14*cos(phase)*power
	h.head.rotation.y=lean*.25
	for k in 2: h.boots[k].rotation.y=(1.-k*2.)*(.09+.28*power-.54*stop)

func scratch(i,h):
	var p=h.position-Vector3.UP*.068
	skaters[i]=Vector4(p.x,p.z,sin(h.rotation.y),cos(h.rotation.y))
	# Keep a separate contact point for each blade. A lifted skate leaves
	# a break, and the next line starts exactly where it sets down again.
	for k in 2:
		var j=i*2+k
		var boot=h.boots[k]
		if boot.position.y>.039:
			last[j]=Vector3.INF
			continue
		var blade=h.transform*boot.position
		blade.y=p.y
		var diff=blade-last[j]
		if diff.length_squared()<.032: continue
		if diff.length_squared()<1.:
			var direction=diff.normalized()
			var basis=Basis(direction.cross(Vector3.UP),Vector3.UP,-direction*(diff.length()+.018))
			traces.set_instance_transform(head,Transform3D(basis,(blade+last[j])*.5))
			head=(head+1)%traces.instance_count
		last[j]=blade

func course_point(i,t):
	var a=lanes[i]+t*[.48,.57,.72][i]+.12*sin(t*.97+i)
	var r=[6.23,4.62,2.88][i]+.32*cos(3.*a-.27*t)+.18*sin(2.*a+i)
	return Vector2(r*cos(a),r*.92*sin(a))+.21*Vector2(cos(.77*t+i),sin(.4*t))

func neighbors(g,dt):
	visible=g.phase=="skate" or (g.hiker.position-CENTRE).length_squared()<1650.
	if not visible: return
	local_time+=dt
	for i in 3:
		var h=people[i]
		var p=course_point(i,local_time)
		var velocity=(course_point(i,local_time+.04)-p)/.04
		var tangent=velocity.normalized()
		var radial=Vector2(tangent.y,-tangent.x)
		var goal=0.
		if g.phase=="skate":
			var gap=p-offset
			var relative=velocity-speed
			var lead=clampf(-gap.dot(relative)/maxf(.01,relative.length_squared()),0.,.32)
			var approach=gap+relative*lead
			if gap.length()>2.78:
				passing[i]=0
			elif passing[i]==0:
				# Look around the bend before committing to a passing side.
				# A tangent alone puts skaters inside tight turns in the way.
				var nearest=gap
				var normal=radial
				for j in range(1,6):
					var t=j*.19
					var ahead=course_point(i,local_time+t)
					var separation=ahead-(offset+speed*t)
					if separation.length_squared()<nearest.length_squared():
						nearest=separation
						normal=ahead.normalized()
				passing[i]=1 if nearest.dot(normal)>0. and offset.length()<LIMIT-1.08 else -1
			if passing[i]!=0:
				var clearance=clampf(1.13-passing[i]*gap.dot(radial),0.,1.43)
				goal=passing[i]*clearance*(1.-smoothstep(.85,2.3,approach.length()))
		var next=lerpf(swerve[i],goal,1.-exp(-dt*8.))
		swerve[i]=move_toward(swerve[i],next,dt*3.55)
		p=(p+radial*swerve[i]).limit_length(LIMIT)
		# The inside lane gives way when two skaters converge.
		if i>0:
			var outer=people[i-1].position-CENTRE
			var separation=p-Vector2(outer.x,outer.z)
			if separation.length_squared()<1.:
				p-=p.normalized()*(1.-separation.length())
		if g.phase=="skate":
			# A last-minute cut across a lane can defeat the longer prediction.
			# Slide the villager around the crossing, leaving the player in control.
			var separation=p-offset
			if separation.length_squared()<1.44:
				var across=(velocity-speed).orthogonal().normalized()
				var side=separation.dot(across)
				if absf(side)<.16: side=(Vector2(h.position.x-CENTRE.x,h.position.z-CENTRE.z)-offset).dot(across)
				if side<0.: across=-across
				var bend=1.-smoothstep(.0,1.2,separation.length())
				var away=(separation+across*bend*.6).normalized()
				p=(offset+away*maxf(.79,separation.length())).limit_length(LIMIT)
				if p.distance_squared_to(offset)<.49:
					# At the bank only a tangential pass has enough room.
					var bank=offset.normalized().orthogonal()
					if bank.dot(away)<0.: bank=-bank
					p=(offset+bank*.79).limit_length(LIMIT)
		if dt>0.:
			var motion=world(p)-h.position
			if motion.length_squared()>.000001:
				var yaw=atan2(-motion.x,-motion.z)
				h.rotation.y=lerp_angle(h.rotation.y,yaw,1.-exp(-dt*9.))
		else: h.rotation.y=atan2(-tangent.x,-tangent.y)
		h.position=world(p)
		var power=.37+.5*smoothstep(-.86,.36,sin(local_time*1.41+i*2.))
		pose(h,local_time*(3.52+.22*i)+i*.81,power,-.36+.19*sin(2.2*local_time+i))
		h.gear.hide()
		scratch(i,h)
	g.waypoints.lake.surface.set_shader_parameter("skaters",skaters)

func nearby():
	if racing: return -1
	# Keep the speaker stable if two villagers pass at the same time.
	var p=world(offset)
	if companion>=0 and people[companion].position.distance_to(p)<3.85:
		return companion
	var distance=3.45
	companion=-1
	for i in people.size():
		var d=people[i].position.distance_to(p)
		if d<distance:
			distance=d
			companion=i
	return companion

func markers(t):
	preview.visible=racing and count+1<COURSE.size()
	if preview.visible:
		preview.position=world(COURSE[count+1])+Vector3.UP*.016
		var to_light=world(COURSE[count])-world(COURSE[count+1])
		var margin=1.26/to_light.length()
		for j in sparks.size():
			var u=(j+.5)/sparks.size()
			sparks[j].position=to_light*lerpf(1.-margin,margin,u)
			var pulse=.5+.5*cos(TAU*(u-.95*t))
			sparks[j].scale=Vector3.ONE*(.45+.84*pulse)
	for i in gates.size():
		var active=racing and i==count and not finished
		gates[i][0].visible=active
		if active:
			var orb=gates[i][1]
			orb.position.y=.99+.13*sin(3.3*t)
			orb.rotation=Vector3(-.69,.06,.6*t)

func move(g,dt,steer,boost,brake):
	var story=g.story
	var dir=steer.normalized()
	# Pressing straight into the bank shouldn't keep spending stamina.
	if offset.length()>=LIMIT-.025:
		var normal=offset.normalized()
		if dir.dot(normal)>.96: dir=Vector2.ZERO
	var pushing=not brake and not finished and dir!=Vector2.ZERO
	drive=lerpf(drive,float(pushing),1.-exp(-dt*7.))
	var fast=story.exert(dt,boost and pushing,27.,19.)
	if racing and not finished:
		started=started or pushing
		if started: elapsed+=dt
	if finished: finish_age+=dt
	var stopping=brake or finished
	var pressure=smoothstep(.03,1.3,speed.length()) if stopping else 0.
	snowplough=lerpf(snowplough,pressure,1.-exp(-dt*13.))
	if stopping:
		speed=(speed*exp(-4.3*dt)).move_toward(Vector2.ZERO,3.8*dt)
	elif pushing:
		var target=7.7 if fast else 5.2
		var angle=speed.angle_to(dir)
		if speed.length()<.8 or absf(angle)>2.35:
			# A deliberate reversal checks the old glide before pushing off.
			speed=speed.move_toward(dir*target,22.*dt)
		else:
			# Roll the edge into the arc without braking both axes.
			var turn=clampf(angle*(1.-exp(-7.6*dt)),-5.7*dt,5.7*dt)
			var glide=speed.length()*exp(-.105*absf(turn))
			speed=speed.rotated(turn).normalized()*lerpf(glide,target,1.-exp(-dt*3.15))
	else:
		speed=(speed*exp(-.43*dt)).move_toward(Vector2.ZERO,.25*dt)
	offset+=speed*dt
	if offset.length()>LIMIT:
		var n=offset.normalized()
		offset=n*LIMIT
		if speed.dot(n)>0.: speed=speed.slide(n)*exp(-.36*dt)
	if speed.length()>.15:
		var turn=angle_difference(g.hiker.rotation.y,atan2(-speed.x,-speed.y))
		g.hiker.rotation.y+=turn*(1.-exp(-dt*9.5))
		steering=lerpf(steering,clampf(1.45*turn,-1.,1.),1.-exp(-dt*8.))
	else: steering*=exp(-dt*7.)
	pace+=dt*(2.1+.63*speed.length())
	g.hiker.position=world(offset)
	if racing and not finished and offset.distance_to(COURSE[count])<1.09:
		g.sounds.tone(392.*pow(2.,float(count)/6.),.54)
		g.chalk.position=g.hiker.position+Vector3.UP*.6
		g.chalk.restart()
		g.chalk.emitting=true
		count+=1
		if count==COURSE.size():
			finished=true
			elapsed=maxf(.01,roundf(elapsed*100.)/100.)
			best=story.lap<=0. or elapsed<story.lap
			if best: story.lap=elapsed
			story.save(g)
			g.town.fanfare(g)

func tick(g,dt):
	var steer=Vector2(g.key(KEY_D)-g.key(KEY_A)+g.key(KEY_RIGHT)-g.key(KEY_LEFT),g.key(KEY_S)-g.key(KEY_W)+g.key(KEY_DOWN)-g.key(KEY_UP))
	var brake=Input.is_key_pressed(KEY_CTRL)
	var boost=Input.is_key_pressed(KEY_SHIFT)
	var spray=brake and snowplough<.08 and speed.length()>1.65 and not finished
	var steps=maxi(1,ceili(90.*dt))
	for i in steps: move(g,dt/steps,steer,boost,brake)
	g.story.audio.glide(g,dt,speed.length(),pace,steering,drive,snowplough)
	pose(g.hiker,pace,smoothstep(.04,4.6,speed.length())*(.12+.88*drive)*(1.-snowplough),steering,snowplough)
	if spray:
		for i in 2:
			var chips=shavings[i]
			chips.position=g.hiker.transform*g.hiker.boots[i].position
			chips.direction=g.hiker.basis*Vector3(i*2.-1.,1.16,-.6)
			chips.restart()
			chips.emitting=true
	scratch(3,g.hiker)
	neighbors(g,dt)
	markers(g.clock)
	frame(g,dt)

func frame(g,dt):
	var center=world(Vector2.ZERO)
	var lead=Vector3(speed.x,0.,speed.y)*.105
	var target=g.hiker.position.lerp(center,.16)+Vector3.UP*.66+lead
	if racing:
		var goal=world(COURSE[mini(count,COURSE.size()-1)])
		# Ease the framing toward the exit while the skater approaches the light.
		if count+1<COURSE.size():
			var near_light=1.-smoothstep(1.09,4.35,g.hiker.position.distance_to(goal))
			goal=goal.lerp(world(COURSE[count+1]),near_light)
		target=center.lerp(g.hiker.position,.31)+(goal-center)*.22+Vector3.UP*.08+Vector3.BACK*1.14
	focus=focus.lerp(target,1.-exp(-dt*6.2)) if dt>0. else target
	course_view=move_toward(course_view,float(racing),dt*2.35)
	var free=Vector3(0,3.14,6.14)
	g.camera.position=focus+free.lerp(Vector3(0,9.46,7.68),smoothstep(0.,1.,course_view))
	g.camera.look_at(focus)
	g.camera.fov=62.
	if return_blend>0.:
		return_blend=maxf(0.,return_blend-dt*2.36)
		g.camera.transform=g.camera.transform.interpolate_with(shot,smoothstep(0.,1.,return_blend))

func begin_chat(g):
	drive=0.
	steering=0.
	snowplough=0.
	chat_time=0.
	shot=g.camera.transform
	var skater=people[g.story.speaker]
	skater.close=false
	g.story.audio.stop()
	chat_frame(g,0.)

func chat_frame(g,dt):
	var skater=people[g.story.speaker]
	var player=g.hiker
	chat_time+=dt
	var across=skater.position-player.position
	if across.length_squared()<.001: across=Vector3.RIGHT
	var look=across.normalized()
	var side=look.cross(Vector3.UP)
	if side.z<0.: side=-side
	var middle=player.position.lerp(skater.position,.56)
	var eye=middle+(side-.32*look)*(2.68+.21*across.length())+Vector3.UP*1.86
	var view=Transform3D(Basis.IDENTITY,eye).looking_at(middle+Vector3.UP*.81)
	g.camera.transform=shot.interpolate_with(view,smoothstep(0.,.51,chat_time))
	var blend=1.-exp(-dt*11.)
	player.rotation.y=lerp_angle(player.rotation.y,atan2(-look.x,-look.z),blend)
	skater.rotation.y=lerp_angle(skater.rotation.y,atan2(look.x,look.z),blend)
	pose(player,chat_time*1.6,0.,0.)
	skater.greet(local_time+chat_time,player.position)

func end_chat(g):
	people[g.story.speaker].gaze.scale.y=1.
	shot=g.camera.transform
	return_blend=1.
