extends "res://hud.gd"

const AQUA=Color("82ffe1")
const BLUE_INK=Color("101c39e8")

func stamina(p,s):
	var ice=game.phase=="ice"
	box(Rect2(p,Vector2(266 if ice else 220,43)),BLUE_INK,18,Color("dce6ff42"))
	var low=s.energy<12. if ice else (s.tired or s.energy<22.)
	var hue=Color("ffad75") if low else AQUA
	text(BODY,"Recover" if s.tired else "Stamina",p+Vector2(15,27),15,hue)
	var a=p+Vector2(91,22)
	draw_line(a,a+Vector2(111,0),Color("46516a"),6.)
	draw_line(a,a+Vector2(1.11*s.energy,0),hue,6.)
	if ice: text(BODY,str(floori(s.energy)),p+Vector2(244,28),17,hue,1.)

func winter_bar(s,c):
	var who=s.nearby(game)
	var which=s.area(game)
	var keeper=who==3 and s.ready_to_light()
	if not game.guided:
		button("story","I   Winter story",Vector2(377,54),172,46)
		if s.by_pip(game) and (not s.letter_read or game.town.christmas.nearby(game)):
			button("letter","L   Read letter",Vector2(127,116),182,44,not s.letter_read)
	if s.energy<99.5: stamina(Vector2(36,89 if not hits.has("letter") else 151),s)
	var age=game.clock-s.when
	if age<6.45 and who==3 and not game.guided and not game.hearth.active:
		ink=smoothstep(1.98,2.7,age)*(1.-smoothstep(5.85,6.45,age))
		if ink<=.01: return true
		draw_texture_rect(fade,Rect2(Vector2.ZERO,size),false,Color(Color.WHITE,ink))
		text(PLACE,"The light is home",Vector2(c.x,size.y-105),56,GOLD,.5)
		var message="Teo is over the pass.   J   Help Pip light the village tree"
		if s.finished(game): message="Seven letters delivered.   Home   Meet Pip by the tree"
		text(BODY,message,Vector2(c.x,size.y-57),19,CREAM,.5)
		return true
	if which>=0 and not game.guided:
		var highlight=not keeper and (s.restored or (s.lap<=0. if which==0 else s.high==0))
		button("winter_play","Q   Skate" if which==0 else "Q   Ice climb",Vector2(127,162),182,44,highlight)
	if who>=0 and not game.guided:
		button("talk","T   Talk to "+s.NAMES[who],Vector2(137,217 if which>=0 else 158),202,43,keeper)
	return false

func winter_journal(s,c):
	draw_rect(Rect2(Vector2.ZERO,size),Color("0a122ba1"))
	box(Rect2(c-Vector2(426,292),Vector2(852,584)),Color("111d39f7"),25,Color("efc16b99"))
	text(BODY,"W I N T E R    S T O R Y     /     C H R I S T M A S    E V E",c-Vector2(0,243),14,GOLD,.5)
	text(PLACE,"The Last Beacon",c-Vector2(0,173),58,CREAM,.5)
	var flags=[s.lap>0.,s.high>0,s.restored]
	var intro="A storm broke the beacon. Teo has seven letters to carry over the pass."
	var hint="Q   Lace up at the pier, then Space to start a lap"
	var goal=""
	if s.finished(game):
		intro="From Emberfall to the village tree, every family can see the way home."
		hint="J   Quest map and replays" if s.letter_read else "The seven families sent a Christmas letter."
		goal="3   Read letter"
	elif s.restored:
		intro="The beacon is shining. Teo delivered the last letter to the twins at Bluebell."
		hint="Pip still needs stars for the village tree."
		goal="3   Help Pip"
	elif s.ready_to_light():
		intro="The seven lights are dancing inside the lens. Time to find Ivo."
		hint="Ask Ivo to light the beacon together."
		goal="3   Talk to Ivo" if s.nearby(game)==3 else "3   Walk to Ivo"
	elif flags[0]:
		intro="Teo crossed the lake. Only a clear lens will carry the light over the pass."
		hint="Q   Climb Glassfall beside the lodge fire"
	elif flags[1]:
		intro="The lens is ready. Bring Ivo the seven lights from the lake."
	text(BODY,intro,c-Vector2(0,131),18,CREAM,.5)
	var notes=["Skate through seven lights in one lap.","Climb the frozen falls for a lens of clear ice.","Bring the light and the lens to Ivo."]
	if flags[0]: notes[0]="Seven lights gathered on the lake."
	if flags[1]: notes[1]="A lens cut from the crest of the falls."
	if s.restored: notes[2]="You and Ivo lit the beacon over the pass."
	for i in 3:
		var p=c+Vector2(-369,-63+i*92)
		draw_line(p-Vector2(0,39),p+Vector2(738,-39),Color("7e9bba72"))
		if flags[i]: star(p+Vector2(17,4),16.)
		else: draw_circle(p+Vector2(17,4),9.,Color("b1cce3"),false,1.3,true)
		text(PLACE,["Mirrorwater Pier","Glassfall","Emberfall Lodge"][i],p+Vector2(54,0),29)
		text(BODY,notes[i],p+Vector2(54,28),16,Color("bfcfe5"))
		if i<2:
			var record=["%.2f s"%s.lap,"%d pts"%s.high][i]
			if flags[i]: text(BODY,record,p+Vector2(517,11),16,GOLD,1.)
			button("hike"+str(i),["1   Walk to lake","2   Walk to lodge"][i],p+Vector2(638,4),199,46,not flags[i] and (i==0 or flags[0]))
		elif goal!="": button("journal_goal",goal,p+Vector2(638,4),199,46,true)
		else: text(BODY,"Waiting for you",p+Vector2(736,11),17,Color("bfcfe5"),1.)
	text(BODY,hint if s.saved else "Unable to save progress to disk",c+Vector2(-372,237),17,GOLD)
	button("close","I    Back",c+Vector2(275,230),184,46)

func dialogue(s,c):
	var who=s.speaker
	var lines=s.lines
	var p=Vector2(c.x,size.y-160)
	box(Rect2(p-Vector2(504,123),Vector2(1008,246)),Color("111d39f8"),24,Color("efc16b99"))
	text(PLACE,s.NAMES[who],p+Vector2(-458,-59),42)
	text(BODY,s.JOBS[who].to_upper(),p+Vector2(456,-65),15,GOLD,1.)
	var line=lines[2*s.reply]
	var width=BODY.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
	text(BODY,line,p+Vector2(-457,-8),19 if width<909. else 17)
	if who>=4:
		var play="E   Play slow" if who==5 and s.reply==1 else "E   Play"
		button("ask1","1   "+lines[1],p+Vector2(-333,63),250,47,s.reply==1)
		button("ask2","2   "+lines[3],p+Vector2(-62,63),264,47,s.reply==2)
		button("host_game",play,p+Vector2(170,63),168,47,true)
		button("close","Esc    Goodbye",p+Vector2(364,63),188,47)
	else:
		var light=who==3 and s.ready_to_light()
		button("ask1","1   "+lines[1],p+Vector2(-299,63),324,47,s.reply==1)
		button("ask2","2   "+lines[3],p+Vector2(57,63),365,47,light or s.reply==2)
		button("close","Esc    Goodbye",p+Vector2(362,63),192,47)

func ice_games(s,c):
	var ice=game.phase=="ice"
	var a=s.climb
	var r=s.rink
	var won=a.finished if ice else r.finished
	var y=size.y-43
	draw_texture_rect(fade,Rect2(Vector2.ZERO,size),false)
	if ice and won and a.finish_age<3.35:
		if a.finish_age>1.8: text(PLACE,"Glassfall",Vector2(c.x,y-28),54,GOLD,.5)
		return
	box(Rect2(36,31,266,86),BLUE_INK,18)
	text(BODY,"I C E    C L I M B" if ice else "S K A T I N G",Vector2(55,61),13,GOLD)
	text(PLACE,"Glassfall" if ice else "Mirrorwater",Vector2(54,99),32)
	stamina(Vector2(36,128),s)
	if ice or r.racing:
		box(Rect2(size.x-288,31,252,86),BLUE_INK,18)
		var heading=("%d pts"%a.score) if ice else ("%.2f s"%r.elapsed)
		var detail=("%d / 12 moves    ·    %d clean"%[a.count,a.clean]) if ice else "%d / 7 lights"%r.count
		if not ice and not r.started: detail="Move to start"
		text(BODY,heading,Vector2(size.x-162,74),29,CREAM,.5)
		text(BODY,detail,Vector2(size.x-162,100),16,GOLD,.5)
	if won:
		var record=a.best if ice else r.best
		var headline="A lens of ice" if ice else "Seven lights"
		box(Rect2(c-Vector2(315,150),Vector2(630,300)),Color("0d1934f5"),26,Color("edc47a92"))
		text(BODY,"P E R S O N A L    B E S T" if record else "C R O S S I N G    C O M P L E T E",c-Vector2(0,106),14,GOLD,.5)
		text(PLACE,headline,c-Vector2(0,44),52,CREAM,.5)
		var detail="%d points    ·    %d clean    ·    Best %d"%[a.score,a.clean,s.high] if ice else "%.2f seconds    ·    Best %.2f s"%[r.elapsed,s.lap]
		text(BODY,detail,c+Vector2(0,1),19,GOLD,.5)
		var note="On the trail, press I then 3 to find Ivo and light the beacon."
		if s.restored: note="The beacon shines over Emberfall."
		elif s.lap<=0.: note="On the trail, press I then 1 to find the seven lights."
		elif s.high==0: note="On the trail, press I then 2 to find the ice lens at Glassfall."
		if not s.saved: note="Could not save your record to disk."
		text(BODY,note,c+Vector2(0,41),17,CREAM,.5)
		if ice:
			button("restart","R   Again",c+Vector2(-116,96),194,46)
			button("town","J   Back to trail",c+Vector2(116,96),218,46,true)
		else:
			button("restart","R   Again",c+Vector2(-210,96),144,46)
			button("free","Space   Free skate",c+Vector2(-19,96),211,46)
			button("town","J   Back to trail",c+Vector2(191,96),182,46,true)
		return
	if ice:
		var p=Vector2(c.x,y-76)
		if a.remaining<=0.:
			for side in [-1,1]:
				var gold=a.gold_side()==side
				var hue=GOLD if gold else AQUA
				var mark=game.camera.unproject_position(a.ORIGIN+a.target(side))
				var key="ice_left" if side<0 else "ice_right"
				hits[key]=Rect2(mark-Vector2(44,57),Vector2(88,100))
				var ready=s.energy>=a.price(side)
				var clean=a.in_window(side)
				var edge=hue if ready else Color("98a9c1")
				var hover=hits[key].has_point(get_local_mouse_position())
				var lit=clean and ready
				draw_circle(mark,31.,Color(hue,.27 if lit else .09))
				draw_circle(mark,24.,hue if lit else BLUE_INK)
				draw_circle(mark,24.,edge,false,3.8 if hover else 2.4,true)
				text(BODY,"A" if side<0 else "D",mark+Vector2(0,7),21,NIGHT if lit else edge,.5,false)
				var label=("Bonus" if gold else "Easy")+"  −"+str(int(a.price(side)))
				box(Rect2(mark-Vector2(53,61),Vector2(106,29)),BLUE_INK,12)
				text(BODY,label,mark-Vector2(0,41),16,hue,.5,false)
		box(Rect2(p-Vector2(214,27),Vector2(428,54)),BLUE_INK,23)
		draw_line(p-Vector2(182,0),p+Vector2(182,0),Color("536787"),7.)
		for width in [a.MINT_WINDOW,a.GOLD_WINDOW]:
			var span=Vector2(364.*width,0)
			var gold=width==a.GOLD_WINDOW
			draw_line(p-span,p+span,GOLD if gold else AQUA,12. if gold else 9.)
		var tick=p+Vector2(364.*(a.pulse()-.5),0)
		draw_circle(tick,10.,Color("11264a"))
		draw_circle(tick,7.,CREAM)
		var feedback=a.notice
		if a.remaining<=0.:
			if s.energy<12.: feedback="Rest a moment"
			elif s.energy<a.price(-a.gold_side()): feedback="Wait for the centre"
			elif s.energy<a.stamina_cost(a.gold_side()): feedback="Mint is ready"
			elif feedback=="" and a.count==0: feedback="Mint saves stamina    ·    Gold scores more"
		if feedback!="": text(BODY,feedback,p-Vector2(0,41),18,CREAM,.5)
		text(BODY,"A / D    or click when the target lights up",Vector2(c.x,y),19,GOLD,.5)
	else:
		var who=s.nearby(game)
		if who>=0:
			var hat=game.camera.unproject_position(r.people[who].position+Vector3.UP*2.25)
			star(hat,10.)
			button("talk","T    Talk to "+s.NAMES[who],Vector2(145,207),218,43)
		if r.racing:
			var dest=r.world(r.COURSE[r.count])
			var mark=game.camera.unproject_position(dest+Vector3.UP*1.67)
			var safe=mark.clamp(Vector2(140,167),size-Vector2(140,118))
			if safe.distance_to(mark)>4.:
				var dir=(mark-safe).normalized()
				draw_colored_polygon(PackedVector2Array([safe+dir*22.,safe-dir.rotated(.83)*15.,safe-dir.rotated(-.83)*15.]),GOLD)
			else: text(BODY,str(r.count+1),mark,22,CREAM,.5)
		button("free" if r.racing else "lap","Space   Free skate" if r.racing else "Space   Start lap",Vector2(157,y-6),236,44,not r.racing)
		text(BODY,"WASD   Skate     Shift   Push     Ctrl   Brake",Vector2(c.x,y),18,CREAM,.5)
	button("help","F1   Help",Vector2(size.x-348,y-6),116,43)
	button("restart","R   Retry",Vector2(size.x-220,y-6),123,43)
	button("town","J   Trail",Vector2(size.x-94,y-6),112,43)

func star(p,r):
	var points=PackedVector2Array()
	for i in 8:
		points.append(p+Vector2.UP.rotated(PI*i/4.)*r*(.26 if i%2 else 1.))
	draw_colored_polygon(points,GOLD)

