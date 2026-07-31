extends Area2D

func _ready():
	# Подключаем сигнал: когда кто-то касается капли
	body_entered.connect(_on_body_entered)

func _on_body_entered(body):
	# Если коснулся игрок (поверяем по имени или методу)
	if body.name == "Player":
		if body.has_method("add_blood"):
			body.add_blood(10) # Даем 10 крови (настрой по балансу)
			queue_free() # Удаляем каплю со сцены
