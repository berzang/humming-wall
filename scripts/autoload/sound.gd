extends Node
## Bütün sesler (autoload "Sound").
##   Sound.play("jump")    -> sounds/jump.wav çalar
##   Sound.music("castle") -> sounds/music_castle.wav sürekli çalar ("" = müziği durdur)
## Ses seviyeleri 0-10 arasıdır ve user://ses.cfg dosyasına kaydedilir.

const SAVE_PATH := "user://ses.cfg"
const PLAYER_COUNT := 8   ## Aynı anda en fazla bu kadar efekt çalar

var music_volume := 6
var effect_volume := 8

var _music := AudioStreamPlayer.new()
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _current_music := ""
var _silent := DisplayServer.get_name() == "headless"  ## Otomatik testlerde ses çalınmaz


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # menülerde de ses çalsın
	for bus_name: String in ["Music", "Effects"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
	_music.bus = "Music"
	add_child(_music)
	for i in PLAYER_COUNT:
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		add_child(p)
		_players.append(p)
	_load_settings()


func play(sound_name: String) -> void:
	var p := _players[_next]
	_next = (_next + 1) % PLAYER_COUNT
	p.stream = load("res://sounds/%s.wav" % sound_name)
	p.pitch_scale = randf_range(0.95, 1.05)  # hep aynı duyulmasın
	if not _silent:
		p.play()


func music(music_name: String) -> void:
	if music_name == _current_music:
		return  # zaten çalıyor, baştan başlatma
	_current_music = music_name
	if music_name == "":
		_music.stop()
		return
	var stream: AudioStreamWAV = load("res://sounds/music_%s.wav" % music_name)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
	_music.stream = stream
	if not _silent:
		_music.play()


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
