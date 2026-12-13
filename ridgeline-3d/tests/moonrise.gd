extends SceneTree
var game
var failures=0
var seen={}
func _initialize():
	call_deferred("test")

func check(ok,msg):
	if not ok:
		failures+=1
		printerr("FAIL ",msg)
	else: print("PASS ",msg)

func press(key,down=true):
	var e=InputEventKey.new()
	e.keycode=key
	e.pressed=down
	game._input(e)

func snap(label):
	if seen.has(label): return
	seen[label]=true
	if not "--screens" in OS.get_cmdline_user_args(): return
	for j in 3: await process_frame
	root.get_texture().get_image().save_jpg("/tmp/moon-"+label+".jpg",.96)
	print("Shot ",label)

func snow_seams(land):
	# A joint between a distant patch and a full grid must retain both
	# endpoints of every original edge, even where row counts differ.
	var w=land.SPAN+1
	if land.grids.is_empty(): return false
	for rows in land.grids:
		var indices=land.grids[rows]
		var area=0
		var used={}
		for i in range(0,indices.size(),3):
			var a=indices[i]
			var b=indices[i+1]
			var c=indices[i+2]
			var twice=(b/w-a/w)*(c%w-a%w)-(c/w-a/w)*(b%w-a%w)
			if twice<=0: return false
			area+=twice
			used[a]=true
			used[b]=true
			used[c]=true
		if area!=2*(rows-1)*land.SPAN: return false
		for x in w:
			if not used.has(x) or not used.has((rows-1)*w+x): return false
		for z in rows:
			if not used.has(z*w) or not used.has(z*w+w-1): return false
	return true

func test():
	game=load("res://moonrise/moonrise.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.sounds.muted=true
	game.trial.persist=false
	await process_frame
	await physics_frame
	game._process(.01)
	check(snow_seams(game.landscape),"Distant snowfields keep full edges, winding and area")
	await snap("woods")
	press(KEY_SPACE)
	var rested=false
	var tracks=false
	var step=1./30.
	for frame in 3600:
		game._process(step)
		var d=-game.hiker.position.z
		if d>12. and not tracks:
			tracks=true
			# The cursor wraps to zero every 24 steps. Verify the last print
			# actually landed where the boot touched down.
			var print_at=game.winter.tracks[game.winter.index-1]
			var planted=game.walker.last_boot
			check(Vector2(print_at.x,print_at.y).distance_to(Vector2(planted.x,planted.z))<.01 and planted.distance_to(game.hiker.position)<1.5,"Boot tracks in powder")
			await snap("turn")
		if d>26.: await snap("ridge")
		if d>70.: await snap("high")
		if game.phase=="climb" and game.level==2 and not rested:
			press(KEY_SPACE,false)
			for j in 30: game._process(step)
			var pos=game.hiker.position
			for j in 18: game._process(step)
			check(game.level==game.next and game.hiker.position.distance_to(pos)<.001,"Release rests on rock")
			await snap("rest")
			press(KEY_SPACE)
			rested=true
		if game.phase=="climb" and game.level==5:
			await snap("climb"+str(game.section))
		if game.at_launch(): break
	print("Time ",game.clock," ",game.phase," ",game.band," ",game.hiker.position)
	check(game.at_launch() and game.completed==[true,true,true],"Continuous ascent of all three walls")
	check(game.journal.save_path.is_empty() and game.journal.total(game.journal.best)==0,"Original records untouched")
	if game.at_launch():
		for i in 124: game._process(step)
		await snap("peak")
		press(KEY_SPACE,false)
		press(KEY_SPACE)
		press(KEY_SPACE,false)
		check(game.phase=="flight","Launch")
		press(KEY_ESCAPE)
		game._process(.25)
		check(game.flight_time==0. and game.panel=="pause","Pause freezes flight")
		await snap("pause")
		press(KEY_ESCAPE)
		for j in 635:
			game._process(step)
			if j==102:
				await snap("flight")
				var e=InputEventKey.new()
				e.keycode=KEY_A
				e.pressed=true
				Input.parse_input_event(e)
				Input.flush_buffered_events()
				await process_frame
			if j==141:
				print("Steering ",game.bank," ",game.drift," ",Input.is_key_pressed(KEY_A))
				check(game.drift>1.,"Steer while airborne")
				var up=InputEventKey.new()
				up.keycode=KEY_A
				Input.parse_input_event(up)
				Input.flush_buffered_events()
				await process_frame
			if j==267: await snap("soar")
			if j==475: await snap("landing")
		check(game.home and game.phase=="trail" and game.band==0 and game.trailed<.1,"Back at trailhead")
		await snap("home")
	print(failures," failures")
	game.waypoints.stop_audio()
	game.sounds.wind.stop()
	game.sounds.falls.stop()
	for i in 12: await process_frame
	await create_timer(.14).timeout
	quit(1 if failures>0 else 0)
