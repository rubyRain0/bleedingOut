extends Area2D
var damage = 5.0
func _ready():
	await get_tree().create_timer(3.0).timeout # Лужа живет 3 секунды
	queue_free()
func _physics_process(delta):
	for body in get_overlapping_bodies():
		if body.has_method("take_damage"):
			body.take_damage(damage * delta) # Наносит урон, пока враг стоит в ней
