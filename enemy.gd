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
