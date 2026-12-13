extends RefCounted

# A little woodcut of the pass, printed on the families' Christmas card.
const PAPER=Color("fff0d2")
const INK=Color("213553")
const RED=Color("aa343c")
const BRASS=Color("ab7642")

const INTERVAL=.48
var age=0.
var note=-1

func play(g):
	for voice in g.town.bell_voices: voice.stop()
	age=-.18
	note=-1

func advance(g,dt):
	age+=minf(dt,.24)
	if note<6 and age>=(note+1)*INTERVAL:
		note+=1
		if not g.sounds.muted: g.town.bell_voices[g.town.carol[note]].play()

func print_valley(h,origin):
	h.draw_set_transform(origin)
	h.draw_rect(Rect2(0,0,752,168),INK)
	for i in 53:
		h.draw_circle(Vector2(9+(i*137)%734,7+(i*23)%74),.7+.47*(i%3),PAPER)
	for point in [Vector2(35,47),Vector2(288,31),Vector2(436,52),Vector2(699,20)]:
		h.star(point,6.)
	h.draw_circle(Vector2(370,49),31.,h.GOLD,true,-1.,true)
	h.draw_circle(Vector2(380,39),29.,INK,true,-1.,true)
	# Cool blue ridges behind the lookout, a white edge of snow along the lake.
	h.draw_colored_polygon(PackedVector2Array([Vector2(0,62),Vector2(58,96),Vector2(165,32),
		Vector2(242,77),Vector2(268,65),Vector2(367,118),Vector2(470,79),Vector2(512,94),
		Vector2(626,30),Vector2(675,75),Vector2(729,51),Vector2(752,62),Vector2(752,168),Vector2(0,168)]),Color("51769a"))
	h.draw_colored_polygon(PackedVector2Array([Vector2(106,68),Vector2(165,32),Vector2(221,65),
		Vector2(174,49),Vector2(181,64),Vector2(158,51)]),PAPER)
	h.draw_colored_polygon(PackedVector2Array([Vector2(569,62),Vector2(626,30),Vector2(670,71),
		Vector2(626,46),Vector2(600,75),Vector2(607,51)]),PAPER)
	var bank=PackedVector2Array()
	for i in 48:
		var x=i*16.
		bank.append(Vector2(x,125.-18.*cos(x*.014)-12.*cos(x*.027)))
	var field=bank.duplicate()
	field.append_array(PackedVector2Array([Vector2(752,168),Vector2(0,168)]))
	h.draw_colored_polygon(field,Color("b8ced7"))
	h.draw_polyline(bank,PAPER,4.,true)
	# Each window lights on the corresponding note of the player's best song.
	var homes=[3,12,19,24,31,37,44]
	for j in homes.size():
		var i=homes[j]
		var p=bank[i]+Vector2(0,2)
		var lodge=i==12
		h.draw_set_transform(origin+p,0.,Vector2.ONE*(1.54 if lodge else .89))
		h.draw_rect(Rect2(-16,-19,32,20),RED if lodge else INK)
		h.draw_colored_polygon(PackedVector2Array([Vector2(-20,-17),Vector2(0,-33),Vector2(20,-17)]),INK)
		h.draw_polyline(PackedVector2Array([Vector2(-21,-17),Vector2(0,-34),Vector2(21,-17)]),PAPER,4.,true)
		for x in [-10,4]: h.draw_rect(Rect2(x,-13,6,9),h.GOLD if j<=note else Color("7690a1"))
		if j==note:
			var pulse=1.-smoothstep(.0,.62,age-note*INTERVAL)
			h.draw_circle(Vector2(0,-9),21.,Color(h.GOLD,.4*pulse),true,-1.,true)
			if not lodge and pulse>.01: h.star(Vector2(0,-44),9.*pulse)
		if lodge:
			h.draw_circle(Vector2(0,-41),14.,Color(h.GOLD,.17))
			h.star(Vector2(0,-41),12.)
	for i in [1,5,6,8,10,14,15,17,21,22,26,28,29,33,34,39,40,42,45,46]:
		h.draw_set_transform(origin+bank[i]+Vector2(0,8),0.,Vector2.ONE*(.53+.31*(i%3)))
		for j in 3:
			var width=10.+j*3.
			var tip=Vector2(0,-47+j*11)
			h.draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(-width,26),tip+Vector2(width,26)]),Color("1a4552"))
			h.draw_line(tip,tip+Vector2(-width*.73,19),PAPER,1.8,true)
	h.draw_set_transform(Vector2.ZERO)

func draw(h,c):
	h.draw_rect(Rect2(Vector2.ZERO,h.size),Color("08122aa1"))
	var p=c-Vector2(405,321)
	h.box(Rect2(p+Vector2(5,9),Vector2(810,558)),Color("070f238c"),9,Color.TRANSPARENT)
	h.box(Rect2(p,Vector2(810,558)),PAPER,8,BRASS)
	h.draw_rect(Rect2(p+Vector2(13,13),Vector2(784,532)),BRASS,false,1.2)
	print_valley(h,p+Vector2(29,29))
	h.text(h.BODY,"M O O N R I S E      /      C H R I S T M A S    E V E",p+Vector2(405,233),14,RED,.5,false)
	h.text(h.PLACE,"To the skater who lit the way home,",p+Vector2(405,295),39,INK,.5,false)
	var lines=[
		"We saw your star above the falls before we heard Teo’s boots.",
		"The twins left two little nose prints on the glass at Bluebell.",
		"Now they’re under the tree, whistling the tune you played for Nell.",
		"We saved you the first slice of Christmas cake."
	]
	for i in lines.size():
		h.text(h.BODY,lines[i],p+Vector2(405,342+i*31),19,INK,.5,false)
	h.text(h.PLACE,"With love from all seven families",p+Vector2(405,502),31,RED,.5,false)
	# Two small mitten prints from the twins at Bluebell.
	for side in [-1,1]:
		h.draw_set_transform(p+Vector2(696+side*22,481+side*4),side*.27)
		h.draw_circle(Vector2(0,-9),12.,RED,true,-1.,true)
		h.draw_rect(Rect2(-12,-9,24,21),RED)
		h.draw_line(Vector2(-side*8,6),Vector2(-side*16,-4),RED,9.,true)
		h.draw_circle(Vector2(-side*16,-4),4.5,RED)
		h.draw_rect(Rect2(-13,15,26,6),RED)
	h.draw_set_transform(Vector2.ZERO)
	h.button("carol","Space    Play again",c+Vector2(-126,292),228,50)
	h.button("close","Esc    Back to the trail",c+Vector2(126,292),245,50,true)
