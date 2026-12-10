extends CharacterBody2D

var can: bool = false
var can2: bool = false
var Vida: float = 100.0
var Vida_max: float = 100.0
var parado: bool = false
var timer: float = 0.0
var passo: float = 0.0
var tipo: String = "terrestre"
var knockback: Vector2 = Vector2.ZERO

var _movimento: Vector2 = Vector2.ZERO
var _escala_base: Vector2 = Vector2.ONE
var _cor_base: Color = Color("004d00")
var _motivo_stun: String = "gelo"
var _estado: String = "normal"
var _tempo_estado: float = 0.0
var _cd_ataque: float = 0.0
var _dir_bote: Vector2 = Vector2.RIGHT
var _acertou_bote: bool = false
var _fase_bob: float = 0.0
var _vida_visual: float = 100.0
var _vida_rastro: float = 100.0
var _barra_rastro: ProgressBar
var _morto: bool = false

func _ready() -> void:
	_escala_base = $Sprite.scale
	_cor_base = $Sprite.self_modulate
	_fase_bob = randf() * TAU
	$Timer.wait_time = 0.16
	$Timer2.wait_time = 0.16
	$Timer3.wait_time = 4.0
	_criar_sombra()
	_configurar_barra()

func _criar_sombra() -> void:
	var sombra = Polygon2D.new()
	var pts = PackedVector2Array()
	for i in range(14):
		var a: float = (TAU * float(i)) / 14.0
		pts.append(Vector2(cos(a) * 13.0, sin(a) * 5.5))
	sombra.polygon = pts
	sombra.color = Color(0.0, 0.0, 0.0, 0.32)
	sombra.position = Vector2(0.0, 17.0)
	sombra.z_index = -2
	add_child(sombra)

func _configurar_barra() -> void:
	_barra_rastro = ProgressBar.new()
	_barra_rastro.show_percentage = false
	_barra_rastro.position = $ProgressBar.position
	_barra_rastro.size = $ProgressBar.size
	_barra_rastro.value = 100.0
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.09, 0.07, 0.94)
	bg.set_border_width_all(1)
	bg.border_color = Color(0.54, 0.42, 0.24, 1.0)
	bg.set_corner_radius_all(3)
	var fill = StyleBoxFlat.new()
	fill.bg_color = Color(0.86, 0.68, 0.32, 0.95)
	fill.set_corner_radius_all(2)
	_barra_rastro.add_theme_stylebox_override("background", bg)
	_barra_rastro.add_theme_stylebox_override("fill", fill)
	add_child(_barra_rastro)
	move_child(_barra_rastro, $ProgressBar.get_index())
	var bg_transp = StyleBoxFlat.new()
	bg_transp.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	bg_transp.set_border_width_all(1)
	bg_transp.border_color = Color(0.54, 0.42, 0.24, 1.0)
	bg_transp.set_corner_radius_all(3)
	var fill_hp = StyleBoxFlat.new()
	fill_hp.bg_color = Color(0.68, 0.14, 0.12, 1.0)
	fill_hp.set_corner_radius_all(2)
	$ProgressBar.add_theme_stylebox_override("background", bg_transp)
	$ProgressBar.add_theme_stylebox_override("fill", fill_hp)

func _buscar_alvo() -> Node2D:
	var players = Global.Limpar(get_tree().get_nodes_in_group("player"))
	if players.is_empty():
		return null
	var melhor: Node2D = players[0]
	var melhor_dist: float = global_position.distance_squared_to(melhor.global_position)
	for p in players:
		var d: float = global_position.distance_squared_to(p.global_position)
		if d < melhor_dist:
			melhor_dist = d
			melhor = p
	return melhor

func _tem_linha_visao(alvo: Node2D) -> bool:
	var espaco = get_world_2d().direct_space_state
	if espaco == null:
		return true
	var q = PhysicsRayQueryParameters2D.create(global_position, alvo.global_position, 3, [get_rid(), alvo.get_rid()])
	var hit: Dictionary = espaco.intersect_ray(q)
	if hit.is_empty():
		return true
	var col = hit.get("collider")
	if col != null and (col.is_in_group("inimigos") or col.is_in_group("player")):
		return true
	return false

func _separacao() -> Vector2:
	var empurrao: Vector2 = Vector2.ZERO
	for outro in Global.Limpar(get_tree().get_nodes_in_group("inimigos")):
		if outro == self:
			continue
		var diff: Vector2 = global_position - outro.global_position
		var dist: float = diff.length()
		if dist > 0.01 and dist < 32.0:
			empurrao += (diff / dist) * (32.0 - dist) * 3.0
	return empurrao.limit_length(75.0)

#----------------------------- Animação (sprite feito no LibreSprite: goblin.png)
func _atualizar_animacao() -> void:
	var anim: String = "parado"
	if parado:
		anim = "atordoado"
	elif _estado == "preparar":
		anim = "preparar"
	elif _estado == "bote":
		anim = "bote"
	elif _estado == "normal" and _movimento.length() > 30.0:
		anim = "andar"
	if $Sprite.animation != anim:
		$Sprite.play(anim)

	# o desenho olha pra direita; flip_h vira pra esquerda
	var dir_x: float = _movimento.x
	if _estado == "preparar" or _estado == "bote":
		dir_x = _dir_bote.x
	if absf(dir_x) > 5.0 and not parado:
		$Sprite.flip_h = dir_x < 0.0

func _physics_process(delta: float) -> void:
	if _morto:
		return
	_atualizar_animacao()
	_cd_ataque = maxf(_cd_ataque - delta, 0.0)
	if knockback != Vector2.ZERO:
		knockback = knockback.move_toward(Vector2.ZERO, 1350.0 * delta)

	var pct: float = clampf((100.0 * Vida) / maxf(Vida_max, 1.0), 0.0, 100.0)
	_vida_visual = lerpf(_vida_visual, pct, minf(18.0 * delta, 1.0))
	if _vida_rastro > _vida_visual:
		_vida_rastro = move_toward(_vida_rastro, _vida_visual, 45.0 * delta)
	else:
		_vida_rastro = _vida_visual
	$ProgressBar.value = _vida_visual
	_barra_rastro.value = _vida_rastro

	if parado:
		passo += delta
		$Sprite.position.x = sin(passo * 48.0) * 2.5
		if _motivo_stun == "gelo":
			$Sprite.self_modulate = Color(0.54, 0.7, 0.82, 1.0)
		else:
			$Sprite.self_modulate = Color(0.86, 0.72, 0.34, 1.0)
		if passo >= timer:
			passo = 0.0
			timer = 0.0
			parado = false
			$Sprite.position.x = 0.0
			$Sprite.self_modulate = _cor_base
		_movimento = _movimento.move_toward(Vector2.ZERO, 1800.0 * delta)
		velocity = _movimento + knockback
		move_and_slide()
		return

	$Sprite.position.x = 0.0
	var alvo: Node2D = _buscar_alvo()

	if _estado == "preparar":
		_tempo_estado -= delta
		if alvo != null and _tempo_estado > 0.1:
			var d_att: Vector2 = global_position.direction_to(alvo.global_position)
			if d_att != Vector2.ZERO:
				_dir_bote = d_att
		_movimento = _movimento.move_toward(Vector2.ZERO, 1400.0 * delta)
		var pulso: float = 0.5 + 0.5 * sin(_tempo_estado * 42.0)
		$Sprite.self_modulate = _cor_base.lerp(Color(0.95, 0.3, 0.12, 1.0), 0.55 + pulso * 0.45)
		$Sprite.scale = _escala_base * Vector2(1.22, 0.8)
		if _tempo_estado <= 0.0:
			_estado = "bote"
			_tempo_estado = 0.2
			_acertou_bote = false
			$Sprite.scale = _escala_base * Vector2(0.8, 1.28)
			Global.particulas(global_position + Vector2(0.0, 12.0), Color(0.84, 0.56, 0.3), 7, 35.0, 110.0, 3.5, 0.22, -_dir_bote, 50.0)
	elif _estado == "bote":
		_tempo_estado -= delta
		_movimento = _dir_bote * 540.0
		$Sprite.self_modulate = Color(0.92, 0.36, 0.14, 1.0)
		if alvo != null and not _acertou_bote and global_position.distance_to(alvo.global_position) < 46.0:
			_acertou_bote = true
			if "parry" in alvo and alvo.parry and "can_dano" in alvo and not alvo.can_dano:
				alvo.LevarDano(25, "normal", global_position)
				_estado = "normal"
				_cd_ataque = 0.7
			else:
				alvo.LevarDano(25, "normal", global_position)
				_estado = "recuperar"
				_tempo_estado = 0.34
				_cd_ataque = 0.65
		elif _tempo_estado <= 0.0:
			_estado = "recuperar"
			_tempo_estado = 0.3
			_cd_ataque = 0.55
	elif _estado == "recuperar":
		_tempo_estado -= delta
		_movimento = _movimento.move_toward(Vector2.ZERO, 1800.0 * delta)
		$Sprite.self_modulate = _cor_base
		$Sprite.scale = $Sprite.scale.lerp(_escala_base, minf(12.0 * delta, 1.0))
		if _tempo_estado <= 0.0:
			_estado = "normal"
	else:
		$Sprite.self_modulate = _cor_base
		if alvo != null and ((can and $Timer.is_stopped()) or can2):
			var dist_alvo: float = global_position.distance_to(alvo.global_position)
			var visivel: bool = _tem_linha_visao(alvo)
			if dist_alvo <= 74.0 and visivel and _cd_ataque <= 0.0:
				_dir_bote = global_position.direction_to(alvo.global_position)
				if _dir_bote == Vector2.ZERO:
					_dir_bote = Vector2.RIGHT
				_estado = "preparar"
				_tempo_estado = 0.28
				Global.texto_flutuante(global_position, "!", Color(0.96, 0.38, 0.18), 20, true)
				Global.som("alerta", -13.0, 0.92, 1.1)
			elif dist_alvo <= 50.0 and visivel:
				_movimento = _movimento.move_toward(Vector2.ZERO, 1600.0 * delta)
			else:
				var dir: Vector2 = Vector2.ZERO
				if visivel:
					dir = global_position.direction_to(alvo.global_position)
				else:
					$NavigationAgent2D.target_position = alvo.global_position
					var next_pos: Vector2 = $NavigationAgent2D.get_next_path_position()
					if global_position.distance_to(next_pos) > 10.0:
						dir = global_position.direction_to(next_pos)
					else:
						dir = global_position.direction_to(alvo.global_position)
				if dir != Vector2.ZERO:
					var sep: Vector2 = _separacao() if dist_alvo > 74.0 else Vector2.ZERO
					_movimento = _movimento.move_toward(dir * 240.0 + sep, 1500.0 * delta)
				else:
					_movimento = _movimento.move_toward(Vector2.ZERO, 1500.0 * delta)
		else:
			_movimento = _movimento.move_toward(Vector2.ZERO, 1500.0 * delta)
		_fase_bob += delta * (11.0 if _movimento.length() > 30.0 else 3.5)
		var bob: float = sin(_fase_bob) * (0.07 if _movimento.length() > 30.0 else 0.03)
		$Sprite.scale = $Sprite.scale.lerp(_escala_base * Vector2(1.0 - bob, 1.0 + bob), minf(14.0 * delta, 1.0))

	velocity = _movimento + knockback
	move_and_slide()

func LevarDano(dano, tipo_dano, p):
	if _morto or not $Timer2.is_stopped():
		return
	var dir_kb: Vector2 = -(global_position.direction_to(p)).normalized()
	if dir_kb == Vector2.ZERO:
		dir_kb = Vector2.RIGHT
	knockback = dir_kb * (230.0 if tipo_dano == "critico" else 145.0)
	$Timer.start()
	$Timer2.start()
	$Timer3.start()
	can2 = true
	if _estado == "preparar" and tipo_dano == "critico":
		_estado = "normal"
		_cd_ataque = 0.3

	var dano_final: float = maxf(float(dano), 1.0)
	var critico: bool = tipo_dano == "critico"
	var cor_texto: Color = _cor_por_tipo(str(tipo_dano))

	if parado:
		var era_gelo: bool = _motivo_stun == "gelo"
		parado = false
		passo = 0.0
		timer = 0.0
		$Sprite.position.x = 0.0
		$Sprite.self_modulate = _cor_base
		dano_final = ceilf(dano_final * 1.4)
		critico = true
		if era_gelo:
			cor_texto = Color(0.74, 0.86, 0.94)
			Global.particulas(global_position, Color(0.74, 0.86, 0.94), 18, 90.0, 240.0, 4.5, 0.38)
			Global.onda_choque(global_position, 8.0, 52.0, Color(0.7, 0.84, 0.92), 4.2, 0.25)
			Global.texto_flutuante(global_position + Vector2(0.0, -20.0), "QUEBRA!", Color(0.78, 0.88, 0.96), 15, true)
			Global.som("quebra_gelo", -7.0, 0.94, 1.1)
		else:
			cor_texto = Color(0.92, 0.76, 0.34)
			Global.particulas(global_position, Color(0.92, 0.76, 0.34), 16, 90.0, 230.0, 4.2, 0.35)
			Global.texto_flutuante(global_position + Vector2(0.0, -20.0), "CONTRA-GOLPE!", Color(0.94, 0.8, 0.36), 14, true)
			Global.som("crit", -7.0, 0.95, 1.1)
	else:
		Global.som("crit" if critico else "hit", -9.0, 0.92, 1.12)

	Vida -= dano_final
	Global.flash_no($Sprite, Color(3.2, 3.2, 3.2, 1.0), Color.WHITE, 0.14)
	Global.squash($Sprite, _escala_base * Vector2(1.32, 0.72), _escala_base, 0.06, 0.15)
	Global.particulas(global_position, cor_texto, 10, 65.0, 190.0, 4.0, 0.28, dir_kb, 60.0)
	Global.texto_flutuante(global_position, "%d" % int(roundf(dano_final)), cor_texto, 19, critico)

	if Vida <= 0.0:
		_morrer()

func _cor_por_tipo(t: String) -> Color:
	match t:
		"fogo":
			return Color(0.92, 0.46, 0.16)
		"alma":
			return Color(0.66, 0.84, 0.76)
		"pedra":
			return Color(0.88, 0.58, 0.26)
		"vento":
			return Color(0.76, 0.86, 0.76)
		"critico":
			return Color(0.94, 0.78, 0.34)
		_:
			return Color(0.94, 0.9, 0.82)

func _morrer() -> void:
	_morto = true
	Global.hitstop(0.06, 0.065)
	Global.onda_choque(global_position, 10.0, 64.0, Color(0.3, 0.92, 0.35), 6.0, 0.3)
	Global.particulas(global_position, Color(0.22, 0.72, 0.22), 24, 80.0, 260.0, 5.5, 0.45)
	Global.som("morte", -7.0, 0.9, 1.08)
	get_tree().call_group("camera", "abalar", 1.8, 0.26)
	if Player.classe == "necromante":
		Player.Mortes.append({"vida": 100, "dano": 25})
		for p in Global.Limpar(get_tree().get_nodes_in_group("player")):
			if p.has_node("cajado"):
				Global.alma_guiada(global_position, p)
				break
	queue_free()

func stun(time, motivo: String = "gelo"):
	passo = 0.0
	timer = time
	parado = true
	_motivo_stun = motivo
	_estado = "normal"
	if motivo == "gelo":
		$Sprite.self_modulate = Color(0.54, 0.7, 0.82, 1.0)
	else:
		$Sprite.self_modulate = Color(0.86, 0.72, 0.34, 1.0)

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		can = true

func _on_area_2d_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		can = false
		for b in $Area2D.get_overlapping_bodies():
			if b != body and b.is_in_group("player"):
				can = true
				break

func _on_timer_3_timeout() -> void:
	can2 = false
