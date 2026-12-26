extends SceneTree
## Builds the animation (SpriteFrames) and TileSet resources from the images in assets/.
## Usage: godot --headless --path <project> -s res://tools/build_resources.gd
## The results can be opened and edited in the Godot editor like any other resource.

const TILE := 16
const THEMES := ["castle", "forest", "graveyard", "cave", "crystal", "storm", "town", "church"]
const PLATFORM_ROW := 4

## name: [image, frame size, first frame, last frame, frames per second, loops]
const H := Vector2i(120, 80)  ## Frame size of the hero
const HERO := {
	"idle": ["idle", H, 0, 9, 10.0, true],
	"run": ["run", H, 0, 9, 18.5, true],
	"jump": ["jump", H, 0, 2, 10.0, true],
	"jump_to_fall": ["jump_to_fall", H, 0, 1, 12.0, false],
	"fall": ["fall", H, 0, 2, 10.0, true],
	"attack_1": ["attack_1", H, 0, 2, 18.0, false],
	"attack_2": ["attack_2", H, 0, 2, 18.0, false],
	"attack_3": ["attack_3", H, 0, 2, 18.0, false],
	"block": ["block", H, 0, 0, 8.0, true],
	"block_hit": ["block", H, 1, 1, 8.0, false],
	"dash": ["dash", H, 0, 1, 12.0, true],
	"hurt": ["hurt", H, 0, 0, 5.0, false],
	"death": ["death", H, 0, 8, 12.0, false],
	"kneel": ["kneel", H, 0, 0, 5.0, true],
	"wall_slide": ["wall_slide", H, 0, 2, 8.0, true],
	"ride": ["ride", H, 0, 3, 11.0, true],
	"ride_air": ["ride_air", H, 0, 0, 5.0, true],
	"ride_attack": ["ride_attack", H, 0, 2, 14.0, false],
	"ride_shoot": ["ride_shoot", H, 0, 1, 9.0, false],
}
const M := Vector2i(92, 62)  ## Frame size of the four small monsters
const ENEMIES := {
	"goblin": {
		"idle": ["goblin_idle", M, 0, 3, 8.0, true],
		"run": ["goblin_run", M, 0, 7, 14.0, true],
		"windup": ["goblin_attack", M, 2, 5, 9.0, false],
		"attack": ["goblin_attack", M, 6, 7, 10.0, false],
		"hurt": ["goblin_take_hit", M, 0, 3, 14.0, false],
		"death": ["goblin_death", M, 0, 3, 9.0, false],
	},
	"skeleton": {
		"idle": ["skeleton_idle", M, 0, 3, 7.0, true],
		"walk": ["skeleton_walk", M, 0, 3, 7.0, true],
		"shield": ["skeleton_shield", M, 0, 3, 7.0, true],
		"windup": ["skeleton_attack", M, 1, 5, 11.0, false],
		"attack": ["skeleton_attack", M, 6, 7, 9.0, false],
		"hurt": ["skeleton_take_hit", M, 0, 3, 14.0, false],
		"death": ["skeleton_death", M, 0, 3, 8.0, false],
	},
	"mushroom": {
		"idle": ["mushroom_idle", M, 0, 3, 6.0, true],
		"windup": ["mushroom_attack", M, 1, 5, 12.0, false],
		"attack": ["mushroom_attack", M, 6, 7, 9.0, false],
		"spores": ["mushroom_spores", M, 3, 10, 12.0, false],
		"death": ["mushroom_death", M, 0, 3, 8.0, false],
	},
	"eye": {
		"fly": ["eye_flight", M, 0, 7, 12.0, true],
		"windup": ["eye_attack", M, 2, 5, 12.0, false],
		"bite": ["eye_attack", M, 6, 7, 10.0, true],
		"death": ["eye_death", M, 0, 3, 9.0, false],
	},
	"hound": {
		"walk": ["hound_walk", Vector2i(68, 48), 0, 11, 12.0, true],
		"run": ["hound_run", Vector2i(68, 48), 0, 4, 12.0, true],
		"crouch": ["hound_jump", Vector2i(68, 48), 0, 1, 8.0, false],
		"leap": ["hound_jump", Vector2i(68, 48), 2, 4, 7.0, false],
		"land": ["hound_jump", Vector2i(68, 48), 5, 5, 8.0, false],
	},
	"ghoul": {"run": ["ghoul", Vector2i(57, 60), 0, 7, 13.0, true]},
	"cultist": {
		"idle": ["cultist", Vector2i(81, 66), 0, 4, 6.0, true],
		"cast": ["cultist", Vector2i(81, 66), 5, 11, 10.0, false],
		"after": ["cultist", Vector2i(81, 66), 12, 14, 8.0, false],
	},
	"skull": {"idle": ["skull", Vector2i(48, 56), 0, 7, 10.0, true]},
}
const BOSSES := {
	"nightmare": {
		"idle": ["nightmare_idle", Vector2i(144, 96), 0, 3, 7.0, true],
		"gallop": ["nightmare_gallop", Vector2i(144, 96), 0, 3, 11.0, true],
	},
	"beast": {
		"idle": ["beast_idle", Vector2i(80, 70), 0, 5, 8.0, true],
		"breath": ["beast_breath", Vector2i(80, 70), 0, 3, 7.0, false],
		"burn": ["beast_burn", Vector2i(80, 70), 0, 3, 8.0, false],
	},
	"fire_column": {"burn": ["fire_column", Vector2i(74, 160), 0, 1, 12.0, true]},
	"sword": {"spin": ["sword", Vector2i(92, 102), 0, 2, 16.0, true]},
	"raven": {
		"idle": ["raven_idle", Vector2i(192, 176), 0, 5, 9.0, true],
		"attack": ["raven_attack", Vector2i(192, 176), 0, 7, 11.0, false],
		"dive": ["raven_attack", Vector2i(192, 176), 6, 7, 10.0, true],
	},
	"king": {
		"idle": ["king_idle", Vector2i(220, 156), 0, 7, 8.0, true],
		"windup": ["king_windup", Vector2i(220, 156), 0, 2, 8.0, false],
		"claw": ["king_claw", Vector2i(220, 156), 0, 3, 16.0, false],
		"cast": ["king_cast", Vector2i(220, 156), 0, 5, 12.0, false],
		"run": ["king_run", Vector2i(220, 156), 0, 3, 14.0, true],
		"hurt": ["king_hurt", Vector2i(220, 156), 0, 3, 6.0, true],
		"rage_idle": ["king_rage_idle", Vector2i(220, 156), 0, 7, 8.0, true],
		"rage_windup": ["king_rage_windup", Vector2i(220, 156), 0, 2, 8.0, false],
		"rage_claw": ["king_rage_claw", Vector2i(220, 156), 0, 3, 16.0, false],
		"rage_cast": ["king_rage_cast", Vector2i(220, 156), 0, 5, 12.0, false],
		"rage_run": ["king_rage_run", Vector2i(220, 156), 0, 3, 14.0, true],
		"rage_hurt": ["king_rage_hurt", Vector2i(220, 156), 0, 3, 6.0, true],
		"sleep": ["king_sleep", Vector2i(220, 156), 0, 3, 3.0, true],
		"death": ["king_death", Vector2i(220, 156), 0, 7, 4.0, false],
	},
	"morvath": {
		"idle": ["morvath_idle", Vector2i(170, 162), 0, 7, 9.0, true],
		"run": ["morvath_run", Vector2i(170, 162), 0, 7, 11.0, true],
		"windup": ["morvath_attack1", Vector2i(170, 162), 0, 2, 7.0, false],
		"claw": ["morvath_attack1", Vector2i(170, 162), 3, 7, 14.0, false],
		"cast": ["morvath_attack2", Vector2i(170, 162), 0, 7, 12.0, false],
		"death": ["morvath_death", Vector2i(170, 162), 0, 6, 7.0, false],
	},
}
const PEOPLE := {
	"lenny": {"idle": ["lenny", Vector2i(37, 65), 0, 3, 5.0, true]},
	"runa": {
		"idle": ["runa_idle", Vector2i(64, 56), 0, 7, 6.0, true],
		"walk": ["runa_walk", Vector2i(64, 56), 0, 7, 10.0, true],
		"dance": ["runa_dance", Vector2i(64, 56), 0, 7, 6.0, true],
		"glove_idle": ["runa_glove_idle", Vector2i(64, 56), 0, 7, 6.0, true],
		"glove_walk": ["runa_glove_walk", Vector2i(64, 56), 0, 7, 10.0, true],
		"blue_idle": ["runa_blue_idle", Vector2i(64, 56), 0, 7, 6.0, true],
		"blue_walk": ["runa_blue_walk", Vector2i(64, 56), 0, 7, 10.0, true],
		"bare_idle": ["runa_bare_idle", Vector2i(64, 56), 0, 7, 6.0, true],
		"bare_walk": ["runa_bare_walk", Vector2i(64, 56), 0, 7, 10.0, true],
	},
	"oldman": {"idle": ["oldman_idle", Vector2i(34, 42), 0, 7, 4.0, true], "walk": ["oldman_walk", Vector2i(34, 42), 0, 11, 10.0, true]},
	"bearded": {"idle": ["bearded_idle", Vector2i(40, 47), 0, 4, 5.0, true], "walk": ["bearded_walk", Vector2i(40, 47), 0, 5, 8.0, true]},
	"bram": {"idle": ["bram_idle", Vector2i(40, 47), 0, 4, 5.0, true], "walk": ["bram_walk", Vector2i(40, 47), 0, 5, 8.0, true]},
	"hatman": {"idle": ["hatman_idle", Vector2i(39, 52), 0, 3, 4.0, true], "walk": ["hatman_walk", Vector2i(39, 52), 0, 5, 8.0, true]},
	"woman": {"idle": ["woman_idle", Vector2i(37, 46), 0, 6, 6.0, true], "walk": ["woman_walk", Vector2i(37, 46), 0, 5, 8.0, true]},
	"healer": {"idle": ["healer_idle", Vector2i(37, 46), 0, 6, 6.0, true], "walk": ["healer_walk", Vector2i(37, 46), 0, 5, 8.0, true]},
	"archer": {"idle": ["archer_idle", Vector2i(37, 46), 0, 6, 6.0, true], "walk": ["archer_walk", Vector2i(37, 46), 0, 5, 8.0, true]},
	"mila": {"idle": ["mila_idle", Vector2i(37, 46), 0, 6, 6.0, true], "walk": ["mila_walk", Vector2i(37, 46), 0, 5, 8.0, true]},
	"echo": {"idle": ["echo", Vector2i(64, 80), 0, 6, 6.0, true]},
}
const WARDEN := {
	"idle": ["idle", Vector2i(100, 100), 0, 7, 8.0, true],
	"windup": ["attack", Vector2i(100, 100), 0, 1, 6.0, false],
	"slash": ["attack", Vector2i(100, 100), 2, 5, 14.0, false],
	"windup_2": ["attack", Vector2i(100, 100), 6, 8, 9.0, false],
	"slash_2": ["attack", Vector2i(100, 100), 9, 12, 14.0, false],
	"burst": ["burst", Vector2i(100, 100), 5, 10, 14.0, false],
	"gather": ["burst", Vector2i(100, 100), 0, 4, 8.0, false],
	"summon": ["summon", Vector2i(100, 100), 0, 4, 7.0, false],
	"death": ["death", Vector2i(100, 100), 0, 13, 11.0, false],
}
const SPIRIT := {
	"appear": ["spirit_appear", Vector2i(50, 50), 0, 5, 10.0, false],
	"idle": ["spirit_idle", Vector2i(50, 50), 0, 3, 8.0, true],
	"death": ["spirit_death", Vector2i(50, 50), 0, 4, 14.0, false],
}


func _initialize() -> void:
	var hero := HERO.duplicate()
	for angle: int in Figure.AIMS:
		hero["aim_%d" % angle] = ["shoot_%d" % angle, H, 0, 1, 9.0, false]
		hero["shoot_%d" % angle] = ["shoot_%d" % angle, H, 2, 3, 12.0, false]
	_save_frames("hero", "hero", hero)
	_save_frames("warden", "warden", WARDEN)
	_save_frames("spirit", "warden", SPIRIT)
	for group: Array in [["enemies", ENEMIES], ["bosses", BOSSES], ["people", PEOPLE]]:
		for who: String in group[1]:
			_save_frames(who, group[0], group[1][who])
	for theme: String in THEMES:
		_save_tileset(theme)
	print("RESOURCES BUILT")
	quit()


func _save_frames(file: String, folder: String, animations: Dictionary) -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for anim: String in animations:
		var a: Array = animations[anim]
		var sheet: Texture2D = load("res://assets/%s/%s.png" % [folder, a[0]])
		var size: Vector2i = a[1]
		var columns := int(sheet.get_width() / float(size.x))
		frames.add_animation(anim)
		frames.set_animation_speed(anim, a[4])
		frames.set_animation_loop(anim, a[5])
		for i in range(a[2], a[3] + 1):
			var part := AtlasTexture.new()
			part.atlas = sheet
			part.region = Rect2(Vector2i(i % columns, i / columns) * size, size)
			frames.add_frame(anim, part)
	_check(ResourceSaver.save(frames, "res://resources/anim/%s.tres" % file), file)


func _save_tileset(theme: String) -> void:
	var tiles := TileSet.new()
	tiles.tile_size = Vector2i(TILE, TILE)
	tiles.add_physics_layer()
	tiles.set_physics_layer_collision_layer(0, 1)
	tiles.set_physics_layer_collision_mask(0, 0)
	var source := TileSetAtlasSource.new()
	source.texture = load("res://assets/tiles/%s.png" % theme)
	source.texture_region_size = Vector2i(TILE, TILE)
	tiles.add_source(source, 0)
	var half := TILE * 0.5
	for y in 5:
		for x in 8:
			var at := Vector2i(x, y)
			source.create_tile(at)
			var is_spike := y == PLATFORM_ROW and (x == 3 or x == 4)
			if y == 1 or is_spike:
				continue  # decoration: no collision
			var is_platform := y == PLATFORM_ROW and x < 3
			var bottom := -half + 4.0 if is_platform else half
			var data := source.get_tile_data(at, 0)
			data.add_collision_polygon(0)
			data.set_collision_polygon_points(0, 0, PackedVector2Array([
				Vector2(-half, -half), Vector2(half, -half), Vector2(half, bottom), Vector2(-half, bottom)]))
			data.set_collision_polygon_one_way(0, 0, is_platform)
	_check(ResourceSaver.save(tiles, "res://resources/tiles/%s.tres" % theme), theme)


func _check(err: Error, what: String) -> void:
	if err != OK:
		push_error("Could not save %s: %s" % [what, error_string(err)])
