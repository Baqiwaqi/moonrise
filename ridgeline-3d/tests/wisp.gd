extends SceneTree
var game
var failures=0
var step=1./30.
var shots={}
func _initialize():
	call_deferred("test")

func check(ok,msg):
	if not ok:
		failures+=1
		printerr("FAIL ",msg)
	else: print("PASS ",msg)

func press(k,down=true):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func snap(label):
	if shots.has(label) or not "--screens" in OS.get_cmdline_user_args(): return
	shots[label]=true
	for j in 3: await process_frame
	root.get_texture().get_image().save_jpg("/tmp/wisp-"+label+".jpg",.96)

func run(seconds):
	for i in roundi(seconds/step): game._process(step)

func test():
	var start=Time.get_ticks_msec()
	game=load("res://moonrise/moonrise.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.sounds.muted=true
	game.trial.persist=false
	await process_frame
	await physics_frame
	print("Startup ",Time.get_ticks_msec()-start)
	game._process(.01)
	await snap("start")
	press(KEY_V)
	press(KEY_V,false)
	run(.64)
	await snap("fox")
	check(game.wild.nearby,"Fox waits at the fork")
	press(KEY_E)
	press(KEY_E,false)
	run(3.)
	check(game.wild.guiding(game),"Follow fox independently of the lantern walk")
	await snap("running")
	press(KEY_E)
	press(KEY_E,false)
	run(2.35)
	var waited=game.wild.offset
	run(1.)
	check(absf(game.wild.offset-waited)<.34,"Fox waits for a resting player")
	press(KEY_E)
	press(KEY_E,false)
	for frame in 1400:
		game._process(step)
		var d=-game.hiker.position.z
		if d>17.: await snap("pass")
		if d>24.: await snap("tree")
		if d>31.: await snap("arrive")
		if game.wild.awake: break
	check(game.wild.awake and not game.trails.touring,"Reach the willow and stop")
	print("Fox ",game.wild.fox.position," hiker ",game.hiker.position)
	run(1.38)
	await snap("awaken")
	run(3.2)
	check(game.wild.willow.bloom>.99,"Light travels to the ends of the branches")
	await snap("gold")
	press(KEY_V)
	press(KEY_V,false)
	run(1.)
	await snap("meadow")
	for i in 2:
		press(KEY_F)
		press(KEY_F,false)
		for frame in 2400:
			game._process(step)
			if not game.trails.touring: break
			if i==0 and frame==164: await snap("return")
		run(.91)
		check(game.trails.found[i],"Lantern stop after the detour "+str(i))
		check(game.wild.fox.position.distance_to(game.hiker.position)<4.4,"Fox stays with hiker on return")
	await snap("lodge")
	print("Lodge ",game.hiker.position)
	check(game.hearth.near(game),"Rest is accessible at lodge")
	press(KEY_E)
	press(KEY_E,false)
	run(3.43)
	check(game.hearth.active,"Rest by the fire")
	await snap("camp")
	var sun=game.hearth.sun
	press(KEY_ESCAPE)
	press(KEY_ESCAPE,false)
	run(1.)
	check(game.hearth.sun==sun,"Pause freezes time of day")
	press(KEY_ESCAPE)
	press(KEY_ESCAPE,false)
	run(3.3)
	await snap("rose")
	run(5.3)
	await snap("day")
	var old_camera=game.camera.transform
	var time=game.clock
	press(KEY_P)
	press(KEY_P,false)
	press(KEY_V)
	press(KEY_V,false)
	press(KEY_W)
	run(.51)
	press(KEY_W,false)
	check(game.panel=="camera" and game.camera.fov<60. and not game.hiker.visible and game.clock==time,"Reframe a still while the journey is paused")
	press(KEY_G)
	press(KEY_G,false)
	await snap("camera")
	if "--screens" in OS.get_cmdline_user_args():
		press(KEY_SPACE)
		press(KEY_SPACE,false)
		for j in 4: await process_frame
		check(game.studio.notice.begins_with("Saved"),"Save photo")
	press(KEY_ESCAPE)
	press(KEY_ESCAPE,false)
	check(game.panel=="" and game.camera.transform.is_equal_approx(old_camera) and game.hiker.visible,"Exit restores view and hiker")
	press(KEY_V)
	press(KEY_V,false)
	run(1.)
	await snap("sun")
	check(game.hearth.sun==1.,"Day breaks")
	press(KEY_E)
	press(KEY_E,false)
	run(1.3)
	check(not game.hearth.active and game.hearth.sun==1.,"Keep dawn when leaving")
	press(KEY_E)
	press(KEY_E,false)
	run(11.)
	check(game.hearth.active and game.hearth.sun==0.,"Return to moonlight")
	press(KEY_W)
	run(.23)
	press(KEY_W,false)
	check(not game.hearth.active,"Walk away")
	run(.5)
	for i in 2:
		press(KEY_F)
		press(KEY_F,false)
		for frame in 2200:
			game._process(step)
			if not game.trails.touring: break
		run(1.)
	check(game.at_launch(),"Summit with companion")
	press(KEY_SPACE)
	press(KEY_SPACE,false)
	run(5.)
	check(game.phase=="flight" and game.wild.feather.visible,"Companion takes flight")
	await snap("wings")
	run(5.)
	await snap("cross")
	run(11.)
	check(game.home and not game.wild.feather.visible,"Land together and reset wings")
	game.restart()
	check(not game.wild.awake,"New trip resets the trail")
	print(failures," failures")
	game.waypoints.stop_audio()
	game.sounds.wind.stop()
	game.sounds.falls.stop()
	for i in 12: await process_frame
	await create_timer(.14).timeout
	quit(1 if failures>0 else 0)
