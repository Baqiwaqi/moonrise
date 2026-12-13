extends "res://tests/town.gd"

func click(id,point=null):
	game.hud.queue_redraw()
	for i in 2: await process_frame
	if not game.hud.hits.has(id):
		check(false,"Missing button "+id)
		return
	if point==null: point=game.hud.hits[id].get_center()
	check(game.hud.hit(point)==id,"Pointer targets "+id)
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=point
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		game._input(e)

func stand(id):
	var p=game.town.Sites.STOPS[id]
	game.hiker.position=p+Vector3.UP*.006
	game.band=game.terrain_band(p.x,-p.z)
	game.yaw=-1.09 if id==2 else 0.
	game.frame_camera()
	run(.46)

func test():
	if not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/moon-town-"):
		printerr("Select an isolated town test directory")
		quit(1)
		return
	game=load("res://moonrise/moonrise.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.sounds.muted=true
	game.music.enabled=false
	game.trial.persist="--records" in OS.get_cmdline_user_args()
	await process_frame
	await physics_frame
	await create_timer(.14).timeout
	var t=game.town
	var s=game.story
	t.rng.seed=451
	# Load the fields from an older release, without a trace or accuracy.
	if game.trial.persist:
		var old=ConfigFile.new()
		old.set_value("town","lanterns",19.23)
		old.set_value("town","bells",7)
		old.set_value("porches","Bluebell",true)
		old.set_value("places","Echo Bells",true)
		old.save(t.FILE)
		t.load_scores()
		t.square.refresh(game)
		check(t.fastest==19.23 and t.rounds==7 and t.pace.best.is_empty() and t.best_hits==0 and t.christmas.mask==6,"Legacy times and stars load without extra statistics")
		check(t.carol==t.CAROL,"Older bell victories have a tune for the letter")
		old.set_value("town","carol",[1,2,3,7,1,2,0])
		old.save(t.FILE)
		t.load_scores()
		check(t.carol==t.CAROL and t.rounds==7,"An invalid bell index leaves the Christmas star intact")
	for id in [0,1,2]:
		stand(id)
		var walk=game.camera.transform
		var place=game.hiker.position
		tap(KEY_T)
		run(.69)
		var host=t.square.hosts[id]
		var face=game.camera.unproject_position(host.head.global_position+Vector3.UP*.1)/game.hud.size
		check(game.panel=="talk" and s.speaker==4+id and face.y>.15 and face.y<.4 and absf(face.x-.5)<.09,"Frame the face of "+s.NAMES[id+4])
		tap(KEY_F1)
		var age=s.visit.age
		run(.5)
		tap(KEY_ESCAPE)
		check(game.panel=="talk" and s.visit.age==age,"Help preserves the host and pose")
		tap(KEY_2)
		run(.25)
		await snap("chat"+str(id))
		tap(KEY_ESCAPE)
		run(.6)
		check(s.visit.host==null and s.visit.returning==0. and game.hiker.position.distance_to(place)<.05 and game.camera.position.distance_to(walk.origin)<.45,"Return to the same viewpoint")
		tap(KEY_T)
		check(s.returning_guest,"Second conversation is remembered")
		if id==1: await click("ask1")
		if id==0: tap(KEY_E)
		else: await click("host_game")
		check(game.phase=="trial" if id==0 else t.mode==id,"Play directly from "+s.NAMES[id+4])
		if id==1: await music(t)
		elif id==2: await sprint(t)
		tap(KEY_J)
		run(.51)
		check(game.phase=="trail" and game.hiker.position.distance_to(place)<.05,"Leave at the host's feet")
	if game.trial.persist:
		var record=t.fastest
		var last=t.pace.best.duplicate()
		t.best_hits=0
		t.fastest=0.
		t.load_scores()
		check(t.rounds==7 and t.best_hits==24 and t.fastest==record and t.pace.best==last and t.pace.splits.size()==7,"First tries and fastest run survive a reload")
		check(t.visited.has("Bluebell") and t.found==[true,true,true],"Cabin and discoveries retained")
		var bad=ConfigFile.new()
		bad.load(t.FILE)
		last[1].z=-1.
		bad.set_value("town","lantern_path",last)
		t.pace.read(bad,record)
		check(t.pace.best.is_empty() and t.fastest==record,"Corrupt replay cannot damage the personal best")
	for audio in game.sounds.get_children():
		audio.stream_paused=false
		audio.stop()
	game.waypoints.stop_audio()
	await create_timer(.32).timeout
	print(failures," failures")
	quit(1 if failures>0 else 0)

func music(t):
	game.sounds.muted=false
	run(.91)
	var ringing=t.bell_voices[t.melody[0]]
	check(t.rehearsal and ringing.playing and t.rung==1,"Nell starts the slower tune with an audible first note")
	await create_timer(.05).timeout
	tap(KEY_ESCAPE)
	check(ringing.stream_paused,"Pause catches the bell tail")
	tap(KEY_ESCAPE)
	tap(KEY_M)
	check(game.sounds.muted and not ringing.playing,"Mute stops the bell")
	run(.57)
	check(t.rung==1,"The longer pause is real")
	run(2.4)
	var first=t.melody[0]
	var num=game.camera.unproject_position(t.square.chimes[first].global_position+Vector3(0,-2.59,.42))
	await click("bell"+str(first),num)
	tap(KEY_1+(t.melody[1]+1)%4)
	check(t.state=="miss" and t.rung==1 and t.first_hits==1,"A missed note keeps the correct prefix")
	run(.29)
	await snap("wrong")
	tap(KEY_1+t.melody[1])
	check(t.state=="answer" and t.rung==2 and t.first_hits==1,"Correction resumes without starting over")
	tap(KEY_SPACE)
	run(4.)
	for count in range(3,8):
		check(t.state=="answer" and t.melody.size()==count and t.rehearsal,"Slow tempo for %d notes"%count)
		for note in t.melody.duplicate():
			tap(KEY_1+note)
			run(.13)
		if count<7: run(7.5)
	check(t.state=="win" and t.first_hits==24 and t.best_hits==24,"One miss and one replay earn exactly 24 first hits")
	var phrase=t.melody.duplicate()
	await snap("tune")
	tap(KEY_R)
	check(t.carol==phrase,"Starting a new tune keeps the winning seven notes")
	check(t.first_hits==0 and t.best_hits==24 and t.tried==0,"A fresh melody resets just the attempt")
	for count in range(3,8):
		run(7.5)
		if count==3: tap(KEY_1+(t.melody[0]+1)%4)
		for note in t.melody.duplicate():
			tap(KEY_1+note)
			run(.13)
	check(t.state=="win" and not t.new_record and t.best_hits==24 and t.carol==t.melody,"Matching a best updates the letter without claiming a new record")

func sprint(t):
	check(not t.pace.personal and t.pace.times[-1]==12.,"Bo can pace an older save")
	await snap("starting")
	await click("pace")
	check(not t.pace.enabled and t.state=="ready","Hiding Bo does not start the timer")
	tap(KEY_G)
	for k in t.pace.ORDER:
		run_to(t.spots[k])
		if k==2: await snap("pace")
	check(t.state=="win" and t.new_record and t.pace.splits.size()==7 and t.timer<12.,"Beat Bo using keyboard movement")
	print("First run ",t.timer)
	await snap("record")
	var record=t.fastest
	var path=t.pace.best.duplicate()
	tap(KEY_R)
	check(t.pace.personal and t.pace.path==path,"Race the fastest run on retry")
	var marker=t.pace.at(1.25)
	for hz in [15,30,60,120]:
		tap(KEY_R)
		press(KEY_W)
		for frame in hz: game._process(1./hz)
		press(KEY_W,false)
		game._process(.15)
		game._process(.10)
		check(t.pace.at(t.timer).distance_to(marker)<.002,"Replay sync at %d Hz"%hz)
	await snap("shadow")
	run(1.)
	for k in [5,0,1,6,2,3,4]: run_to(t.spots[k])
	check(t.state=="win" and not t.new_record and t.fastest==record and t.pace.best==path,"A slower finish keeps both time and trace")
	await snap("slower")
