class_name EnemyStats
extends Resource
## Bir düşman türünün ayarları. resources/ klasöründeki .tres dosyalarına çift tıklayınca Inspector'da değiştirilir.

@export var max_hp := 3
@export var gold_drop := 3
@export var speed := 55.0
@export var sight_range := 150.0   ## Oyuncuyu en fazla bu uzaklıktan görür (piksel)
@export var memory_time := 2.5     ## Oyuncuyu gözden kaybedince bu kadar saniye daha arar
@export var flee_time := 1.2       ## Canı azalınca bu kadar saniye kaçar

@export_group("Attack")
@export var chase_speed := 80.0
@export var attack_range := 40.0   ## Starts the attack when the player is this close (pixels)
@export var warning_time := 0.4    ## Time between the warning and the attack
@export var rest_time := 0.7       ## Opening after the attack
