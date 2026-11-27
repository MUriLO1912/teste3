extends Area2D

var alvo: Vector2 = Vector2.ZERO
var chao: bool = false
var ataque: bool = false
var dono: Node2D
var _tem_alvo: bool = false
var _vel: float = 950.0
var _tempo_rastro: float = 0.0
var _marcador: Node2D
var _atingidos_ar: Array = []

func _process(delta: float) -> void:
	if not _tem_alvo or chao:
		return
	rotation += delta * 9.5
	_vel = move_toward(_vel, 1850.0, 1600.0 * delta)
	var d: float = global_position.distance_to(alvo)
	var passo: float = _vel * delta
	_tempo_rastro += delta
	if _tempo_rastro >= 0.02:
		_tempo_rastro = 0.0
		Global.particulas(global_position, Color(1.0, 0.45, 0.1), 4, 30.0, 110.0, 6.0, 0.3)
		Global.particulas(global_position, Color(0.35, 0.22, 0.15), 2, 15.0, 65.0, 5.0, 0.25)

	if d <= maxf(passo, 22.0):
		global_position = alvo
		chao = true
		_detonar()
	else:
		var dir: Vector2 = global_position.direction_to(alvo)
		global_position += dir * passo

func _detonar() -> void:
	if is_instance_valid(_marcador):
		_marcador.queue_free()
	if not ataque:
		ataque = true
		var inimigos = Global.Limpar(get_tree().get_nodes_in_group("inimigos"))
		var acertou: bool = false
		for i in inimigos:
			if global_position.distance_to(i.global_position) <= 115.0:
				if i.has_method("LevarDano"):
					i.LevarDano(22, "pedra", global_position)
					acertou = true
				if "knockback" in i:
					var dir_kb: Vector2 = global_position.direction_to(i.global_position)
					i.knockback = (dir_kb if dir_kb != Vector2.ZERO else Vector2.RIGHT) * 320.0
		if acertou:
			Player.registrar_acerto()
		Global.marca_chao(global_position, 58.0, Color(0.08, 0.06, 0.05, 0.55), 3.0)
		Global.onda_choque(global_position, 14.0, 125.0, Color(1.0, 0.52, 0.12), 9.0, 0.36, 36)
		Global.onda_choque(global_position, 8.0, 88.0, Color(1.0, 0.88, 0.4), 5.0, 0.26, 28)
		Global.particulas(global_position, Color(1.0, 0.46, 0.08), 32, 110.0, 340.0, 6.5, 0.48)
		Global.particulas(global_position, Color(0.45, 0.3, 0.2), 18, 80.0, 240.0, 5.5, 0.42)
		Global.hitstop(0.05, 0.075)
		get_tree().call_group("camera", "abalar", 3.2, 0.45)
		get_tree().call_group("camera", "pulso_zoom", 0.065)
		Global.som("meteoro", -5.0, 0.88, 1.04)
	$MeshInstance2D.visible = false
	if $Timer.is_stopped():
		$Timer.start()

func _on_body_entered(body: Node2D) -> void:
	if chao or body == dono or _atingidos_ar.has(body):
		return
	if "tipo" in body:
		var t: String = str(body.tipo).strip_edges()
		if body.has_method("LevarDano") and t == "aerio":
			_atingidos_ar.append(body)
			body.LevarDano(20, "pedra", global_position)
			Player.registrar_acerto()
			Global.particulas(body.global_position, Color(1.0, 0.55, 0.15), 14, 80.0, 210.0, 5.0, 0.3)

func Mirar(a, pai = null):
	dono = pai
	if a is Vector2:
		alvo = a
		_tem_alvo = true
		var dist: float = global_position.distance_to(alvo)
		var eta: float = clampf(dist / 1350.0, 0.18, 0.65)
		_marcador = Global.marcador_alvo(alvo, 105.0, Color(1.0, 0.25, 0.12), eta)

func _on_timer_timeout() -> void:
	if is_instance_valid(_marcador):
		_marcador.queue_free()
	queue_free()

func _exit_tree() -> void:
	if is_instance_valid(_marcador):
		_marcador.queue_free()
