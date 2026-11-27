extends CharacterBody2D

var SPEED: float = 15.0
var SPEED_max: float = 15.0
var Vida: float = 50.0
var Vida_max: float = 50.0
var knockback: Vector2 = Vector2.ZERO

var _movimento: Vector2 = Vector2.ZERO
var _escala_base: Vector2 = Vector2.ONE
var _fase_flutuar: float = 0.0
var _tempo_rastro: float = 0.0
var _cd_ataque: float = 0.0
var _vida_visual: float = 100.0
var _morto: bool = false

func _ready() -> void:
	_escala_base = $MeshInstance2D.scale
	_fase_flutuar = randf() * TAU
	$MeshInstance2D.scale = _escala_base * 0.2
	var tw = create_tween()
	tw.tween_property($MeshInstance2D, "scale", _escala_base, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_criar_sombra()

func _criar_sombra() -> void:
	var sombra = Polygon2D.new()
	var pts = PackedVector2Array()
	for i in range(14):
		var a: float = (TAU * float(i)) / 14.0
		pts.append(Vector2(cos(a) * 11.0, sin(a) * 4.5))
	sombra.polygon = pts
	sombra.color = Color(0.1, 0.45, 0.5, 0.28)
	sombra.position = Vector2(0.0, 18.0)
	sombra.z_index = -2
	add_child(sombra)

func _buscar_inimigo_mais_proximo() -> Node2D:
	var inimigos = Global.Limpar(get_tree().get_nodes_in_group("inimigos"))
	if inimigos.is_empty():
		return null
	var melhor: Node2D = inimigos[0]
	var melhor_dist: float = global_position.distance_squared_to(melhor.global_position)
	for i in inimigos:
		var d: float = global_position.distance_squared_to(i.global_position)
		if d < melhor_dist:
			melhor_dist = d
			melhor = i
	return melhor

func _buscar_dono() -> Node2D:
	for p in Global.Limpar(get_tree().get_nodes_in_group("player")):
		if p != self and p.has_node("cajado"):
			return p
	return null

func _physics_process(delta: float) -> void:
	if _morto:
		return
	_cd_ataque = maxf(_cd_ataque - delta, 0.0)
	if knockback != Vector2.ZERO:
		knockback = knockback.move_toward(Vector2.ZERO, 1300.0 * delta)

	var pct: float = clampf((Vida * 100.0) / maxf(Vida_max, 1.0), 0.0, 100.0)
	_vida_visual = lerpf(_vida_visual, pct, minf(16.0 * delta, 1.0))
	$ProgressBar.value = _vida_visual

	_fase_flutuar += delta * 5.2
	$MeshInstance2D.position.y = sin(_fase_flutuar) * 4.5
	$MeshInstance2D.self_modulate = Color(0.76, 0.88, 0.82, 0.76 + sin(_fase_flutuar * 1.4) * 0.14)

	_tempo_rastro += delta
	if _tempo_rastro >= 0.09:
		_tempo_rastro = 0.0
		Global.particulas(global_position + Vector2(0.0, 6.0), Color(0.62, 0.8, 0.72, 0.65), 1, 8.0, 28.0, 3.0, 0.28, Vector2.UP, 60.0)

	var alvo: Node2D = _buscar_inimigo_mais_proximo()
	if alvo != null:
		var dist: float = global_position.distance_to(alvo.global_position)
		if dist < 44.0 and _cd_ataque <= 0.0:
			_cd_ataque = 0.55
			var dir_atk: Vector2 = global_position.direction_to(alvo.global_position)
			_movimento = dir_atk * 320.0
			Global.squash($MeshInstance2D, _escala_base * Vector2(1.3, 0.78), _escala_base, 0.06, 0.15)
			Global.particulas(alvo.global_position, Color(0.64, 0.82, 0.74), 10, 60.0, 170.0, 4.0, 0.28)
			Global.som("alma", -10.0, 1.05, 1.25)
			if alvo.has_method("LevarDano"):
				alvo.LevarDano(SPEED, "alma", global_position)
				Player.registrar_acerto()
			LevarDano(SPEED * 0.65, "normal", alvo.global_position)
		elif dist <= 40.0:
			_movimento = _movimento.move_toward(Vector2.ZERO, 1400.0 * delta)
		else:
			$NavigationAgent2D.target_position = alvo.global_position
			var next = $NavigationAgent2D.get_next_path_position()
			var dir: Vector2 = global_position.direction_to(next) if global_position.distance_to(next) > 10.0 else global_position.direction_to(alvo.global_position)
			_movimento = _movimento.move_toward(dir * 235.0, 1350.0 * delta)
	else:
		var dono: Node2D = _buscar_dono()
		if dono != null:
			var orbita: Vector2 = dono.global_position + Vector2(cos(_fase_flutuar * 0.45), sin(_fase_flutuar * 0.45)) * 68.0
			var dist_o: float = global_position.distance_to(orbita)
			if dist_o > 14.0:
				_movimento = _movimento.move_toward(global_position.direction_to(orbita) * minf(dist_o * 3.5, 210.0), 1100.0 * delta)
			else:
				_movimento = _movimento.move_toward(Vector2.ZERO, 900.0 * delta)
		else:
			_movimento = _movimento.move_toward(Vector2.ZERO, 1200.0 * delta)

	velocity = _movimento + knockback
	move_and_slide()

func Criar(vida, vel):
	SPEED = vel
	SPEED_max = vel
	Vida = vida
	Vida_max = vida

func LevarDano(dano, tipo_dano, p):
	if _morto or not $Timer.is_stopped():
		return
	$Timer.start()
	var dir_kb: Vector2 = -(global_position.direction_to(p)).normalized()
	knockback = (dir_kb if dir_kb != Vector2.ZERO else Vector2.RIGHT) * 140.0
	var dano_f: float = float(dano)
	if tipo_dano == "alma":
		dano_f += float(dano) / 2.0
	Vida -= dano_f
	Global.flash_no($MeshInstance2D, Color(2.5, 2.5, 2.5, 1.0), Color.WHITE, 0.14)
	Global.squash($MeshInstance2D, _escala_base * Vector2(1.24, 0.78), _escala_base, 0.05, 0.14)
	Global.particulas(global_position, Color(0.62, 0.8, 0.72), 8, 45.0, 130.0, 3.5, 0.26)
	Global.texto_flutuante(global_position, "-%d" % int(roundf(dano_f)), Color(0.74, 0.88, 0.8), 15)
	if Vida <= 0.0:
		_morto = true
		Global.onda_choque(global_position, 8.0, 48.0, Color(0.6, 0.78, 0.7), 4.0, 0.28)
		Global.particulas(global_position, Color(0.62, 0.8, 0.72), 18, 60.0, 190.0, 4.2, 0.4)
		Global.som("alma", -10.0, 0.65, 0.8)
		queue_free()
