extends "res://climber.gd"

var accent
var wool
var complexion
var delay=0.
var close=false
var greeting=-10.
var gaze
var hat

func part(parent:Node3D,kind:String,col:String,where:Vector3,dims:Vector3,angle=0.):
	if parent==head and col==INK:
		if not gaze:
			gaze=node(head)
			gaze.position.y=where.y
		parent=gaze
		where.y=0.
	if parent==head and col=="773835":
		for sign_ in [-1,1]:
			super.part(head,"box",col,where+Vector3(sign_*.033,.005,.002),Vector3(.022,.009,.012),sign_*.49)
	if col in [JACKET,"ec5317"]: col=wool
	elif col==SKIN: col=complexion
	elif col in ["fa6721","c63613"]: col=accent
	return super.part(parent,kind,col,where,dims,angle)

func dress(index,role=-1):
	wool=["246980","8b3773","198370"][index]
	accent=["f5af29","5ae6d8","ff7462"][index]
	complexion=["edb07a","af6040","ce8151"][index]
	delay=index*2.7
	build()
	var painted=ShaderMaterial.new()
	painted.shader=preload("res://cloth.gdshader")
	combine(gaze,painted)
	hat=node(head)
	part(hat,"round",wool,Vector3(0,.273,-.002),Vector3(.391,.34,.396))
	part(hat,"limb",accent,Vector3(0,.199,-.011),Vector3(.395,.08,.401))
	part(hat,"round","fff6d8",Vector3(0,.432,.014),Vector3.ONE*.15)
	if role>=3: uniform(role)
	combine(hat,painted)
	part(chest,"box",accent,Vector3(.117,.341,-.18),Vector3(.112,.35,.08),.19)
	part(chest,"round",wool,Vector3(0,.044,.017),Vector3(.57,.487,.422))
	part(chest,"limb",wool,Vector3(0,.016,.018),Vector3(.55,.412,.398))
	for hand in hands:
		part(hand,"round",accent,Vector3.ZERO,Vector3(1.34,1.22,1.34))
	scale=Vector3.ONE*[1.02,.92,.97][index]

func uniform(id):
	# A different silhouette for each host, even in a distant view.
	if id==3:
		part(hat,"round","f5e1c3",Vector3(0,.016,-.075),Vector3(.272,.182,.193))
		for sign_ in [-1,1]:
			part(hat,"round","fff4d8",Vector3(sign_*.044,.068,-.151),Vector3(.115,.054,.044),-sign_*.27)
	elif id==4:
		for sign_ in [-1,1]:
			part(hat,"round","d78434",Vector3(sign_*.071,.238,-.18),Vector3(.158,.115,.089))
			part(hat,"round","234361",Vector3(sign_*.071,.239,-.19),Vector3(.127,.087,.09))
			part(hat,"box","b8f4ff",Vector3(sign_*.071,.248,-.235),Vector3(.048,.011,.008),.32)
	elif id==5:
		for sign_ in [-1,1]:
			for j in 4:
				part(hat,"round","492139",Vector3(sign_*(.137+.011*(j%2)),.096-.053*j,-.045-.024*j),Vector3.ONE*(.105-.009*j))
			part(hat,"round","ffbf53",Vector3(sign_*.145,-.101,-.129),Vector3.ONE*.064)
	else:
		part(hat,"box","23443d",Vector3(0,.197,-.207),Vector3(.185,.085,.05))
		part(hat,"round","ed7542",Vector3(0,.199,-.232),Vector3(.128,.128,.057))
		part(hat,"round","fff7ad",Vector3(0,.199,-.253),Vector3(.084,.084,.048))

func greet(t,player,speaking=-1.):
	var blink=absf(fposmod(t+delay,3.83)-2.4)
	gaze.scale.y=lerpf(.085,1.,smoothstep(.012,.093,blink))
	var local=to_local(player)
	if local.length()<5.2 and not close:
		greeting=t
		close=true
	elif local.length()>7.: close=false
	var time=t-greeting
	var lift=smoothstep(0.,.36,time)*(1.-smoothstep(1.65,2.1,time))
	var palm=Vector3(.35,.88,-.17).lerp(Vector3(.51+.086*sin(time*11.),1.61,-.18),lift)
	var sway=sin(t*1.67+delay)
	var talking=speaking>=0.
	var emphasis=0.
	if talking:
		emphasis=smoothstep(0.,.27,speaking)*(1.-smoothstep(.72,1.52,speaking))
		palm=palm.lerp(Vector3(.42,1.29+.065*sin(t*7.),-.30),emphasis)
	pose(Vector3(.028*sway,.876,0),[Vector3(-.14,0,.056),Vector3(.14,0,-.076)],[Vector3(-.33,.87+.022*sway,-.19),palm],-.034*sway,false,.012*sin(t*3.+delay),true)
	gear.hide()
	head.rotation.y=clampf(atan2(-local.x,-local.z),-.57,.57) if close else .19*sway
	head.rotation.x=.058+.063*cos(3.*t+delay)
	if talking:
		head.rotation.y=.065*sway
		head.rotation.x+=.094*sin(speaking*9.)*emphasis
		head.rotation.z=.067*sway
	else: head.rotation.z=0.

func conduct(t,note,age,state):
	# Nell marks the pulse with one mitten, then turns back for the reply.
	var reach=1.-smoothstep(.06,.49,age) if age>=0. else 0.
	if state=="miss": reach=.84
	if state=="win": reach=0.
	var player_turn=state in ["answer","win"]
	var point=Vector3(.51,1.31+note*.093,-.27)
	var raised=Vector3(.33,.86,-.14).lerp(point,reach)
	var other=Vector3(-.31,.87,-.16)
	if state=="win":
		raised=Vector3(.45,1.79,-.08)
		other=Vector3(-.45,1.79,-.08)
	pose(Vector3(0,.881,0),[Vector3(-.14,0,.056),Vector3(.14,0,-.076)],[other,raised],.053*reach,false,.018*sin(t*4.),true)
	gear.hide()
	rotation.y=2.86
	head.rotation.y=.27 if player_turn else -.66
	head.rotation.x=.06+.116*reach
