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
