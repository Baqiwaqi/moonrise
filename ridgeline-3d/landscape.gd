extends Node3D
const Route=preload("res://route.gd")
const ROCK=preload("res://art/rock.webp")
var rng := RandomNumberGenerator.new()
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var texcoords := PackedVector2Array()
var obstacles := []
# Only check clearings that overlap this one-metre strip. The index is
# populated before the terrain workers start and stays read-only thereafter.
var clearings={}

func set_clearings(patches):
	clearings.clear()
	for patch in patches:
		var middle=-patch[0].z
		var span=patch[1].y+patch[2]
		for row in range(floori(middle-span),floori(middle+span)+1):
			if not clearings.has(row): clearings[row]=[]
			clearings[row].append(patch)


# Vegetation-only clearances leave the slope of a winding footpath intact.
var open_strips={}
func leave_open(point:Vector2,radius:float):
	for row in range(floori(point.y-radius),floori(point.y+radius)+1):
		if not open_strips.has(row): open_strips[row]=[]
		open_strips[row].append(Vector3(point.x,point.y,radius*radius))

func clearing(x:float,d:float)->bool:
	var row=floori(d)
	if open_strips.has(row):
		for q in open_strips[row]:
			if (q.x-x)*(q.x-x)+(q.y-d)*(q.y-d)<q.z: return true
	if not clearings.has(row): return false
	for patch in clearings[row]:
		var p:Vector3=patch[0]
		var size:Vector2=patch[1]
		if absf(d+p.z)<size.y+.52 and absf(x-p.x)<size.x+.52: return true
	return false

func surface_height(x:float,d:float,i:int)->float:
	var h=Route.ground(x,d,i)
	var row=floori(d)
	if not clearings.has(row): return h
	for patch in clearings[row]:
		var p:Vector3=patch[0]
		var size:Vector2=patch[1]
		var rim:float=patch[2]
		var dz=absf(d+p.z)-size.y
		if dz>=rim: continue
		var dx=absf(x-p.x)-size.x
		if dx>=rim: continue
		var distance=Vector2(maxf(dx,0.),maxf(dz,0.)).length()
		if distance<=0.: return p.y
		h=lerpf(p.y,h,smoothstep(0.,rim,distance))
	return h

var spurs := []
var holds := []
var lightsource: DirectionalLight3D
var rock_colors := [Color("948077"),Color("746963"),Color("aa8c73"),Color("796960"),Color("8b7971")]
var ground_mat=ShaderMaterial.new()
var rock_mat=ShaderMaterial.new()
var plant_mat=ShaderMaterial.new()

func randf2(a,b):
	return rng.randf_range(a,b)

func choose(items):
	return items[rng.randi_range(0,items.size()-1)]

# Geometry is gathered into square cells so the renderer can cull each
# neighbourhood against the camera and every shadow cascade on its own.
const CELL=24.
const LOOSE=Vector2i(1<<20,0)
const COLUMNS=277
const SPAN=46
const BAND=48
var indices := PackedInt32Array()
var bins := {}
var cell := LOOSE
var labels := {}
var jobs := []
var slabs := [null,null,null,null]

func at(p:Vector3):
	var key=Vector2i(floori(p.x/CELL),floori(-p.z/CELL))
	if key!=cell: open(key)

func open(key:Vector2i):
	cell=key
	var bin=bins.get(key)
	if bin==null:
		bin=[PackedVector3Array(),PackedVector3Array(),PackedColorArray(),PackedVector2Array(),PackedInt32Array()]
		bins[key]=bin
	vertices=bin[0]
	normals=bin[1]
	colors=bin[2]
	texcoords=bin[3]
	indices=bin[4]

func tri(a:Vector3,b:Vector3,d:Vector3,col:Color):
	var n=(d-a).cross(b-a).normalized()
	vertices.append(a)
	vertices.append(b)
	vertices.append(d)
	for j in 3:
		normals.append(n)
		colors.append(col)

func emit(label,mat,cast,arrays,lods={}):
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lods)
	var part := MeshInstance3D.new()
	var n=labels.get(label,0)
	labels[label]=n+1
	part.name=label if n==0 else "%s %d"%[label,n+1]
	part.mesh=mesh
	part.material_override=mat
	if not cast: part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)

func batch(label,mat=null,cast=true):
	if not mat:
		mat=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.roughness=1
	for key in bins:
		var bin=bins[key]
		if bin[0].is_empty(): continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=bin[0]
		assert(bin[1].size()==bin[0].size())
		arrays[Mesh.ARRAY_NORMAL]=bin[1]
		arrays[Mesh.ARRAY_COLOR]=bin[2]
		if not bin[3].is_empty():
			assert(bin[3].size()==bin[0].size())
			arrays[Mesh.ARRAY_TEX_UV]=bin[3]
		if not bin[4].is_empty(): arrays[Mesh.ARRAY_INDEX]=bin[4]
		emit(label,mat,cast,arrays)
	bins.clear()
	open(LOOSE)

func offset(k:int):
	return k*.25 if absi(k)<=20 else signi(k)*(5.+(absi(k)-20)*.625)

func lattice(rows:int)->PackedInt32Array:
	var out=PackedInt32Array()
	var w=SPAN+1
	for r in range(1,rows):
		for c in range(1,w):
			var a=(r-1)*w+c-1
			var b=r*w+c
			out.append(a)
			out.append(b-1)
			out.append(b)
			out.append(a)
			out.append(b)
			out.append(a+1)
	return out

func stack(parts:Array,row:PackedVector3Array,uv:PackedVector2Array,rock:PackedColorArray,slope:PackedVector3Array):
	for g in parts.size():
		var lo=g*SPAN
		parts[g][0].append_array(row.slice(lo,lo+SPAN+1))
		parts[g][1].append_array(uv.slice(lo,lo+SPAN+1))
		parts[g][2].append_array(rock.slice(lo,lo+SPAN+1))
		parts[g][3].append_array(slope.slice(lo,lo+SPAN+1))

func fresh()->Array:
	var parts=[]
	for g in COLUMNS/SPAN: parts.append([PackedVector3Array(),PackedVector2Array(),PackedColorArray(),PackedVector3Array()])
	return parts

# Shared-vertex terrain slabs. Touches no nodes or random state, so the four
# sections are surveyed on worker threads while the main thread scatters rocks.
func survey(i:int,start:float,stop:float):
	var out=[]
	var dxs=PackedFloat32Array()
	var bare=PackedFloat32Array()
	for ix in range(-138,139):
		var dx:float=offset(ix)
		dxs.append(dx)
		bare.append(lerpf(.045,.94,smoothstep(.72,1.97,absf(dx)))*(1.-smoothstep(4.,8.,absf(dx))))
	var row=PackedVector3Array()
	var uv=PackedVector2Array()
	var rock=PackedColorArray()
	row.resize(COLUMNS)
	uv.resize(COLUMNS)
	rock.resize(COLUMNS)
	var slope=PackedVector3Array()
	slope.resize(COLUMNS)
	var before=PackedVector3Array()
	var parts=fresh()
	var grids={}
	var rows=0
	var last=int(stop*2)
	for iz in range(int(start*2),last+1):
		var d:float=iz*.5
		var center:float=Route.center(d)
		var west:float=Route.path_x(Route.WEST,d)
		var east:float=Route.path_x(Route.EAST,d)
		var exposed:float=Route.exposure(d)
		var width:float=lerpf(6.7+.56*sin(d*.57),4.8,exposed)
		var summit:float=smoothstep(112.,136.,d)*.8
		var joined:bool=i>0 and d<start+3.
		var settle:float=1.-smoothstep(start,start+3.,d)
		var has_left:bool=d>=4. and d<=133.
		var has_right:bool=d>=10. and d<=133.
		var v:float=d/6.7
		for k in COLUMNS:
			var dx:float=dxs[k]
			var x:float=center+dx
			var depth:float=d
			if joined: depth+=(Route.lip(x,i-1)-start)*settle
			row[k]=Vector3(x,surface_height(x,d,i),-depth)
			uv[k]=Vector2(.5+dx/width,v)
			var granite:float=maxf(maxf(exposed*bare[k],smoothstep(32.,56.,absf(x))*.88),summit)
			if d>34. and d<41. and absf(dx)<4.:
				granite=maxf(granite,Route.scramble(x,d))
			var left:float=.5+(x-west)/5. if has_left else 0.
			var right:float=.5+(x-east)/5. if has_right else 0.
			rock[k]=Color(granite,clampf(left,0.,1.),clampf(right,0.,1.))
		# Smooth normals only steady the shadow bias; the shader facets the light.
		for k in COLUMNS:
			var run:Vector3=row[mini(k+1,COLUMNS-1)]-row[maxi(k-1,0)]
			var fall:Vector3=before[k]-row[k] if not before.is_empty() else Vector3(0,Route.ground(row[k].x,d-.5,i)-row[k].y,.5)
			slope[k]=fall.cross(run).normalized()
		before=row.duplicate()
		stack(parts,row,uv,rock,slope)
		rows+=1
		if rows<=BAND and iz<last: continue
		if rows>1:
			if not grids.has(rows): grids[rows]=lattice(rows)
			for part in parts:
				var arrays=[]
				arrays.resize(Mesh.ARRAY_MAX)
				arrays[Mesh.ARRAY_VERTEX]=part[0]
				arrays[Mesh.ARRAY_NORMAL]=part[3]
				arrays[Mesh.ARRAY_TEX_UV]=part[1]
				arrays[Mesh.ARRAY_COLOR]=part[2]
				arrays[Mesh.ARRAY_INDEX]=grids[rows]
				out.append(arrays)
		# The closing row of one band opens the next.
		parts=fresh()
		stack(parts,row,uv,rock,slope)
		rows=1
	slabs[i]=out

func make_ground(i,start,stop):
	jobs.append(WorkerThreadPool.add_task(survey.bind(i,start,stop)))

func lay_ground():
	for job in jobs: WorkerThreadPool.wait_for_task_completion(job)
	jobs.clear()
	for i in slabs.size():
		for arrays in slabs[i]: emit("Valle Aurea",ground_mat,true,arrays)
		slabs[i]=null

func layer(pos:Vector3,rx:float,rz:float,y:float,sides:int,offset:float,wobble:float)->Array:
	var pts=[]
	for i in sides:
		var theta=i*TAU/sides+offset
		var r=randf2(1.-wobble,1.+wobble)
		pts.append(pos+Vector3(rx*r*cos(theta),y,rz*r*sin(theta)))
	return pts

func bridge(lower,upper,col,variation=.06):
	for i in lower.size():
		var j=(i+1)%lower.size()
		var tone=col.lightened(randf2(-variation,variation))
		tri(lower[i],lower[j],upper[j],tone)
		tri(lower[i],upper[j],upper[i],tone.lightened(randf2(-.035,.035)))

func stone(pos:Vector3,size:Vector3,col:Color,sides=7):
	at(pos)
	var rot=randf2(0.,PI)
	var lo=layer(pos,size.x,size.z,-maxf(size.y*.45,size.x*1.04),sides,rot,.16)
	var mid=layer(pos,size.x*.92,size.z*.95,size.y*.35,sides,rot+.09,.15)
	var hi=layer(pos,size.x*.69,size.z*.68,size.y*.81,sides,rot+.26,.25)
	if clearing(pos.x,-pos.z): return
	# Tip and chip the crown of the larger erratics.
	if size.x>.42:
		var dip=.27*sin(pos.x*1.72+pos.z)
		for j in sides:
			hi[j].y+=size.y*(dip*cos(rot+TAU*j/sides)+.086*sin(j*4.+pos.x))
			mid[j].y+=size.y*.14*cos(j*2.7+pos.z)
	bridge(lo,mid,col)
	bridge(mid,hi,col.lightened(.035))
	for k in sides:
		tri(hi[k],hi[(k+1)%sides],pos+Vector3.UP*size.y,col.lightened(.11))

# Intersecting textured boughs and meadow tufts stay rooted as the camera moves.
func plant(p:Vector3,w:float,h:float,region:Rect2,rot:float,shade:float,count:int,offset=.5):
	var bottom=region.end.y
	var top=region.position.y
	var l=region.position.x
	var r=region.end.x
	at(p)
	var col=Color(shade,shade,shade)
	if clearing(p.x,-p.z): return
	var up=Vector3.UP*h
	for j in count:
		var theta=rot+PI*j/count
		var dx=Vector3(cos(theta),0,sin(theta))*w
		var a=p-dx*offset
		var b=p+dx*(1.-offset)
		var n=vertices.size()
		var face=(b+up-a).cross(b-a).normalized()
		vertices.append(a)
		vertices.append(b)
		vertices.append(b+up)
		vertices.append(a+up)
		texcoords.append(Vector2(l,bottom))
		texcoords.append(Vector2(r,bottom))
		texcoords.append(Vector2(r,top))
		texcoords.append(Vector2(l,top))
		for k in 4:
			colors.append(col)
			normals.append(face)
		for k in [0,1,2,0,2,3]: indices.append(n+k)

func pine(x,d,h,i):
	var p=Vector3(x,surface_height(x,d,i)-.28,-d)
	var k=rng.randi_range(0,2)
	if k==1 and h>4.: k=2
	var rect=[Rect2(.001,.001,.354,.758),Rect2(.366,.001,.338,.758),Rect2(.722,.001,.274,.758)][k]
	var angle=randf2(-.36,.36)
	plant(p,h*rect.size.x/.758,h,rect,angle,randf2(.79,1.),3 if k!=1 else 1,.2 if k==1 else .5)
	if not clearing(x,d): obstacles.append(Vector3(x,.26+h*.018,-d))

func trail_distance(x,d):
	var dx=absf(x-Route.center(d))
	for path in [Route.WEST,Route.EAST]:
		if d>=path[0].x and d<=path[-1].x:
			dx=minf(dx,absf(x-Route.path_x(path,d))*1.28)
	return dx

func dry(x,d):
	return Route.lake(x,d)>1.04 and Vector2(x,d).distance_to(Route.HUT)>3.9

func trees(i,start,stop):
	for k in int((stop-start)*4.3):
		var d=randf2(start,stop)
		var x=randf2(-58.,58.)
		if d>119. or not dry(x,d) or trail_distance(x,d)<3.35: continue
		if d<40. and d> -5. and x> -34. and x<15.: continue
		if absf(x-Route.center(d))<9.5: continue
		if sin(.28*x+.19*d)+cos(.41*x-.22*d)<-.3: continue
		pine(x,d,randf2(3.1,10.5),i)
	if i==0:
		pine(-5.4,-2.,10.4,i)
		pine(6.8,5.,9.2,i)
		pine(8.7,7.,8.5,i)
		pine(-12.,10.,6.5,i)
		pine(-36.,19.,8.1,i)
	batch("Alpine firs",plant_mat)

func meadow(i,start,stop):
	for k in int((stop-start)*7.):
		var d=randf2(start,stop)
		var expanse=Route.exposure(d)
		var dx=choose([-1.,1.])*randf2(2.07,8.)*lerpf(1.,.51,expanse)
		if k%2: dx=randf2(-60.,60.)
		var x=Route.center(d)+dx
		if not dry(x,d) or trail_distance(x,d)<1.86 or d-start<2.: continue
		var r=randf2(.12,1.)**2
		if absf(dx)>10.: r*=2.6
		if d>72. and d<105. and absf(x-Route.path_x(Route.EAST,d))<6.: r*=.52
		if dx<0. and d<12: r*=.58
		if expanse>.25 and absf(dx)<9.: r*=.52
		# Keep whole boulders clear of bends in both side trails.
		for sample in range(-5,6):
			var dist=Vector2(trail_distance(x,d+sample*.5)/1.28,sample*.5).length()
			r=minf(r,maxf(.08,dist-.86))
		var p=Vector3(x,surface_height(x,d,i)-.05,-d)
		stone(p,Vector3(r,r*randf2(.48,1.38),r*.87),choose(rock_colors),7)
		if r>.32 and not clearing(x,d): obstacles.append(Vector3(x,r*.94+.16,-d))
	for k in int((stop-start)*3.):
		var d=randf2(start,stop)
		var x=Route.center(d)+randf2(-1.9,1.9)
		var r=randf2(.02,.106)
		stone(Vector3(x,surface_height(x,d,i)-.005,-d),Vector3(r,.42*r,.76*r),choose(rock_colors),5)
	batch("Weathered granite",rock_mat)
	for k in int((stop-start)*78.):
		var d=randf2(start,stop)
		var exposed=Route.exposure(d)
		var x=Route.center(d)+choose([-1.,1.])*randf2(1.46,4.7)*lerpf(1.,.53,exposed)
		if k%2:
			x=randf2(-48.,48.)
			if k%4==1: x=Route.path_x(choose([Route.EAST,Route.WEST]),d)+choose([-1.,1.])*randf2(1.3,4.)
			exposed=0.
		if not dry(x,d) or trail_distance(x,d)<1.44 or (exposed>.3 and rng.randf()<.88): continue
		var p=Vector3(x,surface_height(x,d,i)-.055,-d)
		var h=randf2(.13,.5)*(1.-.44*exposed)
		var species=0 if rng.randf()<.73 else rng.randi_range(1,3)
		var rect=Rect2(.25*species+.006,.78,.236,.214)
		plant(p,h*1.27,h,rect,randf2(-1.1,1.1),randf2(.77,1.),2)
	batch("Alpine flowers",plant_mat,false)

func shelf(p:Vector3,w:float):
	# Fractured rock layers taper back into the cliff along each side.
	var incline=randf2(-.29,.29)
	var depth=randf2(.21,.56)
	var prev=[]
	for i in 9:
		var t=(i-4.)/4.
		var side=absf(t)
		var jut=1.-pow(side,1.34)
		var lip=p+Vector3(t*w,t*w*incline+randf2(-.021,.021)*side,.0)
		lip.z=p.z-.235-.24+.54*jut+side*randf2(-.068,.068)
		var row=[lip+Vector3(0,.01,-.4),lip,lip+Vector3(.028,-.074*jut,-.018),lip+Vector3(.093,-depth*jut,-.54)]
		if i:
			for j in 3:
				var col=[Color("baa18a"),Color("856e5e"),Color("615552")][j].lightened(randf2(-.08,.08))
				tri(prev[j],row[j],row[j+1],col)
				tri(prev[j],row[j+1],prev[j+1],col)
		prev=row
	for j in 7:
		var dx=randf2(-.1,.1)
		var middle=p+Vector3(dx,.014+dx*incline,randf2(-.11,.018))
		tri(middle+Vector3(-.06,.0,.0),middle+Vector3(.064,incline*.059,0),middle+Vector3(.04,.003,-.06),Color("e4d7c3"))

func cliff(i):
	var base=Route.origin(i)
	var h=Route.HEIGHTS[i]
	var steps=Route.STEPS[i]
	at(base)
	var prev=[]
	# Join the lower and upper terrain surfaces, including the sides of each outcrop.
	for j in range(10):
		var row=[]
		for k in range(-30,31):
			var dx=offset(k)
			var x=base.x+dx
			var y=lerpf(Route.ground(x,-base.z,i),Route.ground(x,-base.z,i+1),j/9.)
			var p=Vector3(x,y,base.z+Route.projection(i,h*j/9.)*Route.face(x,i))
			if j>0 and j<9 and absf(dx)<9.: p+=Vector3(randf2(-.07,.07),randf2(-.1,.1),randf2(-.135,.038))
			row.append(p)
			var m=row.size()-1
			if j and m:
				var col=choose(rock_colors)
				tri(prev[m-1],row[m-1],p,col)
				tri(prev[m-1],p,prev[m],col.lightened(.025))
		prev=row
	for k in 38:
		var x=choose([-1.,1.])*randf2(1.69,5.)
		var r=minf(randf2(.21,1.18),absf(x)-1.31)
		var p=base+Vector3(x,randf2(-.4,h-.59),-.12)
		p.z+=Route.projection(i,p.y-base.y)
		stone(p,Vector3(r,r*1.7,r*.56),choose(rock_colors),8)
	batch("Granite face",rock_mat)
	at(base)
	var section=[]
	for j in range(-4,steps+1):
		var s=-1 if j%2==0 else 1
		var x=.155*sin(j*.47+i*2.)+s*(.299+.041*sin(j*1.85))
		x=lerpf(x,s*.305,smoothstep(steps-3,steps,j))
		var y=1.6+j*(h-1.6)/steps
		if j<0: y=.086+(j+4)*.374
		var p=base+Vector3(x,y,.235+Route.projection(i,y))
		section.append(p)
		shelf(p,randf2(.44,.94))
	# Use a separate random stream so the extra edges do not reshuffle
	# the terrain, trees, and other crags downstream.
	var saved=rng.state
	for n in Route.FORKS[i]:
		var edge=Route.flake(section[n+4],n,i)
		shelf(edge,randf2(.265,.33))
	rng.state=saved
	holds.append(section)
	batch("Chalked stone edges",rock_mat)

func marker(p,h):
	at(p)
	bridge(layer(p,.028,.028,-.08,6,0,0),layer(p,.023,.023,h,6,0,0),Color("513829"))
	tri(p+Vector3.UP*h,p+Vector3(.32*h,.87*h,-.18*h),p+Vector3.UP*.73*h,Color("ff5519"))

func build():
	rng.seed=426003
	open(LOOSE)
	ground_mat.shader=preload("res://ground.gdshader")
	ground_mat.set_shader_parameter("soil",preload("res://art/soil.png"))
	ground_mat.set_shader_parameter("stone",ROCK)
	rock_mat.shader=preload("res://granite.gdshader")
	rock_mat.set_shader_parameter("stone",ROCK)
	plant_mat.shader=preload("res://flora.gdshader")
	plant_mat.set_shader_parameter("atlas",preload("res://art/flora.png"))
	var world=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky_mat=ShaderMaterial.new()
	sky_mat.shader=preload("res://sky.gdshader")
	sky_mat.set_shader_parameter("valley",preload("res://art/valley.webp"))
	sky_mat.set_shader_parameter("distance_view",preload("res://art/trail.webp"))
	env.sky.sky_material=sky_mat
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("98a9c5")
	env.ambient_light_energy=.65
	env.fog_enabled=true
	env.fog_density=.0040
	env.fog_light_color=Color("94bfd9")
	env.fog_sky_affect=0.
	world.environment=env
	add_child(world)
	lightsource=DirectionalLight3D.new()
	lightsource.light_color=Color("ffe2b5")
	lightsource.light_energy=.70
	lightsource.shadow_enabled=true
	lightsource.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	lightsource.directional_shadow_split_1=.32
	lightsource.directional_shadow_blend_splits=true
	lightsource.directional_shadow_fade_start=.76
	lightsource.shadow_opacity=.93
	lightsource.shadow_bias=.045
	lightsource.shadow_normal_bias=.85
	lightsource.directional_shadow_max_distance=47.
	add_child(lightsource)
	lightsource.look_at(Vector3(1.,-.92,-.42))
	for i in 4:
		var start=Route.section_start(i)
		var stop=Route.WALLS[i] if i<3 else Route.END+8.
		make_ground(i,start,stop)
		meadow(i,start,stop)
		if i<3:
			cliff(i)
			trees(i,start,stop)
	var peak=Route.PEAK
	marker(Vector3(peak.x+1.66,Route.ground(peak.x+1.66,peak.y,3),-peak.y),2.8)
	batch("Pennants")
	refuge()
	lay_ground()
	alpine_flowers()
	ridge_gardens()
	buttresses()
	woodland()
	# Rounded corners let the camera slide past the eaves on the lake trail.
	for dx in [-1.4,1.4]:
		for dz in [-1.,1.]:
			spurs.append(Vector4(Route.HUT.x+dx,-Route.HUT.y+dz,1.56,8.5))

func timber(p,dimensions,color,angle=0.):
	# Assemble the beams into the same opaque draw as the gables.
	at(p)
	var box=BoxMesh.new()
	box.size=dimensions
	var data=box.surface_get_arrays(0)
	var rot=Basis(Vector3.BACK,angle)
	var col=Color(color)
	for k in data[Mesh.ARRAY_INDEX]:
		vertices.append(p+rot*data[Mesh.ARRAY_VERTEX][k])
		normals.append(rot*data[Mesh.ARRAY_NORMAL][k])
		colors.append(col)

func refuge():
	var lake=MeshInstance3D.new()
	lake.mesh=PlaneMesh.new()
	lake.mesh.size=Vector2(30,31)
	var water=ShaderMaterial.new()
	water.shader=preload("res://water.gdshader")
	water.set_shader_parameter("valley",preload("res://art/valley.webp"))
	lake.material_override=water
	add_child(lake)
	lake.position=Vector3(Route.LAKE.x,Route.WATER,-Route.LAKE.y)
	# Broken granite along the waterline and a grove on the far shore.
	for i in 145:
		var a=randf2(0.,TAU)
		var point=Route.LAKE+Vector2(cos(a)*12.,sin(a)*13.)*randf2(.9,1.095)
		var radius=randf2(.07,.66)
		var h=Route.ground(point.x,point.y,0)
		stone(Vector3(point.x,h-.09,-point.y),Vector3(radius,.7*radius,.89*radius),choose(rock_colors),6)
		if radius>.35: obstacles.append(Vector3(point.x,radius+.12,-point.y))
	batch("Shore",rock_mat)
	for k in 27:
		var x=randf2(-44.,-33.)
		var d=randf2(14.,42.)
		if Route.lake(x,d)>1.16: pine(x,d,randf2(3.2,8.5),0)
	batch("Lakeside larches",plant_mat)
	var p=Vector3(Route.HUT.x,4.,-Route.HUT.y)
	timber(p+Vector3.UP*.43,Vector3(5.3,1.1,4.2),"aa9481")
	for k in 9:
		timber(p+Vector3.UP*(1.+k*.237),Vector3(5.12,.231,4.),"884528" if k%2 else "733b26")
	at(p)
	for side in [-1,1]:
		var a=p+Vector3(0,2.96,2.*side)
		tri(a+Vector3.LEFT*2.6,a+Vector3.RIGHT*2.6,a+Vector3.UP*1.52,Color("683725"))
		timber(p+Vector3(1.47*side,3.57,0),Vector3(3.55,.18,4.99),"bd4325",-side*.525)
		timber(p+Vector3(1.52*side,1.78,2.03),Vector3(1.24,1.18,.13),"322633")
		for dx in [-.235,.235]:
			timber(p+Vector3(1.52*side+dx,1.78,2.105),Vector3(.4,.96,.04),"ffcf64")
		timber(p+Vector3(2.59*side,1.78,0),Vector3(.15,1.09,1.35),"e8ac56")
	timber(p+Vector3(0,1.02,2.08),Vector3(1.,2.05,.17),"402b24")
	timber(p+Vector3(.32,1.,2.2),Vector3(.09,.09,.09),"f9c74f")
	for side in [-1,1]:
		timber(p+Vector3(1.52*side,1.13,2.2),Vector3(1.46,.11,.39),"48291e")
		timber(p+Vector3(2.51*side,1.55,2.),Vector3(.19,3.2,.23),"58261e")
		for n in 7:
			timber(p+Vector3(1.49*side,3.69,n*.78-2.34),Vector3(3.56,.058,.052),"e46d40",-side*.525)
	timber(p+Vector3(-1.28,3.88,-1.05),Vector3(.6,1.93,.62),"645453")
	marker(p+Vector3(3.56,0,2.),3.75)
	batch("Refuge")

func alpine_flowers():
	# Paint daisy, poppy and lupine drifts beside the eastern footpath.
	for j in 152:
		var d0=randf2(71.,105.)
		var edge=choose([-1.,1.])*randf2(1.86,7.)
		# Broad drifts of one dominant colour curve across the grass.
		var species=1 if edge<0. else 3
		if sin(.36*d0+edge*.51)>.25: species=2
		if j%5==0: species=choose([1,2,3])
		var patch=Rect2(.25*species+.006,.78,.236,.214)
		for k in 7:
			var d=d0+randf2(-1.1,1.1)
			var x=Route.path_x(Route.EAST,d)+edge+randf2(-.52,.52)
			var p=Vector3(x,surface_height(x,d,Route.band(d))-.063,-d)
			var h=randf2(.21,.56)
			plant(p,h*1.27,h,patch,randf2(-1.45,1.45),randf2(.8,1.),2)
	batch("Prato Alto",plant_mat,false)

# Broken, leaning beds of limestone. Successive bands share a dip so they
# read as one eroded outcrop, with individual seams and chipped ledges.
func slab(p:Vector3,w:float,depth:float,h:float,tilt:float,col:Color):
	at(p)
	var shift=Vector3(tilt*h,0.,-.13*h)
	var face=[]
	for corner in [Vector2(-1,-.64),Vector2(-.51,-1),Vector2(.86,-.87),Vector2(1,.49),Vector2(.56,1),Vector2(-.78,.85),Vector2(-1,.52)]:
		face.append(Vector3(corner.x*w*randf2(.88,1.08),0.,corner.y*depth*randf2(.88,1.08)))
	var last=[]
	for level in [-1.25,.25,.79,1.]:
		var points=[]
		for v in face:
			var width=1.16-.24*level if level<1. else randf2(.52,.9)
			var y=level*h-tilt*v.x+.18*v.z
			if level>0.: y+=randf2(-.08,.08)*h
			points.append(p+shift*level+v*width+Vector3.UP*y)
		if not last.is_empty():
			bridge(last,points,col.lightened(.1 if level==1. else -.05),.09)
		last=points
	for k in last.size():
		tri(last[k],last[(k+1)%last.size()],p+shift+Vector3.UP*h*1.04,col.lightened(.18))

func ridge_gardens():
	for id in 2:
		var r=Route.RIDGES[id]
		var band_length=r.y-r.x+9.
		var a=r.x-4.5
		for side in [-1,1]:
			# Vary the distance from the crest, leaving the footpath clear.
			for j in 35:
				var d=a+j*band_length/35.
				var shelf=.5+.5*sin(.66*d+side*2.)
				var dx=1.78+shelf*1.58+randf2(-.23,.26)
				var x=Route.center(d)+side*dx
				if id==1 and side>0 and d<68. and absf(x-Route.path_x(Route.EAST,d))<4.: continue
				var w=minf(dx-1.08,randf2(.44,.92))
				var h=randf2(.41,1.24)*(.52+.79*shelf)
				if side<0 and id==0: h*=.68
				var p=Vector3(x,Route.ground(x,d,id)-.24,-d)
				slab(p,w,randf2(.61,1.28),h,-.18-.14*cos(d*.87),choose(rock_colors))
				if h>.58: obstacles.append(Vector3(x,minf(w+.12,dx-1.04),-d))
			for j in 66:
				var d=randf2(a,a+band_length)
				var x=Route.center(d)+side*randf2(.93,1.75)
				var p=Vector3(x,Route.ground(x,d,id)-.05,-d)
				var w=randf2(.07,.34)
				slab(p,w,randf2(.67,1.39)*w,w*randf2(.38,1.),-.21,choose(rock_colors))
		# A little stack of trail stones marks each saddle.
		var cairn_d=r.y-2.8
		var cairn_x=Route.center(cairn_d)-1.12
		var cairn=Vector3(cairn_x,Route.ground(cairn_x,cairn_d,id),-cairn_d)
		for j in 5:
			var w=.34-.057*j
			stone(cairn,Vector3(w,w*.66,w*.83),choose(rock_colors))
			cairn+=Vector3(randf2(-.03,.03),w*.71,randf2(-.025,.025))
		batch("Stratified limestone",rock_mat)
		for j in 124:
			var d0=randf2(a,a+band_length)
			var dx=choose([-1.,1.])*randf2(.98,2.4)
			var species=choose([0,0,0,1,2,2,3])
			for k in 6:
				var d=d0+randf2(-.45,.45)
				var x=Route.center(d)+dx+randf2(-.28,.28)
				var p0=Vector3(x,Route.ground(x,d,id)-.075,-d)
				var h=randf2(.17,.39)
				plant(p0,h*1.26,h,Rect2(.25*species+.006,.78,.236,.214),randf2(-.95,.95),randf2(.82,1.),2)
		for loc in [Vector3(-6.8,7.2,.22),Vector3(-7.3,5.6,.37),Vector3(6.7,9.,.95),Vector3(7.5,12.,1.18)]:
			var station=r.x+loc.z*(r.y-r.x)
			var px=Route.center(station)+loc.x
			if trail_distance(px,station)>2.35:
				pine(px,station,loc.y,id)
		batch("Crest flowers and larches",plant_mat)

# Fractured shoulders break the straight line at the top of each cliff.
func buttresses():
	for i in 3:
		var base=Route.origin(i)
		for s in [-1,1]:
			for j in 13:
				var dx=s*(2.76+j*.43+randf2(-.21,.21))
				var x=base.x+dx
				var wall=-base.z
				var upper=Route.ground(x,wall,i+1)
				var lower=Route.ground(x,wall,i)
				var anchor=Vector3(x,lerpf(lower,upper,.48),-Route.lip(x,i)-.28)
				var h=(upper-lower)*.46+randf2(.12,1.45)
				# A broken low slab, a high right shoulder, then a leaning pinnacle.
				if i==0: h*=.69+.22*cos(dx*.84)
				elif i==1: h*=.59 if s<0 else 1.04+.23*sin(dx*1.52)
				else: h*=.68 if s>0 else 1.65-.15*absf(dx+5.)
				anchor.z+=randf2(-.2,.26)
				slab(anchor,randf2(.46,1.13),randf2(.57,1.13),h,.23*sin(dx*.95+i),choose(rock_colors))
				obstacles.append(Vector3(x,.84,anchor.z))
		batch("Weathered buttress",rock_mat)

# A high rock spine between the trails, with shallow shelves for the trees.
# Share each footprint with the walking and camera collision checks.
func outcrop(x:float,d:float,r:float,h:float,tilt:float):
	var base=Route.ground(x,d,Route.band(d))
	var p=Vector3(x,base-.35,-d)
	slab(p,r,r*1.04,h,tilt,choose(rock_colors))
	obstacles.append(Vector3(x,r+.24,-d))
	spurs.append(Vector4(x,-d,r+.2,base+h))
	for j in 3:
		var a=randf2(0.,TAU)
		var q=p+Vector3(cos(a),0,sin(a))*r*.73
		slab(q,r*.49,r*.58,h*randf2(.21,.64),tilt,choose(rock_colors))

func woodland():
	rng.seed=1772
	# Split granite above the fork, a shaded notch before the slab and
	# the high shoulder above the refuge.
	for p in [Vector4(.17,10.6,1.22,6.1),Vector4(-1.06,13.2,1.36,5.4),
			Vector4(-2.2,15.,1.16,4.7),Vector4(8.7,7.6,1.9,5.7),
			Vector4(-9.8,11.,2.2,6.3),Vector4(-11.1,14.4,1.65,4.),
			Vector4(7.6,17.4,1.48,6.7),Vector4(8.5,20.2,1.35,4.2),
			Vector4(3.35,37.,1.85,5.5),Vector4(4.4,40.5,1.45,3.8),
			Vector4(13.4,39.,1.85,7.6),Vector4(14.4,42.,1.65,5.2),
			Vector4(-3.,51.,2.5,9.),Vector4(-1.,55.,1.9,6.),
			Vector4(-22.,65.,2.3,9.),Vector4(-24.,69.,3.2,6.5)]:
		outcrop(p.x,p.y,p.z,p.w,.066*sin(p.y))
	# The stream comes over a broken lip on the lake's northern shore.
	for p in [Vector4(-32.,42.,2.2,3.8),Vector4(-30.6,42.4,1.9,7.4),
			Vector4(-28.5,42.,1.78,8.4),Vector4(-27.,43.8,1.7,6.1),
			Vector4(-25.,42.6,2.,5.2),Vector4(-23.,43.6,1.98,5.75),
			Vector4(-21.7,42.1,1.45,3.3),Vector4(-20.45,41.5,1.1,2.1)]:
		outcrop(p.x,p.y,p.z,p.w,.08)
	# Wet ledges break up the foot of the falls.
	for j in 35:
		var x=randf2(-33.,-19.)
		var d=randf2(38.9,41.8)
		if absf(x-Route.FALLS.x)<1.9: continue
		var r=randf2(.45,1.74)
		stone(Vector3(x,Route.ground(x,d,0),-d),Vector3(r,r*randf2(.64,1.75),r*.81),choose(rock_colors))
		obstacles.append(Vector3(x,r,-d))
	batch("Rock spurs",rock_mat)

	# Different ages and densities. Leave pockets for shafts of sunlight.
	rng.seed=23541
	for grove in [Vector4(0.,8.,17.,13.),Vector4(6.,41.,15.,7.),
			Vector4(-5.,54.,18.,9.),Vector4(-23.,72.,11.,12.)]:
		for j in int(grove.z*grove.w*.83):
			var x=grove.x+randf2(-grove.z,grove.z)
			var d=grove.y+randf2(-grove.w,grove.w)
			if not dry(x,d) or trail_distance(x,d)<2.53 or absf(d-48.)<2.8: continue
			if d<2. and absf(x)<3.: continue
			if d>38. and d<47. and x< -18.: continue
			if d>56. and absf(x-Route.center(d))<7.: continue
			if d<18. and d>6. and absf(x-Route.path_x(Route.WEST,d))<3.3: continue
			var h=randf2(6.1,15.)
			var clear=true
			for ob in spurs:
				if Vector2(ob.x-x,ob.y+d).length()<ob.z+.75:
					clear=false
					break
			if d>15. and d<21. and x> -6. and x< -1.5: clear=false
			if absf(d)<1.1 and absf(x)<9.: d=-3.
			if clear: pine(x,d,h,Route.band(d))
	for tree in [Vector3(-32.,43.,13.),Vector3(-29.,46.,15.),Vector3(-26.,46.,13.),Vector3(-23.,46.,12.),Vector3(-33.,42.,8.)]:
		pine(tree.x,tree.y,tree.z,0)
	# Screen the plunge pool from the fork. The water comes into view
	# as the western path rounds the last stand of spruce.
	for tree in [Vector3(-9.,15.4,11.8),Vector3(-10.4,17.5,13.2),Vector3(-9.75,19.5,8.5)]:
		pine(tree.x,tree.y,tree.z,0)
	batch("Mountain woods",plant_mat)
	for j in 960:
		var d=randf2(-4.,20.) if j<670 else randf2(35.,45.)
		var x=Route.center(d)+randf2(-13.,10.)
		var dist=trail_distance(x,d)
		if dist<1.17 or dist>5. or not dry(x,d): continue
		var h=randf2(.21,.84)
		var p=Vector3(x,surface_height(x,d,0)-.055,-d)
		plant(p,h*1.25,h,Rect2(.006,.78,.236,.214),randf2(-1.,1.),randf2(.62,.95),2)
	batch("Woodland grasses",plant_mat,false)
