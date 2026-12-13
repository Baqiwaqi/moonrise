extends SceneTree
var game
var failed=false
var visited=[]
var max_leg=0.
var max_arm=0.
var clearance=10.
var spurs=[]
var occluded=false

# Test the rendered triangles independently of the camera's simplified
# collision shapes. A shoulder can jut past its footprint on a tight turn.
func check_sightline():
	var a=game.hiker.position+Vector3.UP*1.25
	var b=game.camera.position
	for part in spurs:
		if not part[0].intersects_segment(a,b): continue
		var faces=part[1]
		for k in range(0,faces.size(),3):
			if Geometry3D.segment_intersects_triangle(a,b,faces[k],faces[k+1],faces[k+2])!=null:
				occluded=true
				return
func _initialize():
	call_deferred("run_test")
func check(v,name_):
	if not v:
		failed=true
		printerr("TEST FAILED: ",name_)
	else:
		print("Passed: ",name_)
func shot(label):
	if "--screens" not in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless": return
	await process_frame
	await process_frame
	root.get_texture().get_image().save_jpg("user://"+label+".jpg",.96)
func press(code,down=true):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()
func tap(code):
	press(code)
	press(code,false)
func advance(n):
	for step in n: game._process(.016667)
func measure():
	for k in 4:
		var pair=game.hiker.limbs[k]
		if game.phase=="climb":
			clearance=minf(clearance,pair[2].global_position.z-game.wall-game.Route.projection(game.section,pair[2].global_position.y-game.origin.y))
		var sum=pair[0].scale.y+pair[1].scale.y-.06
		if k%2==0: max_leg=maxf(max_leg,sum)
		else: max_arm=maxf(max_arm,sum)
		if not pair[0].transform.is_finite() or not pair[1].transform.is_finite(): failed=true
func follow(path,reverse):
	var nodes=range(0,134,1)
	if reverse: nodes.reverse()
	press(KEY_SHIFT)
	press(KEY_W)
	for d in nodes:
		var x=game.Route.path_x(path,d) if d>=path[0].x else game.Route.center(d)
		var target=Vector3(x,0,-d)
		var reached=false
		for i in 70:
			var diff=target-game.hiker.position
			diff.y=0.
			if diff.length()<.39:
				reached=true
				break
			game.yaw=atan2(-diff.x,-diff.z)
			game._process(1./30.)
		if not reached:
			printerr("Blocked on side trail ",game.hiker.position," target ",target)
			break
		if d==27 and not reverse:
			var saved=game.yaw
			game.yaw=.88
			game.frame_camera()
			await shot("lakeside")
			game.yaw=saved
		if d==42 and not reverse:
			var saved=game.yaw
			game.yaw=.71
			game.frame_camera()
			await shot("refuge")
			game.yaw=saved
	press(KEY_W,false)
	press(KEY_SHIFT,false)
	advance(26)

func run_test():
	game=load("res://game.tscn").instantiate()
	game.journal=game.Journal.new("")
	root.add_child(game)
	game.set_process(false)
	for n in game.landscape.get_children():
		if n is MeshInstance3D and n.name.begins_with("Rock spurs"):
			spurs.append([n.get_aabb(),n.mesh.get_faces()])
	check(game.sounds.falls.playing and game.sounds.falls.position.distance_to(game.Route.FALLS)<3.,"Cascade sound is located at the lake")
	tap(KEY_M)
	check(game.sounds.muted and not game.sounds.falls.playing,"Mute silences the waterfall")
	tap(KEY_M)
	check(not game.sounds.muted and game.sounds.falls.playing,"Unmute restores the waterfall")
	tap(KEY_M)
	advance(2)
	await shot("alpine")
	tap(KEY_TAB)
	check(game.panel=="map","Open trail map")
	advance(2)
	await shot("map")
	tap(KEY_TAB)
	tap(KEY_B)
	tap(KEY_1)
	check(game.panel=="gear" and not game.packed[0],"Can't equip before reaching cliff")
	tap(KEY_ESCAPE)
	press(KEY_W)
	advance(35)
	press(KEY_W,false)
	check(game.hiker.position.z<-.9,"Walking with W")
	var walk_distance=Vector2(game.hiker.position.x,game.hiker.position.z).length()
	game.restart()
	press(KEY_SHIFT)
	press(KEY_W)
	advance(35)
	press(KEY_W,false)
	press(KEY_SHIFT,false)
	check(Vector2(game.hiker.position.x,game.hiker.position.z).length()>walk_distance*1.45,"Shift increases walking speed")
	var pos=game.hiker.position
	tap(KEY_ESCAPE)
	press(KEY_D)
	advance(50)
	check(game.hiker.position==pos and game.panel=="pause","Pause stops movement")
	tap(KEY_ESCAPE)
	advance(30)
	press(KEY_D,false)
	check(game.hiker.position.x>pos.x+.6,"Strafe after resuming")
	press(KEY_RIGHT)
	advance(22)
	press(KEY_RIGHT,false)
	check(game.yaw<0,"Camera rotation")
	game.restart()
	game.yaw=0.
	press(KEY_A)
	advance(175)
	press(KEY_A,false)
	advance(18)
	check(game.hiker.position.x< -6.5 and game.velocity.is_zero_approx(),"Walk freely off the main trail and come to rest")
	game.restart()
	game.hiker.position=game.constrain(Vector3(-9.,0.,-28.))
	game.yaw=PI*.5
	press(KEY_W)
	advance(198)
	press(KEY_W,false)
	advance(24)
	check(game.pier_seen and game.hiker.position.x< -17. and absf(game.hiker.position.y-game.Scenery.DECK)<.01,"Walk to the end of the pier without entering the lake")
	game.yaw=1.27
	game.pitch=.09
	advance(8)
	await shot("pier")
	tap(KEY_F)
	advance(240)
	check(game.hiker.position.x> -10. and not game.stroll.is_empty(),"Rejoin the lakeside trail from the pier")
	tap(KEY_F)
	check(game.stroll.is_empty(),"F stops the scenic hike")
	game.restart()
	await follow(game.Route.WEST,false)
	check(game.discovered and game.summited and game.band==3 and not game.completed.has(true),"Walk past the lake and refuge to the summit without climbing")
	await follow(game.Route.EAST,true)
	check(game.band==0 and game.hiker.position.distance_to(game.constrain(Vector3.ZERO))<1.6,"Return via the east trail")
	game.restart()
	tap(KEY_F)
	check(game.stroll==game.Route.WEST,"Scenic hike starts towards the lake")
	advance(80)
	tap(KEY_TAB)
	var map_pos=game.hiker.position
	advance(10)
	tap(KEY_TAB)
	check(game.hiker.position==map_pos and not game.stroll.is_empty(),"Reading the map pauses and resumes the scenic hike")
	press(KEY_RIGHT)
	advance(35)
	press(KEY_RIGHT,false)
	var viewing=game.yaw
	advance(35)
	check(absf(viewing-game.yaw)<.001 and not game.stroll.is_empty(),"Look around without leaving the scenic path")
	press(KEY_D)
	advance(5)
	press(KEY_D,false)
	check(game.stroll.is_empty(),"Manual steering stops automatic hiking")
	game.restart()
	for leg in 2:
		tap(KEY_F)
		var frames=0
		var max_shift=0.
		var delta=Vector3.ZERO
		var max_change=0.
		var meadow=false
		var overlook=false
		var next_view=0
		var woods=[12.,23.]
		while not game.stroll.is_empty() and frames<3300:
			var camera_before=game.camera.position
			game._process(1./30.)
			var motion=game.camera.position-camera_before
			if frames>6:
				max_shift=maxf(max_shift,motion.length())
				max_change=maxf(max_change,(motion-delta).length())
			delta=motion
			frames+=1
			if leg==0 and -game.hiker.position.z<26.:
				if frames%2==0: check_sightline()
				if next_view<woods.size() and -game.hiker.position.z>woods[next_view]:
					await shot("notch" if next_view==0 else "falls")
					next_view+=1
			if not overlook and ((leg==1 and -game.hiker.position.z<102.) or (leg==0 and -game.hiker.position.z>82.)):
				overlook=true
				await shot("prato" if leg==1 else "uphill")
			if leg==1 and not meadow and -game.hiker.position.z<89.:
				meadow=true
				await shot("meadow")
		print("Peak camera shift ",max_shift," change ",max_change)
		check(max_shift<.55 and max_change<.22,"Camera stays smooth through the bends on leg "+str(leg))
		print("Hike leg ",leg," end ",game.hiker.position," frames ",frames)
		if leg==0:
			check(game.at_peak() and game.discovered,"Hike automatically from trailhead past refuge to summit")
		else:
			check(game.hiker.position.distance_to(game.constrain(Vector3.ZERO))<1.,"Walk all the way down on the east path")
	check(game.meadow_seen and game.slips==0 and not game.completed.has(true),"Scenic hike needs no climbing or balancing")
	game.restart()
	press(KEY_SHIFT)
	tap(KEY_F)
	for i in 550:
		game._process(.12)
		if game.stroll.is_empty(): break
	press(KEY_SHIFT,false)
	check(game.at_peak(),"Running the scenic route at low frame rates")
	game.restart()
	game.hiker.position=game.constrain(Vector3(1.2,0.,0.))
	tap(KEY_F)
	check(game.stroll==game.Route.EAST and game.outbound,"Choose the meadow ascent from the right of the trailhead")
	for i in 3300:
		game._process(1./30.)
		if game.stroll.is_empty(): break
	check(game.at_peak() and game.meadow_seen,"Walk uphill through Prato Alto to the summit")
	game.hiker.position=game.constrain(Vector3(game.Route.path_x(game.Route.WEST,125.),0.,-125.))
	game.yaw=PI
	tap(KEY_F)
	for i in 3300:
		game._process(1./30.)
		if game.stroll.is_empty(): break
	check(game.discovered and game.hiker.position.distance_to(game.constrain(Vector3.ZERO))<1.,"Descend the bends past the refuge and lake")
	game.restart()
	game.hiker.position=game.constrain(Vector3(game.Route.center(26.),0,-26.))
	game.yaw=0.
	var before=game.hiker.position
	press(KEY_W)
	advance(60)
	press(KEY_W,false)
	check(is_equal_approx(game.hiker.position.x,before.x) and before.z-game.hiker.position.z>2.6 and game.slips==0,"Normal steering and speed on a ridge without drift")
	game.restart()
	var braced=[false,false]
	var slab_view=false
	for section in 3:
		press(KEY_E)
		var tested=false
		var reached=false
		for i in 2000:
			advance(1)
			if section==0:
				if i%4==0: check_sightline()
				if game.brace>.8:
					for k in 2:
						var palm=game.hiker.hands[k].global_position
						var gap=palm.y-game.walking_height(palm.x,-palm.z)
						if gap>0. and gap<.1: braced[k]=true
					if not slab_view and -game.hiker.position.z>=37.:
						await shot("scramble")
						slab_view=true
			if game.ridge_id>=0:
				if not tested:
					tested=true
					visited.append(game.ridge_id)
				if game.hiker.position.z<-game.Route.RIDGES[section].x-4. and not reached:
					reached=true
					await shot("ridge"+str(section))
			if not game.guided: break
		press(KEY_E,false)
		print("Arrival ",game.hiker.position," target ",game.destination)
		check(game.entered(),"Reached "+game.Route.CRAGS[section])
		if not game.entered(): break
		await shot("wall"+str(section))
		if section==0:
			tap(KEY_B)
			tap(KEY_1)
			tap(KEY_2)
			await shot("gear")
			tap(KEY_ENTER)
		else: tap(KEY_E)
		check(game.phase=="approach","Walk to first holds")
		advance(70)
		check(game.phase=="climb","Start climb")
		if section==0:
			press(KEY_SPACE)
			advance(52)
			press(KEY_SPACE,false)
			advance(19)
			press(KEY_SPACE)
			advance(20)
			check(game.reaching and game.level==1,"Hold buffered while stepping up")
			tap(KEY_ESCAPE)
			press(KEY_SPACE,false)
			tap(KEY_ESCAPE)
			check(not game.reaching and game.charge==0.,"Pausing cancels the pending hold")
			game.action("again")
			check(game.level==0 and game.phase=="climb","Replay climb")
			game.action("leave")
			check(game.phase=="trail" and game.entered(),"Return to the base and walk away")
			tap(KEY_E)
			advance(70)
		var lower_window=game.gold().y-game.gold().x
		var n=0
		var miss=false
		while n<game.last:
			if n==1 and not miss:
				press(KEY_SPACE)
				advance(14)
				press(KEY_SPACE,false)
				advance(40)
				check(game.level==0,"Missed reach slides down one ledge")
				n-=1
				miss=true
			press(KEY_SPACE)
			for k in 110:
				advance(1)
				measure()
				if game.charge>game.gold().x+.07: break
			press(KEY_SPACE,false)
			for j in 35:
				advance(1)
				if game.phase=="climb": measure()
			n+=1
			if game.level!=n:
				printerr("Miss at ",n)
				failed=true
				break
			if n==3: await shot("climbing"+str(section))
			if n==7 and section==2:
				check(game.steepness()==112 and game.gold().y-game.gold().x<lower_window*.8,"Overhang tightens timing")
				check(game.hiker.rotation.x>.35 and game.hiker.hands[0].global_position.z>game.hiker.boots[0].global_position.z,"Body follows overhanging rock")
				await shot("overhang")
		for frame in 150:
			measure()
			advance(1)
			if frame==48: await shot("mantle"+str(section))
		check(game.phase=="trail" and game.completed[section],"Top out from wall "+str(section+1))
		check(game.journal.moves.size()==game.Route.STEPS[section] and game.journal.misses==1 and not game.journal.clean[section],"Repeat moves give no extra points after a slip")
	check(braced==[true,true] and slab_view,"Both hands find the rock while scrambling uphill")
	check(not spurs.is_empty() and not occluded,"Camera clears the new rock spurs on both approaches")
	check(max_arm<.66 and max_leg<.825,"Arms and legs stay within reach throughout the ascent")
	check(clearance>.15,"Knees and elbows clear the wall")
	print("Longest limb chains ",max_leg," ",max_arm)
	check(visited==[0,1] and game.completed.count(true)==3 and game.visited_ridges.count(true)==2,"Both ridges and all walls")
	press(KEY_W)
	advance(200)
	press(KEY_W,false)
	check(game.at_peak() and game.summited,"Summit accessible on foot")
	game.yaw=PI
	advance(125)
	await shot("finalview")
	game.action("results")
	game.action("close")
	game.action("restart")
	check(game.phase=="trail" and game.hiker.position==game.constrain(Vector3.ZERO) and game.slips==0,"Restart")
	game.sounds.falls.stop()
	game.sounds.wind.stop()
	for i in 12: await process_frame
	await create_timer(.14).timeout
	quit(1 if failed else 0)
