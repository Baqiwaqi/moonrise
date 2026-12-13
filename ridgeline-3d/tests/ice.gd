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
	root.get_texture().get_image().save_jpg("/tmp/ice-"+label+".jpg",.96)

func run(seconds):
	for i in roundi(seconds/step): game._process(step)

func tap(key):
	press(key)
	press(key,false)

func walk(id):
	tap(KEY_I)
	check(game.panel=="story","Winter story opens")
	tap(KEY_1+id)
	for i in 4800:
		game._process(step)
		if not game.trails.touring: break
	run(.55)
	check(game.story.area(game)==id,"Reach "+game.story.PLACES[id])

func navigate(r):
	var held=[]
	var clearance=INF
	var readable=true
	for i in 1500:
		if r.finished: break
		var goal=r.COURSE[r.count]
		var d=goal-r.offset-r.speed*.18
		var keys=[]
		if absf(d.x)>.35: keys.append(KEY_D if d.x>0 else KEY_A)
		if absf(d.y)>.35: keys.append(KEY_S if d.y>0 else KEY_W)
		for k in held:
			if not k in keys: press(k,false)
		for k in keys:
			if not k in held: press(k)
		held=keys
		game._process(step)
		for skater in r.people:
			clearance=minf(clearance,skater.position.distance_to(game.hiker.position))
		if r.count==3: await snap("turn")
		if r.count<r.COURSE.size()-1:
			var exit_point=r.world(r.COURSE[r.count+1])
			readable=readable and r.gates[r.count][0].visible and r.preview.visible and r.preview.position.distance_to(exit_point)<.04
		else: readable=readable and not r.preview.visible
	for k in held: press(k,false)
	check(clearance>.65,"Skaters leave room on the timed route")
	check(readable,"The silver arc leads one light ahead and disappears at the last turn")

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

func pick_point(a,i):
	return a.tools[i].global_transform*a.contact.TIP-a.ORIGIN

func stance_error(a):
	var error=0.
	for i in 2:
		var tip=pick_point(a,i)
		error=maxf(error,tip.distance_to(a.contact.face(tip.x,tip.y)))
		var boot=game.hiker.boots[i]
		var toe=boot.global_transform*a.contact.TOE-a.ORIGIN
		if not a.contact.shelves.has(a.count):
			error=maxf(error,toe.distance_to(a.contact.face(toe.x,toe.y)))
		else:
			error=maxf(error,(boot.global_position-a.ORIGIN).distance_to(a.stance.feet[i]))
	return error

func test():
	game=load("res://moonrise/moonrise.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.sounds.muted=true
	game.trial.persist="--records" in OS.get_cmdline_user_args()
	if game.trial.persist and not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/moon-ice-"):
		quit(1)
		return
	await process_frame
	await physics_frame
	await create_timer(.14).timeout
	var s=game.story
	var r=s.rink
	var a=s.climb
	s.high=0
	s.lap=0.
	s.met=0
	s.restored=false
	s.beacon.hide()
	run(.46)
	await snap("start")
	tap(KEY_I)
	await snap("story")
	tap(KEY_ESCAPE)
	press(KEY_W)
	press(KEY_SHIFT)
	run(.8)
	check(s.energy<100.,"Running uses stamina")
	press(KEY_W,false)
	press(KEY_SHIFT,false)
	run(.9)
	check(s.energy==100.,"Rest restores stamina")
	walk(0)
	var pier=game.hiker.position
	await snap("pier")
	tap(KEY_E)
	run(4.)
	await snap("watch")
	tap(KEY_E)
	run(.88)
	tap(KEY_Q)
	run(.3)
	check(game.phase=="skate" and not r.racing and r.people.size()==3,"Free skate with three villagers")
	var old=r.people[0].position
	game.sounds.muted=false
	s.audio.quiet(false)
	press(KEY_A)
	run(.57)
	press(KEY_A,false)
	await create_timer(.09).timeout
	check(s.audio.edge.playing and s.audio.gain>0.,"Ice sound responds to a push")
	tap(KEY_ESCAPE)
	check(s.audio.edge.stream_paused,"Pausing silences the skates")
	tap(KEY_ESCAPE)
	tap(KEY_M)
	check(game.sounds.muted and s.audio.edge.stream_paused,"Mute silences the skates")
	var pos=r.offset
	run(.31)
	check(pos.distance_to(r.offset)>.33 and r.people[0].position.distance_to(old)>.7,"Coasting and autonomous movement")
	await snap("free")
	press(KEY_CTRL)
	run(.6)
	press(KEY_CTRL,false)
	check(r.speed.is_zero_approx(),"Brake to a full stop")
	var stopped=r.offset
	run(.26)
	check(stopped==r.offset,"No creeping after releasing the brake")
	for j in 450:
		if s.nearby(game)>=0: break
		game._process(step)
	await click("talk")
	check(game.panel=="talk","Speak to a passing skater")
	var friend=r.people[s.speaker]
	var old_view=game.camera.position
	run(.77)
	var across=(friend.position-game.hiker.position).normalized()
	check(game.camera.position.distance_to(old_view)>1. and -game.hiker.basis.z.dot(across)>.97 and friend.basis.z.normalized().dot(across)>.97,"Turn face to face on the lake")
	tap(KEY_F1)
	var greeting=r.chat_time
	run(.3)
	tap(KEY_ESCAPE)
	check(game.panel=="talk" and r.chat_time==greeting,"Help preserves the conversation")
	await snap("talk")
	await click("ask1")
	check(s.reply==1 and s.met!=0,"Choose a reply")
	tap(KEY_ESCAPE)
	await click("lap")
	run(.6)
	check(r.elapsed==0. and not r.started,"Lap waits for the first push")
	check(r.gates[0][0].visible and not r.gates[1][0].visible and r.preview.visible and s.nearby(game)==-1,"Only one gold target, a silver preview and no chat during a lap")
	await snap("race")
	press(KEY_W)
	run(.25)
	press(KEY_W,false)
	check(r.started and r.elapsed>0.,"First push starts timer")
	tap(KEY_F1)
	var before=r.elapsed
	run(.4)
	check(r.elapsed==before,"Help freezes the lap")
	tap(KEY_ESCAPE)
	var lap_pos=r.offset
	var glide=r.speed
	s.energy=54.
	tap(KEY_SPACE)
	check(not r.racing and r.offset==lap_pos and r.speed==glide and s.energy==54. and not r.preview.visible,"Free skate preserves location, pace and stamina")
	run(.7)
	check(r.course_view==0. and r.offset!=lap_pos,"The free camera returns as the skater coasts")
	tap(KEY_SPACE)
	tap(KEY_R)
	check(r.elapsed==0. and r.racing,"Retry the course")
	await navigate(r)
	check(s.lap>0. and r.finished and r.count==7,"Lap completed with real controls")
	print("Lap ",r.elapsed)
	await snap("won")
	var record_time=s.lap
	var finish=r.offset
	await click("free")
	check(not r.racing and not r.finished and r.offset==finish and s.lap==record_time,"Leave results on the ice with the record intact")
	var coast=[]
	for hz in [15,60,120]:
		r.reset(game,false)
		r.offset=Vector2(r.LIMIT,0.)
		r.speed=Vector2(0.,5.)
		for frame in hz: game._process(1./hz)
		coast.append(r.speed.length())
	check(coast.min()>1.9 and coast.max()-coast.min()<.025,"Bank glide carries speed at different frame rates")
	r.reset(game,false)
	r.offset=Vector2(r.LIMIT,0.)
	s.energy=60.
	press(KEY_SHIFT)
	press(KEY_D)
	run(.33)
	press(KEY_D,false)
	press(KEY_SHIFT,false)
	check(s.energy>=60. and r.speed.is_zero_approx(),"Pushing into the bank does not spend stamina")
	tap(KEY_R)
	press(KEY_A)
	run(.74)
	press(KEY_A,false)
	press(KEY_W)
	run(.25)
	press(KEY_W,false)
	check(r.speed.y< -4. and r.speed.length()>4.4,"Carve a quarter turn without losing the glide")
	tap(KEY_J)
	check(game.phase=="trail" and game.hiker.position.is_equal_approx(pier) and not r.skates[0].visible,"Back on pier in boots")
	walk(1)
	await snap("lodge")
	tap(KEY_T)
	check(s.speaker==3 and game.panel=="talk","Meet Ivo at the lodge")
	tap(KEY_ESCAPE)
	var lodge=game.hiker.position
	tap(KEY_Q)
	run(.24)
	check(game.phase=="ice" and a.visible,"Start ice climb")
	await snap("climb")
	game.sounds.muted=false
	s.audio.quiet(false)
	var mint_target=a.target(1)
	var back_pick=pick_point(a,0)
	var dot=a.pulse()
	var cost=a.price(1)
	await click("ice_right")
	check(a.side==1 and a.remaining>0.,"Click a placement on the ice")
	check(game.hud.hits.ice_right.has_point(game.camera.unproject_position(a.ORIGIN+mint_target)),"Click area covers the actual pick point")
	check(is_equal_approx(100.-s.energy,cost),"Displayed cost matches the stamina spent")
	run(.23)
	check(is_equal_approx(dot,a.pulse()) and not a.fractures[0].visible,"Timing locks on the input until impact")
	check(back_pick.distance_to(pick_point(a,0))<.001,"Support tool stays planted during the swing")
	run(.1)
	check(s.audio.pick.playing,"Impact plays on contact")
	check(a.fractures[0].visible,"A strike leaves a fracture")
	check(mint_target.distance_to(pick_point(a,1))<.001 and mint_target.distance_to(a.fractures[0].position)<.02,"Target, fracture and pick meet at impact")
	game.sounds.muted=true
	await snap("swing")
	tap(KEY_ESCAPE)
	var remaining=a.remaining
	run(.4)
	check(a.remaining==remaining,"Pause freezes climbing")
	tap(KEY_ESCAPE)
	run(.21)
	check(mint_target.distance_to(pick_point(a,1))<.001,"The new pick stays anchored while the hips rise")
	tap(KEY_R)
	check(a.count==0 and a.score==0 and not a.fractures[0].visible,"Restart climb")
	s.energy=20.
	a.chain=3
	tap(KEY_A)
	check(a.remaining==0. and a.chain==3 and s.energy==20.,"An unaffordable attempt preserves stamina and streak")
	run(.47)
	tap(KEY_LEFT)
	check(a.remaining>0. and a.good and a.chain==3,"The next clean hit is immediately available")
	tap(KEY_R)
	s.energy=0.
	tap(KEY_D)
	check(a.remaining==0.,"Cannot strike while exhausted")
	run(2.)
	check(s.energy>35.,"Shelf recovery")
	tap(KEY_R)
	var worst=0.
	var aligned=true
	var shelves=true
	var targets_ready=true
	for j in 12:
		for i in 180:
			if absf(a.pulse()-.5)<.088 and s.energy>=22.: break
			game._process(step)
		var placement=a.gold_side()
		var mark=a.target(placement)
		var before_hit=s.energy
		if j%2==0: await click("ice_left" if placement<0 else "ice_right")
		else: tap(KEY_A if placement<0 else KEY_D)
		run(.67)
		aligned=aligned and mark.distance_to(pick_point(a,int(placement>0)))<.001
		worst=maxf(worst,stance_error(a))
		if j in [3,7]: shelves=shelves and s.energy>=minf(100.,before_hit+15.)
		if not a.finished: targets_ready=targets_ready and not a.in_window(-a.gold_side())
		if j==5: await snap("middle")
		if j==10: await snap("top")
	check(a.finished and a.clean==12 and s.high==2900,"A mixed mouse and keyboard ascent retains the maximum score")
	check(aligned and worst<.002,"Tools and boot points meet the generated ice on the entire route")
	check(shelves,"Both rest shelves restore stamina")
	check(targets_ready,"Each new target has a lead-in before the timing window opens")
	print("Climb ",a.score)
	run(1.6)
	var planted=int(a.side>0)
	var high_boot=game.hiker.boots[planted].global_position
	check(absf(high_boot.y-a.ORIGIN.y-a.LIP)<.001 and not a.top_light.visible,"A boot lands on the lip before the lantern lights")
	run(1.24)
	check(high_boot.distance_to(game.hiker.boots[planted].global_position)<.001 and a.top_light.visible,"The first boot stays on the snow during the top-out")
	await snap("summit")
	check(game.hiker.position.y>=a.ORIGIN.y+a.LIP-.01,"Climber stands on the summit")
	run(.75)
	await snap("score")
	tap(KEY_J)
	check(game.phase=="trail" and game.hiker.position.is_equal_approx(lodge) and not a.tools[0].visible,"Return to the lodge")
	tap(KEY_T)
	run(.71)
	check(s.lines[3]=="Light the beacon" and s.returning_guest,"Ivo remembers the first meeting and the completed climbs")
	await snap("ivo")
	await click("ask2")
	run(.7)
	check(s.restored and s.beacon.visible,"Light the beacon")
	await snap("light")
	tap(KEY_T)
	tap(KEY_2)
	check(s.lines[3]!="Light the beacon" and s.reply==2 and game.panel=="talk","Ivo offers a rest once the beacon is lit")
	tap(KEY_ESCAPE)
	walk(0)
	tap(KEY_Q)
	run(.3)
	for i in 3:
		var place=r.people[i].position-r.CENTRE
		r.offset=Vector2(place.x,place.z)*.65
		r.companion=i
		game.hiker.position=r.world(r.offset)
		tap(KEY_T)
		run(.62)
		check(s.speaker==i and game.panel=="talk" and s.lines.size()==5,"Meet "+s.NAMES[i]+" after restoring the beacon")
		tap(KEY_1)
		if i==2:
			check("Christmas cake" in s.lines[2],"Read the final letter from the families")
			await snap("letter")
		tap(KEY_ESCAPE)
		run(.54)
	tap(KEY_J)
	if game.trial.persist:
		var record=load("res://moonrise/ice/winter_games.gd").new()
		record.load_book()
		check(record.restored and record.high==s.high and is_equal_approx(record.lap,s.lap) and record.met==s.met,"Winter records and story reload")
		record.rink.free()
		record.climb.free()
		record.keeper.free()
		record.beacon.free()
	await stop()
	print(failures," failures")
	quit(1 if failures>0 else 0)

func stop():
	game.waypoints.stop_audio()
	game.story.audio.stop()
	for voice in game.sounds.get_children():
		voice.stream_paused=false
		voice.stop()
	# Allow pending positional playback and the audio mixer to release voices.
	await physics_frame
	await create_timer(.42).timeout
	game.queue_free()
	await process_frame
	await process_frame
