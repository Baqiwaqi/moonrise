extends RefCounted

# Each encounter has a greeting and two questions with their replies. Pick
# the conversation on arrival so the words stay put while a panel is open.
static func meet(g):
	var s=g.story
	var town=g.town
	var again=s.returning_guest
	match s.speaker:
		0:
			var hello="You found our little stretch of blue ice. Shall we skate a lap?"
			if s.lap>0.: hello="%.2f seconds! I had to take my mittens off to stop the watch."%s.lap
			elif again: hello="Another turn together? I’ll take the outside edge."
			return [hello,"How do you turn?","Let go before the bend. Coast a moment, then lean into the new direction.",
				"Why seven lights?","One for every porch in the high valley. We skate past them each Christmas Eve."]
		1:
			var hello="Listen. When the wind drops, you can hear the lake singing under our blades."
			if s.restored: hello="See that little gold star in the ice? It’s the light from Emberfall."
			elif again: hello="I saw a flash of gold under the pier while you were away."
			return [hello,"What’s that glow?","The gold fish follow a warm current from the falls. Watch them from the pier.",
				"Where’s the old light?","Above the lodge. Ivo’s sister used to light it when the far trail disappeared in the snow."]
		2:
			if s.restored:
				var done="I left your letter with Pip. He’s been guarding it with both paws."
				return [done if s.finished(g) else "Seven letters delivered! There’s one left in my pocket. It’s for you.",
					"May I read it?","“To the skater who lit the way home. We saved you the first slice of Christmas cake.”",
					"Who signed it?","Seven families. Even the twins at Bluebell put their mitten prints on it."]
			if s.lap>0.:
				return ["I can see the lake crossing now. All we need is a light on the pass.",
					"What’s left?","Ivo’s waiting at Emberfall. Take him the lens." if s.high>0 else "Climb the frozen falls for a lens. Ivo’s waiting at Emberfall.",
					"Who’s waiting?","My little brothers at Bluebell. They take turns at the window every Christmas Eve."]
			return ["Still carrying those letters. Will you show me the crossing?" if again else "I’ve got seven letters in this coat. I promised I’d get them up the pass by morning.",
				"Need a hand?","Trace our old lantern route on the ice. I’ll follow the line while it’s still bright.",
				"How do I go faster?","Push hard on the straights. Save a little breath for the last turn."]
		3:
			var hello="My sister kept the light burning up here for forty winters. Tonight the glass is dark."
			var tip="Gather the seven lights on Mirrorwater and climb Glassfall for a new lens."
			if s.restored:
				var thanks="I heard the twins whistling my sister’s tune all the way up the pass."
				return [thanks if s.finished(g) else "Look up at the chimney. Teo can find the way through the pass now.",
					"Tell me about her.","My sister waited for the last skater every evening. Even if it meant missing supper.",
					"Can I stay a while?","Of course. Take a seat by the fire. The first light on the lake is worth waiting for."]
			if s.ready_to_light(): hello="There’s the lens. And every light from the lake! Shall we light it together?"
			elif s.high>0:
				hello="A new lens! We just need enough light to fill it."
				tip="Lace up at the pier. Skate through all seven lights in one lap, then come back here."
			elif s.lap>0.:
				hello="You caught the lights. I can feel the warmth through my mittens."
				tip="Climb Glassfall beside the fire. There’s clear ice for a new lens right at the top."
			elif again: hello="I’ve kept the kettle on. Any luck out there?"
			return [hello,"Tell me about her.","She’d wait for the last skater to come home. Even if it meant missing supper.",
				"Light the beacon" if s.ready_to_light() else "How can I help?",tip]
		4:
			var book=g.trial.book
			var hello="Up here we can see the whole lake. One light’s missing over Emberfall."
			var tip="Catch a gold star, jump, then tap Shift in the air. Let go of Space to land."
			if s.restored: hello="That new light reaches all the way up here. I use it to line up my landing."
			if book.total()>0:
				hello="You’ve earned %d of our nine marks. Ready for another flight?"%book.total()
				var i=maxi(g.trial.course,0)
				if not book.badges[i]&2: tip="Try %s in %.0f seconds. Cut inside on the turns and save a star for the gap."%[book.NAMES[i],book.PAR[i]]
				elif not book.badges[i]&4: tip="Take the outer islands on %s and bring back every star."%book.NAMES[i]
				else: tip="All three marks on %s! Use 1, 2 or 3 at the gate to change courses."%book.NAMES[i]
			return [hello,"Any flying tips?",tip,"What about the light?",
				"I saw Teo reach the pass just before dawn. You did it." if s.restored else "The old beacon went dark in the storm. Ivo’s still out there by the fire."]
		5:
			var hello="I learnt this tune from Ivo’s sister. She used to whistle it while she worked."
			if town.rounds==7: hello="The middle branches are glowing. Shall we try a fresh tune, all seven notes by heart?"
			elif town.rounds>0: hello="I remember you! You got to %d notes last time. Shall we add one more?"%town.rounds
			elif again: hello="Warm your hands. We’ll start with three notes again."
			return [hello,"A little slower?","Of course. Choose Play now and I’ll leave a longer pause between notes.",
				"Any tricks?","Sing the first three back to yourself. Each round I only add one note at the end."]
		_:
			var hello="I keep a spare lantern for anyone caught out after dark."
			if town.fastest>0.: hello="%.2f seconds across my meadow! Think you can beat your own tracks?"%town.fastest
			elif again: hello="Back for a run? I’ve filled all seven with fresh oil."
			return [hello,"Which way first?","Start with the lantern just ahead. Sweep round the outside and save the middle for last.",
				"Where do they go?","Every porch is shining. You’ve found all seven." if town.visited.size()==7 else "One for each mountain cabin. Look for smoke between the trees."]
