extends RefCounted
# Ground coordinates use positive distance up the valley, like Route.
const Route=preload("res://route.gd")
const STEP=.6
const PLACES=[Vector2(-16.5,28),Vector2(-15.6,43),Vector2(-9.46,85.),Route.PEAK]
const NAMES=["Mirrorwater","Emberfall Lodge","The Singing Stones","Moonrise"]
var woods=preload("res://moonrise/woods.gd").new()
var grid=AStarGrid2D.new()
var path=PackedVector2Array()
var cursor=0
var touring=false
var returning=false
var found=[false,false,false]
var destination=-1
var last_place=-1
var named_at=-50.
var stalled=0.

func clear():
	stop()
	found.fill(false)
	last_place=-1
	named_at=-50.

func stop():
	path.clear()
	cursor=0
	destination=-1
	touring=false
	returning=false
	stalled=0.

func build(game):
	grid.region=Rect2i(-98,-26,197,276)
	grid.cell_size=Vector2.ONE*STEP
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	# Lay out the trails once, then cut out rock, trees, shore and cliff faces.
	for z in range(grid.region.position.y,grid.region.end.y):
		var d=z*STEP
		# The winter village opens onto a straight lane between the sign and fir.
		var main=0. if d<0. else Route.center(d)
		var west=Route.path_x(Route.WEST,d)
		var east=Route.path_x(Route.EAST,d)
		for n in range(grid.region.position.x,grid.region.end.x):
			var id=Vector2i(n,z)
			var x=n*STEP
			var pier=game.on_pier(x,d) and x>=game.Scenery.TIP+.25 and absf(d-28.)<.85
			var blocked=absf(x)>58. or (absf(x+17.)<3.19 and absf(d-47.)<2.77)
			if not pier and absf(x+24.)<15. and absf(d-28.)<16.: blocked=blocked or Route.lake(x,d)<1.07
			for i in 3:
				if absf(d-Route.WALLS[i])>3.: continue
				if Route.face(x,i)>.008 and d>minf(Route.WALLS[i]-.91,Route.lip(x,i)-.3) and d<maxf(Route.WALLS[i]+.5,Route.lip(x,i)+.8):
					blocked=true
			if blocked:
				grid.set_point_solid(id)
				continue
			var delta=absf(main-x)
			if d>=4.: delta=minf(delta,absf(west-x))
			if d>=10.: delta=minf(delta,absf(east-x))
			if absf(d-28.)<.86 and x< -7. and x>=-17.: delta=0.
			if absf(d-43.)<1. and x< -12. and x> -16.: delta=minf(delta,.6)
			grid.set_point_weight_scale(id,1.+2.7*smoothstep(.32,2.4,delta)*(1.-woods.weight(x,d)))
	for ob in game.landscape.obstacles:
		if absf(ob.z+28.)<1.55 and ob.x<game.Scenery.SHORE and ob.x>game.Scenery.TIP: continue
		var p=Vector2(ob.x,-ob.z)
		var center=Vector2i((p/STEP).round())
		var r=ceili((ob.y+.26)/STEP)
		for i in range(-r,r+1):
			for j in range(-r,r+1):
				var id=center+Vector2i(i,j)
				if grid.is_in_boundsv(id) and (Vector2(id)*STEP).distance_to(p)<ob.y+.26: grid.set_point_solid(id)

func nearest(p):
	var origin=Vector2i((p/STEP).round())
	var best=origin
	var distance=INF
	for r in 12:
		for i in range(-r,r+1):
			for j in range(-r,r+1):
				if maxi(absi(i),absi(j))!=r: continue
				var id=origin+Vector2i(i,j)
				if not grid.is_in_boundsv(id) or grid.is_point_solid(id): continue
				var delta=p.distance_squared_to(Vector2(id)*STEP)
				if delta<distance:
					distance=delta
					best=id
		if distance<INF: break
	return best

func plan(p,goal):
	cursor=0
	stalled=0.
	path=grid.get_point_path(nearest(p),nearest(goal))
	return not path.is_empty()

func scenic(g,i):
	g.waypoints.lake.clear()
	if g.hearth.active: g.hearth.leave(g)
	g.open("")
	g.follow.clear()
	g.town.thread.clear()
	g.town.clue=-1
	g.town.turn_time=0.
	g.look_until=g.clock
	stop()
	destination=woods.OFFSET+i
	var p=g.hiker.position
	touring=plan(Vector2(p.x,-p.z),woods.GOALS[i])
	if not touring: stop()

func tour(p):
	stop()
	destination=found.find(false)
	if destination<0: destination=3
	touring=plan(p,PLACES[destination])
	if not touring: stop()

func rejoin(p,band):
	var low=Route.START if band==0 else Route.WALLS[band-1]+1.5
	var high=132. if band==3 else Route.WALLS[band]-2.5
	var d=clampf(p.y+2.5,low,high)
	returning=plan(p,Vector2(Route.center(d),d))

func aim(p,look):
	# Project onto the local polyline. Looking ahead from a moving
	# point avoids a steering kick at every grid cell on a bend.
	var here=path[cursor]
	var best=INF
	for i in range(cursor,mini(path.size()-1,cursor+3)):
		var foot=Geometry2D.get_closest_point_to_segment(p,path[i],path[i+1])
		var distance=p.distance_squared_to(foot)
		if distance<best:
			here=foot
			cursor=i
			best=distance
	for i in range(cursor+1,path.size()):
		var span=path[i].distance_to(here)
		if look<=span: return here.move_toward(path[i],look)
		look-=span
		here=path[i]
	return here
