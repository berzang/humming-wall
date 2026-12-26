extends SceneTree
## Çizim zorlama testi: karakterleri, düşmanları ve kılıç izini birçok durumda çizer.
## Hatalı (kendini kesen) çokgen olursa Godot "triangulation failed" hatası basar;
## run_tests.ps1 hata kaydında ERROR görürse testi başarısız sayar.


var _figs: Array = []
var _enemies: Array = []


func _initialize() -> void:
	var holder := Node2D.new()
	root.add_child(holder)
	var i := 0
	for kind in [0, 1, 2]:
		for sway in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			for air in [false, true]:
				var f: Node2D = load("res://scripts/cutscene/figure.gd").new()
				f.kind = kind
				f.sway = sway
				f.airborne = air
				f.walking = not air
				f.position = Vector2(20 + (i % 15) * 40, 40 + (i / 15) * 60)
				holder.add_child(f)
				_figs.append(f)
				i += 1
	for k in 6:
		for path in ["crawler", "flyer", "spitter", "guard", "leaper", "ice_eye", "raven", "warden", "shieldbearer", "beacon_keeper", "ghoul", "cultist"]:
			var e: Node2D = load("res://scripts/enemies/%s.gd" % path).new()
			e.position = Vector2(30 + k * 90, 300)
			holder.add_child(e)
			_enemies.append(e)
	for k in 12:  # son boss: her durumu bir kez çiz
		var m: Node2D = load("res://scenes/morvath.tscn").instantiate()
		m.position = Vector2(30 + k * 50, 200)
		holder.add_child(m)
		m._state = k
		m._claw_fx = 0.2
		m.set_physics_process(false)
	_run()


func _run() -> void:
	# Zamanı ileri sararak her animasyon karesini dene
	for frame in 240:
		for f in _figs:
			f._t += 0.037
			f.vertical = sin(frame * 0.09)
			if frame % 17 == 0:
				f.airborne = not f.airborne
			if frame % 11 == 0:
				f.swing(frame % 3)
		for n in _enemies.size():  # her durumun çizimini dene
			var e: Node = _enemies[n]
			e._t += 0.05
			if e.get("_state") != null and frame % 8 == 0:
				e._state = (frame / 8 + n) % (12 if "boss" in e.get_script().source_code else 4)
				e.set("_timer" if "_timer" in e else "timer", 0.5)
		await process_frame
	print("SONUC: TUM TESTLER GECTI")
	quit()
