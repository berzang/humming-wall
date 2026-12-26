extends Node
## Bütün sesler (autoload "Sound").
##   Sound.play("jump")    -> sounds/jump.wav çalar
##   Sound.music("castle") -> plays sounds/music_castle.ogg in a loop and fades the old track out ("" = silence)
## Ses seviyeleri 0-10 arasıdır ve user://ses.cfg dosyasına kaydedilir.

const SAVE_PATH := "user://ses.cfg"
const PLAYER_COUNT := 10   ## Aynı anda en fazla bu kadar efekt çalar

const FADE := 1.4         ## Seconds from one track to the next
## The music of the places goes on where it was left; fights always start from the beginning.
## Loudness (dB): quiet enough for steps and swords, louder in fights and on the title screen.
const LEVEL := {"title": -2.5, "boss": -2.5, "final": -2.0, "ride": -2.5, "memory": -3.0, "town": -4.0, "town_dark": -4.0}
const LEVEL_PLACES := -3.5
const GOES_ON := ["castle", "crystal", "depths", "town_dark", "town"]

var music_volume := 6
var effect_volume := 8

var _music: Array[AudioStreamPlayer] = [AudioStreamPlayer.new(), AudioStreamPlayer.new()]  ## Two, so that one can fade into the other
var _active := 0
var _fade: Tween
var _positions := {}   ## Where a track was left
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}            ## Sound -> when it was played last
var _coin_at := -1000
var _coin_step := 0
var _current_music := ""
var _silent := DisplayServer.get_name() == "headless"  ## Otomatik testlerde ses çalınmaz


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # menülerde de ses çalsın
	for bus_name: String in ["Music", "Effects"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
	for m in _music:
		m.bus = "Music"
		add_child(m)
	for i in PLAYER_COUNT:
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		add_child(p)
		_players.append(p)
	_load_settings()


## Coins picked up one after the other climb a small, quiet tune instead of ringing all at once.
func coin() -> void:
	var now := Time.get_ticks_msec()
	if now - _coin_at < 55:
		return
	_coin_step = _coin_step + 1 if now - _coin_at < 600 else 0
	_coin_at = now
	const TUNE := [0, 2, 4, 7, 9, 12, 9, 7]
	play("coin", pow(2.0, TUNE[_coin_step % TUNE.size()] / 12.0), -minf(_coin_step * 0.6, 7.0))


## pitch 0: a little different each time. volume in dB.
func play(sound_name: String, pitch := 0.0, volume := 0.0) -> void:
	var now := Time.get_ticks_msec()
	if pitch == 0.0 and now - _last.get(sound_name, -1000) < 40:
		return  # the same sound twice at once is only louder and harsher
	_last[sound_name] = now
	var p := _players[_next]
	p.volume_db = volume
	_next = (_next + 1) % PLAYER_COUNT
	p.stream = load("res://sounds/%s.wav" % sound_name)
	p.pitch_scale = pitch if pitch > 0.0 else randf_range(0.95, 1.05)  # hep aynı duyulmasın
	if not _silent:
		p.play()


func music(music_name: String) -> void:
	if music_name == _current_music:
		return  # already playing: do not start again
	var old := _music[_active]
	if _current_music in GOES_ON:
		_positions[_current_music] = old.get_playback_position()
	_current_music = music_name
	if _fade:
		_fade.kill()
	_fade = create_tween().set_parallel()
	_fade.tween_property(old, "volume_db", -60.0, FADE).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_active = 1 - _active
	var player := _music[_active]
	player.stop()
	if music_name != "":
		var stream: AudioStreamOggVorbis = load("res://sounds/music_%s.ogg" % music_name)
		stream.loop = true
		player.stream = stream
		player.volume_db = -30.0
		if not _silent:
			player.play(_positions.get(music_name, 0.0))
		_fade.tween_property(player, "volume_db", LEVEL.get(music_name, LEVEL_PLACES), FADE * 0.6)
	_fade.chain().tween_callback(old.stop)


func set_music_volume(value: int) -> void:
	music_volume = clampi(value, 0, 10)
	_apply()


func set_effect_volume(value: int) -> void:
	effect_volume = clampi(value, 0, 10)
	_apply()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("ses", "muzik", music_volume)
	cfg.set_value("ses", "efekt", effect_volume)
	cfg.save(SAVE_PATH)


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		music_volume = clampi(int(cfg.get_value("ses", "muzik", music_volume)), 0, 10)
		effect_volume = clampi(int(cfg.get_value("ses", "efekt", effect_volume)), 0, 10)
	_apply()


func _apply() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(music_volume / 10.0))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Effects"), linear_to_db(effect_volume / 10.0))
