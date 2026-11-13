extends Area2D

var dir: Vector2
var dono: Node2D
var caminho: float = 0

func _process(delta: float) -> void:
	if dono != null and dir != Vector2.ZERO:
		global_position += dir * 1500 * delta
		caminho += 1500 * delta
		if caminho >= 1500:
			queue_free()

func Mirar(d, do):
	if do is Node2D:
		dono = do
	if d is Vector2:
		var di = global_position.direction_to(d)
		dir = di.normalized()
		look_at(dir)

func _on_body_entered(body: Node2D) -> void:
	if body == dono:
		pass
	if body.has_method("LevarDano"):
		body.LevarDano(2, "vento", global_position)
	if "knockback" in body:
		body.knockback = -(global_position.direction_to(body.global_position)) * 100
	print(body)
