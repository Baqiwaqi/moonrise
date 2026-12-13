extends RefCounted

# Branches in (east, up-valley) metres, from the lantern road past each porch
# and back. The footprints, the walker and the trees all use these same curves.
const BRANCHES=[
	[Vector2(-8.1,55.),Vector2(-11.,56.),Vector2(-14.,56.4),Vector2(-16.9,58.4),Vector2(-17.7,60.),Vector2(-16.1,63.),Vector2(-16.7,66.),Vector2(-16.,69.)],
	[Vector2(-18.9,94.),Vector2(-20.4,97.),Vector2(-23.7,99.3),Vector2(-25.8,101.2),Vector2(-25.2,104.6),Vector2(-23.,106.8),Vector2(-22.,111.),Vector2(-20.4,114.)],
	[Vector2(-8.1,55.),Vector2(-7.3,58.),Vector2(-5.6,60.),Vector2(-5.3,62.)]
]
const ROUTES=["Mirrorwater Pier","Emberfall Lodge","Pinewatch Bend","Snowfinch Hollow"]
const DESCRIPTIONS=["Walk out over the water and watch the falls.","Follow the shoreline to a warm fire.","Climb through the firs above the lodge.","Pass the Singing Stones on the high forest trail."]
const GOALS=[Vector2(-16.5,28.),Vector2(-15.6,43.),Vector2(-17.7,60.),Vector2(-25.2,104.6)]
const OFFSET=10
var curves=[]
var paths=Image.create(320,624,false,Image.FORMAT_R8)

func _init():
	for pts in BRANCHES:
		var curve=Curve2D.new()
		curve.bake_interval=.4
		for i in pts.size():
			var handle=(pts[mini(i+1,pts.size()-1)]-pts[maxi(i-1,0)])/6.
			curve.add_point(pts[i],-handle,handle)
		curves.append(curve)
		for p in curve.get_baked_points():
			var q=(p-Vector2(-36,44))*8.
			for y in range(int(q.y)-13,int(q.y)+14):
				for x in range(int(q.x)-13,int(q.x)+14):
					var weight=1.-smoothstep(4.,13.,Vector2(x+.5,y+.5).distance_to(q))
					if weight>paths.get_pixel(x,y).r: paths.set_pixel(x,y,Color(weight,0.,0.))

func weight(x,d):
	var u=floori((x+36.)*8.)
	var v=floori((d-44.)*8.)
	if u<0 or v<0 or u>=320 or v>=624: return 0.
	return paths.get_pixel(u,v).r

func reserve(land):
	for curve in curves:
		for point in curve.get_baked_points():
			land.leave_open(point,1.3)

func frame_trails(land):
	# Tall stands at the turns and lower saplings where the view opens out.
	var state=land.rng.state
	land.rng.seed=8208
	for tree in [
			Vector3(-36.4,19.,6.),Vector3(-38.,20.,10.),Vector3(-39.,22.,7.),
			Vector3(-39.,27.,8.5),Vector3(-38.3,28.,5.),Vector3(-38.,31.,6.),
			Vector3(-33.,40.,9.2),Vector3(-35.,41.,11.4),Vector3(-32.,41.,6.7),
			Vector3(-23.,91.,8.6),Vector3(-24.4,94.,10.4),Vector3(-25.8,94.7,7.),
			Vector3(-21.7,100.8,6.8),Vector3(-21.5,102.7,4.7),Vector3(-20.,102.,9.4),
			Vector3(-29.5,100.,8.8),Vector3(-31.8,101.,12.),Vector3(-28.9,102.2,5.1),
			Vector3(-32.8,108.,9.5),Vector3(-30.8,111.,8.4),Vector3(-25.1,112.3,5.8),
			Vector3(-13.6,56.9,3.8),Vector3(-12.4,60.,6.2),Vector3(-11.,61.2,4.7)]:
		land.pine(tree.x,tree.y,tree.z,land.Route.band(tree.y))
	land.batch("Winter groves",land.plant_mat)
	for curve in curves:
		for i in 97:
			var p=beside(curve,land.randf2(0.,curve.get_baked_length()),land.randf2(1.37,2.7)*(1. if i%2 else -1.))
			var h=land.randf2(.21,.62)
			var pos=Vector3(p.x,land.surface_height(p.x,p.y,land.Route.band(p.y))-.05,-p.y)
			land.plant(pos,h*1.25,h,Rect2(.006,.78,.236,.214),land.randf2(-1.,1.),land.randf2(.69,.93),2)
	land.batch("Forest verges",land.plant_mat,false)
	land.rng.state=state

# Keep the original eight texels per metre. The green channel shades
# snow around trunks, so it costs no additional terrain texture lookup.
func woodland_map(roots):
	var origin=Vector2(-60.,-20.)
	var mask=Image.create(960,1360,false,Image.FORMAT_RG8)
	var trails=paths.duplicate()
	trails.convert(Image.FORMAT_RG8)
	mask.blit_rect(trails,Rect2i(Vector2i.ZERO,paths.get_size()),Vector2i((Vector2(-36.,44.)-origin)*8.))
	for root in roots:
		var q=(Vector2(root.x,root.y)-origin)*8.-Vector2(.5,.5)
		var radius=4.+root.z*19.
		# Keep a clear border so clamped UVs stay lit beyond the valley.
		for y in range(maxi(1,ceili(q.y-radius)),mini(mask.get_height()-1,floori(q.y+radius)+1)):
			for x in range(maxi(1,ceili(q.x-radius)),mini(mask.get_width()-1,floori(q.x+radius)+1)):
				var r=Vector2(x,y).distance_squared_to(q)/(radius*radius)
				if r>=1.: continue
				var shade=(1.-r)*(1.-r)/(1.+5.*r)
				var col=mask.get_pixel(x,y)
				if shade>col.g: mask.set_pixel(x,y,Color(col.r,shade,0.))
	return mask

func build(g,road):
	frame_trails(g.landscape)
	road.start_batch()
	var first=road.lanterns.size()
	g.winter.ground.set_shader_parameter("woodland",ImageTexture.create_from_image(woodland_map(g.landscape.roots)))
	for j in curves.size():
		var curve=curves[j]
		for step in [[3.5,9.,15.],[3.3,9.3,14.6,20.2],[4.]][j]:
			var p=beside(curve,step,-1.62 if j==0 else 1.65)
			# Keep the approach to the bells clear down the centre.
			if j==2: p.x=-3.22
			road.lantern(g.landscape,ground(g,p))
	# Short runs of uneven split rail follow the outside of each bend.
	for section in [[0,2.,1.],[1,5.,-1.],[1,14.4,-1.]]:
		var curve=curves[section[0]]
		var prev
		for i in 4:
			var p=ground(g,beside(curve,section[1]+1.45*i,section[2]*1.65))
			var h=.73+.07*sin(2.*i)
			road.plank(p+Vector3.UP*(h*.5-.07),Vector3(.138,h+.22,.15),Color("603b36"),.37*i)
			road.plank(p+Vector3.UP*(h+.077),Vector3(.18,.105,.185),Color("dce7ff"),.37*i)
			road.block(g.landscape,p,.21,h)
			if i:
				for y in [.27,.58,.64]:
					g.town.square.beam(prev+Vector3.UP*y,p+Vector3.UP*y,.066 if y>.6 else .095,Color("d2e0fa") if y>.6 else Color("754839"))
			prev=p
	road.finish_batch("Forest paths")
	road.Spirit.halos(road,road.lanterns.slice(first))

func ground(g,p):
	return Vector3(p.x,g.walking_height(p.x,p.y),-p.y)

func beside(curve,offset,side):
	var dir=(curve.sample_baked(offset+.18)-curve.sample_baked(offset-.18)).normalized()
	return curve.sample_baked(offset)+Vector2(dir.y,-dir.x)*side
