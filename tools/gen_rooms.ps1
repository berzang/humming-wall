param([string]$OutFile)
# Oda üreticisi: scripts/world/rooms.gd dosyasını oluşturur.
# Çalıştırma: powershell -ExecutionPolicy Bypass -File tools\gen_rooms.ps1 -OutFile scripts\world\rooms.gd

function New-Room([int]$w, [int]$h) {
    $g = New-Object 'char[][]' $h
    for ($y = 0; $y -lt $h; $y++) { $g[$y] = ('.' * $w).ToCharArray() }
    return ,$g
}
function F($g, [int]$x1, [int]$y1, [int]$x2, [int]$y2, [char]$c) {
    for ($y = $y1; $y -le $y2; $y++) { for ($x = $x1; $x -le $x2; $x++) { $g[$y][$x] = $c } }
}
function Border($g) {
    $h = $g.Length; $w = $g[0].Length
    F $g 0 0 ($w - 1) 0 '#'
    F $g 0 ($h - 2) ($w - 1) ($h - 1) '#'
    F $g 0 0 0 ($h - 1) '#'
    F $g ($w - 1) 0 ($w - 1) ($h - 1) '#'
}
function Rows($g) { ($g | ForEach-Object { "`t`t`t`"" + (-join $_) + "`"," }) -join "`n" }

# --- Kale Avlusu 50x24 ---
$court = New-Room 50 24; Border $court
F $court 49 19 49 21 'a'                 # sağ kapı -> koridor
F $court 0 19 0 21 'b'                   # sol kapı -> market
F $court 43 0 45 0 'c'                   # tavan -> kütüphane
F $court 42 4 47 4 '-'                   # tavana çıkış basamağı
F $court 4 21 4 21 'P'                   # başlangıç
F $court 14 21 14 21 'S'                 # vagon durağı
F $court 19 19 21 21 '#'                 # engel blok
F $court 8 19 12 19 '-'
F $court 13 16 19 16 '-'
F $court 22 13 30 13 '#'
F $court 33 10 37 10 '-'
F $court 40 7 48 7 '#'                   # yüksek çıkıntı (sandık)
F $court 45 6 45 6 'T'
F $court 32 21 32 21 'C'
F $court 26 12 26 12 'C'

# --- Gizli Geçit (eğitim odası, oyunun başı) 46x18, avlunun altı ---
$tut = New-Room 46 18; Border $tut
F $tut 0 9 0 11 'a'                      # sol -> market (görevler bitince açılır)
F $tut 0 12 12 17 '#'                    # çıkış çıkıntısı
F $tut 13 14 17 17 '#'                   # basamak
F $tut 33 14 34 15 '#'                   # üstünden zıplanacak engel
F $tut 25 15 25 15 'J'                   # antrenman kuklası
F $tut 41 15 41 15 'P'                   # oyun burada başlar

# --- Tüccar Dükkânı (market) 40x38: altta tüccar, üstte avluya çıkış ---
$market = New-Room 40 38; Border $market
F $market 39 33 39 35 'b'                # sağ alt -> gizli geçit
F $market 39 19 39 21 'a'                # sağ üst -> avlu
F $market 24 22 39 23 '#'                # avlu kapısının balkonu
F $market 22 35 22 35 'M'                # tüccar
F $market 4 33 9 33 '-'                  # balkona çıkan raflar
F $market 11 30 16 30 '-'
F $market 4 27 9 27 '-'
F $market 11 24 20 24 '-'
F $market 6 20 13 20 '-'
F $market 28 17 34 17 '-'
F $market 31 12 38 12 '-'                # son tırmanış: buraya çıkmak çift zıplama ister
F $market 1 10 17 10 '#'                 # geniş boşluk: çift zıplama + atılım birlikte gerekir
F $market 0 7 0 9 'c'                    # sol üst -> taht odası

# --- Yıkık Koridor 60x24 ---
$corr = New-Room 60 24; Border $corr
F $corr 0 19 0 21 'a'                    # sol -> avlu
F $corr 59 19 59 21 'b'                  # sağ -> kule
F $corr 28 22 30 23 'c'                  # zemindeki delik -> mahzen
F $corr 12 21 15 21 '^'
F $corr 19 19 24 19 '-'
F $corr 33 16 39 16 '#'
F $corr 42 13 47 13 '-'
F $corr 50 10 58 10 '#'
F $corr 21 14 21 14 'F'
F $corr 45 9 45 9 'F'
F $corr 40 21 40 21 'C'
F $corr 36 15 36 15 'C'

# --- Kuzey Kulesi 30x48 (dikey tırmanış) ---
$tower = New-Room 40 48; Border $tower
F $tower 0 43 0 45 'a'                   # sol alt -> koridor
F $tower 39 7 39 9 'b'                   # sağ üst -> surlar
$rows = 43, 40, 37, 34, 31, 28, 25, 22, 19, 16, 13
for ($i = 0; $i -lt $rows.Count; $i++) {
    if ($i % 2 -eq 0) { F $tower 16 $rows[$i] 22 $rows[$i] '-' } else { F $tower 6 $rows[$i] 13 $rows[$i] '-' }
}
F $tower 3 10 13 10 '#'                  # tepe (sandık)
F $tower 23 10 38 10 '-'                 # sağ üst kapıya basamak
F $tower 8 9 8 9 'T'
F $tower 20 30 20 30 'F'
F $tower 10 18 10 18 'F'
F $tower 24 45 24 45 'C'
F $tower 10 45 10 45 'S'                 # vagon durağı (uzun kuzey yolunun ortasında dinlenme)

# --- Kale Surları 60x24 ---
$ramp = New-Room 60 24; Border $ramp
F $ramp 0 19 0 21 'a'                    # sol -> kule
F $ramp 59 19 59 21 'b'                  # sağ -> doğu durağı
F $ramp 10 21 13 21 '^'
F $ramp 30 21 33 21 '^'
F $ramp 46 21 48 21 '^'
F $ramp 20 18 26 18 '-'
F $ramp 36 15 42 15 '#'
F $ramp 27 12 32 12 '-'
F $ramp 29 15 33 15 '-'                  # sandık çıkıntısına basamak
F $ramp 39 14 39 14 'T'
F $ramp 16 12 16 12 'F'
F $ramp 35 8 35 8 'F'
F $ramp 50 14 50 14 'F'
F $ramp 22 21 22 21 'C'
F $ramp 40 21 40 21 'C'

# --- Doğu Durağı 32x24 ---
$east = New-Room 40 24; Border $east
F $east 0 19 0 21 'a'                    # sol -> surlar
F $east 16 21 16 21 'S'                  # vagon durağı
F $east 22 18 28 18 '-'
F $east 24 15 34 15 '#'
F $east 33 14 33 14 'K'                  # Gölge Anahtarı parçası
F $east 28 14 28 14 'R'
F $east 24 21 24 21 'C'

# --- Mahzen 48x24 ---
$crypt = New-Room 48 24; Border $crypt
F $crypt 18 0 20 0 'a'                   # tavandaki delik -> koridor
F $crypt 47 19 47 21 'b'                 # sağ -> mağara
F $crypt 3 22 5 23 'c'                   # sol köşedeki delik -> su yolları (girişten uzakta)
F $crypt 12 19 16 19 '-'
F $crypt 18 16 22 16 '-'
F $crypt 12 13 16 13 '-'
F $crypt 18 10 22 10 '-'
F $crypt 12 7 16 7 '-'
F $crypt 17 4 21 4 '-'
F $crypt 28 21 31 21 '^'
F $crypt 9 21 9 21 'C'
F $crypt 36 21 36 21 'C'
F $crypt 30 10 30 10 'F'
F $crypt 7 8 7 8 'F'

# --- Gölge Mağarası 40x24 ---
$cave = New-Room 40 24; Border $cave
F $cave 0 19 0 21 'a'                    # sol -> mahzen
F $cave 3 21 3 21 'S'                    # vagon durağı
F $cave 10 19 15 21 '#'
F $cave 24 19 38 21 '#'
F $cave 17 15 21 15 '-'
F $cave 26 12 33 12 '#'
F $cave 37 13 38 18 'X'                  # mühürlü kapı (Gölge Anahtarı ile açılır)
F $cave 39 16 39 18 'b'                  # mührün arkası -> muhafız salonu
F $cave 20 21 20 21 'C'                  # duraktan uzakta, iki kaya arasında
F $cave 30 18 30 18 'C'
F $cave 20 10 20 10 'F'
F $cave 34 8 34 8 'F'

# --- Su Yolları 50x24 ---
$sewer = New-Room 50 24; Border $sewer
F $sewer 10 0 12 0 'a'                   # tavandaki delik -> mahzen
F $sewer 49 19 49 21 'b'                 # sağ -> zindan
F $sewer 9 4 13 4 '-'                    # yukarı çıkış merdiveni
F $sewer 4 7 8 7 '-'
F $sewer 9 10 13 10 '-'
F $sewer 4 13 8 13 '-'
F $sewer 9 16 13 16 '-'
F $sewer 4 19 8 19 '-'
F $sewer 18 21 21 21 '^'
F $sewer 30 21 34 21 '^'
F $sewer 23 18 28 18 '#'
F $sewer 37 15 44 15 '#'
F $sewer 36 19 39 19 '-'                 # sandık çıkıntısına basamaklar
F $sewer 31 17 34 17 '-'
F $sewer 42 14 42 14 'T'
F $sewer 25 17 25 17 'C'
F $sewer 40 21 40 21 'C'
F $sewer 36 21 36 21 'C'
F $sewer 26 17 26 17 'R'

# --- Unutulmuş Kütüphane 50x24 (avlunun üstü) ---
$lib = New-Room 50 24; Border $lib
F $lib 43 22 45 23 'a'                   # zemindeki delik -> avlu
F $lib 30 18 36 21 '#'                   # kitap yığını
F $lib 37 19 41 19 '-'
F $lib 14 19 19 19 '-'
F $lib 21 16 27 16 '-'
F $lib 8 13 19 13 '#'
F $lib 10 12 10 12 'T'
F $lib 2 10 6 10 '-'
F $lib 3 9 3 9 'K'                      # Gölge Anahtarı parçası
F $lib 16 12 16 12 'R'
F $lib 33 17 33 17 'R'
F $lib 6 21 6 21 'C'
F $lib 25 8 25 8 'F'
F $lib 40 10 40 10 'F'

# --- Zindan 40x24 (su yollarının sağı) ---
$dun = New-Room 40 24; Border $dun
F $dun 0 19 0 21 'a'                     # sol -> su yolları
F $dun 34 21 34 21 'S'                   # vagon durağı
F $dun 8 21 11 21 '^'
F $dun 20 21 23 21 '^'
F $dun 12 18 17 18 '-'
F $dun 20 16 22 16 '-'                   # anahtarın platformuna basamak
F $dun 24 15 30 15 '#'
F $dun 27 14 27 14 'R'
F $dun 25 14 25 14 'K'                     # Gölge Anahtarı parçası
F $dun 15 21 15 21 'R'
F $dun 28 21 28 21 'C'
F $dun 20 10 20 10 'F'
F $sewer 30 10 30 10 'F'
F $sewer 20 8 20 8 'F'

# --- Muhafız Salonu 48x24 (boss arenası) ---
$arena = New-Room 48 24; Border $arena
F $arena 0 16 0 18 'a'                  # sol -> mağara
F $arena 1 19 6 21 '#'                  # giriş çıkıntısı
F $arena 12 19 16 19 '-'
F $arena 36 19 40 19 '-'
F $arena 17 17 20 17 '-'
F $arena 23 15 27 15 '-'
F $arena 35 12 47 12 '#'                # yüksek çıkıntı: 7 karo boşluk + 3 karo yukarı = sadece Gölge Atılımı ile
F $arena 47 9 47 11 'b'                 # -> kristal geçit
F $arena 32 21 32 21 'B'                # Gölge Muhafızı

# =====================================================================
# 2. BÖLÜM: Kristal Derinlikler (oyuncuya "bölüm" diye gösterilmez; Muhafız Salonu'ndan yürüyerek geçilir)
# Harfler: G kalkanlı nöbetçi, E buz gözü, L sıçrayan, I buz sarkıtı, N Kristal Kuzgun, Q hikâye eşyası
# =====================================================================

# --- Kristal Geçit 44x24 ---
$gate = New-Room 44 24; Border $gate
F $gate 0 19 0 21 'a'                    # sol -> muhafız salonu
F $gate 43 19 43 21 'b'                  # sağ -> yankı kuyusu
F $gate 6 21 6 21 'S'
F $gate 14 19 18 19 '-'
F $gate 20 16 24 16 '-'
F $gate 27 13 34 13 '#'
F $gate 32 12 32 12 'T'
F $gate 29 14 29 14 'I'; F $gate 33 14 33 14 'I'
F $gate 25 21 25 21 'L'
F $gate 37 21 37 21 'G'
F $gate 22 8 22 8 'E'

# --- Yankı Kuyusu 30x44 (dikey, dört kapılı kavşak) ---
$shaft = New-Room 30 44; Border $shaft
F $shaft 0 7 0 9 'a'                     # sol üst -> kristal geçit
F $shaft 29 7 29 9 'b'                   # sağ üst -> uğultulu köprü
F $shaft 0 39 0 41 'c'                   # sol alt -> buz bahçesi
F $shaft 29 39 29 41 'd'                 # sağ alt -> kristal madeni
F $shaft 1 10 7 10 '#'
F $shaft 22 10 28 10 '#'
F $shaft 13 10 16 10 '-'
F $shaft 9 12 12 12 '-'
$rows = 39, 36, 33, 30, 27, 24, 21, 18, 15
for ($i = 0; $i -lt $rows.Count; $i++) {
    if ($i % 2 -eq 0) { F $shaft 15 $rows[$i] 21 $rows[$i] '-' } else { F $shaft 7 $rows[$i] 12 $rows[$i] '-' }
}
F $shaft 24 23 24 23 'E'
F $shaft 4 31 4 31 'F'
F $shaft 8 41 8 41 'L'

# --- Buz Bahçesi 44x24 (çıkmaz: 1. buz parçası) ---
$frost = New-Room 44 24; Border $frost
F $frost 43 19 43 21 'a'                 # sağ -> yankı kuyusu
F $frost 26 21 33 21 '^'                 # atılarak geçilen dikenler
F $frost 23 14 37 15 '#'                 # sarkıtların asıldığı çıkıntı
F $frost 25 16 25 16 'I'; F $frost 30 16 30 16 'I'; F $frost 35 16 35 16 'I'
F $frost 10 19 14 19 '-'
F $frost 4 16 7 16 '-'
F $frost 9 13 13 13 '-'
F $frost 17 13 19 13 '-'
F $frost 1 10 6 10 '#'
F $frost 3 9 3 9 'K'
F $frost 30 13 30 13 'T'
F $frost 20 21 20 21 'G'
F $frost 8 21 8 21 'L'
F $frost 18 8 18 8 'E'

# --- Uğultulu Köprü 56x24 (2. buz parçası) ---
$bridge = New-Room 56 24; Border $bridge
F $bridge 0 19 0 21 'a'                  # sol -> yankı kuyusu
F $bridge 8 21 47 21 '^'
F $bridge 12 19 14 21 '#'
F $bridge 20 19 22 21 '#'
F $bridge 28 19 31 21 '#'
F $bridge 39 19 41 21 '#'                # 31 -> 39: atılım ister
F $bridge 50 19 53 19 '-'
F $bridge 44 16 48 16 '-'
F $bridge 50 13 54 13 '#'
F $bridge 52 12 52 12 'K'
F $bridge 53 21 53 21 'T'
F $bridge 50 21 50 21 'L'
F $bridge 17 11 17 11 'F'
F $bridge 34 10 34 10 'E'
F $bridge 46 8 46 8 'F'

# --- Kristal Madeni 56x24 ---
$mine = New-Room 56 24; Border $mine
F $mine 0 19 0 21 'a'                    # sol -> yankı kuyusu
F $mine 55 19 55 21 'b'                  # sağ -> buz tapınağı
F $mine 9 19 13 21 '#'
F $mine 14 21 21 21 '^'
F $mine 22 19 26 21 '#'
F $mine 16 16 19 16 '-'
F $mine 23 13 33 13 '#'
F $mine 31 12 31 12 'T'
F $mine 28 14 28 14 'I'; F $mine 32 14 32 14 'I'
F $mine 37 17 42 17 '-'
F $mine 26 12 26 12 'G'
F $mine 33 21 33 21 'G'
F $mine 45 21 45 21 'L'
F $mine 49 21 49 21 'G'
F $mine 40 9 40 9 'E'

# --- Buz Tapınağı 40x24 (durak + buz mührü) ---
$sanct = New-Room 40 24; Border $sanct
F $sanct 0 19 0 21 'a'                   # sol -> maden
F $sanct 39 19 39 21 'b'                 # sağ -> kuzgun yuvası
F $sanct 7 21 7 21 'S'
F $sanct 35 1 36 18 '#'
F $sanct 35 19 36 21 'X'                 # buz mührü (2 parça ister)
F $sanct 10 19 13 19 '-'
F $sanct 15 13 21 13 '#'                 # sadece çift zıplamayla çıkılan sandık (geri dönüş ödülü)
F $sanct 19 12 19 12 'T'
F $sanct 24 21 24 21 'L'
F $sanct 28 10 28 10 'E'

# --- Kuzgun Yuvası 48x24 (2. boss arenası) ---
$aerie = New-Room 48 24; Border $aerie
F $aerie 0 19 0 21 'a'                   # sol -> buz tapınağı
F $aerie 47 10 47 12 'b'                 # yüksek çıkış: çift zıplama ister
F $aerie 43 13 47 13 '#'
F $aerie 10 19 14 19 '-'
F $aerie 23 18 27 18 '-'
F $aerie 35 19 39 19 '-'
F $aerie 30 12 30 12 'N'

# --- Fırtına Terası 40x24 ---
$terrace = New-Room 40 24; Border $terrace
F $terrace 0 19 0 21 'a'                 # sol -> kuzgun yuvası
F $terrace 9 21 9 21 'S'
F $terrace 20 19 23 21 '#'
F $terrace 24 17 38 21 '#'
F $terrace 33 16 33 16 'Q'               # Elara'nın tacı

# --- Gölge Tahtı 48x24 (son boss) ---
$throne = New-Room 48 24; Border $throne
F $throne 47 19 47 21 'a'                # sağ -> Lenny'nin dükkânının üstü
F $throne 7 19 11 19 '-'
F $throne 35 19 39 19 '-'
F $throne 12 20 12 20 'V'                # Morvath
F $throne 24 13 24 13 'H'                # Elara'nın kafesi

# --- Test alanı (gizli, sadece otomatik testler için) ---
$pg = New-Room 90 27
F $pg 0 0 89 0 '#'; F $pg 0 0 0 26 '#'; F $pg 89 0 89 26 '#'
$o = 5
F $pg 1 (20 + $o) 88 (21 + $o) '#'
F $pg 23 (20 + $o) 27 (20 + $o) '^'
F $pg 8 (17 + $o) 11 (17 + $o) '#'; F $pg 13 (14 + $o) 16 (14 + $o) '#'; F $pg 18 (11 + $o) 21 (11 + $o) '#'
F $pg 31 (17 + $o) 32 (19 + $o) '#'
F $pg 42 (17 + $o) 46 (17 + $o) '-'; F $pg 47 (14 + $o) 51 (14 + $o) '-'; F $pg 42 (11 + $o) 46 (11 + $o) '-'; F $pg 47 (8 + $o) 51 (8 + $o) '-'
F $pg 52 (8 + $o) 59 (8 + $o) '#'
F $pg 61 (20 + $o) 76 (20 + $o) '^'
F $pg 63 (17 + $o) 65 (17 + $o) '#'; F $pg 68 (17 + $o) 70 (17 + $o) '#'; F $pg 73 (17 + $o) 75 (17 + $o) '#'
F $pg 81 (17 + $o) 88 (19 + $o) '#'; F $pg 85 (14 + $o) 88 (16 + $o) '#'
F $pg 3 (19 + $o) 3 (19 + $o) 'P'

function Room-Entry([string]$id, [string]$name, [string]$world, [string]$color, [string]$doors, $g, [string]$extra = "") {
@"
	"$id": {
		"name": "$name",
		"world": $world,
		"color": $color,
		"doors": $doors,$extra
		"map": [
$(Rows $g)
		],
	},
"@
}

$entries = @(
    (Room-Entry "tutorial" "Gizli Geçit" "Vector2i(0, 24)" "Color(0.15, 0.2, 0.28)" '{"a": ["market", "b"]}' $tut "`n`t`t`"style`": `"hall`",`n`t`t`"tutorial`": true,")
    (Room-Entry "courtyard" "Kale Avlusu" "Vector2i(0, 0)" "Color(0.16, 0.18, 0.3)" '{"a": ["corridor", "a"], "b": ["market", "a"], "c": ["library", "a"]}' $court "`n`t`t`"signs`": [[46, 21, `"Kütüphane`", Vector2(-1, -1)], [46, 3, `"Kütüphane`", Vector2(-1, -1)]],`n`t`t`"style`": `"outdoor`",")
    (Room-Entry "library" "Unutulmuş Kütüphane" "Vector2i(0, -24)" "Color(0.24, 0.17, 0.2)" '{"a": ["courtyard", "c"]}' $lib "`n`t`t`"style`": `"hall`",")
    (Room-Entry "market" "Lenny'nin Dükkânı" "Vector2i(-40, 0)" "Color(0.26, 0.18, 0.12)" '{"a": ["courtyard", "b"], "b": ["tutorial", "a"], "c": ["throne", "a"]}' $market "`n`t`t`"signs`": [[26, 35, `"Lenny`", Vector2.ZERO]],`n`t`t`"style`": `"hall`",`n`t`t`"hint`": `"Avluya çıkış yukarıda: raflara zıplayarak tırman.`",")
    (Room-Entry "corridor" "Yıkık Koridor" "Vector2i(50, 0)" "Color(0.2, 0.16, 0.26)" '{"a": ["courtyard", "a"], "b": ["tower", "a"], "c": ["crypt", "a"]}' $corr "`n`t`t`"signs`": [[26, 21, `"Mahzen`", Vector2(1, 1)]],`n`t`t`"style`": `"hall`",")
    (Room-Entry "tower" "Kuzey Kulesi" "Vector2i(110, -24)" "Color(0.14, 0.2, 0.3)" '{"a": ["corridor", "b"], "b": ["ramparts", "a"]}' $tower "`n`t`t`"style`": `"hall`",")
    (Room-Entry "ramparts" "Kale Surları" "Vector2i(150, -36)" "Color(0.18, 0.24, 0.36)" '{"a": ["tower", "b"], "b": ["east_station", "a"]}' $ramp "`n`t`t`"style`": `"outdoor`",")
    (Room-Entry "east_station" "Doğu Durağı" "Vector2i(210, -36)" "Color(0.22, 0.2, 0.3)" '{"a": ["ramparts", "b"]}' $east "`n`t`t`"style`": `"outdoor`",")
    (Room-Entry "crypt" "Mahzen" "Vector2i(60, 24)" "Color(0.12, 0.16, 0.16)" '{"a": ["corridor", "c"], "b": ["cave", "a"], "c": ["sewer", "a"]}' $crypt "`n`t`t`"style`": `"hall`",")
    (Room-Entry "cave" "Gölge Mağarası" "Vector2i(108, 24)" "Color(0.2, 0.1, 0.22)" '{"a": ["crypt", "b"], "b": ["warden_hall", "a"]}' $cave "`n`t`t`"style`": `"cave`",")
    (Room-Entry "sewer" "Su Yolları" "Vector2i(53, 48)" "Color(0.1, 0.18, 0.2)" '{"a": ["crypt", "c"], "b": ["dungeon", "a"]}' $sewer "`n`t`t`"style`": `"cave`",")
    (Room-Entry "dungeon" "Zindan" "Vector2i(103, 48)" "Color(0.22, 0.12, 0.12)" '{"a": ["sewer", "b"]}' $dun "`n`t`t`"style`": `"hall`",")
    (Room-Entry "warden_hall" "Muhafız Salonu" "Vector2i(148, 24)" "Color(0.2, 0.1, 0.26)" '{"a": ["cave", "b"], "b": ["crystal_gate", "a"]}' $arena "`n`t`t`"signs`": [[40, 11, `"Kristal Geçit`", Vector2(1, 0), `"warden`"]],`n`t`t`"style`": `"hall`",")
    (Room-Entry "crystal_gate" "Kristal Geçit" "Vector2i(196, 14)" "Color(0.12, 0.2, 0.32)" '{"a": ["warden_hall", "b"], "b": ["echo_shaft", "a"]}' $gate "`n`t`t`"style`": `"crystal`",`n`t`t`"chapter`": 2,`n`t`t`"story`": [`"Soğuk bir rüzgâr... Morvath'ın izleri yerin altına, buzun içine iniyor.`", `"Duvara taze bir çizik atılmış: 'E.' Elara buradan geçmiş.`"],")
    (Room-Entry "echo_shaft" "Yankı Kuyusu" "Vector2i(240, 26)" "Color(0.12, 0.17, 0.32)" '{"a": ["crystal_gate", "b"], "b": ["howling_bridge", "a"], "c": ["frost_garden", "a"], "d": ["crystal_mine", "a"]}' $shaft "`n`t`t`"style`": `"crystal`",`n`t`t`"chapter`": 2,")
    (Room-Entry "frost_garden" "Buz Bahçesi" "Vector2i(196, 46)" "Color(0.14, 0.26, 0.32)" '{"a": ["echo_shaft", "c"]}' $frost "`n`t`t`"style`": `"crystal`",`n`t`t`"chapter`": 2,")
    (Room-Entry "howling_bridge" "Uğultulu Köprü" "Vector2i(270, 14)" "Color(0.18, 0.18, 0.34)" '{"a": ["echo_shaft", "b"]}' $bridge "`n`t`t`"style`": `"crystal`",`n`t`t`"chapter`": 2,")
    (Room-Entry "crystal_mine" "Kristal Madeni" "Vector2i(270, 46)" "Color(0.2, 0.14, 0.34)" '{"a": ["echo_shaft", "d"], "b": ["ice_sanctum", "a"]}' $mine "`n`t`t`"style`": `"crystal`",`n`t`t`"chapter`": 2,")
    (Room-Entry "ice_sanctum" "Buz Tapınağı" "Vector2i(326, 46)" "Color(0.14, 0.2, 0.36)" '{"a": ["crystal_mine", "b"], "b": ["raven_aerie", "a"]}' $sanct "`n`t`t`"style`": `"crystal`",`n`t`t`"chapter`": 2,")
    (Room-Entry "raven_aerie" "Kuzgun Yuvası" "Vector2i(366, 46)" "Color(0.16, 0.14, 0.34)" '{"a": ["ice_sanctum", "b"], "b": ["terrace", "a"]}' $aerie "`n`t`t`"style`": `"crystal`",`n`t`t`"chapter`": 2,")
    (Room-Entry "terrace" "Fırtına Terası" "Vector2i(414, 37)" "Color(0.2, 0.22, 0.36)" '{"a": ["raven_aerie", "b"]}' $terrace "`n`t`t`"style`": `"outdoor`",`n`t`t`"chapter`": 2,`n`t`t`"story`": [`"Gökyüzü... Fırtına batıya, yolculuğun başladığı kaleye doğru akıyor.`"],")
    (Room-Entry "throne" "Gölge Tahtı" "Vector2i(-88, -12)" "Color(0.24, 0.08, 0.16)" '{"a": ["market", "c"]}' $throne "`n`t`t`"style`": `"storm`",`n`t`t`"secret`": true,`n`t`t`"respawn`": `"courtyard`",")
    (Room-Entry "playground" "Test Alanı" "Vector2i(0, 0)" "Color(0.1, 0.11, 0.16)" '{}' $pg "`n`t`t`"hidden`": true,`n`t`t`"style`": `"hall`",")
)

$content = @"
class_name RoomDB
extends RefCounted
## Tüm odaların verisi. tools/gen_rooms.ps1 ile üretildi (elle düzenlemek de serbest).
##
## Harita karakterleri:
##   #  duvar/zemin          -  tek yönlü platform (alttan geçilir)
##   ^  diken                X  mühürlü kapı (katı)
##   P  oyun başlangıç noktası     J  antrenman kuklası (eğitim odası)
##   C  yürüyen düşman (Gölge Böceği)    F  uçan düşman (Gölge Yarasası)
##   R  uzaktan ateş eden düşman (Gölge Tükürücüsü)
##   T  hazine sandığı (3 vuruşta açılır, bir kez)
##   S  vagon durağı (hızlı seyahat + kayıt noktası)
##   K  anahtar parçası (bkz. Game.KEYS)               B  Gölge Muhafızı (boss)
##   G  Kristal Nöbetçi (kalkanlı)   E  Buz Gözü   L  Kırağı Sıçrayanı   I  düşen buz sarkıtı
##   N  Kristal Kuzgun (2. boss)     Q  hikâye eşyası
##   M  tüccar (market)             V  Morvath (son boss)   H  Elara'nın kafesi
##   a-z  kapı: "doors" sözlüğünde hangi odanın hangi kapısına gittiği yazar
##   .  boşluk
##
## "world": odanın dünya haritasındaki yeri (karo cinsinden). Harita ekranı bunu kullanır.

const ROOMS := {
$($entries -join "`n")
}
"@
[IO.File]::WriteAllText($OutFile, $content.Replace("`r`n", "`n"), (New-Object Text.UTF8Encoding $false))
"yazildi: $OutFile"
