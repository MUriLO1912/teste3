extends Area2D

var alvo: Vector2
var chao: bool = false
var ataque: bool = false

func _process(delta: float) -> void:
	if alvo != Vector2.ZERO:
		var d = global_position.distance_to(alvo)
		if d < 20:
			chao = true
			var inimigos = self.get_overlapping_bodies()
			inimigos = Global.Limpar(inimigos)
			if not ataque:
				for i in inimigos:
					if i.has_method("LevarDano"):
						i.LevarDano(15, "pedra", global_position)
				ataque = true
			if $Timer.is_stopped():
				$Timer.start()
		var dir = global_position.direction_to(alvo)
		global_position += dir.normalized() * 1200 * delta

func _on_body_entered(body: Node2D) -> void:
	if "tipo" in body:
		var tipo: String = body.tipo
		tipo = tipo.strip_edges()
		if body.has_method("LevarDano"):
			if tipo == "aerio":
				body.LevarDano(20, "pedra", global_position)
				print("ar")
			print("levar dano")
		print(tipo)
	print(body)

func Mirar(a):
	if a is Vector2:
		alvo = a

func _on_timer_timeout() -> void:
	get_tree().call_group("camera", "abalar", 2, 0.5)
	queue_free()
