extends "res://game.gd"
const FLIGHT=19.
var story=preload("res://moonrise/ice/winter_games.gd").new()
var town=preload("res://moonrise/town/festival.gd").new()
var trial=preload("res://moonrise/sky/run.gd").new()
var spirit=preload("res://moonrise/spirit.gd").new()
var grove=preload("res://moonrise/grove.gd").new()
var wings=preload("res://moonrise/wings.gd").new()
var follow={}
var wing_trails=[]
var flight_time=0.
var launch=Vector3.ZERO
var drift=0.
var bank=0.
var curtain=0.
var home=false
var arrival=-100.
var rest=0.
var paper
var eyes=false
var free_look=false
var before_help=""
var studio=preload("res://moonrise/camera.gd").new()
var music=preload("res://moonrise/score.gd").new()
var hearth=preload("res://moonrise/hearth.gd").new()
var wild=preload("res://moonrise/fox_trail.gd").new()
var waypoints=preload("res://moonrise/waypoints.gd").new()
var walker=preload("res://moonrise/walk.gd").new()
var view=preload("res://moonrise/view.gd").new()
var trails=preload("res://moonrise/trails.gd").new()
var winter=preload("res://moonrise/winter.gd").new()

func _ready():
	hud.free()
	hud=preload("res://moonrise/hud.gd").new()
	journal=Journal.new("")
	landscape.free()
	landscape=preload("res://moonrise/forest.gd").new()
	landscape.set_clearings(town.Sites.clearings())
	trails.woods.reserve(landscape)
	super._ready()
	paper=hud.get_parent().get_child(0).material
	paper.shader=preload("res://moonrise/nocturne.gdshader")
	winter.build(self)
	walker.build(self)
	music.build(self)
	add_child(waypoints)
	waypoints.build(self)
	add_child(grove)
	add_child(spirit)
	add_child(wild)
	wild.build(self)
	add_child(trial)
	trial.build(self)
	town.build(self)
	story.build(self)
	trails.build(self)
	view.prepare(self)
	wild.lay_tracks(self)
	hiker.add_child(wings)
	for side in wings.sides:
		var dust=spirit.sparks.duplicate()
		dust.position=Vector3(1.,.68,.0)
		dust.emitting=false
		dust.amount=84
		dust.lifetime=.78
		side.add_child(dust)
		wing_trails.append(dust)
	wings.visible=false
	chalk.gravity=Vector3(0,.84,0)
	chalk.color_ramp.colors=PackedColorArray([Color("fffbb4"),Color("ff9f3a00")])
	frame_camera()

func restart():
	if story.active(self): story.leave(self)
	story.refresh()
	story.when=-100.
	super.restart()
	trails.clear()
	town.reset()
	waypoints.lake.clear()
	wild.reset(self)
	hiker.badges(trails.found)
	view.reset()
	walker.reset()
	hiker.visible=true
	free_look=eyes
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if free_look else Input.MOUSE_MODE_VISIBLE
	winter.clear()
	hearth.clear(self)
	home=false
	wings.visible=false
	sounds.wind.volume_db=0.
	spirit.visible=true
	for dust in wing_trails: dust.emitting=false
	if spirit.is_inside_tree(): spirit.sparks.restart()
	follow.clear()
	arrival=-100.
	rest=0.
	flight_time=0.
	curtain=0.
	look_until=0.
	hiker.position=constrain(Vector3(0,0,9.6))
	yaw=0.
	pitch=.067
	zoom=6.3
	packed.fill(true)
	if paper:
		paper.set_shader_parameter("curtain",0.)
		frame_camera()

func village():
	if phase=="trial" or town.mode>=0: action("town")
	if phase!="trail": return
	story.when=-100.
	if hearth.active: hearth.leave(self)
	hearth.settled=0.
	free_look=false
	eyes=false
	photo=false
	open("")
	trails.stop()
	trails.last_place=-1
	town.reset()
	waypoints.lake.clear()
	walker.reset()
	view.reset()
	select_section(0)
	band=0
	velocity=Vector3.ZERO
	look_until=0.
	moving=0.
	brace=0.
	slope=0.
	trailed=0.
	home=true
	hiker.position=constrain(Vector3(0,0,9.6))
	hiker.rotation=Vector3.ZERO
	hiker.walk(clock,0.,0.)
	yaw=0.
	pitch=.067
	zoom=6.3
	boom=zoom
	reset_view=true
	frame_camera()
	town.square.refresh(self)
	if town.christmas.complete: town.christmas.celebrate(self)
	else: sounds.tone(523.,.88)
	curtain=.65

func action(id):
	if story.action(self,id): return
	if story.active(self):
		if id=="town":
			story.leave(self)
			return
		if id=="restart":
			open("")
			story.retry(self,story.rink.racing)
			return
	if id=="help":
		if panel=="help": open(before_help)
		else:
			before_help=panel
			open("help")
	elif id in ["visit0","visit1","visit2"]: town.play(self,int(id.right(1)),true)
	elif id=="walks":
		town.cabin_page=false
		town.walks_page=not town.walks_page
		hud.queue_redraw()
	elif id in ["hike0","hike1","hike2","hike3"]: trails.scenic(self,int(id.right(1)))
	elif id=="lake": waypoints.lake.toggle(self)
	elif id=="home": village()
	elif id=="pip":
		if town.christmas.complete: village()
		else: open("town")
	elif id=="play": town.play(self,town.near(self))
	elif id=="replay": town.key(self,KEY_SPACE)
	elif id=="pace": town.key(self,KEY_G)
	elif id=="next": trial.select(self,(trial.course+1)%3)
	elif id=="pin_off":
		town.thread.clear()
		town.clue=-1
		trails.stop()
		open("")
	elif id in ["pin0","pin1","pin2","map0","map1","map2"]: town.guide(self,int(id.right(1)),false)
	elif id=="cabins":
		town.cabin_page=not town.cabin_page
		hud.queue_redraw()
	elif id=="town":
		if phase=="trial":
			trial.leave(self)
			town.square.refresh(self)
		elif town.mode>=0: town.leave(self)
		elif phase=="trail":
			if town.going(self)>=0: trails.stop()
			open("" if panel=="town" else "town")
	elif id in ["stop0","stop1","stop2"]:
		town.guide(self,int(id.right(1)))
	elif id=="restart" and (phase=="trial" or town.mode>=0):
		open("")
		if phase=="trial": trial.retry(self)
		else: town.retry(self)
	else: super.action(id)

func open(mode):
	if panel=="letter" or mode=="letter":
		town.quiet_bells(mode=="help",sounds.muted or (mode!="letter" and mode!="help"))
	if panel=="talk" and mode!="help" and mode!="talk":
		if phase=="skate": story.rink.end_chat(self)
		else: story.visit.finish(self)
	hud.hits.clear()
	if mode=="town":
		town.cabin_page=false
		town.walks_page=false
	if mode!="" and phase=="trial": trial.cancel_jump()
	if mode!="": follow.clear()
	if mode=="town": waypoints.lake.clear()
	for source in [waypoints.fire_audio,waypoints.ring_audio]:
		source.stream_paused=mode!="" or sounds.muted or phase in ["trial","ice"]
	music.pause(mode!="" or sounds.muted or town.mode==town.BELLS)
	walker.quiet(mode!="" or sounds.muted)
	if story.audio: story.audio.quiet(mode!="" or sounds.muted)
	if town.mode==town.BELLS: town.quiet_bells(mode!="",sounds.muted)
	super.open(mode)
	if mode=="" and free_look: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func at_launch():
	return phase=="trail" and Vector2(hiker.position.x,-hiker.position.z).distance_to(Route.PEAK)<1.1

func control(id,down):
	if not down:
		follow.erase(id)
	elif panel=="" and phase!="flight":
		if at_launch() and arrival>0.:
			take_off()
		else:
			if trails.touring: trails.stop()
			follow[id]=true

func camera_pitch(value):
	if phase=="trail":
		return clampf(value,-1.23 if eyes else -.32,1.33 if eyes else .91)
	return super.camera_pitch(value)

func _input(e):
	if panel=="camera":
		studio.input(self,e)
		return
	var tap=e is InputEventKey and e.pressed and not e.echo
	if tap and e.keycode==KEY_F1:
		action("help")
		return
	if panel=="help":
		if tap and e.keycode in [KEY_ESCAPE,KEY_ENTER]: action("help")
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT: action(hud.hit(e.position))
		return
	if story.input(self,e): return
	if tap and e.keycode==KEY_HOME and (panel=="town" or (panel=="" and ((phase=="trial" and trial.finished) or (town.mode>=0 and town.state=="win") or (phase=="trail" and town.mode<0)))):
		village()
		return
	if panel=="" and tap and e.keycode==KEY_TAB and phase=="trail" and town.mode<0:
		free_look=not free_look
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if free_look else Input.MOUSE_MODE_VISIBLE
		return
	if panel=="" and not photo and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE and e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		var target=hud.hit(e.position)
		if target!="" and not target.begins_with("bell"):
			action(target)
			return
	if panel=="town":
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode in [KEY_J,KEY_ESCAPE]: open("")
			elif e.keycode==KEY_I: action("story")
			elif e.keycode==KEY_F: action("walks")
			elif town.walks_page:
				if e.keycode in [KEY_1,KEY_2,KEY_3,KEY_4]: trails.scenic(self,e.keycode-KEY_1)
			elif e.keycode==KEY_TAB: action("cabins")
			elif e.keycode==KEY_E and not town.cabin_page and town.near(self)>=0: action("play")
			elif not town.cabin_page and e.keycode in [KEY_1,KEY_2,KEY_3]:
				var i=e.keycode-KEY_1
				if e.ctrl_pressed: town.play(self,i,true)
				else: town.guide(self,i,not e.shift_pressed)
		elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT: action(hud.hit(e.position))
		return
	if panel=="" and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_P:
		studio.enter(self)
		return
	if e is InputEventKey and not e.echo and e.pressed and e.keycode==KEY_J and panel in ["","pause"]:
		action("town")
		return
	if town.mode>=0 and panel=="" and not (e is InputEventKey and e.keycode in [KEY_ESCAPE,KEY_H,KEY_F11,KEY_M,KEY_N]):
		if e is InputEventKey and e.pressed and not e.echo: town.key(self,e.keycode)
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			var id=hud.hit(e.position)
			if id.begins_with("bell"): town.answer(self,int(id.right(1)))
		return
	if panel=="" and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_E and town.near(self)>=0:
		town.play(self,town.near(self))
		return
	if panel=="" and tap and e.keycode==KEY_E and waypoints.lake.near(self):
		action("lake")
		return
	if panel=="" and tap and e.keycode==KEY_E and town.christmas.nearby(self):
		action("pip")
		return
	if panel=="" and e is InputEventKey and not e.echo and e.pressed and e.keycode==KEY_C:
		trial.cycle_style(self)
		town.square.refresh(self)
		return
	if phase=="trial" and panel=="" and not (e is InputEventKey and e.keycode in [KEY_ESCAPE,KEY_H,KEY_F11,KEY_M,KEY_N]):
		trial.input(self,e)
		return
	if e is InputEventKey and not e.echo:
		if e.pressed and e.keycode==KEY_N:
			music.enabled=not music.enabled
			music.pause(panel!="" or sounds.muted or town.mode==town.BELLS)
			return
		if panel=="" and e.pressed and e.keycode==KEY_E and (hearth.near(self) or hearth.going(self)):
			hearth.toggle(self)
			return
		if panel=="" and hearth.active and e.pressed and e.keycode in [KEY_W,KEY_S,KEY_A,KEY_D,KEY_SPACE,KEY_ENTER,KEY_F]:
			hearth.leave(self)
		if e.keycode==KEY_E and e.pressed and panel=="" and phase=="trail" and (wild.nearby or wild.guiding(self)):
			free_look=true
			Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
			town.thread.clear()
			wild.follow(self)
			return
		if e.keycode==KEY_E and phase=="trail": return
		if e.keycode in [KEY_SPACE,KEY_E,KEY_ENTER]:
			if panel!="" and e.pressed and e.keycode==KEY_ENTER: open("")
			else: control(e.keycode,e.pressed)
		elif e.keycode in [KEY_ESCAPE,KEY_F11,KEY_M,KEY_H,KEY_R]:
			super._input(e)
			if e.keycode==KEY_M:
				music.pause(panel!="" or sounds.muted or town.mode==town.BELLS)
				story.audio.quiet(panel!="" or sounds.muted)
				walker.quiet(sounds.muted)
				if town.mode==town.BELLS: town.quiet_bells(panel!="",sounds.muted)
		elif e.pressed and panel=="" and phase=="trail":
			if e.keycode in [KEY_V,KEY_W,KEY_S,KEY_A,KEY_D,KEY_F]:
				free_look=true
				Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
			if e.keycode==KEY_V: eyes=not eyes
			if e.keycode==KEY_F:
				if trails.touring: trails.stop()
				elif not at_launch():
					follow.clear()
					look_until=clock
					town.thread.clear()
					trails.tour(Vector2(hiker.position.x,-hiker.position.z))
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed and panel!="": action(hud.hit(e.position))
		else:
			if e.pressed and hearth.active: hearth.leave(self)
			control(-1,e.pressed)
	elif phase!="flight" and panel=="":
		if e is InputEventMouseMotion and (dragging or free_look):
			if e.relative.length_squared()<.25: return
			last_look=clock
			look_until=clock+3.4
			yaw-=e.relative.x*.00265
			pitch=camera_pitch(pitch+e.relative.y*.00235)
			if phase=="climb": yaw=clampf(yaw,-1.16,1.16)
		elif e is InputEventMouseButton:
			super._input(e)
			if free_look: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func hike(dt):
	if phase!="trail" or dt<=0.: return
	hearth.arrive(self)
	if hearth.active:
		story.exert(dt,false,0.,46.)
		hearth.kneel(self,dt)
		return
	town.walk(self,dt)
	walker.step(self,dt)
	if phase!="trail": return
	var p=Vector2(hiker.position.x,-hiker.position.z)
	for i in 3:
		if not trails.found[i] and p.distance_to(trails.PLACES[i])<[2.2,2.7,4.35][i]:
			trails.found[i]=true
			trails.last_place=i
			trails.named_at=clock
			if trails.touring and trails.destination==i:
				trails.stop()
			hiker.badges(trails.found)
			for k in 3: sounds.tone([330.,392.,494.][i]*[1.,1.5,2.][k],1.28,k*.24)
	if trails.last_place==2 and clock-trails.named_at<1.6 and clock>look_until and not dragging and velocity.length()<.13:
		pitch=lerpf(pitch,-.13,1.-exp(-dt*2.1))
	if at_launch():
		if arrival<0.:
			arrival=clock
			follow.clear()
			trails.stop()
			for i in 4: sounds.tone([330,494,659,988][i],1.3,.24*i)
		if not dragging and clock>look_until and velocity.length()<.1:
			yaw=lerp_angle(yaw,-.202,1.-exp(-dt*1.6))
			pitch=lerpf(pitch,-.102,1.-exp(-dt*1.15))
	else:
		arrival=-100.

func finish():
	super.finish()
	hiker.badges(trails.found)

func climb(dt):
	if next==level and not follow.is_empty(): next+=1
	if next!=level:
		tween+=dt/(.56+.105*difficulty()+.038*sin(level*2.7))
		if tween>=1.:
			grip_time=clock
			chalk.position=hold_at(next)+Vector3.BACK*.075
			chalk.restart()
			chalk.emitting=true
			sounds.grip(next%3==0,section+next/3)
			level=next
			tween=0.
			if level==last:
				finish()
				return
	pose_climb()

# The winter guide eases the ridge offset into pitch as it walks. Keep
# that angle when the guide stops or the player takes over.
func framing_pitch():
	return pitch

# First person has no orbiting camera boom to collide with the landscape.
func rock_clearance(focus:Vector3,dir:Vector3,length:float)->float:
	if eyes and view.blend>=1.: return length
	var limit=super.rock_clearance(focus,dir,length)
	var dt=view.frame_dt
	var shift=focus-view.last_focus
	var change=dir-view.horizon
	view.horizon=dir
	view.last_focus=focus
	if not guided or dt<=0. or shift.length_squared()>1. or dragging or clock<=look_until:
		view.predicted_arm=0.
		return limit
	# On guided bends, start drawing in before the lens reaches the next
	# rock. The current limit still prevents the lens entering the wall.
	if view.predicted_arm<=0.: view.predicted_arm=limit
	var lead=.149/dt
	var peek=focus+(shift*lead).limit_length(.65)
	var forward=(dir+(change*lead).limit_length(.23)).normalized()
	var future=super.rock_clearance(peek,forward,length)
	view.predicted_arm=lerpf(view.predicted_arm,future,1.-exp(-dt*8.6))
	var soft=view.predicted_arm+.13
	var margin=maxf(0.,.54-absf(limit-soft))
	return minf(limit,soft)-margin*margin/(4.*.54)

func terrain_clearance(focus:Vector3,dir:Vector3,length:float)->Vector3:
	if eyes and view.blend>=1.: return Vector3(length,0.,0.)
	var bounds=super.terrain_clearance(focus,dir,length)
	return view.clear_posts(focus,dir,bounds)

func frame_camera(dt=0.):
	view.frame_dt=dt
	super.frame_camera(dt)
	view.update(self,dt)
	waypoints.lake.frame(self,dt)
	story.visit.blend_back(self,dt)
	if not spirit.is_inside_tree(): return
	var t=clock
	var anchor=hiker.position
	var side=1.21+.26*sin(t*1.61)
	var height=1.74+.19*sin(2.36*t)+.09*sin(5.3*t)
	var goal=anchor+Vector3(-side,height,-1.45-.44*cos(t*.92))
	if phase=="trail":
		var forward=Vector3.FORWARD.rotated(Vector3.UP,view_yaw)
		var bearing=forward.lerp(walker.ahead,.32) if moving>.1 else forward
		var lateral=forward.cross(Vector3.UP)
		goal=anchor+bearing*(2.92 if eyes else 1.87)-lateral*side
		if waypoints.lake.near(self):
			goal=goal.lerp(anchor+Vector3(1.,.1,2.1),smoothstep(13.6,15.1,-anchor.x))
		goal.y=lerpf(anchor.y,walking_height(goal.x,-goal.z),.66)+height
		if band<3 and Route.face(goal.x,band)>.1: goal.z=maxf(goal.z,wall+.72)
		if hearth.active:
			goal=waypoints.fire+Vector3(.1,2.06+.18*sin(t*2.),-.91)
		if at_launch():
			if eyes: goal=anchor+forward*3.4-lateral*1.5+Vector3.UP*(height+.31)
			else: goal=anchor+Vector3(1.3*cos(t*1.9),height+.76,1.3*sin(t*1.9))
	elif phase=="climb" or phase=="approach":
		var lead=hold_at(mini(last,level+1))
		goal=lead+Vector3(-.84-.35*sin(.86*t),height-1.28,.47)
	elif phase=="mantle":
		goal=anchor+Vector3(-side,height-.12,1.-1.84*smoothstep(.72,2.1,summit_time))
	spirit.fly(goal,camera,t,dt)
	grove.shimmer(t,anchor)

func shutdown():
	story.audio.stop()
	waypoints.stop_audio()
	super.shutdown()

func take_off():
	launch=hiker.position
	last_view=camera.global_transform
	wild.launch()
	phase="flight"
	hiker.visible=true
	follow.clear()
	spirit.visible=false
	wings.visible=true
	for dust in wing_trails: dust.emitting=true
	flight_time=0.
	bank=0.
	drift=0.
	for i in 4: sounds.tone([392,587,784,1175][i],1.4,i*.13)

func glide(dt):
	flight_time+=dt
	var t=flight_time
	var u=clampf((t-1.3)/(FLIGHT-1.3),0.,1.)
	var lift=smoothstep(0.,2.8,t)
	sounds.wind.volume_db=4.8*lift
	winter.height(lift*(1.-smoothstep(.48,.96,u)))
	var turn=key(KEY_D)-key(KEY_A)+key(KEY_RIGHT)-key(KEY_LEFT)
	bank=lerpf(bank,clampf(turn,-1.,1.),1.-exp(-dt*4.))
	drift=clampf(drift-10.*bank*dt,-25.,25.)
	var x=lerpf(launch.x,0.,u)+(10.*sin(TAU*u)+drift)*sin(PI*u)
	var y=launch.y+lift*(16.+1.2*sin(t*1.1))-34.*smoothstep(.19,1.,u)+10.5*smoothstep(.72,.99,u)
	hiker.position=Vector3(x,y,lerpf(launch.z,9.6,u))
	hiker.rotation=Vector3(-.57*lift,PI*(smoothstep(0.,1.62,t))+.38*bank,.39*bank)
	var spread=smoothstep(0.,1.02,t)
	var feet=[]
	var hands_=[]
	for s in [-1,1]:
		feet.append(Vector3(s*.16,lift*(.18+.04*s),.49*lift))
		hands_.append(Vector3(s*(.29+spread*.51),.77+.53*spread,-.08-.15*lift))
	hiker.pose(Vector3(0,.89,0),feet,hands_,0.,false,0.,true)
	wings.position=Vector3(0,1.21,.34)
	wings.scale=Vector3.ONE*maxf(.001,2.13*spread)
	wings.flutter(.22+(.19+.39*(1.-lift))*sin(t*4.4))
	var focus=hiker.position+Vector3.UP*1.27
	var orbit=PI*smoothstep(.01,2.82,t)
	camera.position=focus+Vector3(7.*sin(orbit),lerpf(-.5,2.92,lift),7.*cos(orbit))
	camera.look_at(focus+Vector3.BACK*2.66*lift)
	camera.global_transform=last_view.interpolate_with(camera.global_transform,smoothstep(0.,1.7,t))
	air.animate(clock,focus)
	grove.shimmer(clock,focus)
	scenery.animate(clock)
	curtain=smoothstep(.93,1.,u)
	if t>=FLIGHT:
		restart()
		home=true
		curtain=1.
		sounds.tone(392,1.55)

func _process(dt):
	if panel=="":
		if story.active(self):
			story.tick(self,minf(dt,.24))
			return
		if phase=="trial":
			trial.tick(self,minf(dt,.24))
			return
		town.square.animate_square(clock,hiker.position)
		if town.mode<0: story.animate(self,minf(dt,.24))
		town.christmas.animate(clock,hiker.position)
		if town.mode>=0:
			town.tick(self,minf(dt,.24))
			if town.mode==town.RUSH: music.tick(self,dt)
			return
		if phase=="flight":
			dt=minf(dt,.32)
			clock+=dt
			glide(dt)
			hud.queue_redraw()
		else:
			rest=rest+dt if follow.is_empty() else 0.
			curtain=move_toward(curtain,0.,dt*.88)
			super._process(dt)
			town.thread.update(self)
		music.tick(self,minf(dt,.32))
		hearth.tick(self,minf(dt,.32))
		wild.tick(self,minf(dt,.32))
		waypoints.weather(self,minf(dt,.32))
		paper.set_shader_parameter("curtain",curtain)
	elif panel=="camera": studio.update(self,minf(dt,.12))
	else:
		if panel=="letter": story.card.advance(self,dt)
		elif panel=="talk":
			if phase=="skate": story.rink.chat_frame(self,minf(dt,.12))
			else: story.visit.animate(self,minf(dt,.12))
		hud.queue_redraw()
