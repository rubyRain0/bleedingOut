## Tree for bleeding-out
```
├── .editorconfig
├── .gitattributes
├── .gitignore
├── bat.gd
├── bat.gd.uid
├── bat.tscn
├── blood_drop.gd
├── blood_drop.gd.uid
├── blood_drop.tscn
├── bullet.gd
├── bullet.gd.uid
├── bullet.tscn
├── enemy.gd
├── enemy.gd.uid
├── enemy.tscn
├── icon.svg
├── icon.svg.import
├── main.gd
├── main.gd.uid
├── main.tscn
├── player.gd
├── player.gd.uid
├── player.tscn
├── project.godot
├── puddle.gd
├── puddle.gd.uid
└── puddle.tscn
```

## File: .editorconfig
```
root = true

[*]
charset = utf-8
```
## File: .gitattributes
```
# Normalize EOL for all files that Git considers text files.
* text=auto eol=lf
```
## File: .gitignore
```
# Godot 4+ экспортные кеши
export_presets.cfg
.import/
.godot/

# Файлы IDE
.vscode/
.idea/
*.code-workspace

# Системные файлы
.DS_Store
Thumbs.db
*.tmp
*.log

# Пользовательские настройки редактора
editor_settings.cfg
```
## File: bat.gd
```
extends CharacterBody2D

var speed = 160.0 # Она быстрее слизня
var hp = 1.5 # Но умирает быстрее
var damage = 10.0
var player = null
var blood_scene = preload("res://blood_drop.tscn")

var time_passed = 0.0

# Новые переменные в начало скрипта врага
var dots = [] # Массив ядов и горения
var slow_mult = 1.0
var slow_timer = 0.0
var knockback_vel = Vector2.ZERO

# --- НОВЫЕ ФУНКЦИИ ---
func add_dot(dps, time):
	dots.append({"dps": dps, "time": time})

func apply_slow(mult, time):
	slow_mult = mult
	slow_timer = time

func apply_knockback(source_pos, force):
	knockback_vel = source_pos.direction_to(global_position) * force
	
func _ready():
	player = get_tree().current_scene.get_node_or_null("Player")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	set_collision_layer_value(1, false)
	set_collision_layer_value(2, true)
	set_collision_mask_value(1, false)
	set_collision_mask_value(2, false)

func _physics_process(delta):
	if player and not player.is_dead:
		time_passed += delta
		var dist = global_position.distance_to(player.global_position)
		
		if dist > 5.0:
			var direction = global_position.direction_to(player.global_position)
			
			# Находим перпендикулярный вектор (вбок от направления к игроку)
			var perpendicular = Vector2(-direction.y, direction.x)
			
			# Базовое движение + Зигзаг (с помощью синусоиды)
			velocity = (direction * speed) + (perpendicular * sin(time_passed * 12.0) * 200.0)
		else:
			velocity = Vector2.ZERO
			
		move_and_slide()
		
		if dist < 40.0:
			player.take_damage(damage)

func take_damage(amount):
	hp -= amount
	if hp <= 0:
		die()

func die():
	var main = get_tree().current_scene
	if main.has_method("add_kill_and_xp"):
		main.add_kill_and_xp()
		
	var blood = blood_scene.instantiate()
	blood.global_position = global_position
	main.call_deferred("add_child", blood)
	queue_free()
```
## File: bat.gd.uid
```
uid://7xfdiuadg1pl
```
## File: bat.tscn
```
[gd_scene format=3 uid="uid://dt88bfsdhxaav"]

[ext_resource type="Script" uid="uid://7xfdiuadg1pl" path="res://bat.gd" id="1_tofr1"]
[ext_resource type="Texture2D" uid="uid://bxvuregxgx2dr" path="res://icon.svg" id="2_vobq3"]

[sub_resource type="CircleShape2D" id="CircleShape2D_axdb7"]
radius = 32.06244

[node name="Bat" type="CharacterBody2D" unique_id=1258501953]
script = ExtResource("1_tofr1")

[node name="Sprite2D" type="Sprite2D" parent="." unique_id=199327763]
modulate = Color(0.8901661, 0.00066882494, 0.89535207, 1)
scale = Vector2(0.5, 0.5)
texture = ExtResource("2_vobq3")

[node name="CollisionShape2D" type="CollisionShape2D" parent="." unique_id=898764925]
shape = SubResource("CircleShape2D_axdb7")
```
## File: blood_drop.gd
```
extends Area2D

func _ready():
	# Подключаем сигнал: когда кто-то касается капли
	body_entered.connect(_on_body_entered)

func _on_body_entered(body):
	# Если коснулся игрок (поверяем по имени или методу)
	if body.name == "Player":
		if body.has_method("add_blood"):
			body.add_blood(5) # Даем 5
			queue_free() # Удаляем каплю со сцены
```
## File: blood_drop.gd.uid
```
uid://bjvj0cgx3vik1
```
## File: blood_drop.tscn
```
[gd_scene format=3 uid="uid://c1rmfjf3vlgs8"]

[ext_resource type="Script" uid="uid://bjvj0cgx3vik1" path="res://blood_drop.gd" id="1_5np5i"]
[ext_resource type="Texture2D" uid="uid://bxvuregxgx2dr" path="res://icon.svg" id="2_xlfbb"]

[sub_resource type="CircleShape2D" id="CircleShape2D_axdb7"]
radius = 19.104973

[node name="BloodDrop" type="Area2D" unique_id=1229475913]
script = ExtResource("1_5np5i")

[node name="Sprite2D" type="Sprite2D" parent="." unique_id=1345461781]
modulate = Color(0.7755558, 0.0396897, 0, 1)
scale = Vector2(0.3, 0.3)
texture = ExtResource("2_xlfbb")

[node name="CollisionShape2D" type="CollisionShape2D" parent="." unique_id=467311314]
shape = SubResource("CircleShape2D_axdb7")
```
## File: bullet.gd
```
extends Area2D

var speed = 600.0 
var damage = 1.0 
var shooter = null 

# Новые глобальные статы
var type = "BLOOD"
var lifespan = 1.5
var current_life = 0.0
var pierce = 0
var fork = 0

var is_orbit = false
var orbit_angle = 0.0
var orbit_radius = 80.0

var puddle_scene = preload("res://puddle.tscn")

func _ready():
	set_collision_mask_value(2, true)
	body_entered.connect(_on_body_entered)

func _physics_process(delta):
	current_life += delta
	if current_life >= lifespan:
		queue_free()
		return
		
	# ЛОГИКА ОРБИТЫ
	if is_orbit and is_instance_valid(shooter):
		orbit_angle += (speed / 150.0) * delta
		orbit_radius += delta * 40.0 # Спираль медленно расширяется
		global_position = shooter.global_position + Vector2.RIGHT.rotated(global_rotation + orbit_angle) * orbit_radius
	else:
		# ОБЫЧНАЯ ЛОГИКА
		var direction = Vector2.RIGHT.rotated(global_rotation)
		global_position += direction * speed * delta

func _on_body_entered(body):
	if body == shooter: return
	
	if body.has_method("take_damage"):
		# Применяем эффекты в зависимости от стихии
		if type == "FIRE":
			body.add_dot(damage * 0.5, 3.0) # 50% урона в секунду на 3 сек
			body.take_damage(damage)
		elif type == "ICE":
			body.apply_slow(0.5, 2.0) # Замедление на 50% на 2 сек
			body.take_damage(damage)
		elif type == "POISON":
			body.add_dot(damage * 0.3, 4.0)
			var puddle = puddle_scene.instantiate()
			puddle.global_position = global_position
			get_tree().current_scene.call_deferred("add_child", puddle)
			body.take_damage(damage * 0.5)
		elif type == "STEAM": # КОМБИНАЦИЯ (Огонь + Лед)
			body.apply_knockback(global_position, 400.0)
			body.take_damage(damage * 0.3)
		else:
			body.take_damage(damage) # Обычная кровь
		
		# ЛОГИКА ПИРСА И ФОРКА
		if pierce > 0:
			pierce -= 1 # Прошиваем насквозь!
		elif fork > 0:
			do_fork()
			queue_free() # Сама пуля исчезает, рождая две новые
		else:
			queue_free()

func do_fork():
	for angle_offset in [-PI/4.0, PI/4.0]: # +45 и -45 градусов
		var b = duplicate() # Копируем пулю
		b.fork = 0 # ВАЖНО: Новые пули не форкаются (чтобы не было бесконечности)
		b.pierce = 0
		b.global_position = global_position
		b.global_rotation = global_rotation + angle_offset
		get_tree().current_scene.call_deferred("add_child", b)
```
## File: bullet.gd.uid
```
uid://c7fhpja1ykxan
```
## File: bullet.tscn
```
[gd_scene format=3 uid="uid://4moum3t7bnxq"]

[ext_resource type="Texture2D" uid="uid://bxvuregxgx2dr" path="res://icon.svg" id="1_v7oki"]
[ext_resource type="Script" uid="uid://c7fhpja1ykxan" path="res://bullet.gd" id="1_v8qja"]

[sub_resource type="CircleShape2D" id="CircleShape2D_axdb7"]
radius = 13.0

[node name="Bullet" type="Area2D" unique_id=395444983]
script = ExtResource("1_v8qja")

[node name="Sprite2D" type="Sprite2D" parent="." unique_id=393282524]
modulate = Color(0.5529894, 0.062170595, 3.85046e-07, 1)
scale = Vector2(0.2, 0.2)
texture = ExtResource("1_v7oki")

[node name="CollisionShape2D" type="CollisionShape2D" parent="." unique_id=471955260]
shape = SubResource("CircleShape2D_axdb7")
```
## File: enemy.gd
```
extends CharacterBody2D

var speed = 120.0
var hp = 3.0 
var damage = 15.0 
var player = null
var blood_scene = preload("res://blood_drop.tscn")

# Новые переменные в начало скрипта врага
var dots = [] # Массив ядов и горения
var slow_mult = 1.0
var slow_timer = 0.0
var knockback_vel = Vector2.ZERO

# --- НОВЫЕ ФУНКЦИИ ---
func add_dot(dps, time):
	dots.append({"dps": dps, "time": time})

func apply_slow(mult, time):
	slow_mult = mult
	slow_timer = time

func apply_knockback(source_pos, force):
	knockback_vel = source_pos.direction_to(global_position) * force
	
func _ready():
	player = get_tree().current_scene.get_node_or_null("Player")
	
	# 1. ВКЛЮЧАЕМ РЕЖИМ ВИДА СВЕРХУ (Отключает поиск пола и гравитацию)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	
	set_collision_layer_value(1, false)
	set_collision_layer_value(2, true)
	set_collision_mask_value(1, false)
	set_collision_mask_value(2, false)

func _physics_process(delta):
	# 1. Обрабатываем замедление
	if slow_timer > 0:
		slow_timer -= delta
	else:
		slow_mult = 1.0

	# 2. Обрабатываем ДоТы (Яд/Огонь)
	for i in range(dots.size() - 1, -1, -1):
		dots[i]["time"] -= delta
		take_damage(dots[i]["dps"] * delta)
		if dots[i]["time"] <= 0:
			dots.remove_at(i)

	if player and not player.is_dead:
		var dist = global_position.distance_to(player.global_position)
		
		# 3. Обрабатываем Отталкивание (Пар)
		if knockback_vel.length() > 10.0:
			velocity = knockback_vel
			knockback_vel = knockback_vel.lerp(Vector2.ZERO, delta * 10) # Плавно тормозим
		else:
			# Обычное движение с учетом замедления!
			if dist > 5.0:
				velocity = global_position.direction_to(player.global_position) * speed * slow_mult
			else:
				velocity = Vector2.ZERO 
			
		move_and_slide() 
		
		if dist < 35.0:
			player.take_damage(damage)

func take_damage(amount):
	hp -= amount
	if hp <= 0:
		die()

func die():
	var main = get_tree().current_scene
	if main.has_method("add_kill_and_xp"):
		main.add_kill_and_xp()
		
	var blood = blood_scene.instantiate()
	blood.global_position = global_position
	main.call_deferred("add_child", blood)
	queue_free()
```
## File: enemy.gd.uid
```
uid://b7bqhiu0ibhk2
```
## File: enemy.tscn
```
[gd_scene format=3 uid="uid://c3mln3lnfe82b"]

[ext_resource type="Script" uid="uid://b7bqhiu0ibhk2" path="res://enemy.gd" id="1_4gyqm"]
[ext_resource type="Texture2D" uid="uid://bxvuregxgx2dr" path="res://icon.svg" id="2_qi2p4"]

[sub_resource type="RectangleShape2D" id="RectangleShape2D_axdb7"]
size = Vector2(102, 102)

[node name="Enemy" type="CharacterBody2D" unique_id=560060966]
scale = Vector2(0.7, 0.7)
script = ExtResource("1_4gyqm")

[node name="Sprite2D" type="Sprite2D" parent="." unique_id=743196714]
modulate = Color(0.23345736, 0, 0.026983224, 1)
scale = Vector2(0.8, 0.8)
texture = ExtResource("2_qi2p4")

[node name="CollisionShape2D" type="CollisionShape2D" parent="." unique_id=473826843]
scale = Vector2(0.8, 0.8)
shape = SubResource("RectangleShape2D_axdb7")
```
## File: icon.svg
```
<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128"><rect width="124" height="124" x="2" y="2" fill="#363d52" stroke="#212532" stroke-width="4" rx="14"/><g fill="#fff" transform="translate(12.322 12.322)scale(.101)"><path d="M105 673v33q407 354 814 0v-33z"/><path fill="#478cbf" d="m105 673 152 14q12 1 15 14l4 67 132 10 8-61q2-11 15-15h162q13 4 15 15l8 61 132-10 4-67q3-13 15-14l152-14V427q30-39 56-81-35-59-83-108-43 20-82 47-40-37-88-64 7-51 8-102-59-28-123-42-26 43-46 89-49-7-98 0-20-46-46-89-64 14-123 42 1 51 8 102-48 27-88 64-39-27-82-47-48 49-83 108 26 42 56 81zm0 33v39c0 276 813 276 814 0v-39l-134 12-5 69q-2 10-14 13l-162 11q-12 0-16-11l-10-65H446l-10 65q-4 11-16 11l-162-11q-12-3-14-13l-5-69z"/><path d="M483 600c0 34 58 34 58 0v-86c0-34-58-34-58 0z"/><circle cx="725" cy="526" r="90"/><circle cx="299" cy="526" r="90"/></g><g fill="#414042" transform="translate(12.322 12.322)scale(.101)"><circle cx="307" cy="532" r="60"/><circle cx="717" cy="532" r="60"/></g></svg>
```
## File: icon.svg.import
```
[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://bxvuregxgx2dr"
path="res://.godot/imported/icon.svg-218a8f2b3041327d8a5756f3a245f83b.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://icon.svg"
dest_files=["res://.godot/imported/icon.svg-218a8f2b3041327d8a5756f3a245f83b.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
svg/scale=1.0
editor/scale_with_editor_scale=false
editor/convert_colors_with_editor_theme=false
```
## File: main.gd
```
extends Node2D

var enemy_scene = preload("res://enemy.tscn")
var bat_scene = preload("res://bat.tscn")

var kills = 0
var level = 1
var xp = 0
var max_xp = 5
var pending_upgrade = null
var survive_time = 0.0 # <--- ТАЙМЕР

var elements = [
	{"type": "FIRE", "name": "ОГОНЬ", "color": Color(1, 0.5, 0), "dmg": 2.0, "spd": 900},
	{"type": "ICE", "name": "ЛЕД", "color": Color(0, 1, 1), "dmg": 1.0, "spd": 1200},
	{"type": "POISON", "name": "ЯД", "color": Color(0, 1, 0), "dmg": 1.5, "spd": 400} 
]
var passives = [
	{"type": "passive", "id": "max_blood", "name": "ПАССИВКА:\n+20 Макс. Кровь", "color": Color(0.8, 0.8, 0.8)},
	{"type": "passive", "id": "cost", "name": "ПАССИВКА:\n-10% Расход крови", "color": Color(0.8, 0.8, 0.8)}
]

var global_mods = [
	{"type": "global", "id": "proj", "name": "МОДИФИКАТОР:\n+1 Снаряд"},
	{"type": "global", "id": "pierce", "name": "МОДИФИКАТОР:\n+1 Пробивание"},
	{"type": "global", "id": "fork", "name": "МОДИФИКАТОР:\nРазветвление"},
	{"type": "global", "id": "orbit", "name": "МОДИФИКАТОР:\nОрбита"}
]

func _ready():
	$Player.blood_changed.connect(_on_player_blood_changed)
	$Player.died.connect(_on_player_died)
	$SpawnTimer.timeout.connect(_on_spawn_timer_timeout)
	
	$UI/LevelUpScreen/Cards/Card1.pressed.connect(func(): _on_card_picked(0))
	$UI/LevelUpScreen/Cards/Card2.pressed.connect(func(): _on_card_picked(1))
	$UI/LevelUpScreen/Cards/Card3.pressed.connect(func(): _on_card_picked(2))
	
	$UI/LevelUpScreen/SlotSelector/BtnUP.pressed.connect(func(): _on_slot_picked("up"))
	$UI/LevelUpScreen/SlotSelector/BtnDOWN.pressed.connect(func(): _on_slot_picked("down"))
	$UI/LevelUpScreen/SlotSelector/BtnLEFT.pressed.connect(func(): _on_slot_picked("left"))
	$UI/LevelUpScreen/SlotSelector/BtnRIGHT.pressed.connect(func(): _on_slot_picked("right"))
	
	_on_player_blood_changed($Player.current_blood, $Player.max_blood)
	$UI/GameOverScreen.hide()
	$UI/LevelUpScreen.hide()
	update_ui()

func _process(delta):
	# Логика таймера
	if not $Player.is_dead and not get_tree().paused:
		survive_time += delta
		var minutes = int(survive_time) / 60
		var seconds = int(survive_time) % 60
		$UI/TimerLabel.text = "%02d:%02d" % [minutes, seconds]
		
		# === СКЕЙЛИНГ СПАВНА ===
		# Каждую минуту таймер спавна уменьшается. 
		# Начинаем с 1.0 сек, минимум - 0.15 сек (почти 7 врагов в секунду!)
		var new_wait_time = max(0.15, 1.0 - (survive_time / 60.0) * 0.25)
		$SpawnTimer.wait_time = new_wait_time

	if $UI/GameOverScreen.visible and Input.is_key_pressed(KEY_R): 
		get_tree().reload_current_scene()

func add_kill_and_xp():
	kills += 1
	xp += 1
	update_ui()
	if xp >= max_xp:
		level_up()

func update_ui():
	$UI/KillsLabel.text = "УБИТО: " + str(kills)
	$UI/XPBar.value = (float(xp) / max_xp) * 100.0
	$UI/XPBar/LevelLabel.text = "УРОВЕНЬ " + str(level)

func level_up():
	get_tree().paused = true 
	level += 1
	xp = 0
	max_xp = int(max_xp * 1.5) 
	update_ui()
	
	var c1; var c2; var c3
	
	# КАЖДЫЙ 5-й УРОВЕНЬ - ДАЕМ ГЛОБАЛЬНЫЕ МОДИФИКАТОРЫ!
	if level % 5 == 0:
		# Берем 3 уникальных глобальных мода
		var shuffled_mods = global_mods.duplicate()
		shuffled_mods.shuffle()
		c1 = shuffled_mods[0].duplicate()
		c2 = shuffled_mods[1].duplicate()
		c3 = shuffled_mods[2].duplicate()
		
		c1["display_name"] = c1["name"]
		c2["display_name"] = c2["name"]
		c3["display_name"] = c3["name"]
	else:
		# ОБЫЧНЫЙ УРОВЕНЬ (Стихии и пассивки)
		c1 = elements.pick_random().duplicate()
		c1["level"] = 1
		c1["display_name"] = c1["name"] + "\n(Новая, Ур. 1)"
		
		var upgradable_slots = {}
		for slot_key in $Player.slots.keys():
			var slot_data = $Player.slots[slot_key]
			if slot_data["name"] != "КРОВЬ":
				upgradable_slots[slot_key] = slot_data
				
		if upgradable_slots.size() > 0:
			var random_slot_key = upgradable_slots.keys().pick_random()
			c2 = upgradable_slots[random_slot_key].duplicate()
			c2["level"] += 1
			c2["dmg"] += 0.5 
			c2["display_name"] = c2["name"] + "\n(Апгрейд до Ур. " + str(c2["level"]) + ")"
			c2["is_upgrade"] = true 
			c2["target_slot"] = random_slot_key
		else:
			c2 = elements.pick_random().duplicate()
			c2["level"] = 1
			c2["display_name"] = c2["name"] + "\n(Новая, Ур. 1)"
			c2["is_upgrade"] = false

		c3 = passives.pick_random().duplicate()
		c3["display_name"] = c3["name"]
	
	# Применяем текст к карточкам (остальной код level_up оставляем как был)
	$UI/LevelUpScreen/Cards/Card1.text = c1["display_name"]
	$UI/LevelUpScreen/Cards/Card1.set_meta("upgrade", c1)
	
	$UI/LevelUpScreen/Cards/Card2.text = c2["display_name"]
	$UI/LevelUpScreen/Cards/Card2.set_meta("upgrade", c2)
	
	$UI/LevelUpScreen/Cards/Card3.text = c3["display_name"]
	$UI/LevelUpScreen/Cards/Card3.set_meta("upgrade", c3)
	
	$UI/LevelUpScreen/Cards.show()
	$UI/LevelUpScreen/SlotSelector.hide()
	$UI/LevelUpScreen.show()

func _on_card_picked(card_index):
	var btn = $UI/LevelUpScreen/Cards.get_child(card_index)
	pending_upgrade = btn.get_meta("upgrade")
	
	# 1. ЕСЛИ ЭТО ГЛОБАЛЬНЫЙ МОДИФИКАТОР (Выпадает на 5, 10, 15... уровнях)
	if pending_upgrade.has("type") and pending_upgrade["type"] == "global":
		if pending_upgrade["id"] == "proj":
			$Player.stats["projectiles"] += 1
		elif pending_upgrade["id"] == "pierce":
			$Player.stats["pierce"] += 1
		elif pending_upgrade["id"] == "fork":
			$Player.stats["fork"] += 1
		elif pending_upgrade["id"] == "orbit":
			$Player.stats["is_orbit"] = true
			
		$UI/LevelUpScreen.hide()
		get_tree().paused = false
		
	# 2. ЕСЛИ ЭТО ПАССИВКА (Применяется мгновенно)
	elif pending_upgrade.has("type") and pending_upgrade["type"] == "passive":
		if pending_upgrade["id"] == "max_blood":
			$Player.max_blood += 20.0
			$Player.add_blood(20.0) 
		elif pending_upgrade["id"] == "cost":
			$Player.shoot_cost *= 0.9 
			
		$UI/LevelUpScreen.hide()
		get_tree().paused = false
		$Player.update_blood()
		
	# 3. ЕСЛИ ЭТО АПГРЕЙД (Применяется мгновенно в тот слот, из которого пришел)
	elif pending_upgrade.has("is_upgrade") and pending_upgrade["is_upgrade"] == true:
		$Player.set_slot(pending_upgrade["target_slot"], pending_upgrade)
		
		$UI/LevelUpScreen.hide()
		get_tree().paused = false
		
	# 4. ЕСЛИ ЭТО НОВАЯ СТИХИЯ (Нужно спросить игрока, в какой слот её поставить)
	else:
		$UI/LevelUpScreen/Cards.hide()
		
		# Узнаем точные координаты игрока на мониторе
		var screen_pos = $Player.get_global_transform_with_canvas().origin
		
		# Центрируем меню крестовины вокруг Голема (с учетом размера кнопок 40x40)
		$UI/LevelUpScreen/SlotSelector.position = screen_pos
		$UI/LevelUpScreen/SlotSelector/BtnUP.position = Vector2(-20, -60)
		$UI/LevelUpScreen/SlotSelector/BtnDOWN.position = Vector2(-20, 20)
		$UI/LevelUpScreen/SlotSelector/BtnLEFT.position = Vector2(-60, -20)
		$UI/LevelUpScreen/SlotSelector/BtnRIGHT.position = Vector2(20, -20)
		
		$UI/LevelUpScreen/SlotSelector.show()

func _on_slot_picked(slot_name):
	$Player.set_slot(slot_name, pending_upgrade)
	$UI/LevelUpScreen.hide()
	get_tree().paused = false 

func _on_player_blood_changed(current, maximum):
	# Обновляем ХП бар
	$UI/HPBar.max_value = maximum
	$UI/HPBar.value = current
	$UI/HPBar/HPText.text = "КРОВЬ: " + str(int(current)) + " / " + str(int(maximum))

func _on_spawn_timer_timeout():
	var enemy = bat_scene.instantiate() if randf() < 0.3 else enemy_scene.instantiate()
	
	# === БЕСКОНЕЧНЫЙ СКЕЙЛИНГ ВРАГОВ ===
	# Каждую минуту (60 сек) враги становятся на 50% сильнее
	var difficulty_mult = 1.0 + (survive_time / 60.0) * 0.50 
	
	enemy.hp *= difficulty_mult
	enemy.damage *= difficulty_mult
	
	# Скорость тоже растет, но медленнее (+15% в минуту), 
	# чтобы они не обогнали игрока слишком быстро
	var max_enemy_speed = $Player.speed * 1.1 # Максимум на 10% быстрее игрока
	enemy.speed = min(enemy.speed * (1.0 + (survive_time / 60.0) * 0.15), max_enemy_speed)
	
	var random_angle = randf() * PI * 2
	enemy.global_position = $Player.global_position + Vector2(cos(random_angle), sin(random_angle)) * 800.0
	add_child(enemy)

func _on_player_died():
	var m = int(survive_time) / 60
	var s = int(survive_time) % 60
	$UI/GameOverScreen/Label.text = "ВЫСОХ...\nВРЕМЯ: %02d:%02d\nУБИТО: %d\nНажми R для рестарта" % [m, s, kills]
	$UI/GameOverScreen.show()
	$SpawnTimer.stop()
```
## File: main.gd.uid
```
uid://dvhjwcgt6ny5d
```
## File: main.tscn
```
[gd_scene format=3 uid="uid://drqef8p6ao404"]

[ext_resource type="Script" uid="uid://dvhjwcgt6ny5d" path="res://main.gd" id="1_h2yge"]
[ext_resource type="PackedScene" uid="uid://dsr6r302oa1kv" path="res://player.tscn" id="1_ig7tw"]
[ext_resource type="Texture2D" uid="uid://bxvuregxgx2dr" path="res://icon.svg" id="2_h2yge"]

[sub_resource type="StyleBoxFlat" id="StyleBoxFlat_h2yge"]
bg_color = Color(0.07016479, 0, 0, 0.83100003)

[sub_resource type="StyleBoxFlat" id="StyleBoxFlat_1bvp3"]
bg_color = Color(0.4876262, 0.000510932, 0.00028053008, 1)

[node name="Main" type="Node2D" unique_id=478555290]
script = ExtResource("1_h2yge")

[node name="Player" parent="." unique_id=18068788 instance=ExtResource("1_ig7tw")]
position = Vector2(589, 339)

[node name="UI" type="CanvasLayer" parent="." unique_id=787731232]
process_mode = 3

[node name="GameOverScreen" type="Control" parent="UI" unique_id=1065185398]
visible = false
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2

[node name="ColorRect" type="ColorRect" parent="UI/GameOverScreen" unique_id=351626627]
modulate = Color(0.05040361, 3.2969565e-06, 0.050402954, 1)
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2

[node name="Label" type="Label" parent="UI/GameOverScreen" unique_id=1538756553]
layout_mode = 1
anchors_preset = 8
anchor_left = 0.5
anchor_top = 0.5
anchor_right = 0.5
anchor_bottom = 0.5
offset_left = -135.5
offset_top = -11.5
offset_right = 135.5
offset_bottom = 11.5
grow_horizontal = 2
grow_vertical = 2
text = "ВЫСОХ... Нажми R для рестарта"

[node name="XPBar" type="ProgressBar" parent="UI" unique_id=1661953275]
anchors_preset = 12
anchor_top = 1.0
anchor_right = 1.0
anchor_bottom = 1.0
offset_top = -49.0
grow_horizontal = 2
grow_vertical = 0
show_percentage = false

[node name="LevelLabel" type="Label" parent="UI/XPBar" unique_id=1672304308]
layout_mode = 1
anchors_preset = 7
anchor_left = 0.5
anchor_top = 1.0
anchor_right = 0.5
anchor_bottom = 1.0
offset_left = -36.0
offset_top = -33.0
offset_right = 52.0
offset_bottom = 16.0
grow_horizontal = 2
grow_vertical = 0
theme_override_colors/font_outline_color = Color(0, 0, 0, 1)
theme_override_constants/outline_size = 4
text = "Lv. 1
"

[node name="KillsLabel" type="Label" parent="UI" unique_id=781251336]
anchors_preset = 1
anchor_left = 1.0
anchor_right = 1.0
offset_left = -73.0
offset_bottom = 23.0
grow_horizontal = 0
theme_override_colors/font_outline_color = Color(0, 0, 0, 1)
theme_override_constants/outline_size = 4
text = "УБИТО: 0"

[node name="LevelUpScreen" type="Control" parent="UI" unique_id=306399433]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2

[node name="Cards" type="HBoxContainer" parent="UI/LevelUpScreen" unique_id=1592633928]
layout_mode = 1
anchors_preset = 8
anchor_left = 0.5
anchor_top = 0.5
anchor_right = 0.5
anchor_bottom = 0.5
offset_left = -350.0
offset_top = -350.0
offset_right = 350.0
offset_bottom = 350.0
grow_horizontal = 2
grow_vertical = 2

[node name="Card1" type="Button" parent="UI/LevelUpScreen/Cards" unique_id=557321939]
custom_minimum_size = Vector2(150, 200)
layout_mode = 2
size_flags_horizontal = 6
size_flags_vertical = 4
autowrap_mode = 2

[node name="Card2" type="Button" parent="UI/LevelUpScreen/Cards" unique_id=1873390612]
custom_minimum_size = Vector2(150, 200)
layout_mode = 2
size_flags_horizontal = 6
size_flags_vertical = 4
autowrap_mode = 2

[node name="Card3" type="Button" parent="UI/LevelUpScreen/Cards" unique_id=468434774]
custom_minimum_size = Vector2(150, 200)
layout_mode = 2
size_flags_horizontal = 6
size_flags_vertical = 4
autowrap_mode = 2

[node name="SlotSelector" type="Control" parent="UI/LevelUpScreen" unique_id=1692372421]
layout_mode = 1
anchors_preset = 8
anchor_left = 0.5
anchor_top = 0.5
anchor_right = 0.5
anchor_bottom = 0.5
offset_left = -100.0
offset_top = -100.0
offset_right = 100.0
offset_bottom = 100.0
grow_horizontal = 2
grow_vertical = 2

[node name="BtnRIGHT" type="Button" parent="UI/LevelUpScreen/SlotSelector" unique_id=26112543]
layout_mode = 1
anchors_preset = 8
anchor_left = 0.5
anchor_top = 0.5
anchor_right = 0.5
anchor_bottom = 0.5
offset_left = 90.0
offset_top = -6.0
offset_right = 130.0
offset_bottom = 34.0
grow_horizontal = 2
grow_vertical = 2

[node name="BtnLEFT" type="Button" parent="UI/LevelUpScreen/SlotSelector" unique_id=2093458048]
layout_mode = 1
anchors_preset = 8
anchor_left = 0.5
anchor_top = 0.5
anchor_right = 0.5
anchor_bottom = 0.5
offset_left = -107.0
offset_top = -6.0
offset_right = -67.0
offset_bottom = 34.0
grow_horizontal = 2
grow_vertical = 2

[node name="BtnUP" type="Button" parent="UI/LevelUpScreen/SlotSelector" unique_id=979079110]
layout_mode = 1
anchors_preset = 8
anchor_left = 0.5
anchor_top = 0.5
anchor_right = 0.5
anchor_bottom = 0.5
offset_left = -7.0
offset_top = -99.0
offset_right = 33.0
offset_bottom = -59.0
grow_horizontal = 2
grow_vertical = 2

[node name="BtnDOWN" type="Button" parent="UI/LevelUpScreen/SlotSelector" unique_id=1396081775]
layout_mode = 1
anchors_preset = 8
anchor_left = 0.5
anchor_top = 0.5
anchor_right = 0.5
anchor_bottom = 0.5
offset_left = -7.0
offset_top = 85.0
offset_right = 33.0
offset_bottom = 125.0
grow_horizontal = 2
grow_vertical = 2

[node name="TimerLabel" type="Label" parent="UI" unique_id=1899288170]
anchors_preset = 5
anchor_left = 0.5
anchor_right = 0.5
offset_left = -20.0
offset_right = 20.0
offset_bottom = 23.0
grow_horizontal = 2
theme_override_colors/font_outline_color = Color(0, 0, 0, 1)
theme_override_constants/outline_size = 4

[node name="HPBar" type="ProgressBar" parent="UI" unique_id=1979600627]
offset_right = 251.0
offset_bottom = 27.0
theme_override_styles/background = SubResource("StyleBoxFlat_h2yge")
theme_override_styles/fill = SubResource("StyleBoxFlat_1bvp3")
show_percentage = false

[node name="HPText" type="Label" parent="UI/HPBar" unique_id=1251068618]
layout_mode = 0
offset_right = 40.0
offset_bottom = 23.0

[node name="SpawnTimer" type="Timer" parent="." unique_id=148135211]
autostart = true

[node name="ParallaxBackground" type="ParallaxBackground" parent="." unique_id=716100285]

[node name="ParallaxLayer" type="ParallaxLayer" parent="ParallaxBackground" unique_id=764967520]
motion_mirroring = Vector2(2000, 2000)

[node name="TextureRect" type="TextureRect" parent="ParallaxBackground/ParallaxLayer" unique_id=478455458]
modulate = Color(0.49705487, 0, 0.091540374, 1)
offset_right = 2000.0
offset_bottom = 2000.0
texture = ExtResource("2_h2yge")
stretch_mode = 1
```
## File: player.gd
```
extends CharacterBody2D

signal blood_changed(current_blood, max_blood)
signal died

var speed = 300.0
var max_blood = 100.0
var current_blood = max_blood
var is_dead = false
var i_frames = 0.0 # Таймер неуязвимости после получения урона

# Глобальные модификаторы игрока
var stats = {
	"projectiles": 1,
	"pierce": 0,
	"fork": 0,
	"proj_speed": 1.0,
	"lifespan": 1.5,
	"is_orbit": false 
}

# --- ПЕРЕМЕННЫЕ РЫВКА ---
var dash_speed = 900.0
var dash_time = 0.2
var dash_timer = 0.0
var is_dashing = false
var dash_cooldown = 1.0
var dash_cd_timer = 0.0
var last_direction = Vector2.RIGHT

var bullet_scene = preload("res://bullet.tscn")
var fire_rate = 0.3 
var fire_timer = 0.0
var shoot_cost = 1.0 # <-- Теперь это можно менять пассивками!

# Базовые слоты теперь имеют имя и уровень
var slots = {
	"right": {"name": "КРОВЬ", "type": "BLOOD", "color": Color(1, 0.2, 0.2), "dmg": 1.0, "spd": 600, "level": 1},
	"down":  {"name": "КРОВЬ", "type": "BLOOD", "color": Color(1, 0.2, 0.2), "dmg": 1.0, "spd": 600, "level": 1},
	"left":  {"name": "КРОВЬ", "type": "BLOOD", "color": Color(1, 0.2, 0.2), "dmg": 1.0, "spd": 600, "level": 1},
	"up":    {"name": "КРОВЬ", "type": "BLOOD", "color": Color(1, 0.2, 0.2), "dmg": 1.0, "spd": 600, "level": 1}
}

func _physics_process(delta):
	if is_dead: return
	i_frames -= delta # Таймер неуязвимости тикает вниз
	dash_cd_timer -= delta
	
	# ЛОГИКА РЫВКА
	if is_dashing:
		dash_timer -= delta
		velocity = last_direction * dash_speed
		move_and_slide()
		if dash_timer <= 0:
			is_dashing = false
			# ВОЗВРАЩАЕМ ПЛОТНОСТЬ ПОСЛЕ РЫВКА
			set_collision_layer_value(1, true)
			set_collision_mask_value(1, true)
		return # Блокируем обычное движение
		
	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction != Vector2.ZERO:
		last_direction = direction # Запоминаем, куда смотрели, для рывка
		
	velocity = direction * speed
	move_and_slide()
	
	# ЗАПУСК РЫВКА
	if Input.is_key_pressed(KEY_SPACE) and dash_cd_timer <= 0 and current_blood >= 10:
		current_blood -= 10
		update_blood()
		is_dashing = true
		dash_timer = dash_time
		dash_cd_timer = dash_cooldown
		# СТАНОВИМСЯ ПРИЗРАКОМ (ПРОХОДИМ СКВОЗЬ ВРАГОВ!)
		set_collision_layer_value(1, false)
		set_collision_mask_value(1, false)
		
	fire_timer -= delta
	if fire_timer <= 0:
		shoot()
		fire_timer = fire_rate

func shoot():
	if current_blood <= 0: return 
	current_blood -= shoot_cost 
	update_blood()
	
	var mouse_pos = get_global_mouse_position()
	var base_angle = global_position.direction_to(mouse_pos).angle()
	
	# === 8-СТОРОННЯЯ ЛОГИКА ===
	# Превращаем угол в число от 0 до 7 (8 секторов)
	var angle_norm = fposmod(base_angle + PI/8.0, PI * 2)
	var sector = int(angle_norm / (PI/4.0))
	
	var s1 = null
	var s2 = null
	# 0=Вправо, 1=Вправо-Вниз, 2=Вниз, 3=Вниз-Влево, 4=Влево, 5=Влево-Вверх, 6=Вверх, 7=Вверх-Вправо
	match sector:
		0: s1 = slots["right"]
		1: s1 = slots["right"]; s2 = slots["down"]
		2: s1 = slots["down"]
		3: s1 = slots["down"]; s2 = slots["left"]
		4: s1 = slots["left"]
		5: s1 = slots["left"]; s2 = slots["up"]
		6: s1 = slots["up"]
		7: s1 = slots["up"]; s2 = slots["right"]

	# Вычисляем финальный снаряд
	var f_type = s1["type"]
	var f_color = s1["color"]
	var f_dmg = s1["dmg"]
	var f_spd = s1["spd"]

	if s2 != null:
		# Если смешиваем с кровью - кровь игнорируется, берется стихия
		if s1["type"] == "BLOOD":
			f_type = s2["type"]; f_color = s2["color"]; f_dmg = s2["dmg"]; f_spd = s2["spd"]
		elif s2["type"] == "BLOOD":
			f_type = s1["type"]; f_color = s1["color"]; f_dmg = s1["dmg"]; f_spd = s1["spd"]
		# ИНАЧЕ - МАТРИЦА РЕАКЦИЙ
		elif (s1["type"] == "FIRE" and s2["type"] == "ICE") or (s2["type"] == "FIRE" and s1["type"] == "ICE"):
			f_type = "STEAM"
			f_color = Color(0.8, 0.8, 0.8) # Серый пар
			f_dmg = (s1["dmg"] + s2["dmg"]) * 0.8
			f_spd = 500.0
		elif (s1["type"] == "FIRE" and s2["type"] == "POISON") or (s2["type"] == "FIRE" and s1["type"] == "POISON"):
			f_type = "EXPLOSION"
			f_color = Color(1, 0.2, 0) # Красно-оранжевый
			f_dmg = (s1["dmg"] + s2["dmg"]) * 1.5 # Огромный урон
			f_spd = 800.0
		elif (s1["type"] == "ICE" and s2["type"] == "POISON") or (s2["type"] == "ICE" and s1["type"] == "POISON"):
			f_type = "FROSTBITE"
			f_color = Color(0, 0.5, 0.5) # Темно-бирюзовый
			f_dmg = (s1["dmg"] + s2["dmg"])
			f_spd = 700.0

	# === ЛОГИКА МНОЖЕСТВА СНАРЯДОВ (+1 снаряд) ===
	var p_count = stats["projectiles"]
	var spread = PI / 2.0 # Максимальный конус - 90 градусов
	if p_count == 1: spread = 0.0
	
	for i in range(p_count):
		var bullet_angle = base_angle
		if p_count > 1:
			# Равномерно распределяем пули внутри конуса
			var offset = -spread/2.0 + (spread / float(p_count - 1)) * i
			bullet_angle += offset
			
		var b = bullet_scene.instantiate()
		b.shooter = self 
		b.global_position = global_position + Vector2.RIGHT.rotated(bullet_angle) * 40.0
		b.global_rotation = bullet_angle 
		b.z_index = 5 
		
		# Передаем статы
		b.type = f_type
		b.modulate = f_color
		b.damage = f_dmg
		b.speed = f_spd * stats["proj_speed"]
		b.lifespan = stats["lifespan"]
		b.pierce = stats["pierce"]
		b.fork = stats["fork"]
		b.is_orbit = stats["is_orbit"]
		
		get_tree().current_scene.add_child(b)

func set_slot(slot_name, upgrade_data):
	slots[slot_name] = upgrade_data
	# Красим квадратик и пишем уровень (например, "2")
	var lvl_text = str(upgrade_data["level"])
	
	if slot_name == "up": 
		$VisualUp.color = upgrade_data["color"]
		$VisualUp/LvlText.text = lvl_text
	if slot_name == "down": 
		$VisualDown.color = upgrade_data["color"]
		$VisualDown/LvlText.text = lvl_text
	if slot_name == "left": 
		$VisualLeft.color = upgrade_data["color"]
		$VisualLeft/LvlText.text = lvl_text
	if slot_name == "right": 
		$VisualRight.color = upgrade_data["color"]
		$VisualRight/LvlText.text = lvl_text

func add_blood(amount):
	if is_dead: return
	current_blood = min(current_blood + amount, max_blood)
	update_blood()

func take_damage(amount):
	# Защита: Мертв? В рывке? Неуязвим после удара? ИГРА НА ПАУЗЕ? -> Игнорируем урон!
	if is_dead or is_dashing or i_frames > 0 or get_tree().paused: 
		return 
		
	current_blood -= amount
	i_frames = 0.5 # ДАЕМ ПОЛСЕКУНДЫ НЕУЯЗВИМОСТИ! (Тик урона)
	update_blood()
	
	# Визуально мигаем красным, чтобы игрок понял, что получил урон
	modulate = Color(1, 0, 0) # Красим в красный
	await get_tree().create_timer(0.2).timeout
	modulate = Color(1, 1, 1) # Возвращаем нормальный цвет

func update_blood():
	if current_blood <= 0 and not is_dead:
		current_blood = 0
		die()
	blood_changed.emit(current_blood, max_blood)

func die():
	is_dead = true
	died.emit()
```
## File: player.gd.uid
```
uid://cnntiuohq4xlf
```
## File: player.tscn
```
[gd_scene format=3 uid="uid://dsr6r302oa1kv"]

[ext_resource type="Script" uid="uid://cnntiuohq4xlf" path="res://player.gd" id="1_onrkg"]
[ext_resource type="Texture2D" uid="uid://bxvuregxgx2dr" path="res://icon.svg" id="2_i3pqv"]

[sub_resource type="RectangleShape2D" id="RectangleShape2D_axdb7"]
size = Vector2(126.5, 127)

[node name="Player" type="CharacterBody2D" unique_id=18068788]
script = ExtResource("1_onrkg")

[node name="Sprite2D" type="Sprite2D" parent="." unique_id=768954389]
modulate = Color(0.4291978, 0.1230552, 0.114979275, 1)
texture = ExtResource("2_i3pqv")

[node name="CollisionShape2D" type="CollisionShape2D" parent="." unique_id=1911278730]
shape = SubResource("RectangleShape2D_axdb7")

[node name="AimPivot" type="Node2D" parent="." unique_id=530291022]

[node name="Muzzle" type="Marker2D" parent="AimPivot" unique_id=337539834]
position = Vector2(50, 0)

[node name="Camera2D" type="Camera2D" parent="." unique_id=1153963822]
position_smoothing_enabled = true

[node name="VisualLeft" type="ColorRect" parent="." unique_id=1913680469]
offset_left = -121.0
offset_top = -22.0
offset_right = -80.0
offset_bottom = 19.0
color = Color(0.85814106, 0.85814106, 0.85814106, 0.5)

[node name="LvlText" type="Label" parent="VisualLeft" unique_id=1418734476]
layout_mode = 1
anchors_preset = 8
anchor_left = 0.5
anchor_top = 0.5
anchor_right = 0.5
anchor_bottom = 0.5
offset_left = -20.0
offset_top = -11.5
offset_right = 20.0
offset_bottom = 11.5
grow_horizontal = 2
grow_vertical = 2
theme_override_colors/font_color = Color(1, 1, 1, 1)
theme_override_colors/font_outline_color = Color(0, 0, 0, 1)
theme_override_constants/outline_size = 4
theme_override_font_sizes/font_size = 14
horizontal_alignment = 1
vertical_alignment = 1

[node name="VisualDown" type="ColorRect" parent="." unique_id=10699235]
offset_left = -21.0
offset_top = 70.0
offset_right = 20.0
offset_bottom = 111.0
color = Color(0.85814106, 0.85814106, 0.85814106, 0.5)

[node name="LvlText" type="Label" parent="VisualDown" unique_id=17414510]
layout_mode = 1
anchors_preset = 8
anchor_left = 0.5
anchor_top = 0.5
anchor_right = 0.5
anchor_bottom = 0.5
offset_left = -20.0
offset_top = -11.5
offset_right = 20.0
offset_bottom = 11.5
grow_horizontal = 2
grow_vertical = 2
theme_override_colors/font_color = Color(1, 1, 1, 1)
theme_override_colors/font_outline_color = Color(0, 0, 0, 1)
theme_override_constants/outline_size = 4
theme_override_font_sizes/font_size = 14
horizontal_alignment = 1
vertical_alignment = 1

[node name="VisualRight" type="ColorRect" parent="." unique_id=1179263144]
offset_left = 77.0
offset_top = -22.0
offset_right = 118.0
offset_bottom = 19.0
color = Color(0.85814106, 0.85814106, 0.85814106, 0.5)

[node name="LvlText" type="Label" parent="VisualRight" unique_id=1652989169]
layout_mode = 1
anchors_preset = 8
anchor_left = 0.5
anchor_top = 0.5
anchor_right = 0.5
anchor_bottom = 0.5
offset_left = -20.0
offset_top = -11.5
offset_right = 20.0
offset_bottom = 11.5
grow_horizontal = 2
grow_vertical = 2
theme_override_colors/font_color = Color(1, 1, 1, 1)
theme_override_colors/font_outline_color = Color(0, 0, 0, 1)
theme_override_constants/outline_size = 4
theme_override_font_sizes/font_size = 14
horizontal_alignment = 1
vertical_alignment = 1

[node name="VisualUp" type="ColorRect" parent="." unique_id=1815524682]
offset_left = -21.0
offset_top = -114.0
offset_right = 20.0
offset_bottom = -73.0
color = Color(0.85814106, 0.85814106, 0.85814106, 0.5)

[node name="LvlText" type="Label" parent="VisualUp" unique_id=1605859175]
layout_mode = 1
anchors_preset = 8
anchor_left = 0.5
anchor_top = 0.5
anchor_right = 0.5
anchor_bottom = 0.5
offset_left = -20.0
offset_top = -11.5
offset_right = 20.0
offset_bottom = 11.5
grow_horizontal = 2
grow_vertical = 2
theme_override_colors/font_color = Color(1, 1, 1, 1)
theme_override_colors/font_outline_color = Color(0, 0, 0, 1)
theme_override_constants/outline_size = 4
theme_override_font_sizes/font_size = 14
horizontal_alignment = 1
vertical_alignment = 1
```
## File: project.godot
```
; Engine configuration file.
; It's best edited using the editor UI and not directly,
; since the parameters that go here are not all obvious.
;
; Format:
;   [section] ; section goes between []
;   param=value ; assign values to parameters

config_version=5

[application]

config/name="BleedingOut"
run/main_scene="uid://drqef8p6ao404"
config/features=PackedStringArray("4.7", "GL Compatibility")
config/icon="res://icon.svg"

[display]

window/stretch/mode="canvas_items"
window/stretch/aspect="expand"

[dotnet]

project/assembly_name="BleedingOut"

[input]

move_up={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":16,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":87,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
]
}
move_down={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":16,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":83,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
]
}
move_left={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":65,"key_label":0,"unicode":97,"location":0,"echo":false,"script":null)
]
}
move_right={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":68,"key_label":0,"unicode":100,"location":0,"echo":false,"script":null)
]
}
shoot={
"deadzone": 0.2,
"events": [Object(InputEventMouseButton,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"button_mask":0,"position":Vector2(0, 0),"global_position":Vector2(0, 0),"factor":1.0,"button_index":1,"canceled":false,"pressed":false,"double_click":false,"script":null)
]
}

[physics]

3d/physics_engine="Jolt Physics"

[rendering]

rendering_device/driver.windows="d3d12"
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
```
## File: puddle.gd
```
extends Area2D
var damage = 5.0
func _ready():
	await get_tree().create_timer(3.0).timeout # Лужа живет 3 секунды
	queue_free()
func _physics_process(delta):
	for body in get_overlapping_bodies():
		if body.has_method("take_damage"):
			body.take_damage(damage * delta) # Наносит урон, пока враг стоит в ней
```
## File: puddle.gd.uid
```
uid://cj1ftyeilnrqp
```
## File: puddle.tscn
```
[gd_scene format=3 uid="uid://brp2hiffyqx57"]

[ext_resource type="Script" uid="uid://cj1ftyeilnrqp" path="res://puddle.gd" id="1_5h5e0"]
[ext_resource type="Texture2D" uid="uid://bxvuregxgx2dr" path="res://icon.svg" id="2_d74ux"]

[sub_resource type="CircleShape2D" id="CircleShape2D_axdb7"]
radius = 32.24903

[node name="Puddle" type="Area2D" unique_id=1217628442]
script = ExtResource("1_5h5e0")

[node name="Sprite2D" type="Sprite2D" parent="." unique_id=119964204]
modulate = Color(0, 0.59607846, 0.19607843, 0.45882353)
scale = Vector2(0.5, 0.5)
texture = ExtResource("2_d74ux")

[node name="CollisionShape2D" type="CollisionShape2D" parent="." unique_id=1682291375]
shape = SubResource("CircleShape2D_axdb7")
```
