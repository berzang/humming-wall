# Son Yemin

Godot 4.8 ile yapılmış 2D metroidvania. Şövalye, Gölge Lordu Morvath'ın kaçırdığı Prenses Elara'yı kurtarmaya çalışır.

- **Bölüm (track):** 2D
- **Çalıştırma:** `SonYemin.exe` ya da `project.godot` dosyasını Godot 4.8'de açıp F5

## Kontroller

| İş | Klavye | Oyun kolu (Xbox) |
|---|---|---|
| Hareket | Ok tuşları | Sol çubuk / D-pad |
| Zıpla | Z | A |
| Kılıç | X (yukarı/aşağı ile yönlü) | X |
| Gölge Atılımı | C | RT |
| İksir | V | Y |
| Etkileşim | Yukarı | Yukarı |
| Harita | Tab | LB |
| Menü | Esc | Start |

Tuşlar Esc > Kontroller menüsünden değiştirilebilir. Ses ayarı Esc > Ses menüsündedir.

## Özellikler ve rubrik

| Kriter | Oyundaki karşılığı | Dosya |
|---|---|---|
| NPC ve düşman yapay zekâsı | Yarasa: devriye, kovalama, kaçma; görüş ışını ve A* ile yol bulma | `scripts/enemies/flyer.gd`, `room.gd` (`find_path`) |
| | Kristal Nöbetçi: devriye, hazırlık, hamle, açık verme; görüş ışını ve kalkan | `scripts/enemies/guard.gd` |
| | 3 boss, hepsi durum makineli | `warden.gd`, `raven.gd`, `morvath.gd` |
| | Inspector'dan ayarlanan değerler | `resources/*.tres`, `scenes/morvath.tscn` |
| Kontrol ve his | Coyote time, zıplama hafızası, ivme, ekran sarsıntısı, vuruş duraklaması, eğitim odası | `scripts/player.gd`, `tutorial.gd` |
| Oyun döngüsü | Başlık, duraklatma, Oyun Bitti, kazanma sonu, kayıt | `world.gd`, `game.gd`, `ending.gd` |
| Bölüm tasarımı | 22 oda, 2 bölge ve final; yeteneklerle açılan yollar | `scripts/world/rooms.gd` |
| Fizik ve etkileşim | Altın, sandık, kilitli kapı, diken, tek yönlü platform, buz sarkıtı | `scripts/pickups`, `room.gd` |
| Arayüz | Kalpler, altın, görev, boss can çubuğu, harita, dükkân; klavye ve kol desteği | `scripts/ui` |
| Görsel ve animasyon | Koddan çizilen karakterler, parçacıklar, ışıklar | `figure.gd`, `scripts/art` |
| Ses | 4 müzik, 15 efekt, ses ayarı | `scripts/autoload/sound.gd` |

## Kaynaklar

- Hazır görsel, ses, müzik ya da oyun şablonu kullanılmadı. Sesler `tools/gen_sounds.js` ile üretildi.
- Yazı tipi: Godot'un varsayılan yazı tipi (Open Sans).
