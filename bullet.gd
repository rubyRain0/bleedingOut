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
