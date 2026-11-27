extends Area2D

var dir: Vector2 = Vector2.ZERO
var dono: Node2D
var caminho: float = 0.0
var _tipo_proj: String = "fogo"
var _vel_atual: float = 420.0
var _tempo_rastro: float = 0.0
var _cor_principal: Color = Color(0.92, 0.44, 0.12, 1.0)
var _impactou: bool = false

func _ready() -> void:
	scale = Vector2(0.08, 0.08)
	var tw = create_tween()
	tw.tween_property(self, "scale", Vector2(0.3, 0.22), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	if _impactou:
		return
	if dir != Vector2.ZERO:
		_vel_atual = move_toward(_vel_atual, 720.0, 950.0 * delta)
		var passo: float = _vel_atual * delta
		global_position += dir * passo
		caminho += passo
		rotation = dir.angle()
		_tempo_rastro += delta
		if _tempo_rastro >= 0.025:
			_tempo_rastro = 0.0
			Global.particulas(global_position, _cor_principal, 2, 12.0, 48.0, 3.8, 0.22, -dir, 35.0)
		if caminho >= 1400.0:
			Global.particulas(global_position, _cor_principal, 8, 30.0, 95.0, 3.5, 0.22)
			queue_free()

func Mirar(p, pai):
	dono = pai
	if p is Vector2:
		var d: Vector2 = global_position.direction_to(p)
		dir = d.normalized() if d != Vector2.ZERO else Vector2.RIGHT
		rotation = dir.angle()

func _on_body_entered(body: Node2D) -> void:
	if _impactou or body == dono:
		return
	if body.is_in_group("parede") or body.is_in_group("limite_mapa"):
		_explodir(false)
		return
	if body.has_method("LevarDano"):
		body.LevarDano(15, _tipo_proj, global_position)
		if is_instance_valid(dono) and dono.is_in_group("player"):
			Player.registrar_acerto()
		_explodir(true)

func _explodir(acertou_alvo: bool) -> void:
	_impactou = true
	Global.particulas(global_position, _cor_principal, 16 if acertou_alvo else 10, 70.0, 210.0, 4.5, 0.32)
	Global.onda_choque(global_position, 6.0, 44.0 if acertou_alvo else 28.0, _cor_principal.lightened(0.2), 4.5, 0.22)
	if acertou_alvo:
		Global.hitstop(0.12, 0.038)
		get_tree().call_group("camera", "abalar", 1.5, 0.26)
		get_tree().call_group("camera", "empurrar", dir, 5.0)
		Global.som("hit", -8.0, 0.95, 1.15)
	else:
		get_tree().call_group("camera", "abalar", 0.6, 0.14)
		Global.som("hit", -14.0, 1.2, 1.4)
	queue_free()

func tipo(t: String):
	_tipo_proj = t
	if t == "alma":
		_cor_principal = Color(0.56, 0.78, 0.7, 1.0)
		$MeshInstance2D.self_modulate = Color(0.74, 0.88, 0.82, 1.0)
