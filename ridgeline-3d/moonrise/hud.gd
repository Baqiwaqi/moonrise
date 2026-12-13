extends "res://moonrise/ice/field.gd"

func _ready():
	var gradient=Gradient.new()
	gradient.colors=PackedColorArray([Color("08122b00"),Color("08102acd")])
	fade.gradient=gradient
	fade.fill_from=Vector2(0,.66)
	fade.fill_to=Vector2.DOWN

func trail_bar(t,c):
	var count=t.stamps(game).count(true)
	button("town","J    Quest map     %d / 3"%count,Vector2(156,54),242,46)
	star(Vector2(258,54),9.)
	button("help","F1    Controls",Vector2(size.x-124,54),178,46)
	if game.free_look:
		text(BODY,"Tab    Cursor",Vector2(size.x-58,105),16,CREAM,1.)
	var target=t.thread.target
	if target<0 or t.near(game)>=0:
		if count==3 and not game.guided and game.clock-game.story.when>2.42 and game.hiker.position.distance_to(t.christmas.PIP)>10.:
			var mail=game.story.restored and not game.story.letter_read
			button("home","Home    Letter at the tree" if mail else "Home    Celebrate with Pip",Vector2(c.x,54),280,46,mail)
		return
	var p=game.hiker.position
	var goal=t.Sites.STOPS[target]+Vector3.UP*(1.84+.09*sin(game.clock*3.))
	if p.distance_to(goal)<17. and not game.camera.is_position_behind(goal):
		var screen=game.camera.unproject_position(goal)
		if screen.y>112. and screen.y<size.y-158.:
			draw_circle(screen,17.,Color("101c36dd"))
			draw_circle(screen,17.,GOLD,false,1.3,true)
			star(screen,12.)
			draw_colored_polygon(PackedVector2Array([screen+Vector2(-6,21),screen+Vector2(6,21),screen+Vector2(0,29)]),GOLD)
	var d=t.thread.ahead-Vector2(p.x,-p.z)
	var bearing=atan2(d.x,d.y)+game.view_yaw
	var mid=Vector2(c.x,54)
	box(Rect2(mid-Vector2(159,23),Vector2(318,46)),Color("111e39dc"),23)
	var arrow=mid-Vector2(130,0)
	var dir=Vector2.UP.rotated(bearing)
	draw_colored_polygon(PackedVector2Array([arrow+dir*13.,arrow-dir.rotated(.78)*11.,arrow-dir*5.,arrow-dir.rotated(-.78)*11.]),GOLD)
	text(BODY,t.NAMES[target],mid+Vector2(-104,6),17)
	text(BODY,"%d m"%maxi(1,roundi(t.thread.remaining)),mid+Vector2(132,6),17,GOLD,1.)

func victory(t,c):
	var n=t.stamps(game).count(true)
	var p=c+Vector2(0,72-c.y)
	box(Rect2(p-Vector2(244,35),Vector2(488,70)),Color("131a35f9"),19,Color("ffcf8699"))
	star(p-Vector2(214,0),17.)
	text(BODY,("Tree stars    %d / 3"%n) if n<3 else "All three stars!",p+Vector2(-183,7),19,GOLD)
	var home="Home   Celebrate" if n==3 else "Home   Visit Pip"
	if n==3 and game.story.restored and not game.story.letter_read: home="Home   Get letter"
	button("home",home,p+Vector2(126,0),207,44,n==3)

func _draw():
	hits.clear()
	ink=1.
	if game.photo: return
	var center=size*.5
	if game.panel=="camera":
		var studio=game.studio
		if studio.grid:
			for k in [1.,2.]:
				var u=size.x*k/3.
				var v=size.y*k/3.
				draw_line(Vector2(u,0),Vector2(u,size.y),Color("fffbe467"),1.)
				draw_line(Vector2(0,v),Vector2(size.x,v),Color("fffbe467"),1.)
		draw_texture_rect(fade,Rect2(Vector2.ZERO,size),false,Color(Color.WHITE,.78))
		var y0=size.y-50
		text(PLACE,"Moonrise",Vector2(49,y0),48)
		text(BODY,"Space   Save photo       Scroll   Zoom       G   Grid       V   Hiker       R   Reset       Esc   Return",Vector2(size.x-54,y0),17,CREAM,1.)
		if studio.notice!="" and studio.age<2.8:
			text(BODY,studio.notice,Vector2(center.x,y0-56),19,GOLD,.5)
		return
	var town=game.town
	if game.panel=="letter":
		game.story.card.draw(self,center)
		return
	if game.panel=="story":
		winter_journal(game.story,center)
		return
	if game.panel=="talk":
		dialogue(game.story,center)
		return
	if game.panel=="help":
		controls(town,center)
		return
	if game.panel=="town":
		town_board(town,center)
		return
	if game.panel!="":
		draw_rect(Rect2(Vector2.ZERO,size),Color("0c10249c"))
		box(Rect2(center-Vector2(245,233),Vector2(490,466)),Color("111632ed"),30,Color("d4b68a72"))
		star(center-Vector2(0,194),14)
		text(PLACE,"Moonrise",center-Vector2(0,126),56,CREAM,.5)
		if game.story.active(game):
			text(BODY,"Glassfall" if game.phase=="ice" else "Mirrorwater",center-Vector2(0,84),20,GOLD,.5)
			button("town","J    Back to trail",center-Vector2(0,17),270,43)
		elif town.mode>=0:
			text(BODY,town.NAMES[town.mode],center-Vector2(0,84),20,GOLD,.5)
			text(BODY,"R   Retry",center-Vector2(0,56),16,CREAM,.5)
			button("town","J    Back to trail",center-Vector2(0,17),270,43)
		elif game.phase=="trial":
			text(BODY,"WASD   Move     Space   Jump     Hold to glide",center-Vector2(0,84),16,CREAM,.5)
			text(BODY,"1 / 2 / 3    Change course       R    Retry",center-Vector2(0,56),16,CREAM,.5)
			button("town","J    Back to trail",center-Vector2(0,17),270,43)
		else:
			text(BODY,"WASD   Walk      Shift   Run      V   View      Ctrl   Slow",center-Vector2(0,85),16,CREAM,.5)
			text(BODY,"Space   Climb      F   Lanterns      E   Interact",center-Vector2(0,58),16,CREAM,.5)
			if game.phase=="trail": button("town","J    Quest map",center-Vector2(0,17),270,43)
		text(BODY,"P   Photo      H   Text      N   Music      M   Sound      F11   Fullscreen",center+Vector2(0,218),14,CREAM,.5)
		button("close","Continue",center+Vector2(0,42),270,48,true)
		button("restart","Retry" if game.story.active(game) or town.mode>=0 or game.phase=="trial" else "Begin again",center+Vector2(0,102),270,48)
		button("exit","Quit",center+Vector2(0,162),270,48)
		button("help","F1   All controls",center+Vector2(0,274),220,47)
		return
	if game.story.active(game):
		ice_games(game.story,center)
		return
	if game.phase=="trial":
		trial_hud(game.trial,center)
		return
	if town.mode>=0:
		challenge(town,center)
		return
	var lake=game.waypoints.lake
	if lake.watching:
		ink=1.-smoothstep(1.7,3.8,game.clock-lake.began)
		if ink>.01: text(BODY,"E    Back to the trail",Vector2(center.x,size.y-52),18,CREAM,.5)
		return
	if game.phase=="trail":
		trail_bar(town,center)
		if winter_bar(game.story,center): return
	if lake.near(game) and not game.guided and game.clock-game.trails.named_at>=4.2:
		button("lake","E    Watch the water",Vector2(center.x,size.y-55),235,45)
		return
	if game.phase=="trail" and town.cabin_name!="" and game.clock-town.cabin_at<3.6:
		ink=1.-smoothstep(2.46,3.6,game.clock-town.cabin_at)
		draw_texture_rect(fade,Rect2(Vector2.ZERO,size),false,Color(Color.WHITE,ink))
		text(BODY,"P O R C H   L I G H T    ·    %d / 7"%town.visited.size(),Vector2(55,size.y-112),15,GOLD)
		text(PLACE,town.cabin_name,Vector2(52,size.y-48),52)
		text(BODY,"All seven cabins found" if town.visited.size()==7 else "J    Quest map",Vector2(size.x-56,size.y-56),19,GOLD,1.)
		return
	var near=town.near(game)
	var going=town.going(game)
	var discovery=town.named>=0 and game.clock-town.named_at<3.6
	if near<0 and (discovery or (town.clue>=0 and game.clock<town.clue_until and going<0)):
		var place=town.named if discovery else town.clue
		draw_texture_rect(fade,Rect2(Vector2.ZERO,size),false)
		text(BODY,"D I S C O V E R E D" if discovery else "T R A I L   C L U E",Vector2(55,size.y-112),15,GOLD)
		text(PLACE,town.Sites.PLACES[place],Vector2(52,size.y-48),52)
		var hint=town.Sites.HINTS[place]
		if discovery: hint=("E    Play "+town.NAMES[place]) if near==place else "Added to your quest map"
		text(BODY,hint,Vector2(size.x-56,size.y-82),19,CREAM,1.)
		text(BODY,"WASD    Follow the gold sparks",Vector2(size.x-56,size.y-48),18,GOLD,1.)
		return
	if near>=0 or going>=0:
		draw_texture_rect(fade,Rect2(Vector2.ZERO,size),false)
		var y=size.y-58
		if going>=0 and going!=near: near=-1
		var place=near if near>=0 else going
		var exploring=going>=0 and town.approaching and near<0
		text(BODY,"E X P L O R I N G" if exploring else town.Sites.PLACES[place].to_upper(),Vector2(55,y-68),14,GOLD)
		text(PLACE,town.Sites.PLACES[place] if exploring else town.NAMES[place],Vector2(52,y),54)
		var tip=["Jump and glide through the sun gate","Repeat the seven-note melody","Catch seven lanterns in 22 seconds"][place]
		if town.stamps(game)[place]: tip="Star earned   ·   Play again for a new best"
		text(BODY,tip if near>=0 else (town.Sites.HINTS[place] if exploring else "Walking to "+town.NAMES[place]),Vector2(size.x-54,y-36),18,CREAM,1.)
		if near>=0: button("play","E    Play "+town.NAMES[place],Vector2(size.x-183,y+7),260,48,true)
		else: text(BODY,"WASD   Take over       J   Stop & open map",Vector2(size.x-54,y),20,GOLD,1.)
		return
	if town.christmas.nearby(game):
		draw_texture_rect(fade,Rect2(Vector2.ZERO,size),false)
		text(PLACE,"Pip",Vector2(55,size.y-84),47)
		var words=["I heard bells in the spruce woods above the lodge.","The lanterns in Foxfire Meadow are still glowing.","Look for golden wings high above the valley."]
		var won=town.stamps(game)
		var line="All three stars! Now Teo needs a light to cross the pass."
		if game.story.finished(game): line="The twins signed your letter with their mittens!"
		for id in [1,2,0]:
			if not won[id]:
				line=words[id]
				break
		text(BODY,line,Vector2(56,size.y-46),20,CREAM)
		button("pip","E    Celebrate" if town.christmas.complete else "E    Quest map",Vector2(size.x-176,size.y-70),238,48,true)
		return
	var launch=game.at_launch()
	var flying=game.phase=="flight"
	var opening=game.phase=="trail" and game.trailed<5. and town.thread.target<0 and not game.guided
	var fadeout=1.-game.curtain
	var trails=game.trails
	var age=game.clock-trails.named_at
	var wild=game.wild
	var hearth=game.hearth
	if hearth.active or hearth.going(game):
		if hearth.active and hearth.at>3.7: return
		ink=fadeout*(1.-smoothstep(2.5,3.7,hearth.at)) if hearth.active else fadeout
		var hint="E   Stand up" if hearth.active else "E   Cancel"
		text(BODY,hint,Vector2(center.x,size.y-52),18,CREAM,.5)
		return
	var since=game.clock-wild.found_at
	if game.phase=="trail" and wild.awake and since<5.4:
		ink=smoothstep(.35,1.37,since)*(1.-smoothstep(4.,5.4,since))
		draw_texture_rect(fade,Rect2(Vector2.ZERO,size),false,Color(Color.WHITE,ink*.86))
		text(BODY,"F O X F I R E    H O L L O W",Vector2(59,size.y-112),14,GOLD)
		text(PLACE,"The Wishing Tree",Vector2(54,size.y-48),59)
		text(BODY,"The fox will walk with you",Vector2(size.x-54,size.y-55),18,CREAM,1.)
		return
	var by_fire=hearth.near(game) and not game.guided
	var fire_hint="E    Rest until dawn" if hearth.goal<.5 else "E    Wait for moonrise"
	if game.phase=="trail" and age<4.2 and trails.last_place>=0 and not launch:
		ink=fadeout*smoothstep(0.,.6,age)*(1.-smoothstep(2.85,4.2,age))
		draw_texture_rect(fade,Rect2(Vector2.ZERO,size),false,Color(Color.WHITE,ink*.86))
		text(BODY,"L A N T E R N    W A L K",Vector2(59,size.y-112),14,GOLD)
		text(PLACE,trails.NAMES[trails.last_place],Vector2(54,size.y-48),59)
		if lake.near(game): text(BODY,"E    Watch the water",Vector2(size.x-54,size.y-88),18,GOLD,1.)
		if by_fire: text(BODY,fire_hint,Vector2(size.x-54,size.y-88),18,GOLD,1.)
		text(BODY,"F    Continue to "+trails.NAMES[trails.found.find(false) if false in trails.found else 3],Vector2(size.x-54,size.y-55),18,CREAM,1.)
		return
	if by_fire or (town.thread.target<0 and not opening and wild.nearby and not game.guided and game.phase=="trail"):
		if game.moving<.15:
			text(BODY,fire_hint if by_fire else "E    Follow the fox",Vector2(center.x,size.y-52),18,CREAM,.5)
		return
	if flying: ink=(1.-smoothstep(5.,7.,game.flight_time))*smoothstep(1.2,2.5,game.flight_time)
	elif opening: ink=1.-smoothstep(.7,5.,game.trailed)
	elif launch: ink=smoothstep(.12,1.4,game.clock-game.arrival)
	elif game.phase=="climb": ink=smoothstep(.65,1.42,game.rest)
	else: return
	ink*=fadeout
	if ink<.01: return
	draw_texture_rect(fade,Rect2(Vector2.ZERO,size),false,Color(Color.WHITE,ink))
	var y=size.y-61
	if opening or launch:
		var p=Vector2(73,y-82)
		draw_arc(p,14.,.44,4.24,32,Color(GOLD,ink),2.6,true)
		draw_arc(p+Vector2(5,-5),11.,.99,3.8,32,Color(GOLD,ink),1.3,true)
		if ink>.5: star(p+Vector2(8,-6),7.)
		text(BODY,"M O O N R I S E" if not launch else "W I N G S    A W A K E N",p+Vector2(30,5),14,GOLD)
		text(PLACE,"Take flight" if launch else ("Christmas saved" if town.christmas.complete else "Save Christmas"),Vector2(53,y+8),69)
	if opening:
		var count=town.stamps(game).count(true)
		var message="Pip lost three stars in the snow. Win one in each game."
		if count>0: message="Pip still needs %d more %s for the tree."%[3-count,"star" if count==2 else "stars"]
		if count==3: message="The tree is lit! Teo still needs a light over the pass."
		if game.story.finished(game):
			message="Happy Christmas, Moonrise!" if game.story.letter_read else "Pip has a letter for you from the seven families."
		text(BODY,message,Vector2(size.x-55,y-68),20,CREAM,1.)
		text(BODY,"WASD   Walk      Shift   Run      V   View      E   Follow fox" if wild.nearby else "WASD   Walk      Shift   Run      V   Change view",Vector2(size.x-55,y-26),17,CREAM,1.)
		var hint="J   Help Pip       I   Help Teo       F   Lantern walk"
		if game.story.finished(game):
			hint="I   Winter journal       F   Lantern walk"
			if not game.story.letter_read and game.story.by_pip(game): hint="L   Read your letter"
		elif count==3: hint="I   Help Teo light the beacon"
		elif game.story.restored: hint="J   Win the missing stars for Pip"
		text(BODY,hint,Vector2(size.x-55,y+7),17,GOLD,1.)
		return
	var label=""
	if flying: label="A   /   D      Steer your wings"
	elif launch: label="Press Space to fly home"
	elif game.phase=="climb": label="Hold Space to climb"
	var x=size.x-62 if opening or launch else center.x
	text(BODY,label,Vector2(x,y),21,CREAM,1. if opening or launch else .5)

func trial_hud(t,c):
	var b=t.book
	var i=t.course
	var best="Best   %.2f s"%b.record[i] if b.record[i]>0. else "Par   %d s"%b.PAR[i]
	var title=b.NAMES[i]
	var medals=b.badges[i]
	if t.finished:
		draw_rect(Rect2(Vector2.ZERO,size),Color("0a103356"))
		box(Rect2(c-Vector2(285,225),Vector2(570,450)),Color("111632ed"),27,Color("d4b68a92"))
		text(BODY,"P E R S O N A L    B E S T" if t.record else "C R O S S I N G    C O M P L E T E",c-Vector2(0,177),15,GOLD,.5)
		text(PLACE,"%.2f s"%t.elapsed,c-Vector2(0,98),66,CREAM,.5)
		if t.previous>0.:
			var margin=t.elapsed-t.previous
			if margin==0.: best="Matched your best"
			else: best="%.2f s %s"%[absf(margin),"faster" if margin<0. else "off your best"]
		text(BODY,title+"      ·      "+best,c-Vector2(0,60),18,CREAM,.5)
		for j in 3:
			var p=c+Vector2(158*(j-1),0)
			var earned=[true,t.elapsed<=b.PAR[i],t.gems==5][j]
			draw_arc(p,24.,0.,TAU,48,GOLD if earned else Color("737594"),1.4,true)
			if earned: star(p,18)
			elif medals&(1<<j): star(p,8)
			text(BODY,["Finish","Par   %d s"%b.PAR[i],"%d / 5 stars"%t.gems][j],p+Vector2.DOWN*57,17,GOLD if earned else CREAM,.5)
		var message="Time includes %d s for falls"%(2*t.falls) if t.falls else "No falls"
		if t.reward!="": message=t.reward+"     ·     C   Change wings"
		elif b.unlocked()<3: message+="     ·     %d / %d medals for %s wings"%[b.total(),(b.unlocked()+1)*3,b.SILKS[b.unlocked()+1]]
		else: message+="     ·     C   Change wings"
		if not b.saved: message="Could not save this run to disk"
		text(BODY,message,c+Vector2.DOWN*105,16,CREAM,.5)
		draw_line(c+Vector2(-249,134),c+Vector2(249,134),Color("cbbb8582"))
		button("restart","R   Retry",c+Vector2(-176,180),136,45)
		button("next","Enter   Next course",c+Vector2(0,180),198,45)
		button("town","J   Trail",c+Vector2(176,180),136,45)
		victory(game.town,c)
		return
	box(Rect2(36,31,255,86),Color("0e1535cd"),19)
	text(BODY,"S K Y    T R I A L     0%d"%(i+1),Vector2(55,61),13,GOLD)
	text(PLACE,title,Vector2(54,99),31)
	box(Rect2(size.x-267,31,232,86),Color("0e1535cd"),19)
	text(BODY,"%05.2f"%t.elapsed,Vector2(size.x-248,73),32)
	text(BODY,best,Vector2(size.x-245,99),16,GOLD)
	star(Vector2(size.x-129,75),14.)
	text(BODY,"%d / 5"%t.gems,Vector2(size.x-103,82),19)
	if t.charged:
		box(Rect2(size.x-267,125,232,44),Color("0e1535cd"),13)
		text(BODY,"Shift    Air dash ready",Vector2(size.x-151,154),17,GOLD,.5)
	if t.notice!="" and t.age-t.since<1.38:
		var width=BODY.get_string_size(t.notice,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+44.
		var alpha=1.-smoothstep(.97,1.38,t.age-t.since)
		box(Rect2(c.x-width*.5,49,width,46),Color("101c39",alpha*.87),22,Color("ffce66",alpha*.45))
		text(BODY,t.notice,Vector2(c.x,78),18,Color(GOLD,alpha),.5,false)
	draw_texture_rect(fade,Rect2(Vector2.ZERO,size),false,Color(Color.WHITE,.88))
	var y=size.y-44
	if not t.running:
		var hint=["Reach the sun gate. Take the detours for five stars.","The blue islands drift. Aim ahead of them.","Pink ice breaks underfoot. Keep moving."][i]
		if b.record[i]>0.: hint="Race your blue ghost    ·    Beat %d s    ·    Collect five stars"%b.PAR[i]
		text(PLACE,hint,Vector2(c.x,y-76),34,CREAM,.5)
		for j in 3:
			var p=Vector2(c.x+34*(j-1),y-44)
			if medals&(1<<j): star(p,11.)
			else: draw_circle(p,5.,Color("d0cbcf"),false,1.3,true)
	elif t.floor_idx>=0 and t.islands[t.floor_idx].kind.begins_with("ice"):
		var left=maxf(0.,1.-(t.elapsed-t.islands[t.floor_idx].broken)/1.46)
		draw_line(Vector2(c.x-75,y-47),Vector2(c.x+75,y-47),Color("201831"),7.)
		draw_line(Vector2(c.x-75,y-47),Vector2(c.x-75+150*left,y-47),Color("ff8097"),5.)
	text(BODY,"1   2   3    Courses" + ("     C   Wings" if b.unlocked()>0 else ""),Vector2(49,y),17,GOLD)
	text(BODY,"WASD   Move        Space   Jump        Hold Space   Glide",Vector2(c.x,y),19,CREAM,.5)
	game_buttons(y)

func town_board(t,c):
	draw_rect(Rect2(Vector2.ZERO,size),Color("090d20a6"))
	if t.walks_page:
		woods_board(t,c)
		return
	if not t.cabin_page:
		quest_board(t,c)
		return
	box(Rect2(c-Vector2(363,298),Vector2(726,596)),Color("111632f5"),28,Color("d4b68a92"))
	button("close","Esc    Back",c+Vector2(245,233),140,44)
	if t.cabin_page:
		text(BODY,"S E V E N    P O R C H    L I G H T S",c-Vector2(0,248),15,GOLD,.5)
		text(PLACE,"Mountain cabins",c-Vector2(0,180),54,CREAM,.5)
		text(BODY,"Walk up to each front door to light its lantern.",c-Vector2(0,139),17,CREAM,.5)
		for j in t.Sites.HUTS.size():
			var hut=t.Sites.HUTS[j]
			var p=c+Vector2(-283,-95+45*j)
			if t.visited.has(hut[0]):
				star(p,12.)
				text(PLACE,hut[0],p+Vector2(32,9),28,GOLD)
			else:
				draw_circle(p,6.,Color("b1b8c5"),false,1.2,true)
				text(BODY,hut[1],p+Vector2(32,6),17,CREAM)
		button("cabins","Tab    Trails",c+Vector2(-212,233),186,44)
		return
var map_routes=[]
var snow_map

func prepare_map():
	# Sample the playable terrain once. The guide and map share the same trail grid.
	if snow_map: return
	var img=Image.create(240,336,false,Image.FORMAT_RGB8)
	var last=PackedFloat32Array()
	last.resize(240)
	for y in 336:
		var d=151.-y*.5
		var prev=0.
		for x in 240:
			var u=x*.5-60.
			var h=Route.ground(u,d,Route.band(d))
			var tint=Color("254967").lerp(Color("879abc"),smoothstep(-2.,47.,h))
			var shade=clampf((h-prev)*.34+(h-last[x])*.21,-.19,.25)
			if floori(h*.5)!=floori(prev*.5) or floori(h*.5)!=floori(last[x]*.5): shade-=.087
			last[x]=h
			prev=h
			if Route.lake(u,d)<1.: tint=Color("2d9dad")
			var edge=maxf(smoothstep(42.,60.,absf(u)),smoothstep(68.,84.,absf(d-67.)))
			img.set_pixel(x,y,tint.lightened(shade).lerp(Color("122441"),edge))
	snow_map=ImageTexture.create_from_image(img)
	var grid=game.trails
	var points=game.town.Sites.STOPS.duplicate()
	for p in grid.woods.GOALS: points.append(Vector3(p.x,0,-p.y))
	for dest in points:
		var path=grid.grid.get_point_path(grid.nearest(Vector2(0,-9.6)),grid.nearest(Vector2(dest.x,-dest.z)))
		var line=PackedVector2Array()
		for q in path: line.append(Vector2(q.x,-q.y)*3.5)
		map_routes.append(line)

func terrain_map(t,o,wins):
	prepare_map()
	var bounds=Rect2(o+Vector2(-210,-528.5),Vector2(420,588))
	box(bounds.grow(2),Color("0c1629"),3,Color("d4b68a92"))
	draw_texture_rect(snow_map,bounds,false)
	var north=bounds.position+Vector2(369,47)
	draw_circle(north,19,Color("e3cb8b90"),false,1.,true)
	star(north,15.)
	text(BODY,"N",north+Vector2(0,-24),13,GOLD,.5)
	for j in 59:
		var p=o+Vector2((sin(91.*j)*52.),-65.+66.*cos(j*61.))*3.5
		if absf(p.x-o.x)<86. or (p.x<o.x and p.y>o.y-154.): continue
		var r=6.+3.*sin(j*3.)
		draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r*2.,p+Vector2(-r,0),p+Vector2(r,0)]),Color("12263f9f"))
		draw_line(p+Vector2.UP*r*2.,p+Vector2(r*.65,-.7*r),Color("e8ffff6f"),1.4,true)
	var count=4 if t.walks_page else 3
	for j in count:
		var line=PackedVector2Array()
		for pt in map_routes[j+3 if t.walks_page else j]: line.append(o+pt)
		if line.size()>1:
			draw_polyline(line,Color("0a163a93"),5.,true)
			draw_polyline(line,GOLD if not t.walks_page and j==t.thread.target else Color("c4ddee"),2.,true)
	for i in count:
		var point
		if t.walks_page:
			var dest=game.trails.woods.GOALS[i]
			point=Vector2(dest.x,-dest.y)
		else:
			var loc=t.Sites.STOPS[i]
			point=Vector2(loc.x,loc.z)
		var p=o+point*3.5
		var rect=Rect2(p-Vector2(20,20),Vector2(40,40))
		hits[("hike" if t.walks_page else "map")+str(i)]=rect
		var earned=not t.walks_page and wins[i]
		draw_circle(p,19.,GOLD if earned or rect.has_point(get_local_mouse_position()) else CREAM)
		draw_circle(p,17.,Color("101c36"))
		text(BODY,str(i+1),p+Vector2(0,7),19,GOLD,.5)
		if t.walks_page:
			text(PLACE,game.trails.woods.ROUTES[i],p+Vector2(29,8),22)
		else:
			var offset=[Vector2(0,-27),Vector2(-60,-27),Vector2(31,43)][i]
			text(PLACE,t.Sites.PLACES[i],p+offset,24,CREAM,.5)
		if earned: star(p+Vector2(15,-13),11.)
	var here=game.hiker.position
	var marker=o+Vector2(here.x,here.z)*3.5
	for j in count:
		var route=map_routes[j+3 if t.walks_page else j]
		if route.is_empty(): continue
		var flag=o+route[-1]
		if marker.distance_to(flag)<30.: marker=flag+Vector2.DOWN*32.
	var arrow=Vector2.UP.rotated(-game.yaw)
	draw_circle(marker,10.,Color("051c39"))
	draw_circle(marker,7.,Color("70fbea"))
	draw_colored_polygon(PackedVector2Array([marker+arrow*21.,marker+arrow.rotated(.57)*11.,marker+arrow.rotated(-.57)*11.]),Color("70fbea"))
	text(PLACE,"Moonrise",o+Vector2(-26,39),23,CREAM,1.)
	text(BODY,"You",o+Vector2(152,39),15,Color("70fbea"))
	draw_circle(o+Vector2(139,34),6.,Color("70fbea"))

func woods_board(t,c):
	var woods=game.trails.woods
	box(Rect2(c-Vector2(561,329),Vector2(1122,658)),Color("101a35fa"),26,Color("e9cf988d"))
	terrain_map(t,c+Vector2(-315,235),[])
	var left=c+Vector2(-67,0)
	text(BODY,"M O O N R I S E     /     W E S T E R N   T R A I L S",left+Vector2(0,-268),14,GOLD)
	text(PLACE,"Lantern walks",left+Vector2(-2,-206),57)
	text(BODY,"Pick a destination. Take over with WASD or stop with F.",left+Vector2(0,-166),18,CREAM)
	for i in 4:
		var row=left+Vector2(0,-95+89*i)
		box(Rect2(row-Vector2(0,39),Vector2(592,78)),Color("213553"),15,Color("bed6ff29"))
		text(PLACE,woods.ROUTES[i],row+Vector2(22,-3),27)
		text(BODY,woods.DESCRIPTIONS[i],row+Vector2(22,23),16,Color("d3def3"))
		button("hike"+str(i),str(i+1)+"   Walk",row+Vector2(522,0),106,44)
	button("walks","F    Quest map",left+Vector2(96,267),192,46)
	button("close","Esc    Back",left+Vector2(510,267),164,46)

func quest_board(t,c):
	var wins=t.stamps(game)
	var n=wins.count(true)
	box(Rect2(c-Vector2(561,329),Vector2(1122,658)),Color("101a35fa"),26,Color("e9cf988d"))
	terrain_map(t,c+Vector2(-315,235),wins)
	var left=c+Vector2(-67,0)
	text(BODY,"P I P ’ S    Q U E S T      /      M O O N R I S E",left+Vector2(0,-268),14,GOLD)
	for i in 3:
		var p=left+Vector2(502+i*33,-273)
		if wins[i]: star(p,15.)
		else: draw_circle(p,9.,Color("8296b4"),false,1.35,true)
	text(PLACE,"Christmas saved" if n==3 else "Save Christmas",left+Vector2(-2,-206),57)
	var intro="Pip needs three stars for the tree. Win one from each game."
	if n==3:
		intro="The tree is lit. Press I to help Teo cross the pass."
		if game.story.restored: intro="Press I to see your winter journal." if game.story.letter_read else "Pip has a letter for you under the tree."
	text(BODY,intro,left+Vector2(0,-166),18,CREAM)
	var records=["%d / 9 medals"%game.trial.book.total(),"%d / 25 first try"%t.best_hits if t.best_hits else "%d / 7 notes"%t.rounds,"%.2f s"%t.fastest if t.fastest else "22 seconds"]
	for i in 3:
		var row=left+Vector2(0,-89+100*i)
		box(Rect2(row-Vector2(0,44),Vector2(592,89)),Color("213553" if not wins[i] else "254549"),15,Color("bed6ff29"))
		var mark=row+Vector2(30,0)
		if wins[i]: star(mark,15.)
		else: text(BODY,str(i+1),mark+Vector2(0,6),20,GOLD,.5)
		text(PLACE,t.NAMES[i],row+Vector2(59,-5),29)
		text(BODY,records[i],row+Vector2(352,-7),15,GOLD,1.)
		text(BODY,["Finish any sky course","Repeat the seven-note tune","Catch all seven lanterns"][i],row+Vector2(60,24),17,Color("d3def3"))
		if t.near(game)==i:
			button("play","E    Play",row+Vector2(473,0),193,46,true)
		else:
			var pinned=i==t.thread.target
			if t.found[i] and not pinned:
				button("visit"+str(i),"Play",row+Vector2(414,0),74,44)
			else:
				button("pin_off" if pinned else "pin"+str(i),"Clear" if pinned else "Pin",row+Vector2(414,0),74,44)
			button("stop"+str(i),str(i+1)+"   Guide",row+Vector2(518,0),111,44,not wins[i])
	text(BODY,"Click a map number to pin. Play revisits a game instantly." if true in t.found else "Pin for lights in the snow. Guide walks you to the last bend.",left+Vector2(0,192),17,Color("bdcfe6"))
	button("walks","F   Walks",left+Vector2(59,262),118,48)
	button("cabins","Tab   Cabins",left+Vector2(197,262),141,48)
	button("home","Home   Celebrate" if n==3 else "Home   Village",left+Vector2(372,262),192,48,n==3)
	button("close","Esc    Back",left+Vector2(535,262),112,48)

func controls(t,c):
	draw_rect(Rect2(Vector2.ZERO,size),Color("091126aa"))
	box(Rect2(c-Vector2(472,310),Vector2(944,620)),Color("101a35fa"),25,Color("e9cf988d"))
	text(BODY,"M O O N R I S E     /     F I E L D   G U I D E",c-Vector2(0,261),14,GOLD,.5)
	text(PLACE,"Controls",c-Vector2(0,192),55,CREAM,.5)
	var main=[["W A S D","Walk"],["Shift / Ctrl","Run / slow walk"],["E","Talk, play, follow or rest"],["J / I","Quest map / winter story"],["F","Start or stop lantern walk"],["Hold Space","Follow moth and climb"],["Q / T","Ice activity / talk"]]
	var title="On the mountain"
	if game.before_help=="letter":
		title="Christmas letter"
		main=[["Space","Replay your winning tune"],["M","Toggle sound"],["Esc / Enter","Put the letter away"],["I","Winter journal"]]
	elif game.phase=="ice":
		title="Glassfall"
		main=[["A / D or click","Choose a target"],["Gold","Bonus points"],["Mint","Wider timing window"],["Lit target","Save 13 stamina"],["Wait","Recover faster on shelves"],["R","Retry"],["J","Return to the lodge"]]
	elif game.phase=="skate":
		title="Mirrorwater"
		main=[["WASD / arrows","Skate"],["Shift / Ctrl","Push / brake"],["Space","Start or stop a lap"],["T","Talk to nearby skaters"],["R","Retry"],["J","Return to the pier"]]
	elif t.mode>=0 or game.phase=="trial":
		main=[["R","Retry"],["J","Back to trail"]]
		if t.mode==t.BELLS:
			title="Echo Bells"
			main.append_array([["1 – 4 / click","Ring a bell"],["Space","Replay the melody"],["Gold ring","Correct a missed note"],["Score","First tries out of 25"]])
		elif t.mode==t.RUSH:
			title="Lantern Rush"
			main.append_array([["WASD / arrows","Move"],["Shift","Sprint"],["G","Show or hide pace light"],["Blue star","Bo, then your best run"]])
		else:
			title="Sky Trials"
			main.append_array([["W A S D","Steer on land or in air"],["Space","Jump, hold to glide"],["Shift","Dash after a star"],["1 / 2 / 3","Switch course"],["Enter","Next course after finish"]])
	var more=[["Tab","Free or capture cursor"],["Mouse / arrows","Look around"],["V / scroll","View / zoom"],["P / H","Photo mode / hide text"],["N / M","Music / sound"],["F11","Fullscreen"],["Esc","Pause"]]
	if title!="On the mountain": more=[["F1","Controls"],["P / H","Photo mode / hide text"],["N / M","Music / sound"],["F11","Fullscreen"],["Esc","Pause"],["J","Return to the trail"]]
	var second="Camera & settings"
	if game.before_help=="letter":
		second="Back on the trail"
		more=[["I then 3","Read the letter again"],["Home","Celebrate with Pip"],["J","Replay village games"],["F","Follow the lanterns"],["P","Take a photograph"]]
	for k in 2:
		var col=c+Vector2(-421+447*k,-126)
		text(PLACE,[title,second][k],col,31)
		var entries=[main,more][k]
		for i in entries.size():
			var p=col+Vector2(0,45+i*45)
			text(BODY,entries[i][0],p,17,GOLD)
			text(BODY,entries[i][1],p+Vector2(151,0),17)
	button("help","F1    Back",c+Vector2.DOWN*252,224,47,true)

func game_buttons(y):
	button("help","F1   Help",Vector2(size.x-348,y-6),116,43)
	button("restart","R   Retry",Vector2(size.x-220,y-6),123,43)
	button("town","J   Trail",Vector2(size.x-94,y-6),112,43)

func song(t,c,y):
	var status="Listen"
	var hint="Watch Nell and remember the numbers"
	if t.state=="listen":
		if t.rehearsal: status="Slow practice"
		if t.elapsed-t.round_at<.74: status="One more note"
	if t.state in ["answer","miss"]:
		status="Your turn"
		hint="1 – 4    Ring the bells in order"
		if t.state=="miss":
			status="Try bell %d"%(t.melody[t.rung]+1)
			hint="Ring the gold circle to continue"
		button("replay","Space    Slow replay" if t.state=="miss" else "Space    Hear again",Vector2(158,y-6),226,43,t.state=="miss")
	if t.state=="win":
		status="Perfect melody" if t.first_hits==t.SONG_LENGTH else "Song complete"
		hint="%d / %d right on the first try"%[t.first_hits,t.SONG_LENGTH]
		if t.new_record: hint+="    ·    New best"
	for i in 4:
		# Include the painted number in the hit area. Keep each column
		# stable even when the bell swings into its neighbour's space.
		var chime=t.square.chimes[i]
		var marker=game.camera.unproject_position(chime.global_position+Vector3(0,-2.59,.42))
		var roof=game.camera.unproject_position(chime.global_position)
		var half_width=absf(game.camera.unproject_position(chime.global_position+Vector3(.56,-2.59,.42)).x-marker.x)
		var rect=Rect2(marker.x-half_width,roof.y,half_width*2.,marker.y+26.-roof.y)
		hits["bell"+str(i)]=rect
		var point=game.camera.unproject_position(chime.to_global(Vector3(0,-1.,.47)))
		var focus=t.state=="miss" and t.melody[t.rung]==i
		var hover=t.state=="answer" and rect.has_point(get_local_mouse_position())
		if focus or hover:
			var hue=GOLD if focus else CREAM
			draw_circle(marker,27.,hue,false,3.,true)
			if focus:
				draw_circle(point,49.,Color("33224baf"),false,5.,true)
				star(marker+Vector2.UP*39.,10.)
			draw_circle(point,43.+2.*sin(t.elapsed*6.),hue,false,3.,true)
		var age=t.elapsed-t.lit[i]
		if age<.4 and t.state!="miss":
			draw_circle(point,23.+78.*age,Color(t.square.COLORS[i],1.-age/.4),false,3.,true)
	box(Rect2(c.x-172,y-148,344,52),Color("0e1535e6"),24)
	for j in t.melody.size():
		var p=Vector2(c.x+(j-(t.melody.size()-1)*.5)*45.,y-122.)
		var correction=j==t.rung and t.state=="miss"
		if correction: draw_circle(p,21.,GOLD,false,2.,true)
		if j<t.rung or correction:
			draw_circle(p,17.,t.square.COLORS[t.melody[j]])
			text(BODY,str(t.melody[j]+1),p+Vector2(0,6),19,NIGHT,.5,false)
		else:
			draw_circle(p,8.,Color("747ca0"))
			if j==t.rung and t.state=="answer": draw_circle(p,16.,GOLD,false,1.8,true)
	var sub="Best    %d notes"%t.rounds if t.rounds else "Play to seven"
	if t.best_hits>0: sub="Best    %d / %d"%[t.best_hits,t.SONG_LENGTH]
	return [status,hint,"%d notes"%t.melody.size(),sub]

func pace_light(t):
	var pace=t.pace
	var duration=pace.times[-1]
	if not pace.enabled or t.timer>duration+.48: return
	for i in range(8,-1,-1):
		var when=t.timer-i*.056
		if when<0. or when>duration: continue
		var point=game.camera.unproject_position(t.Sites.MEADOW+pace.at(when))
		if i>0:
			draw_circle(point,5.-i*.39,Color("2368a9",.95-i*.093))
		else:
			draw_circle(point,17.,Color("0d609353"))
			draw_circle(point,12.,Color("144a87"))
			var spark=PackedVector2Array()
			for k in 8: spark.append(point+Vector2.UP.rotated(k*PI/4.)*(15. if k%2==0 else 4.))
			draw_colored_polygon(spark,AQUA)

func lantern_trail(t):
	# Sketch the route just taken on the snow. Leave any missed lanterns
	# visible so the player can plan their next attempt.
	var pace=t.pace
	var trail=PackedVector2Array()
	var age=t.elapsed-t.stopped_at
	for sample in pace.trace:
		var pos=t.Sites.MEADOW+Vector3(sample.x,.09,sample.y)
		var point=game.camera.unproject_position(pos)
		if trail.is_empty() or point.distance_squared_to(trail[-1])>16.: trail.append(point)
	if trail.size()>1:
		draw_polyline(trail,Color("28204ea8"),6.,true)
		draw_polyline(trail,Color("ffd76a"),2.6,true)
	for j in pace.pickups.size():
		var lamp=t.orbs[pace.pickups[j]]
		var p=game.camera.unproject_position(lamp.position)
		var light=smoothstep(.082*j,.082*j+.29,age)
		draw_circle(p,19.,Color("332348de"))
		draw_circle(p,17.,GOLD,false,1.8,true)
		text(BODY,str(j+1),p+Vector2(0,6),18,CREAM,.5,false)
		if light>0.: star(p+Vector2(16,-14),light*(9.+1.8*sin(age*4.+j)))

func rush(t,c,y):
	var done=t.state in ["miss","win"]
	var pace=t.pace
	var label="Your best" if pace.personal else "Bo"
	var status="Collect all seven" if t.state=="ready" else "%d / 7 lanterns"%t.collected
	var hint="WASD    Move       Shift    Sprint"
	var top="%.2f s"%t.timer
	var sub="Best    %.2f s"%t.fastest if t.fastest else "22 second limit"
	# A fading ring marks each pickup in place, even on quick doubles.
	for i in range(t.collected-1,-1,-1):
		var age=t.timer-pace.caught[i]
		if age>.56 or done: break
		var p=game.camera.unproject_position(t.orbs[pace.pickups[i]].position)
		draw_circle(p,19.+61.*age,Color("ffb42c",1.-age/.56),false,3.,true)
		star(p-Vector2(0,51.*age),13.*(1.-age/.56))
	if not done:
		stamina(Vector2(36,128),game.story)
		var player=game.camera.unproject_position(game.hiker.position+Vector3.UP*1.1)
		draw_circle(player,24.,Color("142b60bb"),false,5.,true)
		draw_circle(player,24.,CREAM,false,2.,true)
		if t.state=="ready":
			text(BODY,"YOU",player+Vector2.UP*37.,15,CREAM,.5)
			if pace.enabled: hint="WASD    Move     Shift    Sprint     Blue star    "+label
		else:
			sub="%.1f s left"%(t.LIMIT-t.timer)
			if pace.enabled:
				pace_light(t)
				if t.collected>0:
					var delta=pace.caught[-1]-pace.times[t.collected-1]
					hint="Level with "+label.to_lower() if absf(delta)<.005 else "%.2f s %s %s"%[absf(delta),"ahead of" if delta<0. else "behind","your best" if pace.personal else "Bo"]
		var toggle="G    %s   %.2f s"%[label,pace.times[-1]] if pace.enabled else "G    Show pace light"
		button("pace",toggle,Vector2(size.x-153,150),230,43)
	if done: lantern_trail(t)
	if t.state=="win":
		status="All lanterns lit!"
		if pace.previous<=0.: hint="R    Race your own light"
		elif t.new_record: hint="New best    ·    %.2f s faster"%(pace.previous-t.timer)
		elif t.timer==pace.previous: hint="Matched your best    ·    R    Run again"
		else: hint="%.2f s off your best    ·    R    Run again"%(t.timer-pace.previous)
	elif t.state=="miss":
		status="Time’s up"
		hint="%d / 7 caught    ·    R   Try again"%t.collected
	return [status,hint,top,sub]

func challenge(t,c):
	draw_texture_rect(fade,Rect2(Vector2.ZERO,size),false)
	var y=size.y-47
	var copy=song(t,c,y) if t.mode==t.BELLS else rush(t,c,y)
	box(Rect2(36,31,280,86),Color("0e1535cd"),19)
	text(BODY,t.Sites.PLACES[t.mode].to_upper(),Vector2(55,61),13,GOLD)
	text(PLACE,t.NAMES[t.mode],Vector2(54,99),32)
	box(Rect2(size.x-269,31,233,86),Color("0e1535cd"),19)
	text(BODY,copy[2],Vector2(size.x-151,73),31,CREAM,.5)
	text(BODY,copy[3],Vector2(size.x-151,99),16,GOLD,.5)
	text(PLACE,copy[0],Vector2(c.x,y-46),43,CREAM,.5)
	if t.state=="win": victory(t,c)
	text(BODY,copy[1] if t.saved else "Could not save your score to disk",Vector2(c.x,y),18,GOLD,.5)
	game_buttons(y)
