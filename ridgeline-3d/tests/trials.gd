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
	root.get_texture().get_image().save_jpg("/tmp/sky-"+label+".jpg",.96)

func run(seconds):
	for i in roundi(seconds/step): game._process(step)

func test():
	var start=Time.get_ticks_msec()
	game=load("res://moonrise/moonrise.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.sounds.muted=true
	var t=game.trial
	t.persist="--records" in OS.get_cmdline_user_args()
	if t.persist and not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/moon-trial-"):
		printerr("Use a fresh temporary data directory for writing test scores")
		quit(1)
		return
	await process_frame
	await physics_frame
	game._process(.01)
	await snap("valley")
	tap(KEY_J)
	tap(KEY_1)
	for i in 5200:
		game._process(step)
		if not game.trails.touring: break
	run(1.3)
	press(KEY_W)
	for i in 170:
		game._process(step)
		if game.town.near(game)==0: break
	press(KEY_W,false)
	run(.42)
	check(game.town.near(game)==0 and game.phase=="trail","Walk to the gate at the pass")
	var original=game.hiker.transform
	tap(KEY_E)
	run(.5)
	check(game.phase=="trial" and not t.running and t.elapsed==0.,"Timer waits for player input")
	await snap("start")
	press(KEY_W)
	press(KEY_SPACE)
	run(.7)
	check(t.gliding and t.p.y>69. and t.p.z<-3.,"Launch and steer using keyboard")
	await snap("glide")
	tap(KEY_ESCAPE)
	var frozen=t.elapsed
	run(.5)
	check(game.panel=="pause" and t.elapsed==frozen,"Pause holds the clock")
	await snap("pause")
	tap(KEY_ESCAPE)
	press(KEY_SPACE,false)
	press(KEY_W,false)
	tap(KEY_R)
	check(t.elapsed==0. and t.floor_idx==0,"R resets the run")
	for i in 45: t.advance(game,step,Vector3.LEFT)
	check(t.falls==1 and t.elapsed>=3.49,"Falling costs two seconds")
	var full=[
		[1,2,3,5,6,7,8,9,10,12,13,14],
		[1,2,3,5,6,7,8,9,10,12,13,14,15,16,17],
		[1,2,3,4,5,6,8,9,10,11,13,14,15,16,17,18,19,20]]
	var fast=[
		[1,2,4,5,6,7,8,9,11,13,14],
		[1,2,4,5,6,7,8,9,11,13,14,15,16,17],
		[1,2,3,4,5,7,8,9,10,12,14,15,16,17,18,19,20]]
	for course in 3:
		tap(KEY_1+course)
		if course==1: await snap("drifting")
		if course==2: await snap("ice")
		var ok=await pilot(full[course],1./60.)
		check(ok and t.finished and t.falls==0 and t.gems==5,"All stars on "+t.book.NAMES[course])
		if ok:
			check(t.record and t.book.badges[course]&4 and t.book.record[course]==t.elapsed,"First finish and saved medals")
			await snap("result")
			check(t.book.flags[course]==t.splits and t.splits.size()>=2,"Record checkpoint splits")
			var prior=t.splits.duplicate()
			var old=t.elapsed
			tap(KEY_R)
			for i in 16: t.advance(game,step,Vector3.RIGHT)
			check(t.ghost.visible,"Personal ghost on retry")
			tap(KEY_R)
			var shortcut=await pilot(fast[course],1./30.)
			check(shortcut and t.finished and t.gems==3 and t.falls==0,"Alternate route on "+t.book.NAMES[course])
			check(t.previous==old and t.book.flags[course]==(t.splits if t.elapsed<old else prior),"Keep checkpoint splits paired with the fastest run")
			check(t.book.record[course]==minf(old,t.elapsed) and t.book.badges[course]&4,"Keep best time and earlier stars")
	check(t.book.total()==9 and t.book.style==3,"Nine medals unlock aurora wings")
	if t.persist:
		var b=preload("res://moonrise/sky/courses.gd").new()
		b.load_records()
		check(b.total()==9 and b.record==t.book.record and b.style==3 and b.echoes==t.book.echoes and b.flags==t.book.flags,"Load medals, times, wings and ghost samples from disk")
	tap(KEY_1)
	await pilot([1],step)
	press(KEY_SPACE)
	for i in 12: t.advance(game,step,Vector3.FORWARD)
	press(KEY_SHIFT)
	t.advance(game,step,Vector3.FORWARD)
	check(t.boost>0. and not t.charged and t.speed.z< -12.,"One star powers a midair dash")
	for j in 5: t.advance(game,step,Vector3.FORWARD)
	await snap("aurora")
	press(KEY_SHIFT,false)
	press(KEY_SPACE,false)
	tap(KEY_C)
	check(t.book.style==0 and game.wings.sides[0].material_override==null,"Return to gold wings")
	tap(KEY_1)
	# A quick tap should work for the opening hop without opening the wings.
	tap(KEY_SPACE)
	for i in 28: t.advance(game,step,Vector3.FORWARD)
	check(t.floor_idx==1 and not t.gliding and t.gems==1,"Tap jump reaches the first star")
	tap(KEY_R)
	for j in 100:
		t.advance(game,step,Vector3.FORWARD)
		if t.floor_idx<0: break
	tap(KEY_SPACE)
	t.advance(game,step,Vector3.FORWARD)
	check(t.speed.y>7.,"Late jump just past the lip")
	tap(KEY_2)
	await pilot([1,2],step)
	var deck=t.islands[2]
	var offset=t.p.x-deck.position.x
	for j in 19: t.advance(game,step,Vector3.ZERO)
	check(t.floor_idx==2 and absf(t.p.x-deck.position.x-offset)<.25,"Drifting ice carries a rider")
	tap(KEY_3)
	await pilot([1,2,3,4],step)
	var flag=t.checkpoint
	for i in 44: t.advance(game,step,Vector3.LEFT)
	check(flag==4 and t.floor_idx==4 and t.falls==1 and t.gems==1,"Flag saves stars and respawn position")
	tap(KEY_3)
	await pilot([1],step)
	for i in 52: t.advance(game,step,Vector3.ZERO)
	check(not t.islands[1].solid and t.floor_idx<0,"Ice gives way")
	for i in 120: t.advance(game,step,Vector3.ZERO)
	check(t.islands[1].solid and t.floor_idx==0,"Ice reforms")
	tap(KEY_J)
	check(game.phase=="trail" and game.hiker.transform.is_equal_approx(original) and game.spirit.visible,"Restore the valley")
	tap(KEY_ESCAPE)
	game.action("town")
	check(game.panel=="town","Guide accessible via pause menu")
	tap(KEY_ESCAPE)
	tap(KEY_E)
	tap(KEY_ESCAPE)
	game.action("town")
	check(game.phase=="trail" and game.panel=="","Return via pause menu")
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

# No teleporting. Run up to each gap, jump, adjust in the air and brake on landing.
func pilot(path,dt):
	var t=game.trial
	for idx in path:
		var target=t.islands[idx]
		var jumped=false
		var reached=false
		for k in roundi(2.6/dt):
			var offset=(target.position-t.p).slide(Vector3.UP)
			var distance=offset.length()
			if not jumped and (distance<(5.65 if target.kind=="ledge" else 7.65) or t.distance_to_isle(t.islands[t.floor_idx])>=t.islands[t.floor_idx].radius-.42):
				press(KEY_SPACE)
				jumped=true
			var steer=offset.normalized() if distance>1.02 else Vector3.ZERO
			t.advance(game,dt,steer)
			if t.pull>=0: await snap("mantle")
			if t.falls>0: break
			if t.floor_idx==idx:
				reached=true
				break
		press(KEY_SPACE,false)
		if not reached:
			printerr("Missed ",idx," ",target.kind," at ",t.p," vs ",target.position," time ",t.elapsed)
			return false
		if idx==5 and t.course==0 and t.previous>0.: await snap("split")
		if idx==2 and t.course==2: await snap("brittle")
		if idx==12 and t.course==0: await snap("gate")
		if idx==7 and t.course==1: await snap("drift")
		if idx==3 and t.course==2: await snap("iceway")
	print("Course ",t.course+1," time ",t.elapsed," stars ",t.gems)
	return true
