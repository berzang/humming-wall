@tool
class_name Figure
extends Node2D
## The characters: Aren, Runa, Morvath and Aren's shadow, each an AnimatedSprite2D.
## Ayaklar (0, 0) noktasında, karakter sağa bakar. Sola çevirmek için scale.x = -1.

enum Kind { HERO, RUNA, VILLAIN, SHADOW, KING }  ## KING: Morvath in the new story (tools/morvath.py). SHADOW: the hero's own dark image

@export var kind: Kind = Kind.HERO:
	set(v):
		kind = v
		queue_redraw()
@export var bob_amount := 0.0   ## Yukarı-aşağı süzülme / titreme genliği (piksel)
@export var bob_speed := 2.0

var walking := false
var sway := 0.0      ## -1..1: ileri koşarken pelerin geriye savrulur
var airborne := false
var vertical := 0.0  ## -1 yükseliyor .. 1 düşüyor (bacak ve pelerin duruşu)

var _t := 0.0


## Oyuncu saldırınca çağırır. swing_kind: 0 yana, 1 yukarı, 2 aşağı
func swing(swing_kind: int) -> void:
	if _sprite == null or kind != Kind.HERO:
		return
	_sprite.stop()
	_sprite.play(["attack_1", "attack_2", "attack_3"][swing_kind])  # sideways, up, down


func _ready() -> void:
	match kind:
		Kind.HERO:
			_make_sprite(HERO_FRAMES, HERO_FEET)
		Kind.RUNA:
			_make_sprite(load("res://resources/anim/runa.tres"), RUNA_FEET)
		Kind.VILLAIN:
			_make_sprite(load("res://resources/anim/morvath.tres"), VILLAIN_FEET, Color(0.62, 0.25, 0.95, 0.75))
		Kind.KING:
			_make_sprite(load("res://resources/anim/king.tres"), KING_FEET, Color(0.3, 0.7, 1.0, 0.55))
			_sprite.material.set_shader_parameter("lift", 0.0)
			_sprite.light_mask = 2  # marble and gold keep their own colours in the light of his heart
			_sprite.self_modulate = Color(1.0, 0.96, 1.0)
		Kind.SHADOW:
			_make_sprite(HERO_FRAMES, HERO_FEET, Color(1.0, 0.16, 0.26, 1.0))
			_sprite.material.set_shader_parameter("shade", 0.16)


func _process(delta: float) -> void:
	_t += delta
	if _sprite:
		_update_hero()
		return
	queue_redraw()


# ------------------------------------------------------------------ Şövalye (pixel art animasyon)

const HERO_FRAMES := preload("res://resources/anim/hero.tres")
const RUNA_FEET := Vector2(-28, -56)
const KING_FEET := Vector2(-110, -146)
const VILLAIN_FEET := Vector2(-60, -147)
const HERO_FEET := Vector2(-55, -80)  ## Karede ayakların olduğu yer: (55, 80)

var hurt := false
var dashing := false
var dead := false
var on_wall := false
const AIMS := [-68, -45, -22, 0, 22, 45, 68, 90]  ## Degrees of the bow poses (tools/aren.py)
var bow := 0       ## 0 no bow, 1 drawing it, 2 the arrow has just left
var aim := 0       ## One of AIMS
var block := 0     ## 0 no, 1 sword held up, 2 a hit has just landed on it
var power := 0     ## The strong strike: 0 no, 1 gathering, 2 ready
var pose := ""     ## Set by bosses: plays exactly this animation
var look := ""     ## Runa: "glove_" hides the mark on her arm, "blue_" the crystal has come back, "bare_" just freed, "" with flowers
var _sprite: AnimatedSprite2D


## outline: glowing edge for dark characters (transparent = none).
func _make_sprite(frames: SpriteFrames, feet: Vector2, outline := Color.TRANSPARENT) -> void:
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = frames
	_sprite.centered = false
	_sprite.offset = feet
	if outline.a > 0.0:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/boss.gdshader")
		mat.set_shader_parameter("outline", outline)
		_sprite.material = mat
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if kind in [Kind.HERO, Kind.RUNA]:  # their own colours: the lights of the room would bleach their faces
		_sprite.light_mask = 2
		_sprite.self_modulate = Color(1.22, 1.22, 1.2) if kind == Kind.HERO else Color.WHITE
	add_child(_sprite)
	_sprite.play("idle")


## Duruma göre oynayacak animasyonu seçer. Öncelik yukarıdan aşağıya.
func _hero_animation() -> StringName:
	if dead:
		return &"death"
	if dashing:
		return &"dash"
	if hurt:
		return &"hurt"
	if on_wall:
		return &"wall_slide"
	if _is_attacking():
		return _sprite.animation
	if bow > 0:
		return StringName("%s_%d" % ["aim" if bow == 1 else "shoot", aim])
	if block > 0:
		return &"block" if block == 1 else &"block_hit"
	if power > 0 and not airborne:
		return StringName(("power" if power == 1 else "power_ready") + ("_walk" if walking else ""))
	if airborne:
		if vertical < 0.0:
			return &"jump"
		return &"fall" if _sprite.animation == &"fall" or vertical > 0.35 else &"jump_to_fall"
	return &"run" if walking else &"idle"


## The pose that is closest to a direction (the figure looks to the right).
static func aim_pose(direction: Vector2) -> int:
	var degrees := rad_to_deg(atan2(-direction.y, absf(direction.x)))
	var best: int = AIMS[0]
	for angle: int in AIMS:
		if absf(angle - degrees) < absf(best - degrees):
			best = angle
	return best


## Starts an animation from its first picture, even if it is already playing.
func play_again(anim: String) -> void:
	_sprite.stop()
	_sprite.play(anim)


func _is_attacking() -> bool:
	return _sprite.animation.begins_with("attack") and _sprite.is_playing()


func _update_hero() -> void:
	_sprite.position.y = -sin(_t * bob_speed) * bob_amount
	var next := StringName(pose) if pose != "" else _hero_animation()
	if kind == Kind.VILLAIN and pose == "":
		next = &"idle"
	if kind == Kind.RUNA and pose == "":
		next = StringName(look + ("walk" if walking else "idle"))
	if _sprite.animation != next:
		_sprite.play(next)
