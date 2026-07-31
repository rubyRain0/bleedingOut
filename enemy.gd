extends CharacterBody2D

var speed = 120.0
var hp = 3.0 
var damage_per_second = 15.0 
var player = null
var blood_scene = preload("res://blood_drop.tscn")

func _ready():
	player = get_tree().current_scene.get_node_or_null("Player")

func _physics_process(delta):
	if player and not player.is_dead:
		var direction = global_position.direction_to(player.global_position)
		velocity = direction * speed
		move_and_slide()
		
		# Точный урон при любом столкновении твердых тел!
		for i in get_slide_collision_count():
			var col = get_slide_collision(i)
			var collider = col.get_collider()
			if collider == player:
				player.take_damage(damage_per_second * delta)

func take_damage(amount):
	hp -= amount
	if hp <= 0:
		die()

func die():
	var main = get_tree().current_scene
	if main.has_method("add_kill_and_xp"):
		main.add_kill_and_xp() # Даем игроку Опыт и Фраг!
		
	var blood = blood_scene.instantiate()
	blood.global_position = global_position
	main.call_deferred("add_child", blood)
	queue_free()
