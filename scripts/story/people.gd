class_name People
extends RefCounted
## The people of the town: who was taken, who was left behind, and what they say.
##
## Story: crystals grow out of living people in Morvath's mine and keep him alive. His soldiers have now taken
## everyone who can work. But they came for one: Runa, whom Aren wants to marry tomorrow. She hung in the wall as a child and got away.
## Everybody else goes dark after some years, her crystal never does: with her Morvath would live for ever. She hides the mark under
## a glove; Bram saw it and told them. Aren was out hunting. He goes down to bring them home and learns her secret on the way.

## Everyone Aren can bring home. A street lamp burns again for each of them.
const TAKEN := {
	"smith": "Hob, the smith",
	"healer": "Wenna, the healer",
	"fiddler": "Jory, the fiddler",
	"archer": "Edda, the archer",
	"mila": "Mila, seven years old",
}

const LENNY_FIRST := [
	"Aren! You are alive. Thank God you were out hunting.",
	"They came at sunset, with wagons. Morvath's soldiers. They went straight to Runa's door, as if they knew it.",
	"Then they took everyone who can work. Hob, Wenna, even little Mila.",
	"Me they left here. Too old to be useful, they said. The wagons went past the graveyard, up to the castle.",
	"I still have my shop, lad. Bring me what you find, and I will help you as well as I can.",
]


static func freed() -> int:
	return TAKEN.keys().filter(func(id: String) -> bool: return Game.flags.has("freed:" + id)).size()


## The last talk in the street, when the two are home again.
static func last_words() -> Array:
	var lines := []
	if freed() == TAKEN.size():
		lines.append(["Runa", "Look. Every lamp in the street is burning."])
		lines.append(["Aren", "One for each of them. Nobody is missing."])
	else:
		lines.append(["Runa", "Some of the lamps are dark."])
		lines.append(["Aren", "I could not find everybody. I looked, Runa."])
	if Game.flags.has("tobin_crystal"):
		lines.append(["Marta", "And Tobin?"])
		lines.append(["Aren", "He is not cold any more. He said good evening, Marta."])
	lines.append(["Runa", "Nobody knows the names of all the others in the wall. But I hung beside them. I can count them."])
	lines.append(["Runa", "First one light for each of them. So that they find the way. Then we two."])
	return lines


## Under the arch: the last oath.
static func vows() -> Array:
	return [
		["Lenny", "Well? I have been waiting since this morning, and I am old."],
		["Aren", "I swore to bring you home. That oath is done. This is the last one: where you are, I will be."],
		["Runa", "And I swear that I will hide nothing from you any more. Not even how badly you dance."],
		["Lenny", "Good. Then it is done."],
	]


## Text for the pause menu.
static func journal() -> Array:
	var lines := []
	var missing := []
	for id: String in TAKEN:
		if not Game.flags.has("freed:" + id):
			missing.append(Lang.t(TAKEN[id]))
	missing.append("Runa")
	lines.append(Lang.t("Still missing: %s.") % ", ".join(missing))
	return lines


static func speaker(who: String) -> String:
	return {"marta": "Marta", "healer": "Wenna", "bram": "Bram", "mila": "Mila", "smith": "Hob", "fiddler": "Jory", "archer": "Edda"}.get(who, who)


static func picture(who: String) -> String:
	return {"marta": "woman", "healer": "healer", "mila": "mila", "smith": "bearded", "fiddler": "hatman", "archer": "archer", "bram": "bram"}.get(who, "woman")


## The first words after the lock is broken.
static func freed_lines(who: String) -> Array:
	match who:
		"healer":
			return [["Wenna", "Aren? I heard steps and thought it was him again."],
					["Aren", "Who?"],
					["Wenna", "The Warden. He looks at us, one after the other. The strong ones go down to the mine. The others go to 'the wall'."],
					["Wenna", "Nobody comes back from the wall. But Runa he did not sort. He pulled up her sleeve, and he smiled. Hurry."]]
		"mila":
			return [["Mila", "Aren! I lost my shoe."],
					["Aren", "I saw it. It is waiting for you in the street. How did you get up here?"],
					["Mila", "I hid. The big one said I am too small for anything. He said: 'The wall.' I do not want to go to the wall."],
					["Aren", "You are going home. Follow the tunnel, and do not stop."]]
		"smith":
			return [["Hob", "They let me mend their tools. A smith they do not put into the wall so quickly."],
					["Aren", "What is this blue stuff, Hob? What do they dig for?"],
					["Hob", "Dig? We do not dig it out, lad. We only cut it back when it grows. Look closely at it. No. Do not look closely."],
					["Hob", "Take my pick. It breaks crystal, and it holds in any wall. I will light the forge at home. Come and see me."]]
		"fiddler":
			return [["Jory", "Shh. Do you hear them? They hum. All of them, in the walls. The same three notes."],
					["Aren", "Can you walk?"],
					["Jory", "I can run. And when I am home I will play until I do not hear it any more."]]
		"archer":
			return [["Edda", "Took you long enough. I taught you to track better than that."],
					["Aren", "Where is Runa?"],
					["Edda", "She broke a guard's nose, and nobody dared to hit her back. The Raven carried her up to him like a crown."],
					["Edda", "He needs her alive. That is the only good news I have for you."],
					["Edda", "Draw from the back, not from the arm. You will be faster. Now go!"]]
	return [["Aren", "Go home. The way is free."]]


## What they say depends on what has happened.
static func lines(who: String) -> Array:
	match who:
		"marta":
			if Game.flags.has("tobin_crystal"):
				return ["He spoke to you? What did he say?", "...Good evening. Yes. That is what he always said when he came home.", "Thank you, Aren. Now I can stop waiting."]
			if Game.flags.has("freed:mila"):
				return ["The little one eats like a wolf. The house is not so quiet any more.", "If they lied about the coffin, they lied about everything. Find my Tobin."]
			if Game.flags.has("wall:graveyard"):
				return ["Empty? But I stood there when they put him into the ground.", "Seven years I have talked to an empty box. Then where is my Tobin, Aren?"]
			if Game.flags.has("talked:marta"):
				return ["Tobin's grave is under the stone arch. Look at it for me when you go past."]
			Game.flags["talked:marta"] = true
			return ["They took my neighbours the way they took my Tobin. Seven years ago he went to work in that mine.",
					"The roof fell on him, they told me. They had already nailed the coffin shut. I was not allowed to look.",
					"You will pass the graveyard. He lies under the stone arch. Say good evening to him from me."]
		"healer":
			return ["I heal whoever comes home. Your bag has room for one more tonic now.", "The marks on their arms, Aren. Blue, and hard as glass. I saw that once before. She asked me to tell nobody."]
		"mila":
			return ["Marta says I can sleep at her house.", "Runa gave me her bread down there. Her arm is all blue. That is a secret.", "Bring her back, please."]
		"smith":
			if Game.flags.has("tobin_crystal") and not Game.purchased.has("crystal_sword"):
				return ["Is that... from Tobin? He taught me to hold a hammer.", "Give it here. I will make something out of it that Morvath remembers."]
			return ["The forge is hot. What do you need?"]
		"fiddler":
			return ["The town is too quiet, so I play. Loudly.", "Tell Runa I have learned the waltz. The one for your wedding."]
		"archer":
			return ["I carved you more arrows. Do not leave them in every wall.", "If the rope is thin, shoot the rope. If the man is thick, shoot the rope above him."]
		"bram":
			if Game.flags.has("talked:bram"):
				return ["Do not look at me like that. You have nobody who coughs at night."]
			Game.flags["talked:bram"] = true
			return [["Bram", "Aren. I hoped it would not be you."], ["Aren", "Bram? You are not in chains."],
					["Bram", "I saw Runa's arm at the river. Blue up to the elbow. He has been looking for that arm for fifteen years."],
					["Bram", "I told them where she lives. For that they left my wife and my boys alone. That was the price."],
					["Aren", "You were invited to our wedding."], ["Bram", "...Yes."],
					["Bram", "The church is behind this post. I will not stop you. I will not help you either. I am so tired, Aren."]]
	return ["..."]
