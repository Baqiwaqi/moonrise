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
	root.get_texture().get_image().save_jpg("/tmp/quest-"+label+".jpg",.96)

func run(seconds):
	for i in roundi(seconds/step): game._process(step)

func tap(k):
	press(k)
	press(k,false)

func click(id):
	game.hud.queue_redraw()
	for i in 2: await process_frame
	if not game.hud.hits.has(id):
		check(false,"Missing button "+id)
		return
	var position=game.hud.hits[id].get_center()
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=position
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		game._input(e)

func lit_strands(tree):
	var mask=0
	for i in tree.lights.size():
		var strand=tree.lights[i]
		if strand.is_visible_in_tree() and strand.multimesh.instance_count>0:
			mask|=1<<i
	return mask

func test():
	game=load("res://moonrise/moonrise.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.sounds.muted=true
	game.trial.persist=false
	await process_frame
	await physics_frame
	var t=game.town
	var b=game.trial.book
	b.badges.fill(0)
	t.rounds=0
	t.fastest=0.
	t.found.fill(false)
	t.square.refresh(game)
	run(.6)
	await snap("start")
	check(lit_strands(t.christmas)==0 and not t.square.festive.visible,"Fresh snow starts with unlit branches and arch")
	var origin=game.hiker.position
	game.hiker.position=t.christmas.PIP+Vector3.BACK
	run(.1)
	await snap("pip")
	tap(KEY_E)
	check(game.panel=="town","Pip offers the quest map")
	tap(KEY_ESCAPE)
	game.hiker.position=origin
	game.frame_camera()
	tap(KEY_F1)
	await snap("help")
	check(game.panel=="help","Help opens on the trail")
	tap(KEY_F1)
	await click("town")
	check(game.panel=="town","Clickable quest button")
	await snap("guide")
	await click("map1")
	run(.45)
	check(t.thread.target==1 and not game.trails.touring and t.thread.beads.visible_instance_count>0,"Manual route lights up")
	await snap("pin")
	tap(KEY_J)
	tap(KEY_2)
	run(4.)
	await snap("route")
	press(KEY_W)
	run(.45)
	press(KEY_W,false)
	check(t.thread.target==1 and not game.trails.touring,"Manual takeover keeps the route")
	tap(KEY_TAB)
	check(not game.free_look,"Cursor unlocks on foot")
	tap(KEY_J)
	await click("pin_off")
	check(t.thread.target<0 and game.panel=="","Pin can be dismissed")
	t.rounds=5
	t.fastest=18.
	t.square.refresh(game)
	check(t.christmas.mask==4,"Old partial melody still needs finishing")
	check(lit_strands(t.christmas)==4,"Lantern Rush alone lights the upper boughs")
	t.rounds=7
	t.square.refresh(game)
	check(t.christmas.mask==6 and not t.christmas.crown.visible,"Two games light two strands")
	check(lit_strands(t.christmas)==6 and not t.square.festive.visible,"Echo Bells adds the middle lights before the finale")
	game.hiker.position=t.Sites.STOPS[0]
	game.band=2
	tap(KEY_E)
	run(.3)
	await snap("sky")
	game.trial.elapsed=25.
	game.trial.land(game,game.trial.islands.size()-1)
	run(.1)
	check(t.stamps(game).count(true)==3,"Finishing any sky course completes the quest")
	await snap("result")
	await click("home")
	run(1.7)
	check(game.phase=="trail" and game.hiker.position.z>9. and t.christmas.crown.visible and t.christmas.burst.visible_instance_count!=0,"Return from Sky Trials to celebrate")
	check(lit_strands(t.christmas)==7 and t.square.festive.is_visible_in_tree(),"Third win lights the complete tree and the arch")
	await snap("win")
	tap(KEY_J)
	await snap("wonmap")
	tap(KEY_ESCAPE)
	run(6.)
	check(t.christmas.burst.visible_instance_count==0 and t.christmas.crown.visible,"Christmas lights stay on after the party")
	for i in [1,2]:
		game.hiker.position=t.Sites.STOPS[i]
		tap(KEY_E)
		run(1.13)
		await snap("game"+str(i))
		await click("help")
		var before=t.elapsed
		run(.4)
		check(game.panel=="help" and t.elapsed==before,"Help freezes "+t.NAMES[i])
		tap(KEY_ESCAPE)
		await click("town")
		check(game.phase=="trail" and t.mode<0,"Clickable exit "+t.NAMES[i])
	tap(KEY_HOME)
	run(.5)
	check(game.hiker.position.z>9. and t.christmas.complete,"Home keeps the stars")
	var porch=game.hiker.position
	for id in [2,0,1]:
		tap(KEY_J)
		await click("visit"+str(id))
		check(game.phase=="trial" if id==0 else t.mode==id,"Instant replay of discovered "+t.NAMES[id])
		if id==2:
			press(KEY_UP)
			run(.24)
			press(KEY_UP,false)
			check(t.timer>0. and game.hiker.position.z<t.Sites.STOPS[id].z,"Arrow keys steer the lantern run")
		tap(KEY_J)
		check(game.hiker.position.is_equal_approx(porch),"Map replay returns to original trail position")
	tap(KEY_ESCAPE)
	tap(KEY_F1)
	tap(KEY_F1)
	check(game.panel=="pause","Help returns to pause")
	print(failures," failures")
	game.waypoints.stop_audio()
	game.sounds.wind.stop()
	game.sounds.falls.stop()
	for i in 12: await process_frame
	quit(1 if failures>0 else 0)
