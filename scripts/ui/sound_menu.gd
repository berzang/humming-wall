class_name SoundMenu
extends ListMenu
## Ses ayarları: sağ / sol ile müzik ve efekt sesi değişir. Başlık ekranı ve Esc menüsü kullanır.


func _ready() -> void:
	super()
	adjusted.connect(_change)
	chosen.connect(func(index: int) -> void:
		if index == 2:
			close()
	)
	closed.connect(Sound.save_settings)


func open_sound() -> void:
	open("Sound", "Left / Right: change", _sound_items(), "Up/Down: select    Left/Right: change    {geri}: back")


func _sound_items() -> Array:
	return [
		{"text": "Music", "right": _bar(Sound.music_volume), "enabled": true},
		{"text": "Effects", "right": _bar(Sound.effect_volume), "enabled": true},
		{"text": "Back", "enabled": true},
	]


func _bar(value: int) -> String:
	return "‹  %d / 10  ›" % value


func _change(index: int, step: int) -> void:
	if index == 0:
		Sound.set_music_volume(Sound.music_volume + step)
	elif index == 1:
		Sound.set_effect_volume(Sound.effect_volume + step)
		Sound.play("coin")  # yeni seviyeyi duysun
	set_items(_sound_items())
