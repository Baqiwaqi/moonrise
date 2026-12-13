extends RefCounted

# World coordinates throughout. The meadow uses a local origin so the lantern
# positions, bounds and overhead camera all move together.
const GATE=Vector3(6.5,25.25,-111.)
const BOWER=Vector3(-5.3,10.05,-64.)
const MEADOW=Vector3(27.,7.65,-60.)
const POST=MEADOW+Vector3(-5.1,0.,10.65)
const STOPS=[GATE+Vector3.BACK*2.,BOWER+Vector3.BACK*2.,POST+Vector3.LEFT*2.3]
const APPROACH=[Vector2(1.,104.),Vector2(-8.1,55.),Vector2(23.,41.9)]
const PLACES=["Sunspire Pass","Spruce Hollow","Foxfire Meadow"]
const HINTS=["Look right above the second climb.","Take the right fork into the spruce clearing.","Follow the amber lights beyond the wishing tree."]

# Centre, yaw, paint, height and half width. Keep the two valley routes
# and the summit approach open between the buildings.
const CABINS=[
	[Vector3(-7.65,9.4,-.14),.52,Color("af5743"),3.64,2.38],
	[Vector3(9.2,9.4,6.32),-1.09,Color("467686"),3.18,2.18],
	[Vector3(-20.,9.35,-62.),.84,Color("9e7042"),3.2,2.1],
	[Vector3(33.6,7.65,-63.7),-.48,Color("b74a37"),4.32,2.32],
	[Vector3(31.,19.35,-78.),-1.02,Color("844458"),3.46,2.15],
	[Vector3(-27.,23.7,-107.),.64,Color("4b8888"),3.22,2.1],
	[Vector3(12.1,26.24,-114.5),-.73,Color("9f4935"),3.71,2.14],
	[Vector3(26.,3.9,-24.),.29,Color("52718c"),3.14,1.92],
	[Vector3(15.,16.,-85.),-.83,Color("b76b42"),3.5,2.07]
]

# The two village houses are landmarks. The seven mountain porches are
# discovered on foot, independently of scores and festival routes.
const HUTS=[
	["Pinewatch","Take the western slope above Emberfall Lodge."],
	["Firefly House","Look beyond the bunting in Foxfire Meadow."],
	["The Red Eaves","Climb the eastern bank above the high meadow."],
	["Snowfinch","Head west from the Singing Stones, past the bend."],
	["Dawn House","Follow the smoke above the golden gate."],
	["Bluebell","Leave the fox tracks before the wishing tree."],
	["Amber Rest","Look between the east trail and the second wall."]
]

static func porch(i):
	var cabin=CABINS[i+2]
	return cabin[0]+Vector3.BACK.rotated(Vector3.UP,cabin[1])*3.04

static func clearings():
	# Each entry represents a level patch and the width of its sloping edge.
	var patches=[
		[Vector3(0,9.4,5.4),Vector2(4.5,6.),3.8],
		[Vector3(2.6,23.2,-104.85),Vector2(1.6,1.66),1.85],
		[BOWER+Vector3.BACK*2.3,Vector2(3.43,3.8),3.1],
		[GATE+Vector3.BACK*.9,Vector2(2.85,2.24),2.65],
		[MEADOW+Vector3.BACK*5.,Vector2(9.55,7.15),4.6]]
	for c in CABINS:
		patches.append([c[0],Vector2.ONE*3.1,2.6])
	return patches
