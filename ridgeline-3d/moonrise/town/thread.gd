extends RefCounted

# A separate path lets the player step off a guided walk without losing the trail.
var target=-1
var beads
var route=PackedVector2Array()
var ahead=Vector2.ZERO
var remaining=0.
var previous=Vector2.INF
var next=0.
var cursor=0

func build(square):
	var points=[]
	for i in 18: points.append([Vector3.ZERO,.55,Color("ff942c")])
	beads=square.Spirit.halos(square,points,1.24)
	clear()

func clear():
	target=-1
	route.clear()
	if beads: beads.visible_instance_count=0

func set_target(g,i):
	target=i
	route.clear()
	cursor=0
	previous=Vector2.INF
	next=0.
	update(g)

func update(g):
	if target<0: return
	if g.phase!="trail" or g.town.mode>=0 or g.town.near(g)==target:
		beads.visible_instance_count=0
		return
	var here=Vector2(g.hiker.position.x,-g.hiker.position.z)
	var stop=g.town.Sites.STOPS[target]
	var goal=Vector2(stop.x,-stop.z)
	if g.clock>=next and previous.distance_squared_to(here)>.5:
		next=g.clock+.42
		previous=here
		# Reuse the path while the player follows it. A detour replans from
		# the nearest walkable tile without touching the automatic guide.
		var gap=INF
		for i in range(maxi(0,cursor-5),mini(route.size(),cursor+10)):
			var d=route[i].distance_squared_to(here)
			if d<gap:
				gap=d
				cursor=i
		if gap>1.44:
			var grid=g.trails
			route=grid.grid.get_point_path(grid.nearest(here),grid.nearest(goal))
			cursor=0
			if route.is_empty():
				beads.visible_instance_count=0
				ahead=goal
				remaining=here.distance_to(goal)
				return
			route.append(goal)
		remaining=0.
		var count=0
		var step=1.18
		ahead=goal
		for i in range(cursor+1,route.size()):
			var segment=route[i].distance_to(route[i-1])
			remaining+=segment
			if remaining<3.6: ahead=route[i]
			if count>=18 or remaining<step: continue
			# Keep the sparks just beside the boot prints so the backpack
			# does not hide the trail on a straight stretch.
			var tangent=(route[mini(i+2,route.size()-1)]-route[maxi(i-2,0)]).normalized()
			var p=route[i]+Vector2(tangent.y,-tangent.x)*.64
			var world=Vector3(p.x,g.walking_height(p.x,p.y)+.22,-p.y)
			beads.set_instance_transform(count,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.63),world))
			step+=1.04
			count+=1
		beads.visible_instance_count=count
	elif beads.visible_instance_count==0 and route.size()>1:
		previous=Vector2.INF
