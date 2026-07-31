extends Node2D

var enemy_scene = preload("res://enemy.tscn")
var kills = 0
var level = 1
var xp = 0
var max_xp = 5
var pending_upgrade = null

var elements = [
	{"type": "element", "name": "ОГОНЬ", "color": Color(1, 1, 0), "dmg": 2.0, "spd": 900},
	{"type": "element", "name": "ЛЕД", "color": Color(0, 1, 1), "dmg": 1.0, "spd": 1200},
	{"type": "element", "name": "КИСЛОТА", "color": Color(0, 1, 0), "dmg": 1.5, "spd": 400}
]

var passives = [
	{"type": "passive", "id": "max_blood", "name": "ПАССИВКА:\n+20 Макс. Кровь", "color": Color(0.8, 0.8, 0.8)},
	{"type": "passive", "id": "cost", "name": "ПАССИВКА:\n-10% Расход крови", "color": Color(0.8, 0.8, 0.8)}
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

func _process(_delta):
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
	
	# КАРТОЧКА 1: НОВАЯ СТИХИЯ
	var c1 = elements.pick_random().duplicate()
	c1["level"] = 1
	c1["display_name"] = c1["name"] + " (Ур. 1)"
	
	# КАРТОЧКА 2: АПГРЕЙД
	var c2 = null
	var equipped = []
	for slot in $Player.slots.values():
		if slot["name"] != "КРОВЬ": # Если это не базовая атака
			equipped.append(slot)
			
	if equipped.size() > 0:
		c2 = equipped.pick_random().duplicate()
		c2["level"] += 1
		c2["dmg"] += 0.5 # Прибавляем урон за уровень!
		c2["display_name"] = c2["name"] + " (Ур. " + str(c2["level"]) + ")"
	else:
		# Если апгрейдить нечего, даем еще одну случайную новую
		c2 = elements.pick_random().duplicate()
		c2["level"] = 1
		c2["display_name"] = c2["name"] + " (Ур. 1)"

	# КАРТОЧКА 3: ПАССИВКА
	var c3 = passives.pick_random().duplicate()
	c3["display_name"] = c3["name"]
	
	# Назначаем данные в кнопки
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
	
	if pending_upgrade["type"] == "passive":
		if pending_upgrade["id"] == "max_blood":
			$Player.max_blood += 20.0
			$Player.add_blood(20.0) 
		elif pending_upgrade["id"] == "cost":
			$Player.shoot_cost *= 0.9 
			
		$UI/LevelUpScreen.hide()
		get_tree().paused = false
		$Player.update_blood()
	else:
		$UI/LevelUpScreen/Cards.hide()
		
		# --- МАГИЯ СИНХРОНИЗАЦИИ ---
		# Узнаем точные координаты игрока на мониторе (с учетом камеры)
		var screen_pos = $Player.get_global_transform_with_canvas().origin
		# Смещаем менюшку на половину её размера (-100 по X и Y), чтобы центр кнопок был ровно на Игроке
		$UI/LevelUpScreen/SlotSelector.position = screen_pos - Vector2(100, 100)
		
		$UI/LevelUpScreen/SlotSelector.show()

func _on_slot_picked(slot_name):
	$Player.set_slot(slot_name, pending_upgrade)
	$UI/LevelUpScreen.hide()
	get_tree().paused = false 

func _on_player_blood_changed(current, maximum):
	$UI/BloodLabel.text = "КРОВЬ (ХП): " + str(int(current)) + " / " + str(int(maximum))

func _on_spawn_timer_timeout():
	var enemy = enemy_scene.instantiate()
	var random_angle = randf() * PI * 2
	enemy.global_position = $Player.global_position + Vector2(cos(random_angle), sin(random_angle)) * 800.0
	add_child(enemy)

func _on_player_died():
	$UI/GameOverScreen/Label.text = "ПЕРЕСОХ...\nУБИТО: " + str(kills) + "\nНажми R для рестарта"
	$UI/GameOverScreen.show()
	$SpawnTimer.stop()
