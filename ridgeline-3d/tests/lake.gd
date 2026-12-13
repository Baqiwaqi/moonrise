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
	root.get_texture().get_image().save_jpg("/tmp/lake-"+label+".jpg",.96)

func run(seconds):
	for i in roundi(seconds/step): game._process(step)

func tap(key):
	press(key)
	press(key,false)

func test():
	game=load("res://moonrise/moonrise.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.sounds.muted=true
	game.trial.persist=false
	await process_frame
	await physics_frame
	var t=game.town
	var l=game.waypoints.lake
	var woods=game.trails.woods
	t.found.fill(false)
	t.visited.clear()
	run(.3)
	for id in 4:
		tap(KEY_J)
		if id==0: await snap("map")
		tap(KEY_F)
		check(game.panel=="town" and t.walks_page,"Walks page")
		if id==0: await snap("walks")
		tap(KEY_1+id)
		check(game.trails.touring and game.trails.destination==woods.OFFSET+id,"Select "+woods.ROUTES[id])
		for j in 4700:
			if not game.trails.touring: break
			game._process(step)
			var d=-game.hiker.position.z
			if id==1 and d>36.: await snap("shore")
			if id==2 and d>55.: await snap("bend")
			if id==3 and d>98.: await snap("high")
		run(.7)
		var p=game.hiker.position
		print("Stop ",id," ",p)
		check(Vector2(p.x,-p.z).distance_to(woods.GOALS[id])<1.42,"Reach "+woods.ROUTES[id])
		await snap("arrive"+str(id))
		if id==0:
			check(l.near(game) and t.near(game)<0 and not t.found[1],"Pier is for watching the water")
			tap(KEY_E)
			run(5.)
			check(l.watching and l.blend==1. and t.mode<0,"Watch the lake without playing a game")
			var fish=l.fish.duplicate()
			await snap("water")
			run(1.)
			check(fish!=l.fish,"Fish move under the surface")
			game.hearth.goal=1.
			run(11.)
			await snap("sun")
			game.hearth.goal=0.
			tap(KEY_E)
			run(1.)
			check(not l.watching and l.blend==0.,"Leave the lookout")
			tap(KEY_E)
			run(.3)
			press(KEY_S)
			run(.15)
			press(KEY_S,false)
			run(.9)
			check(not l.watching,"Moving dismisses the view")
		if id==1: check(game.hearth.near(game),"Can rest at the lodge")
		if id>1: check(t.visited.has(t.Sites.HUTS[0 if id==2 else 3][0]),"Discover the cabin on arrival")
	game.restart()
	tap(KEY_J)
	tap(KEY_2)
	for j in 3100:
		if not game.trails.touring: break
		game._process(step)
	run(1.3)
	await snap("hollow")
	press(KEY_W)
	for j in 200:
		game._process(step)
		if t.near(game)==1: break
	press(KEY_W,false)
	run(.4)
	check(t.near(game)==1 and not l.near(game),"Reach Echo Bells on dry land")
	tap(KEY_E)
	run(1.)
	await snap("bells")
	check(t.mode==1 and t.state=="listen","Play the relocated bells")
	tap(KEY_J)
	game.waypoints.stop_audio()
	game.sounds.wind.stop()
	game.sounds.falls.stop()
	for i in 6: await process_frame
	print(failures," failures")
	quit(1 if failures>0 else 0)
