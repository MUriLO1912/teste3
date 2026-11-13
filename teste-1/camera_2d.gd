extends Camera2D

# Variáveis de controlo do shake
var forca_shake: float = 0.0
var temporizador_shake: float = 0.0
var posicao_original: Vector2 = Vector2.ZERO

func _ready() -> void:
	# Guarda a posição padrão da câmara em relação ao pai
	posicao_original = offset

func _process(delta: float) -> void:
	if temporizador_shake > 0:
		# Reduz o temporizador ao longo do tempo
		temporizador_shake -= delta
		
		# A força vai diminuindo gradualmente (fade out) à medida que o tempo acaba
		var forca_atual = forca_shake * (temporizador_shake / temporizador_total) if temporizador_total > 0 else 0.0
		
		# Aplica um deslocamento aleatório (offset)
		offset = Vector2(
			randf_range(-forca_atual, forca_atual),
			randf_range(-forca_atual, forca_atual)
		)
		
		# Quando o tempo acaba, restaura a câmara para o sítio original
		if temporizador_shake <= 0:
			offset = posicao_original

# Variável auxiliar para guardar a duração inicial do shake
var temporizador_total: float = 0.0

# Função pública que chamas a partir de qualquer sítio (ex: do Player)
func abalar(intensidade: float, duracao: float) -> void:
	forca_shake = intensidade
	temporizador_shake = duracao
	temporizador_total = duracao
