extends SceneTree
var g
var failures=0
var max_leg=0.
var max_arm=0.
var max_gap=0.
func _initialize():
	call_deferred("test")
func check(v,s):
	if not v:
		printerr("TEST FAILED: ",s)
		failures+=1
	else: print("Passed: ",s)
func tap(code):
	for pressed in [true,false]:
		var key=InputEventKey.new()
		key.keycode=code
		key.pressed=pressed
		Input.parse_input_event(key)
		Input.flush_buffered_events()
func advance(n):
	for k in n:
		g._process(1./60.)
		if g.phase!="climb": continue
		for i in 4:
			var parts=g.hiker.limbs[i]
			var chain=parts[0].scale.y+parts[1].scale.y-.06
			if i%2==0: max_leg=maxf(max_leg,chain)
			else: max_arm=maxf(max_arm,chain)
func snap(label):
	if DisplayServer.get_name()=="headless" or not "--screens" in OS.get_cmdline_user_args(): return
	for i in 2: await process_frame
	root.get_texture().get_image().save_jpg("user://"+label+".jpg",.96)
func test():
	g=load("res://game.tscn").instantiate()
	var path="user://test-journal-%d.cfg"%Time.get_ticks_usec()
	g.journal=g.Journal.new(path)
	root.add_child(g)
	g.set_process(false)
	g.sounds.toggle()
	tap(KEY_J)
	await snap("empty")
	tap(KEY_1)
	check(g.panel=="journal","Unfinished walls stay locked")
	tap(KEY_J)
	for wall in 3:
		g.select_section(wall)
		g.band=wall
		g.hiker.position=g.destination
		g.packed.fill(true)
		advance(2)
		tap(KEY_E)
		advance(87)
		for n in range(1,g.last+1):
			if g.fork_available():
				var width=g.gold().y-g.gold().x
				var side=KEY_A if n%2==0 else KEY_D
				tap(side)
				check(g.outer(n) and g.gold().y-g.gold().x<width,"Select the narrower flake %d on wall %d"%[n,wall+1])
				if n==2: await snap("fork"+str(wall))
			g.hold_control(KEY_SPACE)
			var sweet=g.bullseye()
			var mid=(sweet.y+sweet.x)*.5
			for i in 100:
				advance(1)
				if g.charge>=mid: break
			if n==5 and wall==2: await snap("release")
			g.lift_control(KEY_SPACE)
			advance(39)
			if g.level!=n: printerr("fell ",g.level);failures+=1;break
			if n<g.last:
				var hand=g.hiker.hands[n%2].global_position
				var gap=hand.distance_to(g.hold_at(n)+Vector3(0,.014,.025))
				if gap>.02: print("hand gap ",wall," ",n," ",gap)
				max_gap=maxf(gap,max_gap)
			if n==8 and wall==2: await snap("precise")
		advance(152)
		check(g.journal.best[wall]==g.Journal.maximum(wall) and g.journal.clean[wall],"All precise flake ascent gets the maximum for wall "+str(wall+1))
		if wall==0:
			await snap("won")
			tap(KEY_J)
			await snap("onewall")
			tap(KEY_1)
			advance(78)
			check(g.phase=="climb" and g.section==0 and g.journal.points==0,"Journal retry starts a fresh attempt")
			g.action("leave")
	tap(KEY_J)
	await snap("master")
	check(max_leg<.825 and max_arm<.66 and max_gap<.015,"Outer grips stay in contact without stretching limbs")
	check(g.journal.total(g.journal.best)==5250 and g.hiker.patches.all(func(p):return p.visible),"Perfect routes unlock three badges and 5250 points")
	var saved=g.Journal.new(path)
	saved.read()
	check(not g.journal.save_error and saved.best==g.journal.best and saved.clean==g.journal.clean and saved.lines==g.journal.lines,"Best scores, patches and routes survive reload")
	saved.begin()
	saved.land(1,false,false)
	saved.slip()
	saved.land(1,true,false)
	check(saved.points==100 and saved.gained==0 and saved.streak==0,"A repeated reach cannot earn points or repair a broken streak")
	for n in range(2,7): saved.land(n,false,false)
	saved.finish(0)
	check(saved.points==600 and saved.best[0]==1200 and saved.clean[0],"A lower replay cannot replace a record or remove a patch")
	saved.discover(63)
	g.restart()
	check(g.journal.total(g.journal.outing)==0 and g.journal.total(g.journal.best)==5250,"New outing clears only the session score")
	var replay=g.Journal.new(path)
	replay.read()
	check(replay.places==63 and replay.best==g.journal.best,"Discovery updates preserve existing bests")
	DirAccess.remove_absolute(path)
	print("Limb lengths ",max_leg," ",max_arm," largest contact gap ",max_gap)
	g.sounds.wind.stop()
	g.sounds.falls.stop()
	for i in 12: await process_frame
	await create_timer(.14).timeout
	quit(1 if failures>0 else 0)
