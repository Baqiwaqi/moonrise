extends RefCounted

const Sites=preload("res://moonrise/town/sites.gd")
const SKY=0
const BELLS=1
const RUSH=2
const ROAD=-10
const NAMES=["Sky Trials","Echo Bells","Lantern Rush"]
const NOTES=[392.,493.88,587.33,783.99]
const OFFSETS=[Vector2(4.7,1.34),Vector2(-1.,-.66),Vector2(-7.3,2.38),Vector2(-8.,8.),Vector2(-1.5,10.37),Vector2(4.,6.57),Vector2(-2.41,5.5)]
const LIMIT=22.
const FILE="user://town.cfg"
var square=preload("res://moonrise/town/square.gd").new()
var christmas=preload("res://moonrise/town/christmas.gd").new()
var thread=preload("res://moonrise/town/thread.gd").new()
var mode=-1
var spots=[]
var found=[false,false,false]
var approaching=false
var clue=-1
var clue_until=0.
var next_chime=0.
var named=-1
var named_at=-50.
var visited=[]
var walks_page=false
var cabin_page=false
var cabin_name=""
var cabin_at=-50.

# Three through seven notes give 25 first attempts. A replay keeps the
# attempted positions in this round so repeating a prefix cannot earn points.
const SONG_LENGTH=25
var first_hits=0
var best_hits=0
var tried=0
var new_record=false
var round_at=-10.
var bell_voices=[]
var rounds=0
var fastest=0.
var pace=preload("res://moonrise/town/pace.gd").new()
var saved=true
var melody=[]
# Original saves have a bell score but no recording of the seven notes.
const CAROL=[0,1,2,1,3,2,0]
var carol=CAROL
var rung=0
var missed_note=-1
var rehearsal=false
var gentle=false
var state=""
var elapsed=0.
var next_note=0.
var lit=[-1.,-1.,-1.,-1.]
var orbs=[]
var collected=0
var timer=0.
var stopped_at=0.
var heading=0.
var restore_pose
var return_look=false
var rng=RandomNumberGenerator.new()
var turn_time=0.
var facing=0.

func reset():
	thread.clear()
	christmas.since=-100.
	cabin_name=""
	clue=-1
	named=-1
	turn_time=0.
	approaching=false
	cabin_page=false

func stamps(g):
	return [g.trial.book.total()>0,rounds>=7,fastest>0.]

func load_scores():
	var data=ConfigFile.new()
	if data.load(FILE)!=OK: return
	for i in 3:
		found[i]=data.get_value("places",NAMES[i],false)==true
	visited.clear()
	for hut in Sites.HUTS:
		if data.get_value("porches",hut[0],false)==true: visited.append(hut[0])
	var best=data.get_value("town","lanterns",0.)
	var count=data.get_value("town","bells",0)
	var hits=data.get_value("town","first_hits",0)
	if hits is int: best_hits=clampi(hits,0,SONG_LENGTH)
	if best is float and best>0. and best<=LIMIT: fastest=best
	if count is int: rounds=clampi(count,0,7)
	carol=CAROL
	var song=data.get_value("town","carol",[])
	if rounds==7 and song is Array and song.size()==7:
		if song.all(func(note): return note is int and note>=0 and note<NOTES.size()):
			carol=song
	pace.read(data,fastest)

func save(g):
	square.refresh(g)
	if not g.trial.persist: return
	var data=ConfigFile.new()
	for i in 3: data.set_value("places",NAMES[i],found[i])
	for hut in visited: data.set_value("porches",hut,true)
	data.set_value("town","bells",rounds)
	data.set_value("town","first_hits",best_hits)
	if rounds==7: data.set_value("town","carol",carol)
	data.set_value("town","lanterns",fastest)
	pace.write(data)
	saved=data.save(FILE+".tmp")==OK and DirAccess.rename_absolute(FILE+".tmp",FILE)==OK

func build(g):
	rng.randomize()
	load_scores()
	g.add_child(square)
	square.build(g)
	christmas.build(square)
	christmas.refresh(stamps(g))
	thread.build(square)
	# Repitch the existing stereo chime. Four independent tails can ring
	# together even when the background score is switched off.
	for hz in NOTES:
		var voice=AudioStreamPlayer.new()
		voice.stream=g.music.pluck
		voice.pitch_scale=hz/440.
		voice.volume_db=-6.
		g.sounds.add_child(voice)
		bell_voices.append(voice)
	for offset in OFFSETS:
		var loc=Vector2(Sites.MEADOW.x,Sites.MEADOW.z)+offset
		spots.append(loc)
		var orb=Node3D.new()
		square.add_child(orb)
		orb.position=Vector3(loc.x,Sites.MEADOW.y+1.,loc.y)
		var core=SphereMesh.new()
		core.radius=.43
		core.height=1.06
		core.radial_segments=10
		core.rings=6
		square.obj(orb,core,Vector3.ZERO,Color("ffff9e"),true)
		for s in [-1,1]:
			var cap=CylinderMesh.new()
			cap.top_radius=.32
			cap.bottom_radius=.32
			cap.height=.15
			cap.radial_segments=10
			square.obj(orb,cap,Vector3.UP*.43*s,Color("ff7820"),true)
		for k in [-1,0,1]:
			var ring=TorusMesh.new()
			ring.inner_radius=.393-.033*abs(k)
			ring.outer_radius=ring.inner_radius+.054
			ring.rings=12
			ring.ring_segments=4
			square.obj(orb,ring,Vector3.UP*.21*k,Color("ffa336"),true)
		square.Spirit.halos(orb,[[Vector3.ZERO,3.8,Color("ff9922")]],.22)
		var hoop=TorusMesh.new()
		hoop.inner_radius=.82
		hoop.outer_radius=.93
		hoop.rings=32
		hoop.ring_segments=5
		square.obj(orb,hoop,Vector3.DOWN*.81,Color("ffb632"),true)
		orbs.append(orb)
		orb.hide()
	g.nearby.clear()
	g.index_obstacles()

func near(g):
	if g.phase!="trail" or mode>=0: return -1
	for i in 3:
		if g.hiker.position.distance_to(square.STOPS[i])<2.22: return i
	return -1

func going(g):
	if not g.trails.touring: return -1
	var id=ROAD-g.trails.destination
	return id if id in [0,1,2] else -1

func guide(g,i,auto=true):
	if g.phase!="trail" or mode>=0: return
	g.open("")
	g.follow.clear()
	g.trails.stop()
	if g.hearth.active: g.hearth.leave(g)
	turn_time=0.
	var p=g.hiker.position
	var position=Vector2(p.x,-p.z)
	var dest=square.STOPS[i]
	approaching=not found[i]
	var goal=Sites.APPROACH[i] if approaching else Vector2(dest.x,-dest.z)
	clue=-1
	thread.set_target(g,i)
	if not auto:
		g.sounds.tone(650.,.3)
		return
	if approaching and (position.distance_to(goal)<1.9 or p.distance_to(dest)<8.):
		arrive(g,i)
		return
	g.look_until=g.clock
	g.trails.destination=ROAD-i
	g.trails.touring=g.trails.plan(position,goal)
	if not g.trails.touring: g.trails.stop()
	g.sounds.tone(650.,.3)

func arrive(g,i):
	turn_time=1.1
	facing=-1.09 if i==RUSH else 0.
	if approaching:
		clue=i
		clue_until=g.clock+6.8
		var offset=square.STOPS[i]-g.hiker.position
		facing=atan2(-offset.x,-offset.z)
	g.trails.stop()
	g.velocity=Vector3.ZERO
	g.guided=false
	g.sounds.tone(784.,.43)

func walk(g,dt):
	var i=going(g)
	var p=g.hiker.position
	if i>=0:
		var close=p.distance_to(square.STOPS[i])<1.04
		if approaching: close=Vector2(p.x,-p.z).distance_to(Sites.APPROACH[i])<1.12 or p.distance_to(square.STOPS[i])<4.2
		if close: arrive(g,i)
	if p.distance_to(Sites.BOWER)<12. and g.clock>=next_chime:
		next_chime=g.clock+6.7
		g.sounds.tone(784.,.79)
		g.sounds.tone(587.33,.81,.39)
	for j in 3:
		if found[j] or p.distance_to(square.STOPS[j])>3.64: continue
		found[j]=true
		named=j
		named_at=g.clock
		clue=-1
		save(g)
		for k in 3: g.sounds.tone(NOTES[k+1],.82,.16*k)
	if (not g.guided or g.trails.destination>=g.trails.woods.OFFSET) and p.z< -17.:
		for j in Sites.HUTS.size():
			var hut=Sites.HUTS[j][0]
			if visited.has(hut) or p.distance_squared_to(Sites.porch(j))>3.61: continue
			visited.append(hut)
			cabin_name=hut
			cabin_at=g.clock
			save(g)
			g.sounds.tone(493.88,.8)
			g.sounds.tone(739.99,1.,.21)
			break
	if g.dragging or g.look_until>g.clock or g.velocity.length()>.24: turn_time=0.
	if turn_time>0.:
		turn_time-=dt
		g.yaw=lerp_angle(g.yaw,facing,1.-exp(-dt*5.4))
		g.pitch=lerpf(g.pitch,-.046,1.-exp(-dt*4.8))
		g.hiker.rotation.y=lerp_angle(g.hiker.rotation.y,facing,1.-exp(-dt*5.4))

func play(g,i,revisit=false,slow=false):
	if i<0 or i>=3 or mode>=0 or g.phase!="trail": return
	if near(g)!=i and not (revisit and found[i]): return
	g.story.visit.settle()
	if g.hearth.active: g.hearth.leave(g)
	g.hearth.settled=0.
	g.photo=false
	if not found[i]:
		found[i]=true
		save(g)
	named=-1
	thread.clear()
	clue=-1
	g.trails.stop()
	g.follow.clear()
	g.velocity=Vector3.ZERO
	g.guided=false
	g.moving=0.
	turn_time=0.
	if i==SKY:
		g.trial.enter(g)
		return
	heading=g.yaw
	restore_pose=g.hiker.transform
	return_look=g.free_look
	g.free_look=false
	mode=i
	gentle=slow
	g.open("")
	g.spirit.hide()
	g.photo=false
	retry(g)

func retry(g):
	state="ready"
	timer=0.
	elapsed=0.
	collected=0
	new_record=false
	g.velocity=Vector3.ZERO
	g.moving=0.
	if mode==BELLS:
		g.hiker.hide()
		first_hits=0
		tried=0
		round_at=-10.
		for voice in bell_voices: voice.stop()
		melody.clear()
		lit.fill(-1.)
		for i in 3: add_note()
		listen()
	else:
		g.story.refresh()
		g.yaw=0.
		g.hiker.show()
		g.hiker.position=square.STOPS[RUSH]+Vector3.UP*.006
		g.band=g.terrain_band(g.hiker.position.x,-g.hiker.position.z)
		pace.start(self,g.hiker.position-Sites.MEADOW)
		g.hiker.rotation=Vector3.ZERO
		g.hiker.walk(g.clock,0.,0.)
		for orb in orbs: orb.show()
	frame(g)

func leave(g):
	if mode==BELLS:
		for voice in bell_voices: voice.stop()
		square.hosts[1].rotation.y=-2.62
	for orb in orbs: orb.hide()
	for i in 4:
		square.bell_glow[i].hide()
		square.chimes[i].rotation.z=0.
	g.yaw=heading
	g.free_look=return_look
	g.hiker.transform=restore_pose
	g.band=g.terrain_band(g.hiker.position.x,-g.hiker.position.z)
	g.select_section(mini(2,g.band))
	g.hiker.walk(g.clock,0.,0.)
	g.velocity=Vector3.ZERO
	g.moving=0.
	g.spirit.show()
	mode=-1
	g.open("")
	g.reset_view=true
	g.frame_camera()

func add_note():
	# Start on three distinct pitches. A repeated pair later on asks
	# for a little more attention without reducing the tune to one pitch.
	var choices=[0,1,2,3]
	var n=melody.size()
	if n>0:
		if n<=2 or melody[-1]==melody[-2]: choices.erase(melody[-1])
		if n==2: choices.erase(melody[0])
		if n==6:
			choices=[0,3]
			choices.erase(melody[-1])
	melody.append(choices[rng.randi_range(0,choices.size()-1)])

func quiet_bells(paused,muted):
	for voice in bell_voices:
		if muted: voice.stop()
		voice.stream_paused=paused

func listen(practice=false):
	rehearsal=practice or gentle
	missed_note=-1
	state="listen"
	next_note=elapsed+.79
	rung=0

func strike(g,i):
	lit[i]=elapsed
	if not g.sounds.muted: bell_voices[i].play()

func answer(g,i):
	if mode!=BELLS or i<0 or i>=4: return
	if state not in ["answer","miss"]: return
	strike(g,i)
	var first=(tried&(1<<rung))==0
	tried|=1<<rung
	if i!=melody[rung]:
		missed_note=i
		state="miss"
		return
	if first: first_hits+=1
	missed_note=-1
	state="answer"
	rung+=1
	if rung!=melody.size(): return
	var keep_tune=false
	var advanced=rung>rounds
	rounds=maxi(rounds,rung)
	if rung==7:
		state="win"
		new_record=first_hits>best_hits
		best_hits=maxi(first_hits,best_hits)
		# A perfect score from an older save can only be matched.
		keep_tune=first_hits==best_hits and melody!=carol
		if keep_tune: carol=melody.duplicate()
		fanfare(g)
	else:
		tried=0
		round_at=elapsed
		add_note()
		listen()
		next_note+=.26
	if advanced or new_record or keep_tune: save(g)

func fanfare(g):
	for i in 4: g.sounds.tone(NOTES[i],.79,.16*i+.16)

func key(g,k):
	if k==KEY_R: retry(g)
	elif mode==RUSH and k==KEY_G: pace.enabled=not pace.enabled
	elif mode==BELLS:
		if k>=KEY_1 and k<=KEY_4: answer(g,k-KEY_1)
		elif k==KEY_SPACE and state in ["answer","miss"]: listen(state=="miss")

func bells(g):
	if state=="listen" and elapsed>=next_note:
		if rung<melody.size():
			strike(g,melody[rung])
			rung+=1
			next_note=elapsed+(.53 if rung==melody.size() else (.84 if rehearsal else .61))
		else:
			rung=0
			state="answer"
	var latest=lit.max()
	var lead=melody[rung] if state=="miss" else lit.find(latest)
	square.hosts[1].conduct(elapsed,lead,elapsed-latest,state)
	for j in 4:
		var t=elapsed-lit[j]
		square.chimes[j].rotation.z=.37*sin(t*16.)*exp(-t*4.8)
		square.bell_glow[j].visible=t<.35 and (state!="miss" or j!=missed_note)

func race(g,dt):
	if state=="ready" and g.walker.steering(g).length_squared()>0.: state="run"
	if state=="run":
		dt=minf(dt,LIMIT-timer)
		timer+=dt
		g.walker.step(g,dt)
		var relative=g.hiker.position-Sites.MEADOW
		pace.sample(relative,timer)
		for i in orbs.size():
			if not orbs[i].visible: continue
			var p=g.hiker.position
			if Vector2(p.x,p.z).distance_to(spots[i])>1.04: continue
			orbs[i].hide()
			g.chalk.position=p+Vector3.UP
			g.chalk.restart()
			g.chalk.emitting=true
			g.sounds.tone(392.*pow(2.,collected/6.),.47)
			pace.collect(i,timer)
			collected+=1
		if collected==orbs.size() and timer<=LIMIT+.00001:
			timer=roundi(timer*100.)/100.
			state="win"
			stopped_at=elapsed
			new_record=fastest<=0. or timer<fastest
			if new_record or (timer==fastest and pace.best.is_empty()):
				fastest=timer
				pace.record(relative)
				save(g)
			fanfare(g)
		elif timer>=LIMIT:
			timer=LIMIT
			stopped_at=elapsed
			state="miss"
	for j in orbs.size():
		orbs[j].rotation.y=elapsed*1.52+j
		orbs[j].position.y=Sites.MEADOW.y+1.1+.095*sin(elapsed*3.+j)

func frame(g):
	if mode==BELLS:
		g.camera.position=square.BELLS+Vector3(0,2.08,5.68)
		g.camera.look_at(square.BELLS+Vector3.UP*1.49)
		g.camera.fov=55.
	else:
		var middle=Sites.MEADOW+Vector3.BACK*5.64
		g.camera.position=middle+Vector3(0,16.6,5.2)
		g.camera.look_at(middle)
		g.camera.fov=57.

func tick(g,dt):
	elapsed+=dt
	g.clock+=dt
	if mode==BELLS: bells(g)
	else:
		var n=maxi(1,ceili(60.*dt))
		for j in n: race(g,dt/n)
	frame(g)
	g.air.animate(g.clock,g.hiker.position)
	g.hud.queue_redraw()
