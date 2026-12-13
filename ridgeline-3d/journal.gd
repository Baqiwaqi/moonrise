extends RefCounted

# A pitch is scored only once per move. The best complete ascent of each
# wall goes into the journal, independent of the current walk.
const Route=preload("res://route.gd")
const SAVE="user://alpine-journal.cfg"
var save_path=""
const MOVE=100
const PRECISE=50
const FLAKE=50
const CLEAN=200
const PLACES=["Lago Aureo","Larch Refuge","Falcon Arête","Windgap Ridge","Prato Alto","Sunspire"]
var best=[0,0,0]
var clean=[false,false,false]
var lines=[[],[],[]]
var places=0
var outing=[0,0,0]
var moves=[]
var points=0
var precise=0
var misses=0
var streak=0
var gained=0
var improved=false
var save_error=false
var finished=false

func _init(path=SAVE):
	save_path=path

static func maximum(wall):
	return Route.STEPS[wall]*(MOVE+PRECISE)+Route.FORKS[wall].size()*FLAKE+CLEAN

func total(scores):
	return scores[0]+scores[1]+scores[2]

func begin():
	finished=false
	moves.clear()
	points=0
	precise=0
	misses=0
	streak=0
	gained=0
	improved=false

func land(index,perfect,hard):
	gained=0
	if index!=moves.size()+1: return
	gained=MOVE+(PRECISE if perfect else 0)+(FLAKE if hard else 0)
	streak+=1
	if perfect: precise+=1
	points+=gained
	moves.append((1 if perfect else 0)+(2 if hard else 0))

func slip():
	streak=0
	misses+=1
	gained=0

func finish(wall):
	if finished or moves.size()!=Route.STEPS[wall]: return
	finished=true
	if misses==0:
		points+=CLEAN
		clean[wall]=true
	outing[wall]=maxi(outing[wall],points)
	improved=points>best[wall]
	if improved:
		best[wall]=points
		lines[wall]=moves.duplicate()
	write()

func discover(bits):
	if (bits|places)==places: return
	places|=bits
	write()

func read():
	var f=ConfigFile.new()
	if save_path.is_empty() or not FileAccess.file_exists(save_path): return
	if f.load(save_path)!=OK:
		save_error=true
		return
	places=int(f.get_value("walk","seen",0))&63
	for i in 3:
		var key=Route.CRAGS[i]
		var line=f.get_value(key,"moves",[])
		if not line is Array or line.size()!=Route.STEPS[i]: continue
		var valid=true
		for mark in line:
			if not mark is int or mark<0 or mark>3: valid=false
		if not valid: continue
		lines[i]=line
		best[i]=clampi(int(f.get_value(key,"best",0)),0,maximum(i))
		clean[i]=bool(f.get_value(key,"clean",false))

func write():
	if save_path.is_empty(): return
	var f=ConfigFile.new()
	f.set_value("walk","seen",places)
	for i in 3:
		f.set_value(Route.CRAGS[i],"best",best[i])
		f.set_value(Route.CRAGS[i],"clean",clean[i])
		f.set_value(Route.CRAGS[i],"moves",lines[i])
	save_error=f.save(save_path+".tmp")!=OK or DirAccess.rename_absolute(save_path+".tmp",save_path)!=OK
