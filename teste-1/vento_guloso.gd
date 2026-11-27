extends Area2D

var dir: Vector2 = Vector2.ZERO
var dono: Node2D
var caminho: float = 0.0
var _atingidos: Array = []
var _tempo_rastro: float = 0.0

func _ready() -> void:
	$MeshInstance2D.self_modulate = Color(0.76, 0.86, 0.76, 0.92)
	scale = Vector2(0.5, 0.4)
	var tw = create_tween()
	tw.tween_property(self, "scale", Vector2(1.45, 1.35), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	if dir != Vector2.ZERO:
		var passo: float = 1350.0 * delta
		global_position += dir * passo
		caminho += passo
		_tempo_rastro += delta
		if _tempo_rastro >= 0.02:
			_tempo_rastro = 0.0
			Global.particulas(global_position, Color(0.78, 0.86, 0.78), 3, 25.0, 80.0, 3.0, 0.18, -dir, 30.0)
		if caminho >= 1150.0:
			modulate.a = clampf(1.0 - ((caminho - 1150.0) / 250.0), 0.0, 1.0)
		if caminho >= 1400.0:
			queue_free()

func Mirar(d, do):
	if do is Node2D:
		dono = do
	if d is Vector2:
		var di = global_position.direction_to(d)
		dir = di.normalized() if di != Vector2.ZERO else Vector2.RIGHT
		rotation = dir.angle()

func _on_body_entered(body: Node2D) -> void:
	if body == dono or _atingidos.has(body):
		return
	if body.is_in_group("parede") or body.is_in_group("limite_mapa"):
		Global.particulas(global_position, Color(0.78, 0.86, 0.78), 10, 45.0, 140.0, 3.5, 0.22, -dir, 65.0)
		queue_free()
		return
	if body.is_in_group("inimigos") or body.has_method("LevarDano"):
		_atingidos.append(body)
		if body.has_method("LevarDano"):
			body.LevarDano(8, "vento", global_position)
			Player.registrar_acerto()
		if "knockback" in body:
			body.knockback = dir * 420.0
		Global.particulas(body.global_position, Color(0.78, 0.86, 0.78), 12, 90.0, 230.0, 4.0, 0.25, dir, 45.0)
		Global.onda_choque(body.global_position, 6.0, 34.0, Color(0.76, 0.86, 0.76), 3.0, 0.2)
		Global.hitstop(0.14, 0.032)
		get_tree().call_group("camera", "abalar", 0.9, 0.16)
		Global.som("vento", -10.0, 1.1, 1.3)
