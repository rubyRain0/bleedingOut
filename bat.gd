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
