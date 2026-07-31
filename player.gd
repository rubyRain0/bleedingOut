extends CharacterBody2D

signal blood_changed(current_blood, max_blood)
signal died

var speed = 300.0
var max_blood = 100.0
var current_blood = max_blood
var is_dead = false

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
	"right": {"name": "КРОВЬ", "type": "element", "color": Color(1, 0.2, 0.2), "dmg": 1.0, "spd": 600, "level": 1},
	"down":  {"name": "КРОВЬ", "type": "element", "color": Color(1, 0.2, 0.2), "dmg": 1.0, "spd": 600, "level": 1},
	"left":  {"name": "КРОВЬ", "type": "element", "color": Color(1, 0.2, 0.2), "dmg": 1.0, "spd": 600, "level": 1},
	"up":    {"name": "КРОВЬ", "type": "element", "color": Color(1, 0.2, 0.2), "dmg": 1.0, "spd": 600, "level": 1}
}

func _physics_process(delta):
	if is_dead: return
	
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
	var shoot_dir = global_position.direction_to(mouse_pos)
	var shoot_angle = shoot_dir.angle()
	
	var bullet = bullet_scene.instantiate()
	bullet.shooter = self 
	bullet.global_position = global_position + shoot_dir * 40.0
	bullet.global_rotation = shoot_angle 
	bullet.z_index = 5 
	
	var pi_4 = PI / 4.0 
	var slot_key = "right"
	
	if shoot_angle >= -pi_4 and shoot_angle <= pi_4: slot_key = "right"
	elif shoot_angle > pi_4 and shoot_angle < 3 * pi_4: slot_key = "down"
	elif shoot_angle < -pi_4 and shoot_angle > -3 * pi_4: slot_key = "up"
	else: slot_key = "left"

	var s_data = slots[slot_key]
	bullet.modulate = s_data["color"]
	bullet.speed = s_data["spd"]
	bullet.damage = s_data["dmg"]

	get_tree().current_scene.add_child(bullet)

func set_slot(slot_name, upgrade_data):
	slots[slot_name] = upgrade_data
	if slot_name == "up": $VisualUp.color = upgrade_data["color"]
	if slot_name == "down": $VisualDown.color = upgrade_data["color"]
	if slot_name == "left": $VisualLeft.color = upgrade_data["color"]
	if slot_name == "right": $VisualRight.color = upgrade_data["color"]

func add_blood(amount):
	if is_dead: return
	current_blood = min(current_blood + amount, max_blood)
	update_blood()

func take_damage(amount):
	if is_dead or is_dashing: return # ВО ВРЕМЯ РЫВКА НЕУЯЗВИМОСТЬ!
	current_blood -= amount
	update_blood()

func update_blood():
	if current_blood <= 0 and not is_dead:
		current_blood = 0
		die()
	blood_changed.emit(current_blood, max_blood)

func die():
	is_dead = true
	died.emit()
