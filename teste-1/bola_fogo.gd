extends Area2D

var dir: Vector2
var dono: Node2D
var caminho: float = 0

func _process(delta: float) -> void:
	if dir != Vector2.ZERO:
		global_position += dir * 500 * delta
		caminho += 500 * delta
		if caminho >= 1500:
			queue_free()

func Mirar(p, pai):
	dono = pai
	dir = global_position.direction_to(p)

func _on_body_entered(body: Node2D) -> void:
	print(body.name)
	if body == dono:
		pass
	elif body.is_in_group("parede"):
		queue_free()
	else:
		if body.has_method("LevarDano"):
			body.LevarDano(15, "fogo", global_position)
			get_tree().call_group("camera", "abalar", 1.5, 0.5)
			queue_free()

func tipo(t: String):
	if t == "alma":
		$MeshInstance2D.self_modulate = Color(0.82, 1.0, 1.0, 1.0)
