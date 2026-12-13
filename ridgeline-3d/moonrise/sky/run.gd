extends Node3D
const Isle=preload("res://moonrise/sky/isle.gd")
const Spirit=preload("res://moonrise/spirit.gd")
const MANTLE=.34
var book=preload("res://moonrise/sky/courses.gd").new()
var persist=true
var course=-1
var islands=[]
var hidden=[]
var valley_pose
var valley_look
var valley_fog
var valley_bias
var ridges
var cloud=ShaderMaterial.new()
var shadow=MeshInstance3D.new()
var ghost=Node3D.new()
var tail=[]
var trace=PackedVector3Array()
var elapsed=0.
var age=0.
var running=false
var finished=false
var record=false
var previous=0.
var splits={}
var reward=""
var gems=0
var falls=0
var checkpoint=0
var notice=""
var since=0.
var p=Vector3.ZERO
var speed=Vector3.ZERO
var floor_idx=0
var grace=0.
var buffer=0.
var held=false
var gliding=false
var charged=false
var boost=0.
var burst=false
var pull=-1
var pull_time=0.
var lip=Vector3.ZERO
var catch_point=Vector3.ZERO
var launch_y=0.
var follow_y=0.
var pace=0.
var turn=0.
var spread=0.

func build(g):
	visible=false
	book.load_records()
	apply_style(g)
	var sea=MeshInstance3D.new()
	sea.mesh=PlaneMesh.new()
	sea.mesh.size=Vector2(640,640)
	cloud.render_priority=-90
	cloud.shader=preload("res://moonrise/sky/clouds.gdshader")
	sea.material_override=cloud
	sea.position=Vector3(0,54,-58)
	sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	shadow.mesh=PlaneMesh.new()
	shadow.mesh.size=Vector2.ONE*1.22
	shadow.material_override=ShaderMaterial.new()
	shadow.material_override.shader=preload("res://moonrise/sky/shadow.gdshader")
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	add_child(ghost)
	Spirit.halos(ghost,[[Vector3.ZERO,1.4,Color("53fffa")]],1.06)
	for i in 6:
		var dot=Node3D.new()
		add_child(dot)
		tail.append(dot)
		Spirit.halos(dot,[[Vector3.ZERO,.76-.095*i,Color("74ffff")]],.66)

func apply_style(g):
	g.wings.dye(book.style)
	g.spirit.wings.dye(book.style)

func cycle_style(g):
	if book.unlocked()==0: return
	book.style=(book.style+1)%(book.unlocked()+1)
	apply_style(g)
	if persist: book.save_records()
	if g.phase=="trial":
		if finished: reward=book.SILKS[book.style]+" wings equipped"
		else: flash(book.SILKS[book.style]+" wings")
	g.sounds.tone(784.,.43)

func enter(g):
	if course<0:
		ridges=preload("res://moonrise/sky/sentinels.gd").new()
		add_child(ridges)
		ridges.build_ranges()
	g.trails.stop()
	g.follow.clear()
	if g.hearth.active: g.hearth.leave(g)
	valley_pose=g.hiker.transform
	valley_look=g.free_look
	valley_fog=g.winter.env.fog_density
	valley_bias=g.landscape.lightsource.shadow_normal_bias
	g.landscape.lightsource.shadow_normal_bias=1.75
	for item in [g.spirit,g.grove,g.wild,g.waypoints,g.scenery,g.town.square]:
		if item.visible:
			hidden.append(item)
			item.hide()
	g.phase="trial"
	g.free_look=false
	g.hiker.show()
	g.open("")
	g.winter.height(1.)
	g.winter.env.sky.sky_material.set_shader_parameter("crossing",1.)
	g.paper.set_shader_parameter("curtain",0.)
	show()
	select(g,maxi(course,0))

func leave(g):
	hide()
	for item in hidden: item.show()
	hidden.clear()
	g.phase="trail"
	g.free_look=valley_look
	g.hiker.transform=valley_pose
	g.hiker.walk(g.clock,0.,0.)
	g.wings.hide()
	for dust in g.wing_trails: dust.emitting=false
	g.winter.height(0.)
	g.winter.env.fog_density=valley_fog
	g.winter.env.sky.sky_material.set_shader_parameter("crossing",0.)
	g.hearth.light(g)
	g.landscape.lightsource.shadow_normal_bias=valley_bias
	g.sounds.wind.volume_db=0.
	g.open("")
	g.reset_view=true
	g.frame_camera()
	g.air.animate(g.clock,g.hiker.position)

func select(g,n):
	if n!=course:
		course=n
		for a in islands: a.free()
		islands.clear()
		for data in book.PATHS[n]:
			var a=Isle.new()
			add_child(a)
			a.build(data,islands.size(),n)
			islands.append(a)
	ridges.scale=[Vector3.ONE,Vector3(1.34,.83,1.),Vector3(1.,1.02,1.1)][n]
	ridges.position.y=68.*(1.-ridges.scale.y)
	ridges.position.z=[0.,-23.,17.][n]
	g.winter.env.fog_light_color=[Color("9384d7"),Color("689cd3"),Color("c479b7")][n]
	g.winter.env.fog_density=[.009,.013,.011][n]
	cloud.set_shader_parameter("deep",[Vector3(.18,.19,.41),Vector3(.1,.24,.41),Vector3(.32,.14,.38)][n])
	cloud.set_shader_parameter("light",[Vector3(.78,.56,.84),Vector3(.48,.82,.86),Vector3(.93,.51,.66)][n])
	g.winter.env.sky.sky_material.set_shader_parameter("daybreak",[.06,.32,0.][n])
	retry(g)

func retry(g):
	age=0.
	elapsed=0.
	running=false
	finished=false
	record=false
	previous=book.record[course]
	splits.clear()
	reward=""
	notice=""
	gems=0
	falls=0
	charged=false
	checkpoint=0
	trace.clear()
	for a in islands:
		a.reset()
		a.move(0.)
	spawn()
	trace.append(p)
	draw_runner(g,0.)

func spawn():
	floor_idx=checkpoint
	p=islands[checkpoint].home
	launch_y=p.y
	follow_y=p.y
	speed=Vector3.ZERO
	grace=.14
	pull=-1
	turn=0.
	pace=0.
	spread=0.
	gliding=false
	boost=0.
	cancel_jump()

func cancel_jump():
	buffer=0.
	held=false
	burst=false

func input(g,e):
	if e is InputEventKey and not e.echo:
		if e.keycode==KEY_SPACE:
			held=e.pressed
			if held: buffer=.16
		elif e.pressed:
			match e.keycode:
				KEY_SHIFT: burst=charged and floor_idx<0 and pull<0
				KEY_R: retry(g)
				KEY_1,KEY_2,KEY_3: select(g,e.keycode-KEY_1)
				KEY_ENTER:
					if finished: select(g,(course+1)%3)

func tick(g,dt):
	var steering=Vector3(g.key(KEY_D)-g.key(KEY_A)+g.key(KEY_RIGHT)-g.key(KEY_LEFT),0.,g.key(KEY_S)-g.key(KEY_W)+g.key(KEY_DOWN)-g.key(KEY_UP))
	advance(g,dt,steering.limit_length(1.))
	g.music.tick(g,dt)
	g.hud.queue_redraw()

func advance(g,dt,steer):
	age+=dt
	if not running and (buffer>0. or steer.length_squared()>0.): running=true
	var left=dt
	while left>.000001 and running and not finished:
		var h=minf(left,1./120.)
		left-=h
		elapsed+=h
		for a in islands: a.move(elapsed)
		move_runner(g,h,steer)
		while trace.size()<4500 and trace.size()*book.SAMPLE<=elapsed: trace.append(p)
	draw_runner(g,dt)

func distance_to_isle(a):
	return Vector2(p.x-a.position.x,p.z-a.position.z).length()

func move_runner(g,h,steer):
	if pull>=0:
		pull_time+=h
		var u=smoothstep(0.,MANTLE,pull_time)
		p=lip.lerp(catch_point,u)+Vector3.UP*.43*sin(u*PI)
		if u>=1.:
			land(g,pull)
			pull=-1
		buffer=maxf(0.,buffer-h)
		return
	if floor_idx>=0:
		var a=islands[floor_idx]
		if a.solid: p+=a.motion
		else: floor_idx=-1
	if buffer>0. and grace>0.:
		grace=0.
		buffer=0.
		speed.y=8.6
		floor_idx=-1
		g.sounds.tone(392.,.14)
		spark(g,p)
	buffer=maxf(0.,buffer-h)
	grace=maxf(0.,grace-h)
	var ground=floor_idx>=0
	var flat=Vector3(speed.x,0.,speed.z)
	var target=steer*(6.65 if ground else 7.85)
	if burst:
		charged=false
		burst=false
		boost=.24
		flat=(steer if steer.length_squared()>0. else Vector3.FORWARD.rotated(Vector3.UP,turn))*16.
		speed.y=maxf(speed.y,3.8)
		g.sounds.tone(988.,.35)
		g.sounds.tone(1318.,.31,.08)
		spark(g,p+Vector3.UP)
	boost=maxf(0.,boost-h)
	if boost<=0.: flat=flat.move_toward(target,h*(46. if ground else 28.))
	speed.x=flat.x
	speed.z=flat.z
	var before=p
	if not ground:
		speed.y-=19.*h
		gliding=held and speed.y<=0.
		if gliding: speed.y=maxf(speed.y,-2.36)
	p+=speed*h
	if flat.length_squared()>.01:
		turn=lerp_angle(turn,atan2(-flat.x,-flat.z),1.-exp(-h*17.))
	if ground:
		pace+=flat.length()*h*3.86
		if distance_to_isle(islands[floor_idx])>islands[floor_idx].radius+.09: floor_idx=-1
		else: grace=.14
	else:
		for i in islands.size():
			var a=islands[i]
			if not a.solid or absf(a.position.z-p.z)>a.radius+.44: continue
			var d=distance_to_isle(a)-a.radius
			if d>.4: continue
			var rise=a.position.y-p.y
			if d<=.1 and speed.y<=0. and before.y>=a.position.y-a.motion.y-.001 and rise>=0.:
				land(g,i)
				break
			if a.kind=="ledge" and a.position.y>launch_y+1. and speed.y<2. and rise>0. and rise<1.38 and flat.dot(a.position-p)>0.:
				pull=i
				lip=p
				pull_time=0.
				catch_point=a.position+(p-a.position).slide(Vector3.UP).normalized()*(a.radius-.83)
				speed=Vector3.ZERO
				gliding=false
				g.sounds.grip(true,1)
				break
	if floor_idx>=0:
		var a=islands[floor_idx]
		if a.jewel and not a.collected and distance_to_isle(a)<1.32:
			a.collected=true
			a.jewel.hide()
			gems+=1
			charged=true
			if gems==1: flash("Star caught    ·    Shift to dash in midair")
			spark(g,a.position+Vector3.UP)
			g.sounds.tone([523.,659.,784.,988.,1175.][gems-1],.58)
			g.sounds.tone(1568.,.37,.1)
	if p.y<launch_y-4.3:
		falls+=1
		elapsed+=2.
		for a in islands: a.move(elapsed)
		spawn()
		flash("Back at the flag    +2s" if checkpoint else "Try that jump again    +2s")
		g.sounds.tone(220.,.38)

func land(g,i):
	var a=islands[i]
	floor_idx=i
	boost=0.
	p.y=a.position.y
	launch_y=p.y
	speed.y=0.
	gliding=false
	grace=.14
	spark(g,p)
	g.sounds.step()
	if a.kind.begins_with("ice") and a.broken<0.: a.broken=elapsed
	if a.kind=="flag" and i>checkpoint:
		checkpoint=i
		a.checked=true
		a.flag_light.material_override.emission=Color("4affe1")
		# Compare the first landing here to the same flag in the record run.
		splits[i]=roundi(elapsed*100.)/100.
		if book.flags[course].has(i):
			var delta=splits[i]-book.flags[course][i]
			if delta==0.: flash("Checkpoint    ·    On pace")
			else: flash("Checkpoint    ·    %.2f s %s"%[absf(delta),"ahead" if delta<0. else "behind"])
		else: flash("Checkpoint    ·    %.2f s"%splits[i])
		g.sounds.tone(784.,.48)
	if a.kind=="gate":
		finished=true
		speed=Vector3.ZERO
		# Use the same centiseconds for the result, medal and replay comparisons.
		elapsed=roundi(elapsed*100.)/100.
		var earned=book.unlocked()
		record=book.finish(course,elapsed,gems==5,trace,persist,splits)
		if book.unlocked()>earned:
			apply_style(g)
			reward=book.SILKS[book.style]+" wings unlocked"
		for j in 5: g.sounds.tone([392.,494.,587.,784.,1175.][j],.94,.13*j)

func flash(msg):
	since=age
	notice=msg

func spark(g,at):
	g.chalk.position=at
	g.chalk.restart()
	g.chalk.emitting=true

func replay():
	var best=book.echoes[course]
	var frame=elapsed/book.SAMPLE
	ghost.visible=running and elapsed>.33 and not finished and frame<best.size()-1
	for i in tail.size()+1:
		var dot=ghost if i==0 else tail[i-1]
		dot.visible=ghost.visible
		if not ghost.visible: continue
		var t=maxf(0.,frame-i*.6)
		dot.position=best[int(t)].lerp(best[int(t)+1],fmod(t,1.))+Vector3.UP*1.12

func draw_runner(g,dt):
	var h=g.hiker
	var airborne=floor_idx<0
	h.position=p
	spread=move_toward(spread,1. if gliding or boost>0. else 0.,dt*7.)
	h.rotation=Vector3(-.32*spread,turn,-.048*speed.x*spread)
	if airborne:
		var reach=1. if pull>=0 else 0.
		var hands=[]
		var feet=[]
		for s in [-1,1]:
			var leap=smoothstep(-3.,8.,speed.y)*(1.-spread)
			var tuck=sin(PI*pull_time/MANTLE)*reach
			hands.append(Vector3(s*(.55+.24*spread-.24*reach),1.22+.48*reach+.24*s*leap,-.23-.18*reach-.17*s*leap))
			feet.append(Vector3(.15*s,.14+.11*s*leap+.23*tuck,.08-.31*s*leap+.28*spread-.25*tuck))
		h.pose(Vector3(0,.84,0),feet,hands,0.,false,0.,true)
	else:
		h.walk(age,pace,minf(1.,speed.length()/6.),true,null,.81)
	g.wings.visible=spread>.01
	g.wings.position=Vector3(0,1.21,.34)
	g.wings.scale=Vector3.ONE*maxf(.001,spread*1.37)
	g.wings.flutter(.26+.17*sin(age*6.))
	for dust in g.wing_trails: dust.emitting=gliding or boost>0.
	g.sounds.wind.volume_db=spread*4.
	shadow.hide()
	for a in islands:
		if a.solid and p.y>=a.position.y-.04 and absf(p.z-a.position.z)<a.radius and distance_to_isle(a)<a.radius:
			shadow.position=Vector3(p.x,a.position.y+.025,p.z)
			shadow.material_override.set_shader_parameter("airborne",float(airborne))
			shadow.show()
			break
	replay()
	cloud.set_shader_parameter("time",age)
	follow_y=lerpf(follow_y,launch_y+.29*clampf(p.y-launch_y,-1.,2.),1.-exp(-dt*6.))
	var focus=Vector3(p.x*.92,follow_y+1.18,p.z-3.8)
	g.camera.position=focus+Vector3(0,4.78,10.25)
	g.camera.look_at(focus)
	g.camera.fov=64.
	g.air.animate(g.clock+age,p)
