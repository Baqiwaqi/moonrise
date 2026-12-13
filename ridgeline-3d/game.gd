extends Node3D
const Landscape=preload("res://landscape.gd")
const Route=preload("res://route.gd")
const Journal=preload("res://journal.gd")
var journal=Journal.new()
var line_mask=0
var precision=false
var preload_reach=0.
var grip_time=-10.
var slip_time=-10.
var result_time=-10.
var result_wall=-1
var chalk=CPUParticles3D.new()
var section=0
var band=0
var velocity=Vector3.ZERO
var slope=0.
var stroll=[]
var outbound=true
var look_until=0.
var stalled=0.
var nearby={}
var completed=[false,false,false]
var meadow_seen=false
var pier_seen=false
var visited_ridges=[false,false]
var summited=false
var discovered=false
var trail_zoom=6.55
var boom=6.55
var view_anchor=Vector3.ZERO
var view_yaw=0.
var view_pitch=0.
var view_zoom=6.55
var ground_lift=0.
var reset_view=true
var brace=0.
var approach_time=0.
var approach_start=Vector3.ZERO
var approach_heading=0.
var ridge_id=-1
var lean=0.
var origin:Vector3
var wall:float
var rise:float
var last:int
var previous_slips=0
var previous_duration=0.
const Scenery=preload("res://scenery.gd")
var scenery=Scenery.new()
var air=preload("res://atmosphere.gd").new()
var landscape=Landscape.new()
var camera=Camera3D.new()
var hiker=preload("res://climber.gd").new()
var hud=preload("res://hud.gd").new()
var sounds=preload("res://sound.gd").new()
var destination: Vector3
var phase="trail"
var panel=""
var packed=[false,false]
var yaw=.37
var pitch=.18
var zoom=4.4
var moving=0.
var walk_cycle=0.
var clock=0.
var dragging=false
var guided=false
var reaching=false
var held_input=0
var pending_reach=false
var charge=0.
var level=0
var next=0
var tween=0.
var slips=0
var duration=0.
var message=""
var timeout=0.
var summit_time=0.
var photo=false
var taking_photo=false
var last_look=-10.
var trailed=0.

func _ready():
	get_tree().auto_accept_quit=false
	Engine.max_physics_steps_per_frame=24
	add_child(landscape)
	landscape.build()
	journal.read()
	build_chalk()
	index_obstacles()
	add_child(scenery)
	add_child(air)
	add_child(hiker)
	hiker.build()
	hiker.badges(journal.clean)
	add_child(camera)
	camera.fov=65
	camera.far=780.
	camera.near=.04

	var canvas=CanvasLayer.new()
	add_child(canvas)
	var paper=ColorRect.new()
	canvas.add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
	paper.material=ShaderMaterial.new()
	paper.material.shader=preload("res://print.gdshader")
	hud.game=self
	canvas.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sounds)
	sounds.build()
	restart()
	frame_camera()

func build_chalk():
	chalk.emitting=false
	chalk.one_shot=true
	chalk.amount=21
	chalk.lifetime=.55
	chalk.explosiveness=.88
	chalk.direction=Vector3(0,.35,1)
	chalk.spread=77.
	chalk.initial_velocity_min=.19
	chalk.initial_velocity_max=.84
	chalk.gravity=Vector3(.32,-1.34,.1)
	chalk.scale_amount_min=.5
	chalk.scale_amount_max=1.5
	chalk.color_ramp=Gradient.new()
	chalk.color_ramp.colors=PackedColorArray([Color("fff1d2e8"),Color("eae2d300")])
	var dust=QuadMesh.new()
	dust.size=Vector2(.025,.025)
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	dust.material=mat
	chalk.mesh=dust
	chalk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(chalk)

func select_section(i):
	section=i
	origin=Route.origin(i)
	wall=origin.z
	rise=Route.HEIGHTS[i]
	last=Route.STEPS[i]
	destination=origin+Vector3.BACK*1.6
	phase="trail"

func restart():
	journal.outing.fill(0)
	journal.begin()
	result_wall=-1
	line_mask=0
	chalk.emitting=false
	stroll=[]
	open("")
	duration=0.
	slips=0
	band=0
	ridge_id=-1
	lean=0.
	slope=0.
	look_until=0.
	walk_cycle=0.
	velocity=Vector3.ZERO
	completed.fill(false)
	visited_ridges.fill(false)
	meadow_seen=false
	pier_seen=false
	summited=false
	trailed=0.
	last_look=-10.
	discovered=false
	select_section(0)
	photo=false
	hiker.position=constrain(Vector3.ZERO)
	hiker.rotation=Vector3.ZERO
	hiker.walk(0,0,0)
	moving=0.
	packed=[false,false]
	yaw=-.08
	pitch=.144
	zoom=6.55
	boom=zoom
	reset_view=true
	brace=0.
	timeout=0.

func open(mode):
	panel=mode
	held_input=0
	pending_reach=false
	dragging=false
	if mode=="gear": stroll=[]
	guided=false
	reaching=false
	charge=0.
	preload_reach=0.
	if panel!="": photo=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	hud.queue_redraw()

func entered():
	return band<3 and hiker.position.distance_to(destination)<1.68

func announce(text):
	message=text
	timeout=2.

func begin_climb(replay=false):
	journal.begin()
	result_wall=-1
	slip_time=-10.
	grip_time=-10.
	line_mask=0
	precision=false
	stroll=[]
	open("")
	level=0
	next=0
	tween=0.
	timeout=0.
	velocity=Vector3.ZERO
	if not replay:
		previous_slips=slips
		previous_duration=duration
		trail_zoom=zoom
		approach_start=hiker.position
		approach_heading=hiker.rotation.y
		approach_time=0.
		last_view=camera.global_transform
		phase="approach"
	else:
		duration=previous_duration
		slips=previous_slips
		phase="climb"
		hiker.rotation=Vector3.ZERO
		pose_climb()
	yaw=[.56,-.48,.46][section]
	pitch=-.045
	zoom=3.63
	frame_camera()

func approach(dt):
	approach_time+=dt
	var f=smoothstep(0.,.7,approach_time)
	var foot=body_at(0)
	foot.y=origin.y+.006
	foot.z=wall+.79
	var start=approach_start
	var prev=hiker.position
	hiker.position=start.lerp(foot,f)
	hiker.rotation.y=lerp_angle(approach_heading,0.,f)
	if f<1.: walk_motion(dt,prev.distance_to(hiker.position)/maxf(dt,.001),0.)
	if f>=1.:
		var t=smoothstep(.7,1.14,approach_time)
		var feet=[]
		var palms=[]
		hiker.position=(foot+Vector3.UP*.89).lerp(body_at(0),t)
		hiker.rotation.x=wall_tilt(0)*t
		for i in 2:
			var side=i*2-1
			var boot=foot+Vector3(side*.121,0,0)
			var hand=foot+Vector3(side*.31,.76,-.07)
			feet.append(step_over(boot,hold_at(i-4)+Vector3(0,0,.098),t,.084)-hiker.position)
			palms.append(hand.lerp(hold_at(-i)+Vector3(0,.014,.025),t)-hiker.position)
		local_pose(feet,palms,.18*t,t>.25,0.,false)
		if t>=1.:
			moving=0.
			lean=0.
			slope=0.
			phase="climb"
			pose_climb()

var last_view: Transform3D

func finish():
	pending_reach=false
	held_input=0
	phase="mantle"
	completed[section]=true
	journal.finish(section)
	hiker.badges(journal.clean)
	result_wall=section
	result_time=clock+2.4
	summit_time=0.
	last_view=camera.global_transform
	photo=false
	yaw=0.
	pitch=.2
	zoom=trail_zoom
	for i in 2: sounds.tone([392,494][i],.85,.13*i)
	mantle(0.)

func step_over(start:Vector3,end:Vector3,t:float,lift:float):
	return start.lerp(end,t)+Vector3.UP*(sin(t*PI)*lift)

func mantle(t:float):
	# Plant both hands, raise one knee over the rim, then stand and turn.
	var rim=origin+Vector3(0,rise,Route.projection(section,rise))
	var pelvis=body_at(last)-rim
	pelvis=pelvis.lerp(Vector3(-.11,.05,.354),smoothstep(.035,.46,t))
	pelvis=pelvis.lerp(Vector3(-.096,.67,-.29),smoothstep(.4,.74,t))
	pelvis=pelvis.lerp(Vector3(0,.889,-.98),smoothstep(.69,1.,t))
	hiker.position=pelvis+rim
	var feet=[]
	var hands=[]
	hiker.rotation=Vector3(wall_tilt(last)*(1.-smoothstep(0.,.45,t)),0,0)
	for i in 2:
		var s=2*i-1
		var hand=hold_at(last-i)-rim+Vector3(0,.014,.025)
		hand=step_over(hand,Vector3(-.09+s*.28,.042,.018),smoothstep(.13-.058*i,.325-.063*i,t),.043)
		var relax=smoothstep(.406+.032*i,.66+.025*i,t)
		hands.append((hand-pelvis).lerp(Vector3(s*.31,-.131,-.07),relax))
		var foot=hold_at(last-4+i)-rim+Vector3(0,0,.098)
		if i==1:
			foot=step_over(foot,Vector3(.158,.012,-.125),smoothstep(.18,.52,t),.265)
			foot=step_over(foot,Vector3(.121,.012,-.98),smoothstep(.65,.94,t),.16)
		else:
			foot=step_over(foot,Vector3(-.34,-.43,.31),smoothstep(.035,.38,t),.13)
			foot=step_over(foot,Vector3(-.204,.012,-.68),smoothstep(.46,.79,t),.24)
			foot=step_over(foot,Vector3(-.121,.012,-.98),smoothstep(.85,1.,t),.08)
		feet.append(foot-pelvis)
	local_pose(feet,hands,-.14*(1.-smoothstep(0.,.35,t)),t<.67,0.,false)

func revisit(i):
	if panel!="journal" or phase!="trail" or journal.best[i]<=0: return
	select_section(i)
	band=i
	hiker.position=destination+Vector3.UP*.006
	hiker.rotation=Vector3.ZERO
	hiker.walk(clock,0.,0.)
	packed.fill(true)
	velocity=Vector3.ZERO
	moving=0.
	yaw=0.
	pitch=.16
	reset_view=true
	frame_camera()
	begin_climb()

func action(id):
	match id:
		"journal":
			if phase=="trail" and panel in ["","map","pause","journal","results"]:
				open("" if panel=="journal" else "journal")
		"retry0","retry1","retry2": revisit(int(id.right(1)))
		"left","right": choose_edge(-1 if id=="left" else 1)
		"pause": open("pause" if panel=="" else "")
		"close": open("")
		"audio": sounds.toggle()
		"map":
			if phase=="trail" and panel in ["","map","pause"]: open("" if panel=="map" else "map")
		"bag":
			if phase=="trail" and panel in ["","gear"]: open("gear" if panel=="" else "")
		"boot","chalk":
			if panel=="gear" and entered():
				var i=int(id=="chalk")
				packed[i]=not packed[i]
				sounds.tone(550+i*120,.14)
		"start":
			if packed[0] and packed[1] and entered(): begin_climb()
		"again": begin_climb(true)
		"leave":
			open("")
			phase="trail"
			hiker.rotation=Vector3.ZERO
			hiker.position=destination+Vector3.UP*.006
			zoom=trail_zoom
			yaw=0.
			pitch=.19
			moving=0.
			hiker.walk(clock,0,0)
		"restart": restart()
		"results": open("results")
		"exit": shutdown()
		"primary":
			if panel!="": return
			if phase=="trail" and at_peak(): open("results")
			elif phase=="climb":
				if next!=level:
					pending_reach=true
				elif not reaching:
					reaching=true
					charge=0.
			elif phase=="trail" and entered():
				if packed[0] and packed[1]: begin_climb()
				else: open("gear")
			elif phase=="trail" and on_trail():
				stroll=[]
				guided=true

func shutdown():
	set_process(false)
	set_process_input(false)
	for voice in sounds.get_children():
		voice.stop()
	# Let the audio mixer release active playback resources before shutdown.
	await get_tree().create_timer(.14).timeout
	get_tree().quit()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready(): shutdown()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and panel=="": open("pause")

# An unrelated mouse-up must never release a reach started with the keyboard.
func hold_control(source):
	if panel=="" and held_input==0:
		held_input=source
		action("primary")

func lift_control(source):
	if held_input==source:
		held_input=0
		pending_reach=false
		release()

func save_photo():
	if taking_photo or panel!="": return
	taking_photo=true
	hud.visible=false
	await RenderingServer.frame_post_draw
	var picture=get_viewport().get_texture().get_image()
	hud.visible=true
	var folder=OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join("Ridgeline")
	var error=DirAccess.make_dir_recursive_absolute(folder)
	if error==OK:
		var file=Time.get_datetime_string_from_system(false,true).replace(":","-")
		error=picture.save_png(folder.path_join("%s-%d.png"%[file,Time.get_ticks_msec()]))
	taking_photo=false
	if error==OK:
		sounds.tone(650,.18)
		announce("Photo saved   ·   Pictures / Ridgeline")
	else: announce("Could not save photo")

func _input(e):
	if e is InputEventKey and not e.echo:
		if e.pressed:
			match e.keycode:
				KEY_ESCAPE: action("pause")
				KEY_B: action("bag")
				KEY_TAB: action("map")
				KEY_M: action("audio")
				KEY_J: action("journal")
				KEY_A,KEY_D: choose_edge(-1 if e.keycode==KEY_A else 1)
				KEY_F11:
					var window=get_window()
					window.mode=Window.MODE_WINDOWED if window.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
				KEY_P: save_photo()
				KEY_F: scenic_walk()
				KEY_H:
					if panel=="": photo=not photo
				KEY_1,KEY_2,KEY_3:
					if panel=="journal": revisit(e.keycode-KEY_1)
					elif e.keycode!=KEY_3: action("boot" if e.keycode==KEY_1 else "chalk")
				KEY_ENTER:
					if panel=="gear": action("start")
					elif panel!="": open("")
					else: hold_control(e.keycode)
				KEY_E,KEY_SPACE: hold_control(e.keycode)
				KEY_R:
					if panel=="": yaw=.23 if phase=="climb" else hiker.rotation.y;pitch=.19
		elif e.keycode in [KEY_E,KEY_SPACE,KEY_ENTER]: lift_control(e.keycode)
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_RIGHT:
			dragging=e.pressed and panel==""
			Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if dragging else Input.MOUSE_MODE_VISIBLE
		if e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:
				var hit=hud.hit(e.position)
				if hit=="primary" or (hit=="" and phase=="climb"): hold_control(-1)
				elif hit!="": action(hit)
			else: lift_control(-1)
		if e.pressed and panel=="":
			if e.button_index==MOUSE_BUTTON_WHEEL_UP: zoom=maxf(2.45,zoom-.36)
			if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom=minf(10.5,zoom+.36)
	if e is InputEventMouseMotion: last_look=clock
	if e is InputEventMouseMotion and dragging:
		look_until=clock+4.5
		yaw-=e.relative.x*.004
		pitch=clampf(pitch+e.relative.y*.004,-.18,.92)
		if phase=="climb": yaw=clampf(yaw,-1.16,1.16)

func steepness():
	return Route.angle(section,hold_at(mini(last,level+1)).y-origin.y)

func difficulty():
	return clampf((steepness()-81.)/31.,0.,1.)

func fork_available():
	return phase=="climb" and level==next and level==journal.moves.size() and level+1 in Route.FORKS[section]

func outer(index):
	return index>0 and (line_mask & (1<<index))!=0

func choose_edge(side):
	if panel!="" or reaching or not fork_available(): return
	var bit=1<<(level+1)
	var outside=-1 if (level+1)%2==0 else 1
	if side==outside: line_mask|=bit
	else: line_mask&=~bit

func gold():
	var center=.56+.132*sin(level*1.92)
	var width=lerpf(.216,.119,difficulty())-.019*level/last
	if outer(level+1): width*=.69
	return Vector2(center-width,center+width)

func bullseye():
	var zone=gold()
	var mid=(zone.x+zone.y)*.5
	var radius=(zone.y-zone.x)*.18
	return Vector2(mid-radius,mid+radius)

func release():
	guided=false
	if reaching and phase=="climb":
		reaching=false
		var zone=gold()
		if charge>=zone.x and charge<=zone.y:
			next=level+1
			var sweet=bullseye()
			precision=charge>=sweet.x and charge<=sweet.y
			preload_reach=1.
			timeout=0.
		elif charge<.12:
			announce("Hold until the dot reaches gold")
		else:
			slips+=1
			journal.slip()
			slip_time=clock
			preload_reach=0.
			grip_time=-10.
			sounds.scrape()
			next=maxi(0,level-1)
			announce("Too soon  ·  Hold a little longer" if charge<zone.x else "Too late  ·  Release sooner")
		charge=0.
		tween=0.

func key(k):
	return float(Input.is_key_pressed(k))

func terrain_band(x,d):
	# A hiker under an overhang and one on its lip can share the same XZ.
	var i=band
	while i<3 and d>maxf(Route.WALLS[i],Route.lip(x,i)): i+=1
	while i>0 and d<minf(Route.WALLS[i-1],Route.lip(x,i-1)): i-=1
	return i

func constrain(p):
	var x=clampf(p.x,-Route.LIMIT,Route.LIMIT)
	var d=clampf(-p.z,Route.START,Route.END)
	var r=Route.lake(x,d)
	# Enter from the shore. Beyond it the dock edges are a walking boundary.
	if x<=Scenery.SHORE and absf(d-Route.LAKE.y)<Scenery.HALF and x>Scenery.TIP-.35:
		d=clampf(d,Route.LAKE.y-Scenery.HALF+.28,Route.LAKE.y+Scenery.HALF-.28)
		x=maxf(x,Scenery.TIP+.19)
	elif r<1.014:
		var normal=Vector2(Route.lake(x+.03,d)-r,Route.lake(x,d+.03)-r)/.03
		var push=normal*(1.015-r)/maxf(.0001,normal.length_squared())
		x+=push.x
		d+=push.y
	var v=Vector2(x,d)-Route.HUT
	if absf(v.x)<2.92 and absf(v.y)<2.45:
		if 2.92-absf(v.x)<2.45-absf(v.y): x=Route.HUT.x+signf(v.x)*2.92
		else: d=Route.HUT.y+signf(v.y)*2.45
	if band<3 and Route.face(x,band)>.025:
		d=minf(d,Route.WALLS[band]-.71)
	if band>0 and Route.face(x,band-1)>.025:
		d=maxf(d,Route.lip(x,band-1)+.46)
	band=terrain_band(x,d)
	return Vector3(x,walking_height(x,d)+.006,-d)

func update_location():
	var p=hiker.position
	var d=-p.z
	if section!=mini(2,band): select_section(mini(2,band))
	ridge_id=Route.ridge(d) if absf(p.x-Route.center(d))<2.8 else -1
	if ridge_id>=0: visited_ridges[ridge_id]=true
	if at_meadow(): meadow_seen=true
	if on_pier(p.x,d): pier_seen=true
	if Vector2(p.x,d).distance_to(Route.HUT)<6.: discovered=true
	if at_peak() and not summited:
		summited=true
		for i in 4: sounds.tone([392,494,587,784][i],.85,.13*i)

	var seen=int(pier_seen)+2*int(discovered)+4*int(visited_ridges[0])+8*int(visited_ridges[1])+16*int(meadow_seen)+32*int(summited)
	journal.discover(seen)

func on_pier(x,d):
	return x<=Scenery.SHORE and x>=Scenery.TIP and absf(d-Route.LAKE.y)<Scenery.HALF

func at_meadow():
	var d=-hiker.position.z
	return d>73. and d<104. and absf(hiker.position.x-Route.path_x(Route.EAST,d))<8.

func at_peak():
	return Vector2(hiker.position.x,-hiker.position.z).distance_to(Route.PEAK)<5.

func on_trail():
	return band<3 and absf(hiker.position.x-Route.center(-hiker.position.z))<2.8

func scenic_x(path,d):
	return Route.center(d) if d<path[0].x else Route.path_x(path,d)

func scenic_walk():
	if panel!="" or phase!="trail": return
	if guided or not stroll.is_empty():
		guided=false
		stroll=[]
		return
	var p=hiker.position
	var d=-p.z
	var west=absf(p.x-scenic_x(Route.WEST,d))
	var east=absf(p.x-scenic_x(Route.EAST,d))
	var pier=on_pier(p.x,d)
	if (minf(west,east)>3.2 and not pier and not at_peak()) or d< -3. or d>137.:
		announce("Join a green path on the map   ·   Tab")
		return
	# At the two shared endpoints choose the lakeshore going up and
	# the high meadows going back. Elsewhere follow the closest trail.
	outbound=not at_peak() and (d<6. or cos(yaw)>-.45)
	stroll=Route.WEST if west<=east else Route.EAST
	if at_peak(): stroll=Route.EAST
	if d<4. and p.x>.9: stroll=Route.EAST
	look_until=clock
	stalled=0.
	announce(("Lakeside" if stroll==Route.WEST else "High meadows")+"   ·   F to stop")

func hike(dt):
	var steer=Vector3(key(KEY_D)-key(KEY_A),0,key(KEY_S)-key(KEY_W))
	var p=hiker.position
	var d=-p.z
	if steer!=Vector3.ZERO or (guided and entered()):
		guided=false
		stroll=[]
	var dir=steer.rotated(Vector3.UP,yaw).normalized()
	var scenic=not stroll.is_empty()
	if guided or scenic:
		var step_dir=1. if not scenic or outbound else -1.
		var path=stroll if scenic else Route.PATH
		var goal=clampf(d+step_dir*.87,0.,Route.PEAK.y) if scenic else minf(-wall-1.6,d+1.08)
		if scenic and on_pier(p.x,d): goal=Route.LAKE.y
		if scenic and Vector2(p.x,d).distance_to(Route.PEAK if outbound else Vector2.ZERO)<.55:
			stroll=[]
		else:
			dir=Vector3(scenic_x(path,goal)-p.x,0,d-goal).normalized()
			if not dragging and clock>look_until:
				var ahead=d+step_dir*5.
				var heading=atan2(p.x-scenic_x(path,ahead),ahead-d)
				if scenic and path==Route.WEST and outbound and not on_pier(p.x,d):
					var shore=smoothstep(12.,23.,d)*(1.-smoothstep(27.,36.,d))
					heading=lerp_angle(heading,1.02,shore*.74)
				if scenic and path==Route.EAST and not outbound:
					var meadow=smoothstep(78.,85.,d)*(1.-smoothstep(90.,97.,d))
					heading=lerp_angle(heading,PI-.18,meadow*.68)
				if guided:
					heading=lerp_angle(heading,.61,Route.exposure(d)*.81)
				if on_pier(p.x,d): heading=-PI*.5
				yaw=lerp_angle(yaw,heading,1.-exp(-dt*1.75))
	var sample=p+dir*.46
	var grade=(walking_height(sample.x,-sample.z)-p.y)/.46
	var rate=5.75 if Input.is_key_pressed(KEY_SHIFT) else (2.65 if scenic else 3.08)
	rate*=clampf(1.-.53*maxf(0.,grade)-.32*maxf(0.,-grade-.34),.52,1.)
	var wish=dir*rate
	var braking=wish.dot(velocity)<=0.
	velocity=velocity.move_toward(wish,dt*(24. if braking else 15.))
	var target=p+velocity*dt
	for obstacle in nearby.get(cell(target),[]):
		var diff=Vector3(target.x-obstacle.x,0,target.z-obstacle.z)
		if diff.length_squared()<obstacle.y*obstacle.y:
			var normal=diff.normalized()
			target+=normal*(obstacle.y-diff.length())
			if velocity.dot(normal)<0.: velocity=velocity.slide(normal)
	hiker.position=constrain(target)
	var actual=hiker.position-p
	actual.y=0.
	trailed+=actual.length()
	var speed=actual.length()/maxf(dt,.001)
	if scenic:
		stalled=stalled+dt if speed<.16 else 0.
		if stalled>.6:
			stroll=[]
			announce("Walk around the obstacle   ·   WASD")
	if speed>.08:
		var heading=atan2(-actual.x,-actual.z)
		var turn=angle_difference(hiker.rotation.y,heading)
		hiker.rotation.y+=clampf(turn,-dt*11.,dt*11.)*(1.-.55*exp(-absf(turn)*6.))
		lean=lerpf(lean,clampf(turn,-.7,.7),dt*6.)
	else: lean=move_toward(lean,0.,dt*3.)
	update_location()
	walk_motion(dt,speed,grade)

func cell(p:Vector3)->Vector2i:
	return Vector2i(floori(p.x/5.),floori(p.z/5.))

func index_obstacles():
	# Store each tree or stone in every grid cell touched by its radius.
	for ob in landscape.obstacles:
		if absf(ob.z+Route.LAKE.y)<1.55 and ob.x<Scenery.SHORE and ob.x>Scenery.TIP: continue
		var a=cell(ob-Vector3.ONE*ob.y)
		var b=cell(ob+Vector3.ONE*ob.y)
		for x in range(a.x,b.x+1):
			for z in range(a.y,b.y+1):
				var tile=Vector2i(x,z)
				if not nearby.has(tile): nearby[tile]=[]
				nearby[tile].append(ob)

func walking_height(x,d):
	var h=landscape.surface_height(x,d,terrain_band(x,d))
	if on_pier(x,d):
		return maxf(Scenery.DECK,h)
	return h

func walk_motion(dt,speed,grade):
	moving=move_toward(moving,minf(1.,speed*.59),dt*7.)
	var old=floori(walk_cycle/PI)
	var p=hiker.position
	var steep=Route.scramble(p.x,-p.z)*smoothstep(.41,.89,grade)
	brace=move_toward(brace,steep,dt*4.8)
	var stride=lerpf(.62,.85,smoothstep(2.,5.8,speed))
	stride*=(1.-.21*absf(slope))*(1.-.32*brace)
	walk_cycle=fposmod(walk_cycle+PI*dt*speed/stride,TAU)
	if old!=floori(walk_cycle/PI): sounds.step()
	slope=lerpf(slope,clampf(grade,-.6,.6)*moving,dt*7.)
	hiker.walk(clock,walk_cycle,moving,true,walking_height,stride,slope,lean,brace)

func hold_at(index)->Vector3:
	var p=landscape.holds[section][index+4]
	return Route.flake(p,index,section) if outer(index) else p

func body_at(n)->Vector3:
	var p=hold_at(n)
	var q=hold_at(n-1)
	var high_side=-1. if n%2==0 else 1.
	# The shelf under the weight-bearing boot anchors the hips, even
	# when that foot reaches a flake chosen four moves earlier.
	var above_feet=hold_at(n-4).x-high_side*(.37 if outer(n-4) else .19)
	var below_hands=lerpf(p.x,q.x,.46)
	var tilt=wall_tilt(n)
	var depth=p.z-.958*sin(tilt)+.34*cos(tilt)
	var x=lerpf(below_hands,above_feet,.63)
	if outer(n): x+=high_side*.088
	return Vector3(x,p.y-.958*cos(tilt)-.34*sin(tilt),depth)

func wall_tilt(n):
	var delta=hold_at(n)-hold_at(n-4)
	return atan2(delta.z,delta.y)

func local_pose(feet,palms,tilt,wall_pose,breath,packed_):
	var inv=hiker.basis.inverse()
	for k in 2:
		feet[k]=inv*feet[k]
		palms[k]=inv*palms[k]
	hiker.pose(Vector3.ZERO,feet,palms,tilt,wall_pose,breath,packed_)

func pose_climb():
	var f=smoothstep(0.,1.,tween)
	var s=-1 if level%2==0 else 1
	var pelvis=body_at(level).lerp(body_at(next),f)
	var gather=preload_reach*(1.-f)
	var sag=sin(PI*clampf((clock-slip_time)/.42,0.,1.))
	pelvis.y-=.061*sag
	pelvis.y-=gather*.042
	pelvis.x+=s*.04*gather
	hiker.position=pelvis
	hiker.rotation.x=lerpf(wall_tilt(level),wall_tilt(next),f)
	var palms=[]
	var feet=[]
	for side in [-1,1]:
		for arm in [true,false]:
			var first=level-(0 if arm else 3)
			var old=first-int(side!=(s if arm else -s))
			var new_index=old
			if next>level and old<first: new_index+=2
			elif next<level and old==first: new_index-=2
			# Initiate upward steps with the foot and keep three contacts until the reach.
			var lead=.042 if arm else .14
			if next<level: lead=-lead
			var t=clampf(f+lead*sin(PI*f),0.,1.)
			var loc=hold_at(old).lerp(hold_at(new_index),t)-pelvis
			if arm and old==level-1 and level<last and next>=level:
				# Start opening the grip on press. Carry this motion across
				# release so the hand doesn't snap back before the pull.
				var lead_in=preload_reach*(1.-t)
				loc+=(hold_at(level+1)-hold_at(old))*.19*lead_in
				loc.z+=.065*lead_in
			if new_index!=old: loc+=Vector3(side*.078,.012,.116)*sin(PI*t)
			if arm: palms.append(loc+Vector3(0,.014,.025))
			else: feet.append(loc+Vector3(0,0,.098))
	var tilt=s*lerpf(.08 if outer(level) else .18,-.08 if outer(next) else -.18,f)
	# If either boot is nearly at full extension, bring the hips back
	# inside its reach sphere before solving the two knee bends.
	var correction=Vector3.ZERO
	for k in 2:
		var hip=hiker.basis*Vector3((2*k-1)*.112,0.,0.)
		var ankle=feet[k]+hiker.basis*Vector3(0.,.103,.015)
		var delta=ankle-hip-correction
		correction+=delta-delta.limit_length(.813)
	hiker.position+=correction
	for k in 2:
		palms[k]-=correction
		feet[k]-=correction
	# Lean into the selected outer edge during the pull.
	var lean_in=sin(PI*f) if next>level else 0.
	local_pose(feet,palms,tilt,true,.009*sin(clock*3.),false)
	hiker.head.rotation.y=-s*(1.-2.*f)*(.13+.15*gather)
	hiker.head.rotation.x+=.12*gather-.09*lean_in-.31*sag
	if outer(level+1): hiker.head.rotation.y-=.14*s*(1.-f)
	# Keep both arms within reach during the transition between grips.
	for k in 2:
		var arm=hiker.limbs[k*2+1]
		var shoulder=arm[3].position
		var grip=hiker.hands[k].position
		if shoulder.distance_to(grip)>.642:
			# The shoulder blade follows a long reach before the elbow
			# straightens. This keeps the planted fingertips on the lip.
			var reach=grip-shoulder
			shoulder+=(reach-reach.limit_length(.637)).limit_length(.081)
			grip=shoulder+(grip-shoulder).limit_length(.642)
			hiker.hands[k].position=grip
			hiker.solve(k*2+1,shoulder,grip,Vector3(k*2-1,-1,.6),.321)

func climb(dt):
	duration+=dt
	if reaching:
		charge+=dt/(1.59-.31*difficulty()-.12*level/last)
		preload_reach=smoothstep(.0,gold().x,charge)
		if charge>=1.: release()
	elif next==level:
		preload_reach=move_toward(preload_reach,0.,dt*6.)
	if next!=level:
		tween+=dt*1.85
		if tween>=1.:
			if next>level:
				journal.land(next,precision,outer(next))
				grip_time=clock
				chalk.position=hold_at(next)+Vector3.BACK*.075
				chalk.restart()
				chalk.emitting=true
				sounds.grip(precision,journal.streak)
			preload_reach=0.
			level=next
			tween=0.
			if pending_reach and level<last:
				reaching=true
				pending_reach=false
				charge=0.
			if level==last:
				finish()
				return
	pose_climb()

# Ease in before the line of sight crosses a shoulder. A rock passing
# alongside the hiker must not suddenly collapse the arm as it moves behind.
func rock_clearance(focus:Vector3,dir:Vector3,length:float)->float:
	var flat=Vector2(dir.x,dir.z)
	var scale_sq=flat.length_squared()
	var limit=length
	for spur in landscape.spurs:
		var delta=Vector2(spur.x-focus.x,spur.y-focus.z)
		var along=delta.dot(flat)/scale_sq
		if along<=0. or along>length+spur.z+1.6: continue
		var cross_track=(delta-flat*along).length()
		var radius=spur.z+.42
		if cross_track>=radius+1.: continue
		# Round off the square-root cusp at the edge of a cylinder.
		var disc=(radius*radius-cross_track*cross_track)/scale_sq
		var depth=sqrt(.5*(disc+sqrt(disc*disc+1.85)))
		var entry=maxf(.85,along-depth-.52)
		var weight=1.-smoothstep(radius-.08,radius+1.,cross_track)
		weight*=smoothstep(0.,minf(radius,1.55),along)
		weight*=1.-smoothstep(spur.w+.24,spur.w+1.3,focus.y+dir.y*entry)
		limit=minf(limit,lerpf(length,entry,weight))
	return limit

# Find the rise required to see over rolling ground. Use a soft clearance
# margin for the camera to follow, plus a hard minimum at the actual surface.
# Vertical faces and buildings still shorten the arm instead of lifting it.
func terrain_clearance(focus:Vector3,dir:Vector3,length:float)->Vector3:
	var limit=length
	var lift=0.
	var floor_lift=0.
	for i in range(1,19):
		var run=length*i/18.
		var q=focus+dir*run
		var d=-q.z
		if band<3 and d>Route.WALLS[band]-4.:
			var face=Route.face(q.x,band)
			var cliff=Route.WALLS[band]-Route.projection(band,clampf(q.y-origin.y,0.,rise))*face
			# Check the actual cliff plane. The walkable flank on its far
			# side must stay clear when the player changes altitude bands.
			var edge=maxf(absf(q.x-origin.x)-10.,absf(cliff-d)-.25)
			edge=maxf(edge,q.y-origin.y-rise-.22)
			if edge<1.1:
				var entry=maxf(.45,run+edge-.35)
				limit=minf(limit,lerpf(entry,length,smoothstep(.03,1.1,edge)))
				if edge<=.03: break
		var ground=landscape.surface_height(q.x,d,terrain_band(q.x,d))
		var gap=q.y-ground
		if gap<.65:
			# Pull forward on very steep banks instead of tipping overhead.
			var room=gap+.26*run
			limit=minf(limit,lerpf(maxf(.8,run-.38),length,smoothstep(.25,1.08,room)))
			if room<=.25: break
		lift=maxf(lift,(.55-gap)/run)
		floor_lift=maxf(floor_lift,(.22-gap)/run)
	return Vector3(limit,lift,floor_lift)

func framing_pitch():
	if guided and not dragging and clock>look_until:
		return pitch-.055*Route.exposure(-hiker.position.z)
	return pitch

func frame_camera(dt:float=0.):
	scenery.animate(clock)
	air.animate(clock,hiker.position+Vector3.UP)
	# Local contact shade keeps hands and boots grounded on steep stone.
	landscape.rock_mat.set_shader_parameter("body",hiker.chest.global_position)
	for k in 2:
		landscape.rock_mat.set_shader_parameter("palm"+str(k),hiker.hands[k].global_position)
		landscape.rock_mat.set_shader_parameter("shoe"+str(k),hiker.boots[k].global_position)
	landscape.ground_mat.set_shader_parameter("left_boot",hiker.boots[0].global_position)
	landscape.ground_mat.set_shader_parameter("right_boot",hiker.boots[1].global_position)
	# A touch of chalk catches the light on the selected rock edge.
	var chalk_mark=Vector4.ZERO
	if phase=="climb" and next==level and level<last:
		var point=hold_at(level+1)
		var strength=.33
		if reaching:
			var zone=gold()
			strength+=.56*smoothstep(zone.x-.1,zone.x,charge)*(1.-smoothstep(zone.y,zone.y+.06,charge))
		chalk_mark=Vector4(point.x,point.y,point.z,strength)
	landscape.rock_mat.set_shader_parameter("chalk_mark",chalk_mark)
	var focus=hiker.position+Vector3.UP*1.94
	if phase=="approach": focus=body_at(0)+Vector3.UP*.34
	if phase=="mantle" and summit_time<2.1: focus.y-=.89
	var target_pitch=framing_pitch()
	var trail=phase=="trail"
	var distance=zoom
	if trail:
		var d=-hiker.position.z
		var inside=maxf(1.-smoothstep(14.,23.,d),Route.scramble(hiker.position.x,d))
		distance*=1.-.25*inside
		focus.y-=.40*inside
	elif phase=="climb":
		# Keep the reach animation's weight shift out of the camera.
		focus=body_at(level).lerp(body_at(next),smoothstep(0.,1.,tween))+Vector3.UP*.34

	# Exponential damping is independent of frame rate. Explicit placements
	# (restart, replay and stills) take effect without travelling across the map.
	var snap_view=reset_view or dt<=0. or view_anchor.distance_squared_to(focus)>9.
	reset_view=false
	var follow=1. if snap_view else 1.-exp(-dt*15.)
	var aim=1. if snap_view else 1.-exp(-dt*(28. if dragging else 16.))
	view_yaw=lerp_angle(view_yaw,yaw,aim)
	view_pitch=lerpf(view_pitch,target_pitch,aim)
	view_zoom=lerpf(view_zoom,distance,1. if snap_view else 1.-exp(-dt*9.))
	var height=lerpf(view_anchor.y,focus.y,1. if snap_view else 1.-exp(-dt*10.))
	view_anchor=view_anchor.lerp(focus,follow)
	view_anchor.y=height
	focus=view_anchor
	var dir=Vector3(sin(view_yaw)*cos(view_pitch),sin(view_pitch),cos(view_yaw)*cos(view_pitch))
	distance=view_zoom
	if trail:
		var limit=rock_clearance(focus,dir,distance)
		focus.y-=.38*(1.-smoothstep(1.,4.,limit))
		var bounds=terrain_clearance(focus,dir,limit)
		var relax=1. if snap_view else 1.-exp(-dt*5.5)
		boom=minf(bounds.x,lerpf(boom,bounds.x,relax))
		distance=boom
		ground_lift=maxf(bounds.z,lerpf(ground_lift,bounds.y,1. if snap_view else 1.-exp(-dt*9.)))
		dir.y+=ground_lift
	else:
		boom=distance
		ground_lift=0.
	var pos=focus+dir*distance

	landscape.plant_mat.set_shader_parameter("hiker",hiker.position+Vector3.UP)
	camera.position=pos
	camera.look_at(focus)
	if phase=="approach":
		camera.global_transform=last_view.interpolate_with(camera.global_transform,smoothstep(0.,1.14,approach_time))
	if phase=="mantle" and summit_time<2.4:
		camera.global_transform=last_view.interpolate_with(camera.global_transform,smoothstep(0.,2.4,summit_time))

func camera_pitch(value):
	return clampf(value,-.18,.92)

func _process(dt):
	if panel=="":
		dt=minf(dt,.32)
		clock+=dt
		timeout-=dt
		if key(KEY_LEFT)!=key(KEY_RIGHT) or key(KEY_UP)!=key(KEY_DOWN):
			last_look=clock
			look_until=clock+4.5
		yaw+=(key(KEY_LEFT)-key(KEY_RIGHT))*dt*1.62
		pitch=camera_pitch(pitch+(key(KEY_DOWN)-key(KEY_UP))*dt)
		if phase=="trail":
			var steps=maxi(1,ceili(dt*32.))
			for j in steps: hike(dt/steps)
		elif phase=="approach": approach(dt)
		elif phase=="climb":
			yaw=clampf(yaw,-1.16,1.16)
			climb(dt)
		else:
			summit_time+=dt
			if summit_time<2.1: mantle(summit_time/2.1)
			else:
				hiker.position=Vector3(origin.x,origin.y+rise+.006,-Route.lip(origin.x,section)-.98)
				hiker.rotation=Vector3.ZERO
				hiker.walk(clock,0.,0.)
				if summit_time>=2.4:
					band=section+1
					select_section(mini(band,2))
					timeout=0.
		frame_camera(dt)
	hud.queue_redraw()
