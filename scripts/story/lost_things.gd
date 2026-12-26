class_name LostThings
extends RefCounted
## Small side quests: three people have forgotten something important. Find the thing that belongs to them,
## bring it back, and they remember. Each one gives a heart shard.
## Rooms place the person with "lost": [id, x, y] and the thing with "thing": [id, x, y] (rooms.gd).

const ALL := {
	"horn": {
		"thing": "Old Horn",
		"ask": ["I came out here to do something. I have been standing here ever since.",
			"There was something in my hand. I put it down, somewhere high, where you can see the hills."],
		"thanks": ["My horn! I blow it when the wagons come home, so nobody has to wait in the dark.",
			"Listen. They will hear it all the way to the sea."],
	},
	"toy": {
		"thing": "Wooden Horse",
		"ask": ["I am waiting for my son. He comes on the next wagon. Or was it my father?",
			"He is afraid of the cells below the castle. Or was that me?"],
		"thanks": ["A wooden horse... Tom. His name is Tom. I have a son, and his name is Tom!",
			"Thank you. I will say it every day, so it stays."],
	},
	"flower": {
		"thing": "Dried Flower",
		"ask": ["Someone planted these for somebody else. You can tell. Look how straight the rows are.",
			"One flower is missing from this row. I think it was taken down to the mine."],
		"thanks": ["I planted them. It was me. They were for my wife. She worked in the mine.",
			"Mira. Her name was Mira. It is good to miss someone again."],
	},
}


static func found(id: String) -> bool:
	return Game.flags.has("thing:" + id)


static func returned(id: String) -> bool:
	return Game.flags.has("returned:" + id)
