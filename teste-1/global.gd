extends Node

var _hitstop_id: int = 0
var _sfx_cache: Dictionary = {}
var _audio_pool: Array[AudioStreamPlayer] = []
var _audio_index: int = 0

func _ready() -> void:
	_criar_pool_audio()
	_gerar_sons()

func _criar_pool_audio() -> void:
	for i in range(14):
		var asp = AudioStreamPlayer.new()
		asp.bus = "Master"
		asp.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(asp)
		_audio_pool.append(asp)

func _gerar_sons() -> void:
	_sfx_cache["hit"] = _sintetizar(0.11, 220.0, 55.0, "noise_mix", 0.55)
	_sfx_cache["crit"] = _sintetizar(0.18, 520.0, 140.0, "square", 0.5)
	_sfx_cache["espada"] = _sintetizar(0.12, 680.0, 180.0, "noise", 0.42)
	_sfx_cache["espada_forte"] = _sintetizar(0.18, 420.0, 95.0, "noise_mix", 0.58)
	_sfx_cache["fogo"] = _sintetizar(0.16, 360.0, 110.0, "noise_mix", 0.48)
	_sfx_cache["alma"] = _sintetizar(0.2, 620.0, 280.0, "sine", 0.45)
	_sfx_cache["gelo"] = _sintetizar(0.24, 1350.0, 720.0, "triangle", 0.45)
	_sfx_cache["quebra_gelo"] = _sintetizar(0.22, 1650.0, 320.0, "noise_mix", 0.55)
	_sfx_cache["meteoro"] = _sintetizar(0.36, 150.0, 36.0, "noise_mix", 0.72)
	_sfx_cache["meteoro_caindo"] = _sintetizar(0.26, 480.0, 160.0, "noise", 0.35)
	_sfx_cache["vento"] = _sintetizar(0.15, 920.0, 320.0, "noise", 0.4)
	_sfx_cache["cura"] = _sintetizar(0.32, 440.0, 880.0, "sine", 0.45)
	_sfx_cache["dash"] = _sintetizar(0.11, 520.0, 190.0, "noise", 0.36)
	_sfx_cache["dash_pronto"] = _sintetizar(0.08, 760.0, 1020.0, "sine", 0.22)
	_sfx_cache["parry"] = _sintetizar(0.28, 1280.0, 1920.0, "triangle", 0.6)
	_sfx_cache["parry_ativar"] = _sintetizar(0.09, 600.0, 840.0, "triangle", 0.3)
	_sfx_cache["invocar"] = _sintetizar(0.34, 240.0, 560.0, "sine", 0.48)
	_sfx_cache["dano_player"] = _sintetizar(0.19, 175.0, 48.0, "saw", 0.58)
	_sfx_cache["morte"] = _sintetizar(0.28, 280.0, 42.0, "noise_mix", 0.58)
	_sfx_cache["troca"] = _sintetizar(0.06, 540.0, 760.0, "triangle", 0.26)
	_sfx_cache["erro"] = _sintetizar(0.12, 190.0, 125.0, "saw", 0.32)
	_sfx_cache["ui_hover"] = _sintetizar(0.045, 640.0, 780.0, "sine", 0.18)
	_sfx_cache["ui_click"] = _sintetizar(0.14, 480.0, 960.0, "triangle", 0.38)
	_sfx_cache["alerta"] = _sintetizar(0.12, 340.0, 510.0, "saw", 0.26)

func _sintetizar(duracao: float, freq_ini: float, freq_fim: float, onda: String, ganho: float) -> AudioStreamWAV:
	var taxa: int = 22050
	var total: int = max(int(duracao * float(taxa)), 1)
	var dados = PackedByteArray()
	dados.resize(total * 2)
	var fase: float = 0.0
	var semente: int = int(freq_ini * 13.0 + freq_fim * 7.0)
	for i in range(total):
		var t: float = float(i) / float(total)
		var freq: float = lerpf(freq_ini, freq_fim, t)
		fase += TAU * freq / float(taxa)
		var ataque: float = minf(t / 0.06, 1.0)
		var decaimento: float = pow(1.0 - t, 1.85)
		var env: float = ataque * decaimento * ganho
		semente = (semente * 1103515245 + 12345) & 0x7fffffff
		var ruido: float = (float(semente) / float(0x7fffffff)) * 2.0 - 1.0
		var amostra: float = 0.0
		match onda:
			"sine":
				amostra = sin(fase) + sin(fase * 2.0) * 0.2
			"square":
				amostra = 1.0 if sin(fase) >= 0.0 else -1.0
				amostra *= 0.65
			"triangle":
				amostra = asin(sin(fase)) * (2.0 / PI)
			"saw":
				amostra = fmod(fase / PI, 2.0) - 1.0
				amostra *= 0.7
			"noise":
				amostra = ruido * 0.6 + sin(fase) * 0.35
			"noise_mix":
				amostra = sin(fase) * 0.55 + ruido * 0.45
			_:
				amostra = sin(fase)
		var valor: int = clampi(int(amostra * env * 32767.0), -32767, 32767)
		dados.encode_s16(i * 2, valor)
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = taxa
	wav.stereo = false
	wav.data = dados
	return wav

func som(nome: String, volume_db: float = -10.0, pitch_min: float = 0.92, pitch_max: float = 1.08) -> void:
	if not _sfx_cache.has(nome) or _audio_pool.is_empty():
		return
	var asp: AudioStreamPlayer = _audio_pool[_audio_index]
	_audio_index = (_audio_index + 1) % _audio_pool.size()
	asp.stream = _sfx_cache[nome]
	asp.volume_db = volume_db
	asp.pitch_scale = randf_range(pitch_min, pitch_max)
	asp.play()

func Limpar(lista: Array):
	return lista.filter(func(i): return is_instance_valid(i))

func Zerar(vetor: Vector2, passo):
	return vetor.move_toward(Vector2.ZERO, passo)

func hitstop(escala: float = 0.08, duracao: float = 0.055) -> void:
	_hitstop_id += 1
	var atual: int = _hitstop_id
	Engine.time_scale = minf(Engine.time_scale, clampf(escala, 0.02, 1.0))
	var timer = get_tree().create_timer(duracao, true, false, true)
	await timer.timeout
	if _hitstop_id == atual:
		Engine.time_scale = 1.0

func texto_flutuante(pos: Vector2, texto: String, cor: Color = Color.WHITE, tamanho: int = 18, critico: bool = false) -> void:
	var cena = get_tree().current_scene
	if cena == null:
		return
	var holder = Node2D.new()
	holder.global_position = pos + Vector2(randf_range(-14.0, 14.0), -18.0)
	holder.z_index = 100
	cena.add_child(holder)
	var lbl = Label.new()
	lbl.text = texto
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", tamanho + (6 if critico else 0))
	lbl.add_theme_color_override("font_color", cor)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 0.95))
	lbl.add_theme_constant_override("outline_size", 5 if critico else 4)
	lbl.position = Vector2(-70.0, -16.0)
	lbl.size = Vector2(140.0, 32.0)
	holder.add_child(lbl)
	holder.scale = Vector2(0.35, 0.35)
	var pico: float = 1.45 if critico else 1.2
	var desloc: Vector2 = Vector2(randf_range(-24.0, 24.0), -46.0 if critico else -34.0)
	var tw = holder.create_tween()
	tw.set_parallel(true)
	tw.tween_property(holder, "scale", Vector2(pico, pico), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "global_position", holder.global_position + desloc, 0.58).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var tw2 = holder.create_tween()
	tw2.tween_interval(0.1)
	tw2.tween_property(holder, "scale", Vector2(1.0, 1.0), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw2.tween_interval(0.16)
	tw2.tween_property(holder, "modulate:a", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw2.tween_callback(holder.queue_free)

func particulas(pos: Vector2, cor: Color, quantidade: int = 12, vel_min: float = 60.0, vel_max: float = 180.0, tamanho: float = 4.0, duracao: float = 0.38, direcao: Vector2 = Vector2.ZERO, angulo: float = 180.0, gravidade: Vector2 = Vector2.ZERO) -> void:
	var cena = get_tree().current_scene
	if cena == null:
		return
	var p = CPUParticles2D.new()
	p.global_position = pos
	p.z_index = 40
	p.one_shot = true
	p.explosiveness = 0.88
	p.amount = quantidade
	p.lifetime = duracao
	p.direction = direcao.normalized() if direcao != Vector2.ZERO else Vector2.UP
	p.spread = angulo
	p.gravity = gravidade
	p.initial_velocity_min = vel_min
	p.initial_velocity_max = vel_max
	p.damping_min = vel_max * 1.4
	p.damping_max = vel_max * 2.2
	p.scale_amount_min = tamanho * 0.65
	p.scale_amount_max = tamanho * 1.35
	var curva = Curve.new()
	curva.add_point(Vector2(0.0, 1.0))
	curva.add_point(Vector2(0.6, 0.85))
	curva.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = curva
	var grad = Gradient.new()
	grad.set_color(0, cor.lightened(0.28))
	grad.set_color(1, Color(cor.r, cor.g, cor.b, 0.0))
	p.color_ramp = grad
	cena.add_child(p)
	p.emitting = true
	get_tree().create_timer(duracao + 0.35).timeout.connect(func():
		if is_instance_valid(p):
			p.queue_free()
	)

func onda_choque(pos: Vector2, raio_ini: float, raio_fim: float, cor: Color, largura: float = 5.0, duracao: float = 0.32, segmentos: int = 28) -> void:
	var cena = get_tree().current_scene
	if cena == null:
		return
	var anel = Line2D.new()
	anel.global_position = pos
	anel.z_index = 35
	anel.width = largura
	anel.default_color = cor
	anel.joint_mode = Line2D.LINE_JOINT_ROUND
	anel.begin_cap_mode = Line2D.LINE_CAP_ROUND
	anel.end_cap_mode = Line2D.LINE_CAP_ROUND
	var pts = PackedVector2Array()
	for i in range(segmentos + 1):
		var a: float = (TAU * float(i)) / float(segmentos)
		pts.append(Vector2(cos(a), sin(a)) * maxf(raio_ini, 1.0))
	anel.points = pts
	cena.add_child(anel)
	var fator: float = raio_fim / maxf(raio_ini, 1.0)
	var tw = anel.create_tween()
	tw.set_parallel(true)
	tw.tween_property(anel, "scale", Vector2(fator, fator), duracao).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(anel, "width", 0.5, duracao).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(anel, "modulate:a", 0.0, duracao).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(anel.queue_free)

func marcador_alvo(pos: Vector2, raio: float, cor: Color, duracao: float) -> Node2D:
	var cena = get_tree().current_scene
	if cena == null:
		return null
	var root = Node2D.new()
	root.global_position = pos
	root.z_index = 20
	cena.add_child(root)
	var externo = Line2D.new()
	externo.width = 3.0
	externo.default_color = Color(cor.r, cor.g, cor.b, 0.85)
	var pts = PackedVector2Array()
	for i in range(33):
		var a: float = (TAU * float(i)) / 32.0
		pts.append(Vector2(cos(a), sin(a)) * raio)
	externo.points = pts
	root.add_child(externo)
	var interno = Line2D.new()
	interno.width = 2.5
	interno.default_color = Color(1.0, 0.75, 0.35, 0.95)
	interno.points = pts
	interno.scale = Vector2(0.12, 0.12)
	root.add_child(interno)
	var preench = Polygon2D.new()
	preench.polygon = pts
	preench.color = Color(cor.r, cor.g, cor.b, 0.18)
	root.add_child(preench)
	var tw = root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(interno, "scale", Vector2(1.0, 1.0), duracao).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(preench, "color:a", 0.38, duracao)
	tw.tween_property(externo, "rotation", PI * 0.65, duracao)
	return root

func marca_chao(pos: Vector2, raio: float, cor: Color, duracao: float = 2.2) -> void:
	var cena = get_tree().current_scene
	if cena == null:
		return
	var poly = Polygon2D.new()
	poly.global_position = pos
	poly.z_index = -5
	poly.color = cor
	var pts = PackedVector2Array()
	for i in range(18):
		var a: float = (TAU * float(i)) / 18.0
		var r: float = raio * randf_range(0.82, 1.12)
		pts.append(Vector2(cos(a), sin(a)) * r)
	poly.polygon = pts
	cena.add_child(poly)
	var tw = poly.create_tween()
	tw.tween_interval(duracao * 0.45)
	tw.tween_property(poly, "modulate:a", 0.0, duracao * 0.55)
	tw.tween_callback(poly.queue_free)

func arco_corte(pos: Vector2, angulo_base: float, raio: float, cor: Color, invertido: bool = false, forte: bool = false) -> void:
	var cena = get_tree().current_scene
	if cena == null:
		return
	var linha = Line2D.new()
	linha.global_position = pos
	linha.rotation = angulo_base
	linha.z_index = 45
	linha.width = 16.0 if forte else 10.0
	linha.default_color = cor
	linha.begin_cap_mode = Line2D.LINE_CAP_ROUND
	linha.end_cap_mode = Line2D.LINE_CAP_ROUND
	var grad = Gradient.new()
	grad.set_color(0, Color(cor.r, cor.g, cor.b, 0.0))
	grad.add_point(0.45, cor.lightened(0.35))
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.95))
	linha.gradient = grad
	var curva = Curve.new()
	curva.add_point(Vector2(0.0, 0.15))
	curva.add_point(Vector2(0.65, 1.0))
	curva.add_point(Vector2(1.0, 0.25))
	linha.width_curve = curva
	var abertura: float = 1.65 if forte else 1.25
	var passos: int = 14
	var pts = PackedVector2Array()
	for i in range(passos + 1):
		var frac: float = float(i) / float(passos)
		var a: float = lerpf(-abertura, abertura, frac)
		if invertido:
			a = -a
		pts.append(Vector2(cos(a), sin(a)) * raio)
	linha.points = pts
	cena.add_child(linha)
	var rot_extra: float = (-0.28 if invertido else 0.28)
	var tw = linha.create_tween()
	tw.set_parallel(true)
	tw.tween_property(linha, "rotation", angulo_base + rot_extra, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(linha, "scale", Vector2(1.16, 1.16), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(linha, "modulate:a", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(linha.queue_free)

func rastro_fantasma(origem: Node2D, cor: Color, duracao: float = 0.22) -> void:
	var cena = get_tree().current_scene
	if cena == null or not is_instance_valid(origem):
		return
	var copia: Node2D = null
	if origem is AnimatedSprite2D and origem.sprite_frames != null and origem.sprite_frames.get_frame_count(origem.animation) > 0:
		var spr = Sprite2D.new()
		spr.texture = origem.sprite_frames.get_frame_texture(origem.animation, origem.frame)
		spr.flip_h = origem.flip_h
		spr.flip_v = origem.flip_v
		spr.scale = origem.global_scale
		copia = spr
	elif origem is MeshInstance2D:
		var m = MeshInstance2D.new()
		m.mesh = origem.mesh
		m.scale = origem.global_scale
		copia = m
	if copia == null:
		return
	copia.global_position = origem.global_position
	copia.global_rotation = origem.global_rotation
	copia.modulate = Color(cor.r, cor.g, cor.b, 0.65)
	copia.z_index = -1
	cena.add_child(copia)
	var tw = copia.create_tween()
	tw.set_parallel(true)
	tw.tween_property(copia, "modulate:a", 0.0, duracao).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(copia, "scale", copia.scale * 0.78, duracao).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(copia.queue_free)

func alma_guiada(origem: Vector2, destino: Node2D) -> void:
	var cena = get_tree().current_scene
	if cena == null or not is_instance_valid(destino):
		return
	var orb = Node2D.new()
	orb.global_position = origem
	orb.z_index = 60
	cena.add_child(orb)
	var poly = Polygon2D.new()
	var pts = PackedVector2Array()
	for i in range(10):
		var a: float = (TAU * float(i)) / 10.0
		pts.append(Vector2(cos(a), sin(a)) * 7.0)
	poly.polygon = pts
	poly.color = Color(0.66, 0.84, 0.76, 0.95)
	orb.add_child(poly)
	var meio = origem + Vector2(randf_range(-70.0, 70.0), randf_range(-90.0, -30.0))
	var tw = orb.create_tween()
	tw.tween_property(orb, "global_position", meio, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(t: float):
		if is_instance_valid(orb) and is_instance_valid(destino):
			orb.global_position = meio.lerp(destino.global_position, t)
			orb.scale = Vector2.ONE * lerpf(1.15, 0.35, t)
	, 0.0, 1.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if is_instance_valid(destino):
			particulas(destino.global_position, Color(0.64, 0.82, 0.74), 10, 40.0, 110.0, 3.5, 0.28)
			texto_flutuante(destino.global_position, "+1 ALMA", Color(0.72, 0.88, 0.8), 15)
			som("dash_pronto", -9.0, 0.85, 1.05)
		if is_instance_valid(orb):
			orb.queue_free()
	)

func flash_no(no: CanvasItem, cor_flash: Color = Color(3.0, 3.0, 3.0, 1.0), cor_base: Color = Color.WHITE, duracao: float = 0.14) -> void:
	if not is_instance_valid(no):
		return
	if no.has_meta("_flash_tw"):
		var antigo = no.get_meta("_flash_tw")
		if antigo is Tween and antigo.is_valid():
			antigo.kill()
	no.modulate = cor_flash
	var tw = no.create_tween()
	no.set_meta("_flash_tw", tw)
	tw.tween_property(no, "modulate", cor_base, duracao).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func squash(no: Node2D, alvo_escala: Vector2, base_escala: Vector2, duracao_ida: float = 0.07, duracao_volta: float = 0.16) -> void:
	if not is_instance_valid(no):
		return
	if no.has_meta("_squash_tw"):
		var antigo = no.get_meta("_squash_tw")
		if antigo is Tween and antigo.is_valid():
			antigo.kill()
	var tw = no.create_tween()
	no.set_meta("_squash_tw", tw)
	tw.tween_property(no, "scale", alvo_escala, duracao_ida).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(no, "scale", base_escala, duracao_volta).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
