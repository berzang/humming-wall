extends SceneTree
## Harita bütünlük testi: kapı eşleşmeleri, kapıların dünya haritasında hizası, odaların çakışması.
## Çalıştırma: Godot_console.exe --headless --path <proje> -s res://tests/rooms_test.gd

var _failed := false
var _count := 0


func _initialize() -> void:
	var rooms: Dictionary = RoomDB.ROOMS
	var rects := {}
	for id: String in rooms:
		var d: Dictionary = rooms[id]
		if d.get("hidden", false):
			continue
		rects[id] = Rect2i(d["world"], _size(d))

	# 1) Odalar çakışmıyor
	var ids := rects.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			if rects[ids[i]].intersects(rects[ids[j]]):
				_check(false, "%s ile %s çakışıyor" % [ids[i], ids[j]])

	# 2) Her kapı karşı odada var, geri bağlantı doğru, dünya haritasında hizalı
	for id: String in rects:
		var d: Dictionary = rooms[id]
		var my_doors := _door_cells(d)
		for letter: String in d["doors"]:
			var link: Array = d["doors"][letter]
			var target: String = link[0]
			var tletter: String = link[1]
			if not my_doors.has(letter):
				_check(false, "%s: '%s' kapısı haritada yok" % [id, letter])
				continue
			if not rooms.has(target):
				_check(false, "%s: '%s' kapısı olmayan odaya gidiyor (%s)" % [id, letter, target])
				continue
			var td: Dictionary = rooms[target]
			var t_doors := _door_cells(td)
			if not t_doors.has(tletter):
				_check(false, "%s -> %s: hedef kapı '%s' yok" % [id, target, tletter])
				continue
			var back: Array = td["doors"].get(tletter, [])
			_check(back.size() == 2 and back[0] == id and back[1] == letter,
					"%s.%s <-> %s.%s karşılıklı bağlı" % [id, letter, target, tletter])
			# Dünya koordinatında kapı hücreleri birbirine komşu olmalı
			var a: Rect2i = my_doors[letter]
			var b: Rect2i = t_doors[tletter]
			a.position += Vector2i(d["world"])
			b.position += Vector2i(td["world"])
			var touching := a.grow(1).intersects(b)
			var same_span := (a.position.y == b.position.y and a.size.y == b.size.y) \
					or (a.position.x == b.position.x and a.size.x == b.size.x)
			_check(touching and same_span, "%s.%s dünya haritasında %s.%s ile hizalı" % [id, letter, target, tletter])

	# 3) Her odada en az bir giriş ya da başlangıç
	for id: String in rects:
		var d: Dictionary = rooms[id]
		_check(d["doors"].size() > 0, "%s odasına bir kapı bağlı" % id)

	print("%d kontrol yapıldı, %d oda" % [_count, rects.size()])
	print("SONUC: ", "BASARISIZ" if _failed else "TUM TESTLER GECTI")
	quit()


func _size(d: Dictionary) -> Vector2i:
	var w := 0
	for row: String in d["map"]:
		w = maxi(w, row.length())
	return Vector2i(w, d["map"].size())


func _door_cells(d: Dictionary) -> Dictionary:
	var out := {}
	var rows: Array = d["map"]
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var c := row[x]
			if c >= "a" and c <= "z":
				var r := Rect2i(x, y, 1, 1)
				out[c] = out[c].merge(r) if out.has(c) else r
	return out


func _check(ok: bool, msg: String) -> void:
	_count += 1
	if not ok:
		print("  [HATA] " + msg)
		_failed = true
