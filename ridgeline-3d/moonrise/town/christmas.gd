extends Node3D
# The tree's three strings correspond to the three games, in map order.
const BASE=Vector3(4.05,9.4,3.55)
const PIP=Vector3(1.63,9.4,7.77)
const TINT=[Color("ffd76a"),Color("ff685e"),Color("69ffce")]
var lights=[]
var crown
var light
var rabbit=Node3D.new()
var envelope=Node3D.new()
var ears=[]
var burst
var since=-100.
var complete=false
var mask=0

func build(s):
	s.add_child(self)
	s.start_batch()
	s.block(BASE,.91,4.7)
	s.plank(BASE+Vector3.UP*.49,Vector3(.32,.98,.32),Color("70393a"))
	var strings=[[],[],[]]
	var sparks=[]
	for tier in 7:
		var radius=1.69-tier*.197
		var h=.65+tier*.556
		var n=38-tier*2
		var peak=BASE+Vector3.UP*(h+1.33)
		var rim=[]
		var drift=[]
		# Each long spray has a recessed fork beside it. Snow gathers on
		# the upper needles and recedes between branches.
		var strand=mini(2,tier/2)
		for j in n:
			var a=j*TAU/n+tier*1.72
			var dir=Vector3(cos(a),0,sin(a))
			var tip=j%2==0
			var r=radius*(1. if tip else .72)*(1.+.077*sin(17.*j+4.*tier))
			var edge=BASE+dir*r+Vector3.UP*(h+(.0 if tip else .19)+.091*cos(32.*j+tier))
			rim.append(edge)
			var inset=(.13 if tip else .22)+.078*sin(j*3.71+tier)
			drift.append(edge.lerp(peak,inset)+Vector3.UP*.052)
			if not tip: continue
			var scale_=.94-.051*tier+.13*sin(3.*j+tier)
			var down=Vector3.DOWN*.109*scale_
			var side=Vector3(-sin(a),0,cos(a))*.083*scale_
			var out=dir*.082*scale_
			var mid=edge+down
			var corners=[mid+side,mid+out,mid-side,mid-out]
			var col=TINT[(j/2+tier)%3].darkened(.13)
			for k in 4:
				s.triangle(edge,corners[k],corners[(k+1)%4],col)
				s.triangle(mid+down,corners[(k+1)%4],corners[k],col.darkened(.22))
			if j%6==0: sparks.append([mid+out,.18,Color("ffcc8f84")])
			# One game lights the lower branches, one the middle and
			# one the crown. Each bulb sits in front of its own ornament.
			strings[strand].append([mid+out*1.25,1.12*scale_,Color(TINT[strand],.56)])
		for j in n:
			var a=rim[j]
			var b=rim[(j+1)%n]
			var u=drift[j]
			var v=drift[(j+1)%n]
			var green=Color("15504c").lightened(.025*(j%3))
			s.quad(a,b,v,u,green)
			s.triangle(u,v,peak,Color("d8eaff").darkened(.052*(j%3)))
			s.triangle(b,a,BASE+Vector3.UP*(h+.16),Color("10303c"))
			var tuft=a.lerp(b,.47)+Vector3.DOWN*.09
			s.triangle(a,tuft,u.lerp(v,.66),green.darkened(.18))
	for j in 6:
		var p=BASE+Vector3.BACK.rotated(Vector3.UP,j*1.04-.62)*(1.12+.31*(j%2))
		var w=.36+.14*(j%3)
		var d=Vector3(w,w*.83,w*.83)
		p.y+=d.y*.5
		s.plank(p,d,[Color("cc2237"),Color("248778"),Color("a83f69")][j%3])
		s.plank(p,Vector3(.079,d.y+.02,d.z+.023),s.IVORY)
		s.plank(p,Vector3(w+.02,d.y+.024,.079),s.IVORY)
	s.finish_batch("Christmas fir")
	for points in strings:
		var bulbs=s.Spirit.halo_field(self,points,1.22)
		bulbs.multimesh.mesh.material.set_shader_parameter("twinkle",.14)
		lights.append(bulbs)
	s.Spirit.halos(self,sparks,1.2)
	var top=BASE+Vector3.UP*5.36
	s.start_batch()
	var points=[]
	for i in 10:
		var dir=Vector3.UP.rotated(Vector3.FORWARD,i*PI/5.).rotated(Vector3.UP,-.31)
		points.append(top+dir*(.245 if i%2 else .55))
	for j in 10:
		for side in [-1,1]:
			s.triangle(points[j],points[(j+1)%10],top+Vector3.BACK*.155*side,Color("ffb735") if j%2 else Color("fff7a4"))
	crown=s.finish_batch("Christmas star")
	crown.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	s.Spirit.halos(crown,[[top,4.,Color("ffbf52")]],.66)
	light=s.lamp(BASE+Vector3(-.72,2.,1.4),Color("ffab55"),1.,5.)
	var sky=[]
	for i in 68: sky.append([top,.65,TINT[i%3]])
	burst=s.Spirit.halos(self,sky,1.6)
	burst.visible_instance_count=0
	make_pip(s)
	refresh([false,false,false])

func puff(s,parent,p,d,col):
	var ball=SphereMesh.new()
	ball.radial_segments=12
	ball.rings=7
	var node=s.obj(parent,ball,p,col)
	node.scale=d
	return node

func make_pip(s):
	add_child(rabbit)
	rabbit.position=PIP
	var white=Color("fff3db")
	var red=Color("e61933")
	puff(s,rabbit,Vector3(0,.29,0),Vector3(.47,.53,.44),white)
	puff(s,rabbit,Vector3(0,.6,.06),Vector3(.56,.48,.48),white)
	puff(s,rabbit,Vector3(0,.21,-.24),Vector3.ONE*.2,white)
	puff(s,rabbit,Vector3(0,.44,0),Vector3(.57,.158,.54),red)
	puff(s,rabbit,Vector3(.21,.32,.18),Vector3(.14,.37,.09),red).rotation.z=.34
	puff(s,rabbit,Vector3(0,.572,.302),Vector3(.073,.05,.04),Color("9d4246"))
	for k in [-1,1]:
		var ear=Node3D.new()
		rabbit.add_child(ear)
		ear.position=Vector3(.108*k,.73,.01)
		ears.append(ear)
		puff(s,ear,Vector3(0,.22,0),Vector3(.156,.535,.13),white)
		puff(s,ear,Vector3(0,.234,.043),Vector3(.094,.408,.058),Color("ffacaa"))
		puff(s,rabbit,Vector3(.155*k,.076,.083),Vector3(.211,.15,.3),white)
		puff(s,rabbit,Vector3(.15*k,.31,.169),Vector3(.126,.19,.12),white)
		puff(s,rabbit,Vector3(.116*k,.627,.273),Vector3(.058,.079,.047),Color("20152c"))
		s.bulb(rabbit,Vector3(.116*k-.009,.644,.295),.012,white)

	# A folded letter and wax seal tucked between Pip’s paws.
	rabbit.add_child(envelope)
	envelope.position=Vector3(0,.307,.234)
	envelope.rotation.x=-.26
	var card=BoxMesh.new()
	card.size=Vector3(.302,.171,.021)
	s.obj(envelope,card,Vector3.ZERO,Color("ffe5b6"),true)
	for k in [-1,1]:
		var fold=BoxMesh.new()
		fold.size=Vector3(.161,.009,.006)
		s.obj(envelope,fold,Vector3(.071*k,.043,.012),Color("ae7241")).rotation.z=.47*k
	puff(s,envelope,Vector3(0,.011,.019),Vector3(.067,.064,.023),red)
	envelope.hide()

func refresh(wins):
	mask=0
	for i in 3:
		if wins[i]: mask|=1<<i
		lights[i].visible=wins[i]
	complete=mask==7
	crown.visible=complete

func nearby(g):
	return g.phase=="trail" and g.town.mode<0 and not g.guided and g.hiker.position.distance_squared_to(PIP)<2.25

func celebrate(g):
	since=g.clock
	for j in 9:
		g.sounds.tone([392.,523.,659.,784.,659.,698.,784.,988.,1046.5][j],1.3,.26*j)
	g.sounds.tone(261.6,2.,2.08)

func animate(t,player):
	var age=t-since
	var show_time=age<6. and complete
	if not show_time and player.distance_squared_to(BASE)>1350.:
		burst.visible_instance_count=0
		return
	var diff=player-PIP
	rabbit.rotation.y=atan2(diff.x,diff.z)
	var hop=fposmod(t,3.8) if not show_time else fposmod(age,.88)
	rabbit.position.y=PIP.y+.15*maxf(0.,sin(minf(hop,.46)*PI/.46))*(2. if show_time else 1.)
	rabbit.scale.y=1.+.028*sin(3.43*t)
	ears[0].rotation.z=.25+.11*sin(t*4.6)
	ears[1].rotation.z=-.37+.19*sin(t*2.9)
	light.light_energy=(1.68 if complete else .8)+.125*sin(3.2*t)
	burst.visible_instance_count=-1 if show_time else 0
	if show_time:
		for j in 68:
			var u=fposmod(age*.53+j*.025,1.)
			var offset=Vector3(cos(47.*j),.52+sin(7.*j),sin(47.*j))*u*5.
			offset.y-=u*u*5.
			var p=BASE+Vector3.UP*5.36+offset
			burst.set_instance_transform(j,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*sin(PI*u)*.94),p))
