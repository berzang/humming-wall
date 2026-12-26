class_name Memories
extends RefCounted
## Runa's memories of Aren. Morvath stole them and hid them in three places:
## the Shadow Warden and the Crystal Raven guard two of them, the third one comes back on the ride with Ember.
## Runa tells every memory herself.
##
## actors: who stands in the scene. "frames" is a file in resources/anim (or "runa"), x is the place on the
## screen (0-640), "to" is where the actor walks during the scene ("time" seconds), "by_line" changes the
## animation with every line, "flip" looks left.

const ORDER := ["warden", "ember", "raven"]

const ALL := {
	"ember": {
		"title": "The Ride",
		"picture": "moon",
		"actors": [
			{"frames": "nightmare", "anim": "gallop", "x": 110, "to": 540},
		],
		"lines": [
			"I had never seen the sea. So he borrowed the captain's horse. He did not ask the captain.",
			"I fell asleep on the way home.",
			"It took us until morning. He rode slowly, so I would not wake up.",
		],
	},
	"warden": {
		"title": "The Dance",
		"picture": "castle",
		"actors": [
			{"frames": "hero", "anim": "idle", "x": 278},
			{"frames": "runa", "x": 345, "flip": true, "pose": "dance"},
		],
		"lines": [
			"The night we met, there was a ball in the castle. Nobody had invited us.",
			"We danced in the empty hall next to it. He stepped on my foot eleven times. I counted.",
			"I hoped the song would never end.",
		],
	},
	"raven": {
		"title": "The Promise",
		"picture": "graveyard",
		"actors": [
			{"frames": "hero", "anim": "kneel", "x": 280},
			{"frames": "runa", "x": 350, "flip": true},
		],
		"lines": [
			"My mother forgot my father before she died. I asked him: \"What if I forget you one day?\"",
			"He said: \"Then I will come and tell you who I am. Every time.\"",
			"That was our oath. The only one we ever needed.",
		],
	},
}


static func has(id: String) -> bool:
	return Game.flags.has("memory:" + id)


static func count() -> int:
	return ORDER.filter(has).size()


static func complete() -> bool:
	return count() == ORDER.size()


## Text for the pause menu.
static func journal() -> Array:
	var lines := []
	for id: String in ORDER:
		if has(id):
			for line: String in ALL[id]["lines"]:
				lines.append([ALL[id]["title"], line])
	if lines.is_empty():
		lines.append(["Runa's memories", "None yet. Morvath hid them in three places."])
	elif not complete():
		lines.append(["Runa's memories", "%d of %d. The others are still out there." % [count(), ORDER.size()]])
	return lines
