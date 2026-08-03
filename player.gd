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
