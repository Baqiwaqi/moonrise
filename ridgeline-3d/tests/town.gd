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
	game.hud.queue_redraw()
	for j in 3: await process_frame
	root.get_texture().get_image().save_jpg("/tmp/town-"+label+".jpg",.96)

func run(seconds):
	for i in roundi(seconds/step): game._process(step)

func test():
	var start=Time.get_ticks_msec()
	game=load("res://moonrise/moonrise.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.sounds.muted=true
	game.trial.persist="--records" in OS.get_cmdline_user_args()
	if game.trial.persist and not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/moon-town-"):
		printerr("Select an isolated data folder to test saved scores")
		quit(1)
		return
	await process_frame
	await physics_frame
	var t=game.town
	t.found.fill(false)
	t.visited.clear()
	t.fastest=0.
	t.rounds=0
	t.square.refresh(game)
	run(.26)
	await snap("start")
	tap(KEY_J)
	await snap("guide")
	check(game.panel=="town","Trail guide")
	tap(KEY_TAB)
	check(t.cabin_page and t.visited.is_empty(),"Cabin clues start without names")
	await snap("notes")
	tap(KEY_TAB)
	check(t.found==[false,false,false],"A new journal starts without discovered games")
	for id in [1,2,0]:
		if game.panel=="": tap(KEY_J)
		tap(KEY_1+id)
		for j in 5200:
			game._process(step)
			if not game.trails.touring: break
		run(1.2)
		print("Approach ",id," ",game.hiker.position," facing ",game.yaw," run ",game.clock)
		check(t.clue==id and not t.found[id] and t.near(game)<0,"The guide leaves the last stretch to the player")
		await snap("clue"+str(id))
		press(KEY_W)
		for j in 195:
			game._process(step)
			if t.near(game)==id: break
		press(KEY_W,false)
		run(.5)
		print("Walked to ",game.hiker.position)
		check(t.found[id] and t.near(game)==id,"Discover "+t.NAMES[id]+" on foot")
		if t.near(game)!=id: break
		await snap("discovered"+str(id))
		tap(KEY_J)
		tap(KEY_1+id)
		run(5.)
		check(t.near(game)==id and not t.approaching,"Guide now walks directly to "+t.NAMES[id])
		await snap("place"+str(id))
		tap(KEY_E)
		run(1.02)
		await snap("play"+str(id))
		check(game.phase=="trial" if id==0 else t.mode==id,"Enter "+t.NAMES[id])
		if id>0:
			tap(KEY_ESCAPE)
			var before=t.elapsed
			run(.54)
			check(t.elapsed==before,"Pause freezes "+t.NAMES[id])
			tap(KEY_ESCAPE)
		if id==1:
			run(2.4)
			check(t.state=="answer","Three bells played")
			tap(KEY_1+(t.melody[0]+1)%4)
			check(t.state=="miss","Mismatched note")
			await snap("correction")
			check(t.missed_note!=t.melody[0] and t.missed_note>=0,"Identify the missed note")
			var tune=t.melody.duplicate()
			tap(KEY_SPACE)
			check(t.rehearsal and tune==t.melody,"Practice repeats the same melody slowly")
			for count in range(3,8):
				run(6.)
				check(t.state=="answer" and t.melody.size()==count,"Recall "+str(count)+" notes")
				for note in t.melody.duplicate():
					tap(KEY_1+note)
					run(.18)
			check(t.state=="win" and t.rounds==7,"Finish Echo Bells")
			await snap("song")
			tap(KEY_R)
			check(t.state=="listen" and t.melody.size()==3,"Fresh melody")
		if id==2:
			check(t.state=="ready" and t.timer==0.,"Clock waits for first step")
			press(KEY_SHIFT)
			press(KEY_W)
			run(.31)
			press(KEY_SHIFT,false)
			check(game.story.energy<100.,"Lantern Rush sprint consumes stamina")
			await snap("sprint")
			press(KEY_W,false)
			run(23.)
			check(t.state=="miss" and t.timer==t.LIMIT,"Lantern timer runs out")
			game.story.energy=9.
			tap(KEY_R)
			check(game.story.energy==100.,"Fresh sprint on retry")
			for k in [5,0,1,6,2,3,4]: run_to(t.spots[k])
			print("Lanterns ",t.collected," in ",t.timer)
			check(t.state=="win" and t.collected==7 and t.fastest>0.,"Run through seven lanterns with keyboard controls")
			await snap("won")
		tap(KEY_J)
		run(.22)
		check(game.phase=="trail" and t.mode<0,"Return to the discovery site")
	if game.trial.persist:
		var old=t.fastest
		t.fastest=0.
		t.rounds=0
		t.found.fill(false)
		t.load_scores()
		check(t.found==[true,true,true],"Discovered locations survive a reload")
		check(t.rounds==7 and is_equal_approx(t.fastest,old) and old>0.,"Town scores saved")
	tap(KEY_J)
	await snap("stamps")
	tap(KEY_1)
	run(.45)
	press(KEY_W)
	run(.12)
	press(KEY_W,false)
	check(not game.trails.touring,"Manual steering cancels the town guide")
	game.restart()
	tap(KEY_J)
	tap(KEY_2)
	for j in 3200:
		game._process(step)
		if not game.trails.touring: break
	check(t.near(game)==1,"Walk back to Spruce Hollow from home")
	# Exercise the real path grid and walker all the way to each front door.
	for id in [0,3,4,6,2,1,5]:
		var goal=t.Sites.porch(id)
		var p=game.hiker.position
		var trails=game.trails
		trails.stop()
		trails.touring=trails.plan(Vector2(p.x,-p.z),Vector2(goal.x,-goal.z))
		for j in 4500:
			if not trails.touring: break
			game._process(step)
		run(.4)
		var name_=t.Sites.HUTS[id][0]
		print(name_," ",game.hiker.position," vs ",goal)
		check(t.visited.has(name_) and t.square.porches[id][1].is_visible_in_tree(),"Light the porch at "+name_)
		if id in [1,3,5]:
			game.yaw=t.Sites.CABINS[id+2][1]
			game.pitch=-.12
			run(.66)
			await snap("cabin"+str(id))
	if game.trial.persist:
		t.visited.clear()
		t.load_scores()
		check(t.visited.size()==7,"All porch lights saved")
	tap(KEY_J)
	tap(KEY_TAB)
	await snap("album")
	tap(KEY_ESCAPE)
	for id in [0,2]:
		game.restart()
		tap(KEY_J)
		tap(KEY_1+id)
		for j in 4700:
			game._process(step)
			if not game.trails.touring: break
		run(.63)
		check(t.near(game)==id,"Revisit "+t.NAMES[id]+" from the village")
	print(failures," failures in ",Time.get_ticks_msec()-start," ms")
	game.waypoints.stop_audio()
	game.sounds.wind.stop()
	game.sounds.falls.stop()
	for i in 12: await process_frame
	await create_timer(.14).timeout
	quit(1 if failures>0 else 0)

func tap(key):
	press(key)
	press(key,false)

func run_to(goal):
	var held=[]
	for j in 100:
		var p=game.hiker.position
		var d=goal-Vector2(p.x,p.z)
		if d.length()<.66: break
		var keys=[]
		if absf(d.x)>.34: keys.append(KEY_D if d.x>0. else KEY_A)
		if absf(d.y)>.34: keys.append(KEY_S if d.y>0. else KEY_W)
		for k in held:
			if not k in keys: press(k,false)
		for k in keys:
			if not k in held: press(k)
		held=keys
		game._process(step)
	for k in held: press(k,false)
