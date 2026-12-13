extends SceneTree

const Sound=preload("res://moonrise/footsteps.gd")
const STEP=1./60.
var g
var failures=0
var snaps=[]

func _initialize():
	call_deferred("test")

func check(ok,msg):
	if ok: print("PASS ",msg)
	else:
		printerr("FAIL ",msg)
		failures+=1

func press(k,down=true):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(k):
	press(k)
	press(k,false)

func run(seconds):
	for i in roundi(seconds/STEP): g._process(STEP)

func snap(key):
	if not "--screens" in OS.get_cmdline_user_args() or snaps.has(key): return
	snaps.append(key)
	for j in 3: await process_frame
	root.get_texture().get_image().save_jpg("/tmp/foot-"+key+".jpg",.96)

func test():
	g=load("res://moonrise/moonrise.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.trial.persist=false
	g.music.enabled=false
	await process_frame
	await physics_frame
	# Manual stepping runs many simulated frames per mixer buffer.
	# Stop unrelated ambient loops before cycling audio settings.
	g.waypoints.stop_audio()
	g.sounds.wind.stop()
	await create_timer(.13).timeout
	var w=g.walker
	var surface=g.trails.woods
	var deep=Vector3(3.,0.,8.)
	check(w.surface_at(g,deep)==Sound.POWDER and w.snow(g,deep.x,-deep.z)>.95,"Loose snow beside the village")
	check(w.surface_at(g,Vector3(0.,0.,6.))==Sound.COBBLES,"Village paving follows the lane")
	for branch in surface.curves:
		var p=branch.sample_baked(branch.get_baked_length()*.5)
		check(w.snow(g,p.x,p.y)<.06,"Footing matches painted woodland path")
	# A tree next to the path may shade the snow, never change the footing.
	var point=surface.curves[0].sample_baked(4.)
	var mask=surface.woodland_map([Vector3(point.x,point.y,.19)])
	var cell=Vector2i((point+Vector2(60.,20.))*8.)
	var shaded=mask.get_pixelv(cell)
	check(shaded.g>.85 and shaded.r==surface.weight(point.x,point.y) and shaded.r>.9,"Root shadows preserve the packed trail underneath")
	var clips=[]
	for bank in [w.packed,w.soft,w.deck,w.stone]:
		for sample in bank:
			var pcm=sample.data
			var peak=0
			for i in range(0,pcm.size(),2):
				peak=maxi(peak,absi(pcm.decode_s16(i)))
			if peak>1024 and peak<31000 and not clips.has(pcm): clips.append(pcm)
	check(clips.size()==16,"Sixteen distinct footstep samples with headroom")
	press(KEY_W)
	for i in 84:
		g._process(STEP)
		if w.footfalls>0: break
	check(w.last_surface==Sound.COBBLES and w.voices[0].playing and w.voices[0].stream in w.stone,"First heel strike on cobbles")
	await create_timer(.049).timeout
	tap(KEY_M)
	check(g.sounds.muted and not w.voices[0].playing,"Mute stops the current step")
	run(.68)
	check(not w.voices[0].playing and not w.voices[1].playing,"Muted steps stay silent")
	tap(KEY_M)
	run(.51)
	await create_timer(.05).timeout
	tap(KEY_ESCAPE)
	var frozen=w.footfalls
	run(.55)
	check(w.footfalls==frozen and not w.voices[0].playing and not w.voices[1].playing,"Pause silences both boots and freezes gait")
	tap(KEY_ESCAPE)
	press(KEY_W,false)
	run(.51)
	g.sounds.muted=true
	g.restart()
	run(.21)
	# Exercise the real themed walk, including the turn to the pier.
	tap(KEY_I)
	tap(KEY_1)
	var camera_near=INF
	var camera_speed=0.
	var slide=[]
	var snow_steps=0
	var wood_steps=0
	var no_wood_prints=true
	var last_surface=-1
	var seams=0
	for i in 2100:
		var eye=g.camera.position
		var previous=w.footfalls
		var prints=g.winter.index
		var stance=int(g.walk_cycle<PI)
		var boot=g.hiker.boots[stance].global_position
		g._process(STEP)
		var p=g.hiker.position
		if p.x< -8. and -p.z>26.:
			camera_near=minf(camera_near, g.camera.position.distance_to(p+Vector3.UP*1.6))
			camera_speed=maxf(camera_speed,eye.distance_to(g.camera.position)/STEP)
		if p.x< -10.: await snap("turn")
		if p.x< -12.: await snap("wood")
		if previous!=w.footfalls:
			if w.last_surface==Sound.PACKED: snow_steps+=1
			if w.last_surface==Sound.TIMBER:
				wood_steps+=1
				no_wood_prints=no_wood_prints and prints==g.winter.index
				if last_surface!=Sound.TIMBER: seams+=1
			last_surface=w.last_surface
		elif g.velocity.length()>1.3:
			slide.append(boot.distance_to(g.hiker.boots[stance].global_position))
		if not g.trails.touring: break
	check(g.waypoints.lake.near(g),"Walk reaches the pier")
	check(snow_steps>25 and wood_steps>=4 and seams==1,"Packed snow changes to boards once")
	check(no_wood_prints,"No snow prints laid on timber")
	var bounds=g.winter.ground.get_shader_parameter("track_bounds")
	var box=Rect2(bounds.x,bounds.y,bounds.z-bounds.x,bounds.w-bounds.y)
	var contained=box.size.length()<30.
	for foot in g.winter.tracks:
		if not box.grow(-.2).has_point(Vector2(foot.x,foot.y)): contained=false
	check(contained,"Snow shading follows the last 24 prints through the turn")
	check(camera_near>3.9 and camera_speed<9.,"No camera collapse during the pier turn")
	slide.sort()
	check(slide.size()>300 and slide[floori(.95*slide.size())]<.001,"Stance boot stays planted through bends")
	print("Camera distance ",camera_near," peak speed ",camera_speed," boot slip p95 ",slide[floori(.95*slide.size())] if slide else -1.)
	run(.76)
	g.yaw=PI*.5
	g.sounds.muted=false
	press(KEY_W)
	press(KEY_SHIFT)
	run(1.)
	check((w.voices[0].stream in w.deck or w.voices[1].stream in w.deck) and w.last_surface==Sound.TIMBER,"Boards have a separate hollow contact sound")
	# Let both hollow board samples ring out before resetting the scene.
	await create_timer(.4).timeout
	var resting=g.story.energy
	run(.64)
	check(g.velocity.length()<.05 and g.story.energy>=resting,"Blocked sprint releases speed and recovers stamina")
	press(KEY_W,false)
	press(KEY_SHIFT,false)
	run(.47)
	var gap=0.
	for boot in g.hiker.boots: gap=maxf(gap,absf(boot.global_position.y-g.Scenery.DECK))
	check(gap<.04,"Both boots settle at deck height")
	g.sounds.muted=true
	await create_timer(.1).timeout
	g.restart()
	var reset=g.winter.ground.get_shader_parameter("track_bounds")
	check(reset.x>reset.z and reset.y>reset.w,"Restart clears the snow print region")
	press(KEY_W)
	press(KEY_SHIFT)
	run(.65)
	await snap("run")
	var first=w.footfalls
	run(.9)
	check(w.footfalls-first in [3,4],"Longer stride at running speed")
	press(KEY_SHIFT,false)
	press(KEY_W,false)
	run(.51)
	check(g.velocity.length()<.03 and g.moving<.06,"Stop at rest without a trailing step")
	for audio in g.sounds.get_children(): audio.stop()
	await create_timer(.25).timeout
	print(failures," failures")
	quit(1 if failures>0 else 0)
