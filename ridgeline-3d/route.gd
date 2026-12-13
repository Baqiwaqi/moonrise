extends RefCounted

# Distance along the ascent is measured along -Z. Both rendering and movement
# sample these stations, including the two different heights at each wall.
const WALLS = [48.,92.,122.]
const STEPS = [6,10,12]
# Numbered reaches with an optional, narrower outer flake.
const FORKS = [[2,4],[2,5,8],[2,5,8,10]]
const HEIGHTS = [4.2,5.1,6.]
const CRAGS = ["Larch Steps","Amber Wall","Sunspire Crag"]
const WALKS = ["Valle Aurea","Marmot Pass","Sunspire Ridge"]
const RIDGES = [Vector2(22,33),Vector2(65,79)]
const NAMES = ["Falcon Arête","Windgap Ridge"]
const PATH = [
	Vector2(-17,5), Vector2(-7,-3.5), Vector2(0,0), Vector2(4,.75), Vector2(10,4.), Vector2(17,1.3),
	Vector2(25,4.4), Vector2(32,6.1), Vector2(39,9.3), Vector2(46,8.5),
	Vector2(52,8.5), Vector2(58,6.), Vector2(65,6.8), Vector2(73,5.),
	Vector2(80,5.8), Vector2(87,8.8), Vector2(96,8.8), Vector2(105,-1.),
	Vector2(111,1.), Vector2(119,-7.), Vector2(132,-7.)
]

const WEST = [Vector2(4, .75),Vector2(17,-6),Vector2(31,-8.5),Vector2(44,-13),
	Vector2(56,-8),Vector2(69,-16),Vector2(83,-9),Vector2(95,-19),
	Vector2(106,-13),Vector2(119,-24),Vector2(133,-7)]
const EAST = [Vector2(10,4.),Vector2(27,20),Vector2(43,26),Vector2(53,21),
	Vector2(60,6.2),Vector2(75,25),Vector2(83,22),Vector2(94,30),
	Vector2(105,17),Vector2(111,19),Vector2(121,8),Vector2(133,-7)]
const LAKE=Vector2(-24,28)
const HUT=Vector2(-17,47)
const START=-16.
const END=150.
const LIMIT=59.
const WATER=.65
const FALLS=Vector3(-25.,.65,-38.5)
const PEAK=Vector2(-7,132)

static func path_x(path:Array,d:float)->float:
	for i in range(1,path.size()):
		var b=path[i]
		if d<=b.x:
			var a=path[i-1]
			return lerpf(a.y,b.y,smoothstep(a.x,b.x,d))
	return path[-1].y

static func center(d:float)->float:
	return path_x(PATH,d)

static func ridge(d:float)->int:
	for i in RIDGES.size():
		if d>=RIDGES[i].x and d<RIDGES[i].y: return i
	return -1

static func exposure(d:float)->float:
	var f=0.
	for r in RIDGES:
		f=maxf(f,smoothstep(r.x-7.,r.x,d)*(1.-smoothstep(r.y,r.y+7.,d)))
	return f

static func section_start(i:int)->float:
	return WALLS[i-1] if i>0 else START-8.

static func band(d:float)->int:
	for i in WALLS.size():
		if d<WALLS[i]: return i
	return WALLS.size()

# Horizontal projection of the granite face, positive towards the climber.
# Each upper band starts at the lip. The lower band continues underneath.
static func projection(i:int,h:float)->float:
	if i==0: return -.16*h
	return maxf(0.,h-2.25)*(.15 if i==1 else .41)

static func flake(p:Vector3,n:int,i:int)->Vector3:
	var h=p.y-origin(i).y
	var side=-1. if n%2==0 else 1.
	return p+Vector3(side*.34,-.065,projection(i,h-.065)-projection(i,h))

static func angle(i:int,h:float)->int:
	return roundi(90.+rad_to_deg(atan(projection(i,h)-projection(i,h-1.))))

static var wall_x=[center(WALLS[0]),center(WALLS[1]),center(WALLS[2])]

static func face(x:float,i:int)->float:
	return 1.-smoothstep(4.,11.,absf(x-wall_x[i]))

static func lip(x:float,i:int)->float:
	return WALLS[i]-projection(i,HEIGHTS[i])*face(x,i)

static func lake(x:float,d:float)->float:
	return ((Vector2(x,d)-LAKE)/Vector2(12.,13.)).length()+.047*sin(.41*x+.36*d)+.029*cos(.62*d-.23*x)

static func incline(d:float)->float:
	return 1.4+8.*(1.-smoothstep(-2.,22.,d))+3.4*smoothstep(12.,43.,d)+6.7*smoothstep(51.,89.,d)+6.2*smoothstep(95.,119.,d)+2.*smoothstep(125.,132.,d)

static func origin(i:int)->Vector3:
	var d=WALLS[i]
	var x=center(d)
	return Vector3(x,ground(x,d,i),-d)

# The height mesh and the relief map sample parallel rows at half-metre
# intervals. Store their path positions once. Free movement stays continuous.
# Build before the terrain workers start. They only read this lookup table.
static var rows=make_rows()

static func make_rows()->Dictionary:
	var table={}
	for i in range(int(START-10.)*2,int(END+10.)*2+1):
		var d=i*.5
		table[d]=Vector4(center(d),path_x(WEST,d),path_x(EAST,d),incline(d))
	table.make_read_only()
	return table

static func row(d:float)->Vector4:
	if rows.has(d): return rows[d]
	return Vector4(center(d),path_x(WEST,d),path_x(EAST,d),incline(d))

# A short step in the bedrock on the way to Larch Steps.
static func scramble(x:float,d:float)->float:
	if d<34. or d>41.: return 0.
	return smoothstep(34.,36.,d)*(1.-smoothstep(39.,41.,d))*(1.-smoothstep(1.6,4.,absf(x-center(d))))

static func ground(x:float,d:float,i:int)->float:
	var path=row(d)
	var dx=absf(x-path.x)
	var y=path.w
	for j in WALLS.size():
		var w=WALLS[j]
		if d<w-12.: break
		if d>w+12.: y+=HEIGHTS[j]
		else: y+=HEIGHTS[j]*lerpf(smoothstep(w-12.,w+12.,d),float(i>j),face(x,j))
	# Rounded spurs between the trails, with a narrow crest on each arête.
	var baseline=y
	var rough=sin(.22*x-.12*d)*.66+cos(d*.24)*.39+sin(x*.14+d*.13)*1.34
	var flank=smoothstep(3.,16.,dx)
	var brink=1.34+.16*sin(d*1.13)+.18*cos(d*.46)
	var drop=(3.55+rough*.52)*smoothstep(brink,5.8,dx)*(1.-smoothstep(5.8,17.,dx))
	y+=rough*flank
	if dx<17.:
		var crest=.95*smoothstep(.45,4.,4.-dx)+.095*sin(d*1.28)+.055*cos(2.23*x+d*.34)
		y+=exposure(d)*(crest*(1.-smoothstep(6.,12.,dx))-drop)
	y+=smoothstep(22.,64.,absf(x))*(6.+rough*2.8+3.*sin(.24*d+.16*x))
	y-=smoothstep(126.,152.,d)*(6.+flank*4.)
	# Cut a walking shelf along each hillside. Keep the centre ridge intact.
	if d>=4. and d<133.:
		var side_dist=minf(absf(x-path.y),absf(x-path.z))
		var shelf=(1.-smoothstep(.85,4.6,side_dist))*smoothstep(4.,12.,dx)
		if d>60. and d<77. and x>path.x:
			# Cut a gradual ramp where the meadow trail leaves the ridge.
			shelf=maxf(shelf,(1.-smoothstep(1.3,5.,side_dist))*smoothstep(1.,4.,dx))
		y=lerpf(y,baseline+rough*.25,shelf)
	# Keep the approach enclosed until the fork leads out of the woods.
	if d<22. and absf(x)<24.:
		var separation=dx
		if d>=4.: separation=minf(separation,absf(x-path.y))
		if d>=10.: separation=minf(separation,absf(x-path.z))
		var knoll=smoothstep(-5.,7.,d)*(1.-smoothstep(13.,22.,d))
		y+=knoll*smoothstep(1.3,5.,separation)*(3.1+.65*rough)*(1.-smoothstep(14.,24.,absf(x)))
	if d>31. and d<44. and dx<6.:
		var ledge=2.55*smoothstep(35.5,39.,d)-1.2*smoothstep(31.,35.5,d)-1.35*smoothstep(39.,44.,d)
		y+=ledge*(1.-smoothstep(2.,6.,dx))
	# Prato Alto rises to a grassy knoll before curling down to the saddle.
	if x>12. and d>65. and d<103.:
		var knoll=smoothstep(65.,82.,d)*(1.-smoothstep(82.,103.,d))
		y+=knoll*smoothstep(12.,22.,x)*(2.25+1.6*smoothstep(26.,34.,x))
	# Keep the east bank of the lake rolling down towards the ravine.
	if x> -10. and x<0. and d>15. and d<42.:
		var bank=smoothstep(-10.,-7.9,x)*(1.-smoothstep(-7.9,0.,x))
		var near=smoothstep(15.,23.,d)*(1.-smoothstep(33.,42.,d))
		var shore_y=1.42+2.6*smoothstep(29.,45.,d)
		y=lerpf(y,shore_y-.26*(x+7.9),bank*near)
	if d<49. and x< -4.:
		var r=lake(x,d)
		if r<1.6:
			var shore=WATER+(r-1.)*3.8
			var edge_height=lerpf(shore,maxf(y,1.05),smoothstep(1.02,1.55,r))
			if x> -14.:
				var terrace=1.42+2.6*smoothstep(29.,45.,d)
				var ramp=smoothstep(1.,1.22,r)*(1.-smoothstep(1.4,1.6,r))
				edge_height=lerpf(edge_height,terrace,ramp*smoothstep(-14.,-10.,x))
			y=lerpf(edge_height,y,smoothstep(1.39,1.6,r))
	# Level the small terrace supporting the refuge.
	if absf(d-HUT.y)<9.: y=lerpf(4.,y,smoothstep(4.,9.,Vector2(x,d).distance_to(HUT)))
	var edge=maxf(absf(x)-LIMIT,maxf(START-d,d-END))
	return y-35.*smoothstep(.15,7.,edge)
