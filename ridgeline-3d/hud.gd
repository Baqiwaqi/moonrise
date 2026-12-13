extends Control
const Route=preload("res://route.gd")
const PLACE=preload("res://fonts/place.ttf")
const BODY=preload("res://fonts/body.ttf")
const BRAND=preload("res://fonts/brand.ttf")
const GOLD=Color("ffce66")
const CREAM=Color("fffbed")
const NIGHT=Color("12252d")
var game
var hits={}
var place=""
var place_since=0.
var ink=1.
var fade=GradientTexture2D.new()

func _ready():
	chart_texture=relief()
	var gradient=Gradient.new()
	gradient.offsets=PackedFloat32Array([0,.2,.65,.85,1.])
	gradient.colors=PackedColorArray([Color("0a192684"),Color("0a192600"),Color("0a192600"),Color("0a192644"),Color("091622c9")])
	fade.gradient=gradient
	fade.fill_from=Vector2.ZERO
	fade.fill_to=Vector2.DOWN

func hit(point):
	for id in hits:
		if hits[id].has_point(point): return id
	return ""

func text(f,t,p,px,col=CREAM,align=0,shadow=true):
	p.x-=f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*align
	if shadow: draw_string_outline(f,p+Vector2(0,1.6),t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color("071120",.31*ink))
	draw_string(f,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(col,col.a*ink))

func box(rect,fill,r=17,outline=Color("fffcee52")):
	var style=StyleBoxFlat.new()
	style.bg_color=fill
	style.set_corner_radius_all(r)
	style.set_border_width_all(1)
	style.border_color=outline
	draw_style_box(style,rect)

func button(id,t,center,w=230,h=52,primary=false):
	var rect=Rect2(center-Vector2(w,h)*.5,Vector2(w,h))
	hits[id]=rect
	var over=rect.has_point(get_local_mouse_position())
	var bg=Color("152732cc") if not over else Color("315059fa")
	if primary: bg=GOLD if not over else Color("ffe7a7")
	if over:
		var bump=2 if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) else -2
		rect.position.y+=bump
		center.y+=bump
	box(rect,bg,12 if game.panel!="" else 26)
	text(BODY,t,center+Vector2(0,6),17,NIGHT if primary else CREAM,.5,false)

func sunburst(p):
	draw_circle(p,6.5,GOLD)
	for i in 20:
		var ray=Vector2.UP.rotated(TAU*i/20.)
		draw_line(p+ray*9.,p+ray*(14 if i%2 else 18),GOLD,1.3,true)

func keycap(x,y,label,caption):
	var width=maxf(33.,BODY.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+18.)
	box(Rect2(x,y-16,width,32),Color("0c1e2a8c"),6,Color("fff6ccae"))
	text(BODY,label,Vector2(x+width*.5,y+5),15,CREAM,.5)
	text(BODY,caption,Vector2(x+width+9,y+6),17)
	return width+BODY.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+34.

func place_name(title,stage,sub,opening):
	var y=size.y-58
	if opening:
		sunburst(Vector2(76,y-85))
		draw_line(Vector2(103,y-85),Vector2(151,y-85),GOLD,1.3,true)
		text(BODY,stage,Vector2(164,y-80),15,GOLD)
		text(PLACE,title,Vector2(54,y),78)
	else:
		text(BODY,stage,Vector2(56,y-70),15,GOLD)
		text(PLACE,title,Vector2(53,y-17),50)
		if sub!="": text(BODY,sub,Vector2(56,y+14),16)

func header():
	var w=size.x
	for k in range(-50,51):
		var x=w/2.+(k+wrapf(game.view_yaw,-PI,PI)*40./TAU)*21.
		if abs(x-w/2.)>196: continue
		var alpha=1.-smoothstep(122.,196.,abs(x-w/2.))
		if k%5==0:
			var dir=["N","NE","E","SE","S","SW","W","NW"][posmod(k/5,8)]
			text(BODY,dir,Vector2(x,46),14,Color(CREAM,alpha),.5)
		draw_line(Vector2(x,56),Vector2(x,67 if k%5==0 else 62),Color(CREAM,alpha),1.4)
	draw_colored_polygon(PackedVector2Array([Vector2(w/2.-6,81),Vector2(w/2.,72),Vector2(w/2.+6,81)]),GOLD)
	var p=Vector2(w-76,58)
	button("pause","",p,49,49)
	for s in [-1,1]:
		draw_line(p+Vector2(s*4,-8),p+Vector2(s*4,8),CREAM,4)
	p.x-=64.
	button("audio","",p,49,49)
	draw_colored_polygon(PackedVector2Array([p+Vector2(-11,-3),p+Vector2(-7,-3),p+Vector2(0,-9),p+Vector2(0,9),p+Vector2(-7,3),p+Vector2(-11,3)]),CREAM)
	if game.sounds.muted:
		draw_line(p+Vector2(4,-4),p+Vector2(11,4),CREAM,2)
		draw_line(p+Vector2(4,4),p+Vector2(11,-4),CREAM,2)
	else:
		for r in [6,10]: draw_arc(p,r,-.84,.84,12,CREAM,2,true)

const PAPER=Color("f7eac8")
const VERMILION=Color("b24323")
const SPRUCE=Color("214d45")
const SEA=Color("23778a")
var chart_texture

func chart_point(x,d):
	return size*.5+Vector2(x,67.-d)*3.35+Vector2(0,18)

func relief():
	# Sample the same height field as the boots. Thin contours are one metre apart.
	var img=Image.create(240,336,false,Image.FORMAT_RGB8)
	var last=PackedFloat32Array()
	last.resize(240)
	for row in 336:
		var d=151.-row*.5
		var prev=0.
		for col in 240:
			var x=col*.5-60.
			var h=Route.ground(x,d,Route.band(d))
			var c=Color("82b59c").lerp(Color("dcb179"),smoothstep(0.,39.,h))
			var light=clampf((h-prev)*.34+(h-last[col])*.2,-.18,.18)
			if floori(h)!=floori(prev) or floori(h)!=floori(last[col]): light-=.092
			last[col]=h
			prev=h
			c=c.lightened(light)
			if Route.lake(x,d)<1.: c=Color("53acba")
			var margin=maxf(smoothstep(42.,60.,absf(x)),smoothstep(67.,84.,absf(d-67.)))
			img.set_pixel(col,row,c.lerp(PAPER,margin))
	return ImageTexture.create_from_image(img)

func location(x,d,label,done,left=false):
	var p=chart_point(x,d)
	var side=-1 if left else 1
	var end=Vector2(size.x*.5+side*196.,p.y)
	draw_line(p,end,Color(SPRUCE,.69),1.25,true)
	draw_circle(p,7,NIGHT)
	draw_circle(p,4,GOLD if done else PAPER)
	if done:
		draw_circle(end,9,SPRUCE)
		draw_polyline(PackedVector2Array([end+Vector2(-4,0),end+Vector2(-1,3),end+Vector2(4,-3)]),PAPER,2,true)
	text(BODY,label,end+Vector2(side*16.,6),17,NIGHT,1 if left else 0,false)

func chart():
	var mid=size*.5
	draw_rect(Rect2(Vector2.ZERO,size),Color("05152386"))
	var sheet=Rect2(mid-Vector2(428,364),Vector2(856,728))
	box(sheet,PAPER,5)
	draw_rect(sheet.grow(-12),Color("936637"),false,1.3,true)
	draw_rect(sheet.grow(-16),Color("936637"),false,.6,true)
	draw_texture_rect(chart_texture,Rect2(chart_point(-60,151),Vector2(120,168)*3.35),false)
	text(PLACE,"Valle Aurea",mid+Vector2(-381,-270),52,SPRUCE,0,false)
	text(BODY,"D O L O M I T I    /    I T A L I A",mid+Vector2(-378,-240),14,VERMILION,0,false)
	button("map","×",mid+Vector2(366,-302),42,42)
	var north=mid+Vector2(0,-293)
	draw_arc(north,16,0,TAU,48,SPRUCE,1.,true)
	for k in 4:
		var v=Vector2.UP.rotated(k*PI/2.)
		draw_colored_polygon(PackedVector2Array([north+v*23.,north+v.orthogonal()*4.,north-v.orthogonal()*4.]),VERMILION if k==0 else SPRUCE)
	text(BODY,"N",north+Vector2(0,-28),14,SPRUCE,.5,false)
	for path in [Route.WEST,Route.EAST,Route.PATH]:
		var points=PackedVector2Array()
		for d in range(maxi(0,path[0].x),134): points.append(chart_point(Route.path_x(path,d),d))
		draw_polyline(points,PAPER,5.,true)
		draw_polyline(points,VERMILION if path==Route.PATH else SPRUCE,2.7,true)
	for j in 3:
		var d=Route.WALLS[j]
		var x=Route.center(d)
		for n in range(-5,6):
			var q=chart_point(x+n*1.78,d)
			draw_line(q,q+Vector2(-3,6+3*cos(n)),NIGHT,1.6,true)
		draw_line(chart_point(x-10.,d),chart_point(x+10.,d),NIGHT,3.,true)
		location(x,d,"%s    %d°"%[Route.CRAGS[j],Route.angle(j,Route.HEIGHTS[j])],game.completed[j])
	for i in 2:
		var d=Route.RIDGES[i].x+5.
		location(Route.center(d),d,Route.NAMES[i],game.visited_ridges[i],i==1)
	location(Route.path_x(Route.EAST,81.),81.,"Prato Alto",game.meadow_seen)
	location(game.Scenery.TIP,Route.LAKE.y,"Lago Aureo",game.pier_seen,true)
	location(Route.HUT.x,Route.HUT.y,"Larch Refuge",game.discovered,true)
	location(Route.PEAK.x,Route.PEAK.y,"Sunspire summit",game.summited,true)
	location(0,0,"Trailhead",false)
	var pos=game.hiker.position
	var p=chart_point(pos.x,-pos.z)
	draw_circle(p,11,NIGHT)
	draw_circle(p,8,CREAM)
	draw_circle(p,5,SEA)
	var front=Vector2.UP.rotated(-game.yaw)
	draw_colored_polygon(PackedVector2Array([p+front*23,p+front.rotated(.57)*10,p+front.rotated(-.57)*10]),NIGHT)
	for j in 2:
		var pt=mid+Vector2(-376+j*146,312)
		draw_line(pt,pt+Vector2(28,0),VERMILION if j==0 else SPRUCE,3,true)
		text(BODY,"Main trail" if j==0 else "Scenic hike",pt+Vector2(37,6),16,NIGHT,0,false)
	var totals="F    Follow green     ·     Hold E    Follow red"
	text(BODY,totals,mid+Vector2(374,318),17,SPRUCE,1,false)

# The pale centre is the precision bonus. Keep all other stone unmarked
# except for the alternative at the current fork.
func dial():
	var j=game.journal
	var x=size.x*.5
	var y=size.y-64.
	var ready=game.next==game.level
	var choice=game.fork_available()
	var fork=game.level+1
	if ready:
		var pt=game.camera.unproject_position(game.hold_at(fork))
		var arc=game.gold()*TAU
		var fine=game.bullseye()*TAU
		var radius=47.
		draw_arc(pt,radius,0,TAU,92,Color("081322bb"),9,true)
		draw_arc(pt,radius,0,TAU,92,Color(CREAM,.83),1.6,true)
		draw_arc(pt,radius,arc.x-PI/2.,arc.y-PI/2.,52,GOLD,8,true)
		draw_arc(pt,radius,fine.x-PI/2.,fine.y-PI/2.,36,CREAM,11,true)
		var dot=pt+Vector2.UP.rotated(game.charge*TAU)*radius
		draw_circle(dot,8,NIGHT)
		draw_circle(dot,5.5,CREAM)
		draw_arc(pt,6.,0,TAU,26,CREAM,1.8,true)
		if choice:
			var p=game.landscape.holds[game.section][fork+4]
			if not game.outer(fork): p=Route.flake(p,fork,game.section)
			var other=game.camera.unproject_position(p)
			draw_arc(other,6.,0,TAU,26,NIGHT,4,true)
			draw_arc(other,6.,0,TAU,26,Color(CREAM,.86),1.6,true)
			if not game.reaching:
				var side="left" if fork%2==0 else "right"
				hits[("right" if side=="left" else "left") if game.outer(fork) else side]=Rect2(other-Vector2(12,12),Vector2(24,24))
	if choice and not game.reaching:
		for i in 2:
			var outer=fork%2==i
			var label=("A    " if i==0 else "D    ")+("Flake   +50" if outer else "Wide edge")
			button("left" if i==0 else "right",label,Vector2(x-91.+182.*i,y-60.),174,42,outer==game.outer(fork))
	var label="Hold Space    ·    Release in gold"
	if game.reaching: label="Release in gold    ·    Ivory   +50"
	elif game.level<j.moves.size(): label="Recover your grip    ·    Hold Space"
	button("primary",label,Vector2(x,y),355,52)
	var pos=Vector2(size.x-56,y-22.)
	text(PLACE,"%d pts"%j.points,pos,39,CREAM,1.)
	var stats="Best  %d"%j.best[game.section] if j.best[game.section]>0 else "First ascent"
	if j.streak>=2: stats="%d in a row"%j.streak
	if game.level>0 and j.misses==0 and j.precise==game.level: stats="%d precise"%j.precise
	text(BODY,stats,pos+Vector2(0,30),16,GOLD,1.)
	var age=game.clock-game.grip_time
	if age<.87 and j.gained>0:
		ink=1.-smoothstep(.42,.87,age)
		var note="Precise   +%d"%j.gained if game.precision else "+%d"%j.gained
		text(BODY,note,pos-Vector2(0,54.+age*15.),20,GOLD,1.)
		ink=1.

func route_ink(origin,i):
	var j=game.journal
	var count=Route.STEPS[i]
	var prev=origin
	for n in range(1,count+1):
		var s=-1. if n%2==0 else 1.
		var played=not j.lines[i].is_empty()
		var mark=j.lines[i][n-1] if played else 0
		var point=origin+Vector2(s*(17. if mark<2 else 35.)+7.*sin(.88*n),-109.*n/count)
		if n in Route.FORKS[i]:
			var other=point+Vector2(s*(18. if mark<2 else -18.),0)
			draw_dashed_line(prev,other,Color(SPRUCE,.4),1.2,3.)
			draw_arc(other,3,0,TAU,14,Color(SPRUCE,.56),1.,true)
		draw_line(prev,point,SPRUCE if played else Color(SPRUCE,.41),2.,true)
		draw_circle(point,4.1,PAPER)
		draw_circle(point,3.1,VERMILION if mark%2==1 else SPRUCE if played else Color(SPRUCE,.4))
		prev=point

func journal_page():
	var j=game.journal
	var mid=size*.5
	var paper=Rect2(mid-Vector2(476,334),Vector2(952,668))
	var corner=paper.position
	draw_rect(Rect2(Vector2.ZERO,size),Color("04152592"))
	box(paper,PAPER,5)
	draw_rect(paper.grow(-12),Color("916c45"),false,1.2,true)
	text(BRAND,"VALLE AUREA     /     DOLOMITI",corner+Vector2(42,53),17,VERMILION,0,false)
	text(PLACE,"Climbing journal",corner+Vector2(39,110),53,SPRUCE,0,false)
	text(BODY,"PERSONAL BESTS",corner+Vector2(815,53),14,SPRUCE,1.,false)
	var max_score=game.Journal.maximum(0)+game.Journal.maximum(1)+game.Journal.maximum(2)
	text(PLACE,"%d / %d"%[j.total(j.best),max_score],corner+Vector2(815,103),39,NIGHT,1.,false)
	button("journal","×",corner+Vector2(887,67),42,42)
	draw_line(corner+Vector2(40,135),corner+Vector2(912,135),Color(SPRUCE,.6),1.,true)
	for i in 3:
		var wall=corner+Vector2(184+292*i,0)
		if i<2: draw_line(wall+Vector2(146,153),wall+Vector2(146,442),Color(SPRUCE,.34),1.,true)
		var label="0%d    /    %d°    ·    %d moves"%[i+1,Route.angle(i,Route.HEIGHTS[i]),Route.STEPS[i]]
		text(BODY,label,wall+Vector2(0,169),15,VERMILION,.5,false)
		text(PLACE,Route.CRAGS[i],wall+Vector2(0,207),33,NIGHT,.5,false)
		route_ink(wall+Vector2(-74.,348.),i)
		var at=wall+Vector2(43.,0.)
		text(PLACE,"%d pts"%j.best[i] if j.best[i] else "Unclimbed",at+Vector2(0,267),26,SPRUCE,.5,false)
		if j.best[i]>0:
			var count=0
			for mark in j.lines[i]: count+=mark%2
			text(BODY,"%d / %d precise"%[count,Route.STEPS[i]],at+Vector2(0,295),15,NIGHT,.5,false)
			if j.clean[i]:
				var stamp="MASTERED" if j.best[i]==game.Journal.maximum(i) else "CLEAN"
				draw_set_transform(at+Vector2(0,329),-.075)
				draw_rect(Rect2(-60,-15,120,30),VERMILION,false,1.6,true)
				text(BRAND,stamp,Vector2(0,5),16,VERMILION,.5,false)
				draw_set_transform(Vector2.ZERO)
			else: text(BODY,"Next goal · No slips",at+Vector2(0,330),14,NIGHT,.5,false)
			button("retry"+str(i),"%d    Climb again"%(i+1),wall+Vector2(0,402),216,46)
		else:
			text(BODY,"Top out to unlock",at+Vector2(0,297),15,NIGHT,.5,false)
			text(BODY,"quick retries",at+Vector2(0,318),15,NIGHT,.5,false)
			text(BODY,"%.1f m   ·   %d pts possible"%[Route.HEIGHTS[i],game.Journal.maximum(i)],wall+Vector2(0,409),16,SPRUCE,.5,false)
	draw_line(corner+Vector2(40,460),corner+Vector2(912,460),Color(SPRUCE,.5),1.,true)
	text(BODY,"100 per move     ·     +50 precise     ·     +50 outer flake     ·     +200 without a slip",corner+Vector2(476,495),18,SPRUCE,.5,false)
	text(BRAND,"PLACES VISITED",corner+Vector2(44,549),17,VERMILION,0,false)
	for k in 6:
		var loc=corner+Vector2(52+144*k,584)
		var seen=j.places&(1<<k)
		draw_circle(loc,8.,SPRUCE if seen else Color(SPRUCE,.19))
		if seen: draw_polyline(PackedVector2Array([loc+Vector2(-4,0),loc+Vector2(-1,3),loc+Vector2(4,-3)]),PAPER,1.8,true)
		text(BODY,game.Journal.PLACES[k],loc+Vector2(14,5),15,NIGHT,0,false)
	var bottom="Clean ascents earn backpack patches     ·     J    Close journal" if not j.save_error else "Could not save your journal to disk"
	text(BODY,bottom,corner+Vector2(476,634),15,SPRUCE,.5,false)

func overlay():
	if game.panel=="journal":
		journal_page()
		return
	if game.panel=="map":
		chart()
		return
	var mid=size*.5
	var paused=game.panel=="pause"
	var gear=game.panel=="gear"
	var available=game.entered()
	draw_rect(Rect2(Vector2.ZERO,size),Color("05152386"))
	box(Rect2(mid-Vector2(236,245),Vector2(472,490)),Color("11252bf9"),23)
	var p=mid-Vector2(196,187)
	text(BRAND,"RIDGELINE",p,23,GOLD)
	text(PLACE,("Backpack" if gear else "Paused" if paused else "On the summit"),p+Vector2(0,56),49)
	button("pause","×",mid+Vector2(184,-192),40,40)
	if gear:
		text(BODY,"Gear up for "+Route.CRAGS[game.section]+"." if available else "Reach the rock face to unpack.",p+Vector2(0,99),18)
		for i in 2:
			var label=["1     Climbing shoes","2     Chalk bag"][i]
			label+="      /      "+("Ready" if game.packed[i] else ("Equip" if available else "Packed"))
			button(["boot","chalk"][i],label,mid+Vector2(0,-25+i*68),392,56,game.packed[i])
		if game.packed[0] and game.packed[1] and available:
			text(BODY,"Hold Space and release in gold. Ivory earns +50.",mid+Vector2(0,97),16,CREAM,.5)
			text(BODY,"At a fork, A or D chooses your next edge.",mid+Vector2(0,124),16,GOLD,.5)
			button("start","Start climb    ·    Enter",mid+Vector2(0,174),392,56,true)
		else:
			text(BODY,"Select both items to climb." if available else "Tab opens the trail map.",mid+Vector2(0,149),17,CREAM,.5)
	elif paused:
		text(BODY,"RMB   Orbit     /     Wheel   Zoom     /     R   Recenter",mid+Vector2(0,-80),15,CREAM,.5)
		text(BODY,"H   Hide HUD    /    P   Save photo    /    M   Sound",mid+Vector2(0,-54),15,CREAM,.5)
		text(BODY,"F   Scenic hike    /    Tab   Map    /    B   Pack    /    F11   Fullscreen",mid+Vector2(0,-29),15,CREAM,.5)
		button("close","Resume",mid+Vector2(0,14),386,45,true)
		if game.phase=="climb":
			button("again","Restart wall",mid+Vector2(-99,66),188,47)
			button("leave","Back to base",mid+Vector2(99,66),188,47)
		elif game.phase=="trail":
			button("map","Trail map",mid+Vector2(-99,66),188,47)
			button("journal","J    Journal",mid+Vector2(99,66),188,47)
		button("restart","Return to trailhead",mid+Vector2(0,124),386,47)
		button("exit","Quit to desktop",mid+Vector2(0,182),386,47)
	else:
		var height=0.
		for i in 3:
			if game.completed[i]: height+=Route.HEIGHTS[i]
		text(BODY,"%d / 3 walls   ·   %d / 2 ridges   ·   %.1f m climbed"%[game.completed.count(true),game.visited_ridges.count(true),height],p+Vector2(0,108),18)
		text(BODY,"Climb time   %d:%02d       Slips   %d"%[int(game.duration)/60,int(game.duration)%60,game.slips],p+Vector2(0,152),19,GOLD)
		button("close","Enjoy the view",mid+Vector2(0,49),392,54,true)
		button("journal","J    Journal     ·     %d pts this outing"%game.journal.total(game.journal.outing),mid+Vector2(0,112),392,46)
		button("restart","Return to trailhead",mid+Vector2(0,175),392,54)

func _draw():
	hits.clear()
	if game.photo: return
	draw_texture_rect(fade,Rect2(Vector2.ZERO,size),false)
	if game.panel!="":
		overlay()
		return
	if game.clock-game.last_look<3. or game.dragging: header()
	var trail=game.phase=="trail"
	var climb=game.phase=="climb"
	var near=trail and game.entered()
	var ridge=game.ridge_id>=0
	var y=size.y-64
	var x=size.x*.5
	var mid=Vector2(x,y)
	var pos=game.hiker.position
	var stage="D O L O M I T I     ·     I T A L I A"
	var title=Route.WALKS[game.section]
	var sub=""
	if Route.lake(pos.x,-pos.z)<1.55: title="Lago Aureo"
	if game.at_meadow(): title="Prato Alto"
	if Vector2(pos.x,-pos.z).distance_to(Route.HUT)<8.: title="Larch Refuge"
	if game.band==3: title="Sunspire"
	if game.at_peak(): stage="S U M M I T"
	if game.on_pier(pos.x,-pos.z): stage="L A K E S I D E    P I E R"
	if near or not trail:
		title=Route.CRAGS[game.section]
		var angle=game.steepness() if climb else Route.angle(game.section,game.rise)
		stage="%d°    /    "%angle+("O V E R H A N G" if angle>90 else ("S L A B" if angle<90 else "V E R T I C A L"))
		sub="Move %d of %d" % [mini(game.level+1,game.last),game.last] if climb else "%.1f m   ·   Free solo" % game.rise
		if game.phase=="mantle": stage="W A L L   C L E A R"
	if ridge:
		title=Route.NAMES[game.ridge_id]
		stage="A L P I N E    T R A I L"
	var opening=game.trailed<7. and game.result_wall<0 and trail and not near and game.stroll.is_empty()
	var roaming=trail and not near and not game.at_peak()
	if title+stage!=place or opening:
		place=title+stage
		place_since=game.clock
	var opacity=1.-smoothstep(3.,4.6,game.clock-place_since) if roaming else 1.
	if opacity>.001:
		draw_set_transform(Vector2(0,8.*(1.-opacity)))
		ink=opacity
		place_name(title,stage,sub,opening)
		ink=1.
		draw_set_transform(Vector2.ZERO)
	if trail:
		var ready_gear=game.packed[0] and game.packed[1]
		if near:
			button("primary","E    Start climb" if ready_gear else "B    Open backpack",mid,246,54)
			if game.journal.best[game.section]>0:
				text(BODY,"Best   %d pts"%game.journal.best[game.section],mid-Vector2(0,41),17,GOLD,.5)
		elif game.at_peak() and game.stroll.is_empty():
			button("results","E    View outing",mid,224,54)
			text(BODY,"F    Walk down through the meadows",mid-Vector2(0,43),16,CREAM,.5)
		elif opening:
			var start=size.x-703.
			start+=keycap(start,y,"WASD","Walk")
			start+=keycap(start,y,"Shift","Run")
			start+=keycap(start,y,"RMB","Look")
			keycap(start,y,"F","High meadows" if -pos.z<4. and pos.x>.9 else "Scenic hike")
		elif game.guided and game.trailed<12.:
			text(BODY,"Release E to stop",mid+Vector2(0,7),16,CREAM,.5)
		elif game.stroll.is_empty() and game.moving<.15 and game.clock-place_since<5.:
			var hint="Hold E    Main trail" if game.on_trail() else "F    Scenic hike"
			text(BODY,hint,mid+Vector2(0,7),16,CREAM,.5)
		if game.result_wall>=0 and game.clock-game.result_time<7. and not near and game.timeout<=0.:
			var j=game.journal
			var record="New best" if j.improved else "Wall clear"
			if j.points==game.Journal.maximum(game.result_wall): record="Mastered"
			if j.misses==0 and record!="Mastered": record+="   ·   Clean"
			var p=Vector2(x,126.)
			box(Rect2(p-Vector2(224,26),Vector2(448,52)),Color("11252bef"),24)
			text(BODY,"%s   ·   %d pts     /     J   Journal"%[record,j.points],p+Vector2(0,6),18,GOLD,.5)
		var left=size.x-150.
		if not opening:
			hits["journal"]=Rect2(left-131,y-23,121,46)
			keycap(left-121,y,"J","Journal")
		elif game.journal.total(game.journal.best)>0:
			hits["journal"]=Rect2(left-18,y-72,136,46)
			keycap(left-9,y-50,"J","Journal")
		hits["map"]=Rect2(left-9,y-23,110,46)
		keycap(left,y,"Tab","Map")
	elif climb:
		dial()
	if game.timeout>0:
		box(Rect2(x-196,114,392,45),Color("0c1e2ae2"))
		text(BODY,game.message,Vector2(x,143),17,CREAM,.5)
