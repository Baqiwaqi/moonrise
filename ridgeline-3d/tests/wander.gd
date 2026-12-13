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
	root.get_texture().get_image().save_jpg("/tmp/wander-"+label+".jpg",.96)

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
	await snap("opening")
	press(KEY_V)
	press(KEY_V,false)
	run(.65)
	print("eyes ",game.eyes)
	check(not game.hiker.visible and game.camera.position.distance_to(game.hiker.position+Vector3.UP*1.6)<.12,"Eye level")
	await snap("eyes")
	press(KEY_W)
	run(.1)
	var slow=game.velocity.length()
	run(.83)
	check(slow>0. and slow<game.velocity.length(),"Ease into a walk")
	press(KEY_W,false)
	run(.46)
	check(game.velocity.length()<.05,"Stop without sliding")
	for k in 4:
		press(KEY_F)
		press(KEY_F,false)
		print("Route to ",k," ",game.trails.path.size()," ",game.trails.PLACES[k])
		for j in 2600:
			game._process(step)
			var d=-game.hiker.position.z
			if d>8.: await snap("wood")
			if d>21.: await snap("fork")
			if d>37.: await snap("lodge")
			if d>62.: await snap("approach")
			if d>77.: await snap("tower")
			if not game.trails.touring: break
		run(1.25)
		print("Stopped ",game.hiker.position," ",game.clock)
		check(game.trails.found[k] if k<3 else game.at_launch(),"Lantern walk "+str(k))
		await snap("place"+str(k))
	game.restart()
	press(KEY_F)
	press(KEY_F,false)
	run(5.)
	press(KEY_W)
	run(.17)
	check(not game.trails.touring,"Manual steering takes over")
	press(KEY_W,false)
	run(.5)
	press(KEY_SPACE)
	run(43.)
	press(KEY_SPACE,false)
	check(game.completed[0],"Return to the climbing route")
	print(failures," failures")
	game.waypoints.stop_audio()
	game.sounds.wind.stop()
	game.sounds.falls.stop()
	for i in 12: await process_frame
	await create_timer(.14).timeout
	quit(1 if failures>0 else 0)
