extends Area2D

var speed = 600.0 
var damage = 1.0 
var shooter = null # <-- Сюда мы запишем того, кто выстрелил

func _ready():
	body_entered.connect(_on_body_entered)
	await get_tree().create_timer(1.5).timeout
	queue_free()

func _physics_process(delta):
	var direction = Vector2.RIGHT.rotated(global_rotation)
	global_position += direction * speed * delta

func _on_body_entered(body):
	# Железобетонная проверка: если мы коснулись того, кто стрелял - игнорируем!
	if body == shooter:
		return
		
	# Если коснулись врага
	if body.has_method("take_damage"):
		body.take_damage(damage)
		queue_free()
