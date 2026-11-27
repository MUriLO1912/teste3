extends Camera2D

# Variáveis de controlo do shake
var forca_shake: float = 0.0
var temporizador_shake: float = 0.0
var posicao_original: Vector2 = Vector2.ZERO
var recuo_atual: Vector2 = Vector2.ZERO
var olhar_mouse: Vector2 = Vector2.ZERO
var zoom_base: Vector2 = Vector2.ONE
var zoom_alvo: Vector2 = Vector2.ONE
var ruido_fase: float = 0.0

func _ready() -> void:
	# Guarda a posição padrão da câmara em relação ao pai
	posicao_original = offset
	zoom_base = zoom
	zoom_alvo = zoom
	ignore_rotation = false
	position_smoothing_enabled = true
	position_smoothing_speed = 9.0

func _process(delta: float) -> void:
	var shake_offset: Vector2 = Vector2.ZERO
	var shake_rot: float = 0.0
	if temporizador_shake > 0:
		# Reduz o temporizador ao longo do tempo
		temporizador_shake -= delta
		ruido_fase += delta * 62.0
		
		# A força vai diminuindo gradualmente (fade out) à medida que o tempo acaba
		var progresso: float = clampf(temporizador_shake / temporizador_total, 0.0, 1.0) if temporizador_total > 0 else 0.0
		var forca_atual: float = forca_shake * progresso * progresso
		
		# Aplica um deslocamento aleatório (offset)
		shake_offset = Vector2(
			sin(ruido_fase * 1.37) * 0.5 + randf_range(-0.5, 0.5),
			cos(ruido_fase * 1.73) * 0.5 + randf_range(-0.5, 0.5)
		) * forca_atual
		shake_rot = randf_range(-1.0, 1.0) * forca_atual * 0.0022
		
		# Quando o tempo acaba, restaura a câmara para o sítio original
		if temporizador_shake <= 0:
			temporizador_shake = 0.0
			forca_shake = 0.0
			offset = posicao_original
			rotation = 0.0
	
	recuo_atual = recuo_atual.lerp(Vector2.ZERO, minf(16.0 * delta, 1.0))
	var mouse_local: Vector2 = get_local_mouse_position()
	var alvo_olhar: Vector2 = (mouse_local * 0.085).limit_length(42.0)
	olhar_mouse = olhar_mouse.lerp(alvo_olhar, minf(7.5 * delta, 1.0))
	offset = posicao_original + olhar_mouse + recuo_atual + shake_offset
	rotation = lerpf(rotation, shake_rot, minf(24.0 * delta, 1.0))
	zoom = zoom.lerp(zoom_alvo, minf(12.0 * delta, 1.0))
	zoom_alvo = zoom_alvo.lerp(zoom_base, minf(7.0 * delta, 1.0))

# Variável auxiliar para guardar a duração inicial do shake
var temporizador_total: float = 0.0

# Função pública que chamas a partir de qualquer sítio (ex: do Player)
func abalar(intensidade: float, duracao: float) -> void:
	var intensidade_real: float = intensidade * 4.5
	if temporizador_shake > 0.0 and intensidade_real < forca_shake * 0.85:
		forca_shake = minf(forca_shake + intensidade_real * 0.35, 28.0)
		temporizador_shake = maxf(temporizador_shake, duracao * 0.75)
		temporizador_total = maxf(temporizador_total, temporizador_shake)
	else:
		forca_shake = minf(intensidade_real, 28.0)
		temporizador_shake = duracao
		temporizador_total = duracao

func empurrar(direcao: Vector2, forca: float = 12.0) -> void:
	if direcao != Vector2.ZERO:
		recuo_atual += direcao.normalized() * forca
		recuo_atual = recuo_atual.limit_length(36.0)

func pulso_zoom(fator: float = 0.05) -> void:
	zoom_alvo = zoom_base * Vector2(1.0 + fator, 1.0 + fator)
