extends RefCounted

const FILE="user://winter.cfg"
const NAMES=["Lina","Mara","Teo","Ivo","Ari","Nell","Bo"]
const JOBS=["Skating coach","Lake keeper","Courier","Keeper of Emberfall","Sky guide","Bell ringer","Lamplighter"]
const PLACES=["Mirrorwater","Glassfall"]
var rink=preload("res://moonrise/ice/rink.gd").new()
var climb=preload("res://moonrise/ice/ascent.gd").new()
var keeper=preload("res://moonrise/town/host.gd").new()
var beacon=Node3D.new()
var crossing
var audio
var energy=100.
var tired=false
var lap=0.
var high=0
var restored=false
var saved=true
var met=0
var visit=preload("res://moonrise/town/visit.gd").new()
var speaker=-1
var reply=0
var returning_guest=false
var lines=[]
var original
var mouse_look
var seen=[]
var when=-100.
var letter_read=false
var card=preload("res://moonrise/town/letter.gd").new()

func build(g):
	load_book()
	audio=preload("res://moonrise/ice/soundscape.gd").new()
	g.add_child(audio)
	rink.build(g)
	g.add_child(climb)
	var s=g.town.square
	s.add_child(keeper)
	keeper.dress(0,3)
	keeper.position=Vector3(-15.91,4.,-44.08)
	keeper.rotation.y=-2.72
	s.block(keeper.position,.38,1.8)
	g.nearby.clear()
	g.index_obstacles()
	s.add_child(beacon)
	beacon.position=Vector3(-17.,9.85,-47.)
	for i in 6:
		var ray=BoxMesh.new()
		ray.size=Vector3(.062,1.42,.06)
		s.obj(beacon,ray,Vector3.ZERO,Color("fff3a6"),true).rotation.z=i*PI/6.
	s.Spirit.halos(beacon,[[Vector3.ZERO,6.,Color("ff942f")],[Vector3.ZERO,2.,Color("fff9a4")]],.91)
	beacon.visible=restored
	g.town.christmas.envelope.visible=finished(g)

func load_book():
	var cfg=ConfigFile.new()
	if cfg.load(FILE)!=OK: return
	var time=cfg.get_value("winter","lap",0.)
	if time is float and is_finite(time) and time>0.: lap=time
	var score=cfg.get_value("winter","high",0)
	if score is int: high=clampi(score,0,3000)
	var mask=cfg.get_value("winter","met",0)
	if mask is int: met=mask&127
	restored=high>0 and lap>0. and cfg.get_value("winter","lit",false)==true
	letter_read=restored and cfg.get_value("winter","letter",false)==true

func save(g):
	if not g.trial.persist: return
	var cfg=ConfigFile.new()
	cfg.set_value("winter","lap",lap)
	cfg.set_value("winter","high",high)
	cfg.set_value("winter","met",met)
	cfg.set_value("winter","lit",restored)
	cfg.set_value("winter","letter",letter_read)
	saved=cfg.save(FILE+".tmp")==OK and DirAccess.rename_absolute(FILE+".tmp",FILE)==OK

func active(g):
	return g.phase in ["skate","ice"]

func area(g):
	if g.town.mode>=0 or g.phase!="trail": return -1
	if g.waypoints.lake.near(g): return 0
	if g.hearth.near(g) and not g.hearth.active: return 1
	return -1

func nearby(g):
	var p=g.hiker.position
	if g.phase=="skate": return rink.nearby()
	if g.phase!="trail" or g.town.mode>=0 or g.hearth.active: return -1
	if p.distance_to(keeper.position)<5.3: return 3
	for i in g.town.square.hosts.size():
		if p.distance_to(g.town.square.hosts[i].position)<3.8: return 4+i
	return -1

func ready_to_light():
	return high>0 and lap>0. and not restored

func finished(g):
	return restored and g.town.christmas.complete

func by_pip(g):
	return finished(g) and not g.guided and g.phase=="trail" and g.town.mode<0 and g.hiker.position.distance_squared_to(g.town.christmas.PIP)<10.

func letter(g):
	if not finished(g): return
	if not letter_read:
		letter_read=true
		save(g)
	g.open("letter")
	card.play(g)
	# Let the last note of the tree celebration ring out first.
	card.age=minf(card.age,g.clock-g.town.christmas.since-2.52)

func journal_goal(g):
	if g.panel!="story": return
	if finished(g): letter(g)
	elif restored: g.action("town")
	elif ready_to_light():
		if nearby(g)==3: talk(g)
		else: g.trails.scenic(g,1)

func talk(g):
	speaker=nearby(g)
	if speaker<0: return
	g.trails.stop()
	g.guided=false
	g.velocity=Vector3.ZERO
	rink.speed=Vector2.ZERO
	if g.phase=="skate": rink.begin_chat(g)
	else: visit.begin(g,speaker)
	reply=0
	returning_guest=(met&(1<<speaker))!=0
	if not returning_guest:
		met|=1<<speaker
		save(g)
	lines=preload("res://moonrise/town/dialogue.gd").meet(g)
	g.sounds.tone(493.88,.27)
	g.open("talk")

func answer(g,i):
	if i==2 and speaker==3 and ready_to_light():
		restored=true
		# The seven lights the skater collected rise from the fire into the lens.
		var lights=[]
		for j in 7: lights.append([g.waypoints.fire,1.,Color("ffd26b")])
		crossing=g.town.square.Spirit.halo_field(g.town.square,lights,1.52)
		beacon.scale=Vector3.ONE*.065
		beacon.show()
		g.town.christmas.envelope.visible=finished(g)
		when=g.clock
		save(g)
		g.open("")
		g.town.fanfare(g)
		return
	visit.speaking=0.
	reply=i
	g.sounds.tone(587.33,.22)
	g.hud.queue_redraw()

func host_game(g):
	if g.panel!="talk" or speaker<4: return
	var id=speaker-4
	g.open("")
	visit.settle()
	# Speaking to a host counts as finding their game, even at the side
	# of a stall a few steps outside its normal start circle.
	if not g.town.found[id]:
		g.town.found[id]=true
		g.town.save(g)
	g.town.play(g,id,true,id==g.town.BELLS and reply==1)

func refresh():
	energy=100.
	tired=false

func exert(dt,push,drain,recovery):
	if energy<=.01: tired=true
	if tired and energy>=32.: tired=false
	var fast=push and not tired
	energy=clampf(energy+dt*(-drain if fast else recovery),0.,100.)
	return fast

func enter(g):
	var which=area(g)
	if which<0: return
	g.trails.stop()
	g.town.thread.clear()
	g.town.clue=-1
	g.waypoints.lake.clear()
	g.follow.clear()
	g.velocity=Vector3.ZERO
	g.guided=false
	g.moving=0.
	original=g.hiker.transform
	mouse_look=g.free_look
	g.free_look=false
	g.hiker.show()
	g.photo=false
	g.phase="skate" if which==0 else "ice"
	for node in [g.spirit,g.wild]:
		if node.visible:
			seen.append(node)
			node.hide()
	g.open("")
	retry(g,false)

func retry(g,race):
	audio.stop()
	refresh()
	g.chalk.emitting=false
	if g.phase=="skate": rink.reset(g,race)
	else: climb.reset(g)
	g.hud.queue_redraw()

func leave(g):
	audio.stop()
	if g.phase=="ice": climb.leave()
	else: rink.leave()
	for obj in seen: obj.show()
	seen.clear()
	g.phase="trail"
	g.free_look=mouse_look
	g.hiker.transform=original
	g.hiker.walk(g.clock,0.,0.)
	g.chalk.emitting=false
	g.reset_view=true
	g.open("")
	g.frame_camera()

func action(g,id):
	match id:
		"story": g.open("" if g.panel=="story" else "story")
		"journal_goal": journal_goal(g)
		"letter":
			if by_pip(g): letter(g)
		"carol":
			if g.panel=="letter": card.play(g)
		"talk": talk(g)
		"host_game": host_game(g)
		"ask1","ask2": answer(g,int(id.right(1)))
		"winter_play": enter(g)
		"ice_left": climb.strike(g,-1)
		"ice_right": climb.strike(g,1)
		"lap": retry(g,true)
		"free": rink.free_skate()
		_: return false
	return true

func input(g,e):
	var tap=e is InputEventKey and e.pressed and not e.echo
	if g.panel=="letter":
		if tap and e.keycode==KEY_I: g.open("story")
		elif tap and e.keycode==KEY_SPACE: card.play(g)
		elif tap and e.keycode==KEY_M:
			g.sounds.toggle()
			g.town.quiet_bells(false,g.sounds.muted)
		elif tap and e.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_L]: g.open("")
		elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT: g.action(g.hud.hit(e.position))
		return true
	if g.panel in ["talk","story"]:
		if tap:
			if e.keycode in [KEY_ESCAPE,KEY_I,KEY_T,KEY_ENTER]: g.open("")
			elif e.keycode==KEY_E: host_game(g)
			elif e.keycode==KEY_3: journal_goal(g)
			elif e.keycode==KEY_J and g.panel=="story": g.action("town")
			elif e.keycode in [KEY_1,KEY_2]:
				if g.panel=="story": g.trails.scenic(g,e.keycode-KEY_1)
				else: answer(g,1+e.keycode-KEY_1)
		elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT: g.action(g.hud.hit(e.position))
		return true
	if g.panel!="": return false
	if tap and e.keycode==KEY_T and nearby(g)>=0:
		talk(g)
		return true
	if g.phase=="trail" and g.town.mode<0 and tap:
		if e.keycode==KEY_L and by_pip(g):
			letter(g)
			return true
		if e.keycode==KEY_I:
			action(g,"story")
			return true
		if e.keycode==KEY_Q and area(g)>=0:
			enter(g)
			return true
	if not active(g): return false
	if e is InputEventKey and e.keycode in [KEY_ESCAPE,KEY_H,KEY_F11,KEY_M,KEY_N,KEY_P,KEY_J]: return false
	if tap:
		if e.keycode==KEY_R: retry(g,rink.racing)
		elif g.phase=="ice":
			if e.keycode in [KEY_LEFT,KEY_A]: climb.strike(g,-1)
			elif e.keycode in [KEY_RIGHT,KEY_D]: climb.strike(g,1)
		elif e.keycode==KEY_SPACE: action(g,"free" if rink.racing else "lap")
	elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and not g.photo:
		g.action(g.hud.hit(e.position))
	return true

func kindle(g):
	var age=g.clock-when
	if age>=3.4:
		crossing.queue_free()
		crossing=null
		beacon.scale=Vector3.ONE
		return
	var glow=smoothstep(1.38,2.52,age)
	beacon.scale=Vector3.ONE*(.065+.935*glow+.2*sin(PI*smoothstep(2.,3.4,age)))
	for i in 7:
		var u=clampf((age-.15-i*.165)/1.44,0.,1.)
		var arc=sin(u*PI)
		var p=(g.waypoints.fire+Vector3.UP*.65).lerp(beacon.position,u)
		# Clear the eaves before crossing over the lodge.
		p+=Vector3(.58+cos(4.*u+i*2.4)*1.12,1.53,1.94+.49*sin(4.*u+i*2.4))*arc
		var size=.001+1.15*smoothstep(.0,.13,u)*(1.-smoothstep(.88,1.,u))
		crossing.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),p))

func animate(g,dt):
	if g.phase=="trail":
		rink.neighbors(g,dt)
		if keeper.position.distance_squared_to(g.hiker.position)<484.: keeper.greet(g.clock,g.hiker.position)
		if restored:
			beacon.rotation.z=g.clock*.27
			beacon.position.y=9.85+.17*sin(g.clock*1.72)
			if crossing: kindle(g)

func tick(g,dt):
	g.clock+=dt
	if g.phase=="ice": climb.tick(g,dt)
	else:
		rink.tick(g,dt)
		g.scenery.animate(g.clock)
		g.waypoints.weather(g,dt)
	g.air.animate(g.clock,g.hiker.position+Vector3.UP)
	g.music.tick(g,dt)
	g.hud.queue_redraw()
