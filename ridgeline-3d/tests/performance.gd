extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var t=Time.get_ticks_usec()
	var game=load("res://game.tscn").instantiate()
	game.journal=game.Journal.new("")
	root.add_child(game)
	game.set_process(false)
	game.sounds.muted=true
	game.photo=true
	game.hud.queue_redraw()
	print("Load ms ",(Time.get_ticks_usec()-t)*.001)
	if DisplayServer.get_name()=="headless":
		var key=InputEventKey.new()
		key.keycode=KEY_W
		key.pressed=true
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		t=Time.get_ticks_usec()
		for i in 2000:
			if i%240==0: game.restart()
			game._process(1./60.)
		print("Logic us/frame ",(Time.get_ticks_usec()-t)/2000.)
	else:
		for view in [[0.,0.,.175,.144],[-8.,27.,.88,.19],[11.,131.,PI,.19]]:
			var d=view[1]
			var x=view[0]
			game.band=game.Route.band(d)
			game.hiker.position=Vector3(x,game.Route.ground(x,d,game.band),-d)
			game.yaw=view[2]
			game.pitch=view[3]
			game.frame_camera()
			for i in 4: await process_frame
			var times=[]
			for i in 12:
				t=Time.get_ticks_usec()
				game.clock+=.02
				game.frame_camera()
				await process_frame
				times.append((Time.get_ticks_usec()-t)*.001)
			times.sort()
			print("View ",d," median ms ",(times[5]+times[6])/2.," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	game.sounds.falls.stop()
	game.sounds.wind.stop()
	for i in 12: await process_frame
	await create_timer(.14).timeout
	quit()
