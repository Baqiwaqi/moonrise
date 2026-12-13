extends RefCounted

const NAMES=["First light","The drifting isles","Thin ice"]
const PAR=[17.,22.,26.]
# x, forward distance, height, radius, feature. The branches rejoin at flags.
# Gold pieces reward detours. White flags are safe checkpoints.
const PATHS=[
[
[0,0,0,3.55,"start"],[0,6.7,0,2.4,"gem"],[2,13,.4,2.35,"plain"],
[5,19,.7,2.2,"gem"],[-2.65,19,1,1.9,"plain"],
[.6,25,1.3,2.8,"flag"],[-3,31,1.6,2.25,"plain"],[-5.4,37.3,1.3,2.3,"gem"],
[-1.4,43,3.75,2.45,"ledge"],[3,48.5,4.,2.55,"flag"],
[7,54,4.2,2.1,"gem"],[-1.05,57.4,3.95,1.86,"plain"],[3,61,3.6,2.15,"plain"],
[-.4,67,3.8,2.1,"gem"],[0,76,3.1,3.6,"gate"]
],[
[0,0,0,3.55,"start"],[-2,7,.2,2.12,"plain"],[-2,14,.4,2.1,"drift"],
[3,20,0.,1.95,"gem"],[-5.5,21,-.5,2.02,"plain"],[-1,27,.2,2.6,"flag"],
[3,32.8,2.5,2.1,"ledge"],[6,39,2.5,1.92,"drift_gem"],[2,45,2.6,1.94,"drift"],
[-2,51,2.45,2.6,"flag"],[-6,57,2.5,1.95,"gem"],[1.6,60.7,2.7,1.87,"plain"],
[-3,64,3.,2.05,"drift"],[1,70,2.4,1.9,"gem"],[5,76,2.3,2.55,"flag"],
[4,83,4.7,2.18,"ledge"],[0,90,4.4,2.05,"drift_gem"],[0,99,3.6,3.6,"gate"]
],[
[0,0,0,3.55,"start"],[0,7,.55,2.17,"ice"],[3,13,1.,1.97,"ice_gem"],
[6.1,19.5,1.,1.91,"ice"],[1.9,25.6,1.3,2.7,"flag"],
[-1,31.9,3.72,2.1,"ledge"],[-5,37.5,3.95,1.9,"drift_gem"],[2,39,3.45,1.77,"ice"],
[-2,45,3.44,1.75,"ice"],[2,51,3.45,1.81,"drift"],[3.5,58,3.23,2.62,"flag"],
[7,64,3.4,1.83,"ice_gem"],[-1.3,66.45,3.63,1.85,"plain"],[3,70.6,3.5,1.77,"ice"],
[-2,76.8,3.2,1.84,"drift_gem"],[-5,82.7,3.63,2.7,"flag"],
[-2,88.8,6.1,2.1,"ledge"],[2,94.7,5.9,1.92,"ice"],[3,101.7,5.85,1.8,"drift_gem"],
[-1.4,108,5.7,1.95,"ice"],[0,117,5.,3.6,"gate"]
]]
const FILE="user://sky-trials.cfg"
const SAMPLE=.08
var record=[0.,0.,0.]
var flags=[{},{},{}]
var badges=[0,0,0]
var echoes=[PackedVector3Array(),PackedVector3Array(),PackedVector3Array()]
const SILKS=["Honey","Glacier","Rose","Aurora"]
var style=0
var saved=true

func total():
	var count=0
	for marks in badges:
		for i in 3: count+=(marks>>i)&1
	return count

func unlocked():
	return floori(total()/3.)

func load_records():
	var data=ConfigFile.new()
	if data.load(FILE)!=OK: return
	for i in NAMES.size():
		var section=NAMES[i]
		var best=data.get_value(section,"best",0.)
		var stars=data.get_value(section,"marks",0)
		var replay=data.get_value(section,"replay",PackedVector3Array())
		if best is float and is_finite(best) and best>0.: record[i]=roundi(best*100.)/100.
		var splits=data.get_value(section,"flags",{})
		if splits is Dictionary:
			for id in splits:
				if not id is int or id<0 or id>=PATHS[i].size() or PATHS[i][id][4]!="flag": continue
				var stamp=splits[id]
				if stamp is float and stamp>0. and stamp<=record[i]: flags[i][id]=stamp
		if stars is int: badges[i]=stars&7
		if replay is PackedVector3Array and replay.size()<=4500: echoes[i]=replay

	var choice=data.get_value("wings","style",unlocked())
	if choice is int: style=clampi(choice,0,unlocked())

func finish(i,time,all_gems,trace,persist,splits={}):
	var previous=unlocked()
	var best=record[i]==0. or time<record[i]
	if best:
		record[i]=time
		echoes[i]=trace.duplicate()
		flags[i]=splits.duplicate()
	badges[i]|=1
	if time<=PAR[i]: badges[i]|=2
	if all_gems: badges[i]|=4
	if unlocked()>previous: style=unlocked()
	if persist: save_records()
	return best

func save_records():
	var data=ConfigFile.new()
	data.set_value("wings","style",style)
	for j in NAMES.size():
		var section=NAMES[j]
		data.set_value(section,"best",record[j])
		data.set_value(section,"marks",badges[j])
		data.set_value(section,"replay",echoes[j])
		data.set_value(section,"flags",flags[j])
	saved=data.save(FILE+".tmp")==OK and DirAccess.rename_absolute(FILE+".tmp",FILE)==OK
