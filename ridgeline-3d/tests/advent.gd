extends "res://tests/ice.gd"

# Play through the full mountain without teleporting between activities.
# Use a fresh /tmp/moon-advent-XXXXXXXX data folder for each run.
var reverse=false
var song=[]
func snap(label):
	if shots.has(label) or not "--screens" in OS.get_cmdline_user_args(): return
	shots[label]=true
	game.hud.queue_redraw()
	for i in 3: await process_frame
	root.get_texture().get_image().save_jpg("/tmp/advent-"+("reverse-" if reverse else "")+label+".jpg",.96)

func boot():
	game=load("res://moonrise/moonrise.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.sounds.muted=true
	game.trial.persist="--records" in OS.get_cmdline_user_args()
	await process_frame
	await physics_frame
	run(.55)

func test():
	if not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/moon-advent-"):
		quit(1)
		return
	reverse="--reverse" in OS.get_cmdline_user_args()
	await boot()
	await snap("start")
	tap(KEY_L)
	tap(KEY_I)
	tap(KEY_3)
	check(game.panel=="story" and not game.town.christmas.envelope.visible,"No early delivery")
	await snap("first")
	tap(KEY_ESCAPE)
	if reverse: await festival()
	else: await winter()
	if not failures and game.trial.persist:
		await stop()
		await boot()
		check(game.town.christmas.complete==reverse and game.story.restored!=reverse,"Resume with just the first quest finished")
		check(not game.town.christmas.envelope.visible,"No early letter on reload")
		tap(KEY_J)
		await snap("map")
		tap(KEY_I)
		check(game.panel=="story","Go straight from the map to the winter journal")
		tap(KEY_J)
		check(game.panel=="town","Return to the map from the winter journal")
		tap(KEY_ESCAPE)
	if not failures:
		if reverse: await winter()
		else: await festival()
	if not failures:
		tap(KEY_HOME)
		run(1.38)
		await snap("both")
		check(game.town.christmas.complete and game.story.restored and game.town.christmas.crown.visible,"Both quests home")
		check(game.town.christmas.envelope.visible and game.story.by_pip(game),"Pip meets you at home with a letter")
		var s=game.story
		game.sounds.muted=false
		tap(KEY_L)
		check(game.panel=="letter","Open the Christmas letter")
		run(1.37)
		check(s.card.note==0 and game.town.bell_voices[song[0]].playing,"The first window chimes after the tree celebration")
		tap(KEY_F1)
		await snap("letter-help")
		var paused=s.card.age
		run(.77)
		check(s.card.age==paused and game.town.bell_voices[song[0]].stream_paused,"Help pauses the carol and lights together")
		tap(KEY_ESCAPE)
		for j in range(1,7):
			run(.47)
			check(s.card.note==j and game.town.bell_voices[song[j]].playing,"The winning tune lights window "+str(j+1))
			if j==2: await snap("chime")
		run(.66)
		await snap("letter")
		tap(KEY_M)
		check(game.sounds.muted and game.town.bell_voices.all(func(voice): return not voice.playing),"Mute silences the letter immediately")
		tap(KEY_M)
		if "--screens" in OS.get_cmdline_user_args(): await click("carol")
		else: tap(KEY_SPACE)
		check(game.panel=="letter" and s.card.note==-1,"Start another verse")
		run(.29)
		tap(KEY_ESCAPE)
		check(game.panel=="" and game.phase=="trail" and not game.town.bell_voices[song[0]].playing,"Closing the letter stops the chimes and returns to the trail")
		game.sounds.muted=true
		run(6.3)
		await snap("late")
		tap(KEY_I)
		await snap("journal")
		if "--screens" in OS.get_cmdline_user_args():
			await click("journal_goal")
			check(game.panel=="letter","Reopen the letter with the mouse")
			await click("close")
		else:
			tap(KEY_3)
			check(game.panel=="letter","Reopen the letter from the journal")
			tap(KEY_ESCAPE)
		check(game.panel=="","Put the letter away")
		if game.trial.persist:
			var old=[game.town.fastest,game.town.rounds,game.story.high,game.story.lap,game.trial.book.record.duplicate()]
			await stop()
			await boot()
			check(game.town.christmas.complete and game.story.restored and game.story.beacon.visible,"Both quests reload")
			check(game.town.carol==song,"The winning melody survives a restart")
			check(game.story.letter_read,"A read letter stays read")
			check(old==[game.town.fastest,game.town.rounds,game.story.high,game.story.lap,game.trial.book.record],"All five records retained")
			await snap("again")
			tap(KEY_I)
			tap(KEY_3)
			check(game.panel=="letter" and game.town.christmas.envelope.visible,"Read the letter after a restart")
			run(4.)
			check(game.story.card.note==6 and game.town.bell_voices.all(func(voice): return not voice.playing),"Sound off preserves the window animation")
			tap(KEY_ESCAPE)
	await stop()
	print(failures," failures")
	quit(1 if failures>0 else 0)

func winter():
	var s=game.story
	var a=s.climb
	for id in ([1,0] if reverse else [0,1]):
		walk(id)
		if failures: return
		await snap("arrival"+str(id))
		tap(KEY_Q)
		run(.4)
		if id==0:
			tap(KEY_SPACE)
			await navigate(s.rink)
			check(s.rink.finished and s.lap>0.,"Seven lights")
		else:
			for j in 12:
				for i in 180:
					if absf(a.pulse()-.5)<.088 and s.energy>=22.: break
					game._process(step)
				tap(KEY_A if a.gold_side()<0 else KEY_D)
				run(.67)
			run(3.9)
			check(a.finished and s.high>0,"Glassfall lens")
		await snap("done"+str(id))
		tap(KEY_J)
		run(.55)
		if failures: return
		await snap("after"+str(id))
		tap(KEY_I)
		await snap("step"+str(id))
		tap(KEY_ESCAPE)
	tap(KEY_I)
	tap(KEY_3)
	if reverse:
		check(game.trails.touring,"Journal guides the skater to Ivo")
		for i in 4800:
			game._process(step)
			if not game.trails.touring: break
		run(.55)
		tap(KEY_T)
	run(.73)
	check(game.panel=="talk" and s.speaker==3,"Ivo after both journeys")
	if failures: return
	tap(KEY_2)
	run(1.05)
	check(s.restored,"Restored beacon")
	check(s.crossing!=null and s.beacon.scale.x<.3,"The lake lights leave the fire first")
	await snap("beacon")
	run(.75)
	await snap("kindle")
	run(2.07)
	check(s.crossing==null and s.beacon.scale==Vector3.ONE,"The lights settle into the lens")
	await snap("lit")
	run(2.8)
	await snap("later")
	tap(KEY_I)
	await snap("log")
	tap(KEY_3)
	check(game.panel==("letter" if reverse else "town"),"The next goal reflects the tree")
	tap(KEY_ESCAPE)

func festival():
	var t=game.town
	for id in [1,2,0]:
		tap(KEY_J)
		tap(KEY_1+id)
		for j in 5200:
			game._process(step)
			if not game.trails.touring: break
		run(1.2)
		print("Approach ",t.NAMES[id]," ",game.hiker.position)
		press(KEY_W)
		for j in 195:
			game._process(step)
			if t.near(game)==id: break
		press(KEY_W,false)
		run(.5)
		check(t.near(game)==id,"Reach "+t.NAMES[id])
		if failures: return
		tap(KEY_E)
		run(.5)
		if id==1:
			for count in range(3,8):
				run(6.)
				for note in t.melody.duplicate():
					tap(KEY_1+note)
					run(.18)
			song=t.melody.duplicate()
			check(t.carol==song,"Keep the tune you played for Nell")
		elif id==2:
			for k in t.pace.ORDER: run_to(t.spots[k])
		else:
			var ok=await pilot([1,2,3,5,6,7,8,9,10,12,13,14],1./60.)
			check(ok and game.trial.finished,"Fly through gate")
		check(t.stamps(game)[id],"Earn "+t.NAMES[id])
		if failures: return
		if id==0:
			await snap("last-star")
			if reverse: tap(KEY_HOME)
			else: tap(KEY_J)
		else: tap(KEY_J)
		run(1.53)
		check(game.phase=="trail" and t.mode<0,"Return to the trail")
	await snap("tree")
	if not reverse:
		check(t.near(game)==0 and game.story.finished(game),"Both quests resolve when leaving the final game on foot")
		if "--screens" in OS.get_cmdline_user_args(): check(game.hud.hits.has("home"),"The invitation is visible at the sky gate")
	if reverse:
		tap(KEY_L)
		check(game.panel=="" and not t.christmas.envelope.visible,"The tree alone cannot unlock the letter")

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
	return true
