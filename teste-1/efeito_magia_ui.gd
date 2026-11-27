extends Control

var tipo_efeito: String = "fogo"
var ativo: bool = false
var seguir_pai: bool = true
var _intensidade: float = 0.0
var _tempo: float = 0.0
var _particulas: Array = []
var _spawn_acum: float = 0.0
var _pad: Vector2 = Vector2(22.0, 26.0)

func configurar(tipo: String, iniciar_ativo: bool = false) -> void:
	tipo_efeito = tipo
	ativo = iniciar_ativo
	if iniciar_ativo:
		_intensidade = 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	z_index = 12
	_tempo = randf() * 10.0

func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_tempo += dt
	var alvo: float = 1.0 if ativo else 0.0
	_intensidade = move_toward(_intensidade, alvo, (6.5 if ativo else 4.2) * dt)

	if seguir_pai:
		var pai = get_parent()
		if pai is Control:
			position = -_pad
			size = pai.size + _pad * 2.0

	if _intensidade > 0.05:
		_spawn_acum += dt * _taxa_spawn()
		while _spawn_acum >= 1.0:
			_spawn_acum -= 1.0
			_criar_particula()
	else:
		_spawn_acum = 0.0

	for i in range(_particulas.size() - 1, -1, -1):
		var p: Dictionary = _particulas[i]
		p["vida"] -= dt
		if p["vida"] <= 0.0:
			_particulas.remove_at(i)
		else:
			p["vel"] += p["grav"] * dt
			p["pos"] += p["vel"] * dt

	if _intensidade > 0.005 or not _particulas.is_empty():
		queue_redraw()
	else:
		queue_redraw()

func _taxa_spawn() -> float:
	match tipo_efeito:
		"fogo":
			return 26.0
		"ferro":
			return 22.0
		"gelo":
			return 14.0
		"vento":
			return 18.0
		"meteoro":
			return 24.0
		"cura":
			return 14.0
		"alma":
			return 16.0
		_:
			return 14.0

func _rect_alvo() -> Rect2:
	return Rect2(_pad, Vector2(maxf(size.x - _pad.x * 2.0, 8.0), maxf(size.y - _pad.y * 2.0, 8.0)))

func _ponto_borda(r: Rect2) -> Vector2:
	var lado: int = randi() % 4
	match lado:
		0:
			return Vector2(randf_range(r.position.x, r.end.x), r.position.y)
		1:
			return Vector2(randf_range(r.position.x, r.end.x), r.end.y)
		2:
			return Vector2(r.position.x, randf_range(r.position.y, r.end.y))
		_:
			return Vector2(r.end.x, randf_range(r.position.y, r.end.y))

func _criar_particula() -> void:
	var r: Rect2 = _rect_alvo()
	match tipo_efeito:
		"fogo":
			var px: float = randf_range(r.position.x + 2.0, r.end.x - 2.0)
			var py: float = r.position.y if randf() < 0.65 else randf_range(r.position.y, r.end.y)
			if py > r.position.y:
				px = r.position.x if randf() < 0.5 else r.end.x
			_particulas.append({
				"pos": Vector2(px, py),
				"vel": Vector2(randf_range(-16.0, 16.0), randf_range(-62.0, -24.0)),
				"grav": Vector2(0.0, -20.0),
				"vida": randf_range(0.28, 0.58),
				"max_vida": 0.58,
				"tam": randf_range(2.2, 4.4),
				"cor": Color(1.0, randf_range(0.38, 0.78), 0.12),
				"forma": "quad"
			})
		"ferro":
			var canto: Vector2 = _ponto_borda(r)
			var dir_fora: Vector2 = (canto - r.get_center()).normalized()
			if dir_fora == Vector2.ZERO:
				dir_fora = Vector2.UP
			var vel: Vector2 = dir_fora.rotated(randf_range(-0.65, 0.65)) * randf_range(55.0, 125.0)
			_particulas.append({
				"pos": canto,
				"vel": vel,
				"grav": Vector2(0.0, 210.0),
				"vida": randf_range(0.18, 0.36),
				"max_vida": 0.36,
				"tam": randf_range(1.8, 3.0),
				"cor": Color(1.0, randf_range(0.68, 0.9), 0.28),
				"forma": "faisca"
			})
		"gelo":
			var p_g: Vector2 = _ponto_borda(r)
			_particulas.append({
				"pos": p_g,
				"vel": Vector2(randf_range(-14.0, 14.0), randf_range(8.0, 28.0)),
				"grav": Vector2(0.0, 10.0),
				"vida": randf_range(0.42, 0.78),
				"max_vida": 0.78,
				"tam": randf_range(2.5, 4.5),
				"cor": Color(0.76, 0.88, 0.96),
				"forma": "losango"
			})
		"vento":
			var py_v: float = randf_range(r.position.y - 4.0, r.end.y + 4.0)
			var esq: bool = randf() < 0.5
			_particulas.append({
				"pos": Vector2(r.position.x - 8.0 if esq else r.end.x + 8.0, py_v),
				"vel": Vector2(randf_range(85.0, 145.0) * (1.0 if esq else -1.0), randf_range(-14.0, 14.0)),
				"grav": Vector2.ZERO,
				"vida": randf_range(0.24, 0.44),
				"max_vida": 0.44,
				"tam": randf_range(10.0, 18.0),
				"cor": Color(0.82, 0.9, 0.84),
				"forma": "traco"
			})
		"meteoro":
			var p_m = Vector2(randf_range(r.position.x, r.end.x), r.end.y if randf() < 0.7 else randf_range(r.position.y, r.end.y))
			_particulas.append({
				"pos": p_m,
				"vel": Vector2(randf_range(-24.0, 24.0), randf_range(-74.0, -30.0)),
				"grav": Vector2(0.0, 40.0),
				"vida": randf_range(0.32, 0.62),
				"max_vida": 0.62,
				"tam": randf_range(2.6, 4.8),
				"cor": Color(0.95, randf_range(0.25, 0.56), 0.1),
				"forma": "quad"
			})
		"cura":
			var p_c = Vector2(randf_range(r.position.x, r.end.x), randf_range(r.position.y + r.size.y * 0.3, r.end.y))
			_particulas.append({
				"pos": p_c,
				"vel": Vector2(randf_range(-10.0, 10.0), randf_range(-42.0, -18.0)),
				"grav": Vector2(0.0, -8.0),
				"vida": randf_range(0.45, 0.8),
				"max_vida": 0.8,
				"tam": randf_range(3.0, 5.0),
				"cor": Color(0.76, 0.88, 0.44) if randf() < 0.6 else Color(0.96, 0.86, 0.46),
				"forma": "cruz"
			})
		"alma":
			var p_a = Vector2(randf_range(r.position.x, r.end.x), r.end.y - randf_range(0.0, r.size.y * 0.6))
			_particulas.append({
				"pos": p_a,
				"vel": Vector2(randf_range(-18.0, 18.0), randf_range(-48.0, -20.0)),
				"grav": Vector2(0.0, -12.0),
				"vida": randf_range(0.45, 0.82),
				"max_vida": 0.82,
				"tam": randf_range(3.2, 5.8),
				"cor": Color(0.56, 0.78, 0.7),
				"forma": "orbe"
			})
		_:
			var p_r: Vector2 = _ponto_borda(r)
			_particulas.append({
				"pos": p_r,
				"vel": Vector2(randf_range(-12.0, 12.0), randf_range(-34.0, -14.0)),
				"grav": Vector2(0.0, -6.0),
				"vida": randf_range(0.4, 0.72),
				"max_vida": 0.72,
				"tam": randf_range(2.2, 4.0),
				"cor": Color(0.92, 0.78, 0.38),
				"forma": "losango"
			})

func _draw() -> void:
	var r: Rect2 = _rect_alvo()
	if _intensidade > 0.01:
		match tipo_efeito:
			"fogo":
				_desenhar_fogo(r, _intensidade)
			"ferro":
				_desenhar_ferro(r, _intensidade)
			"gelo":
				_desenhar_gelo(r, _intensidade)
			"vento":
				_desenhar_vento(r, _intensidade)
			"meteoro":
				_desenhar_meteoro(r, _intensidade)
			"cura":
				_desenhar_cura(r, _intensidade)
			"alma":
				_desenhar_alma(r, _intensidade)
			_:
				_desenhar_runa(r, _intensidade)

	for p in _particulas:
		var a: float = clampf(p["vida"] / p["max_vida"], 0.0, 1.0)
		var c: Color = p["cor"]
		var cor_f = Color(c.r, c.g, c.b, a * 0.92)
		var pos: Vector2 = p["pos"]
		var t: float = p["tam"]
		match p["forma"]:
			"faisca":
				var tail: Vector2 = pos - p["vel"].normalized() * (t * 2.8)
				draw_line(tail, pos, cor_f, t * 0.65)
				draw_circle(pos, t * 0.55, Color(1.0, 0.95, 0.72, a))
			"losango":
				var pts = PackedVector2Array([
					pos + Vector2(0.0, -t),
					pos + Vector2(t * 0.75, 0.0),
					pos + Vector2(0.0, t),
					pos + Vector2(-t * 0.75, 0.0)
				])
				draw_colored_polygon(pts, cor_f)
			"traco":
				var dir_v: Vector2 = p["vel"].normalized()
				draw_line(pos - dir_v * t * 0.5, pos + dir_v * t * 0.5, Color(c.r, c.g, c.b, a * 0.65), 1.6)
			"cruz":
				draw_line(pos + Vector2(-t * 0.7, 0.0), pos + Vector2(t * 0.7, 0.0), cor_f, 1.6)
				draw_line(pos + Vector2(0.0, -t * 0.7), pos + Vector2(0.0, t * 0.7), cor_f, 1.6)
			"orbe":
				draw_circle(pos, t * 0.85, Color(c.r, c.g, c.b, a * 0.35))
				draw_circle(pos, t * 0.48, Color(0.84, 0.94, 0.88, a * 0.85))
			_:
				draw_rect(Rect2(pos - Vector2(t * 0.5, t * 0.5), Vector2(t, t)), cor_f, true)

func _desenhar_fogo(r: Rect2, k: float) -> void:
	var qtd_topo: int = clampi(int(r.size.x / 16.0), 4, 22)
	var passo: float = r.size.x / float(qtd_topo)
	for i in range(qtd_topo):
		var bx: float = r.position.x + (float(i) + 0.5) * passo
		var fase: float = _tempo * 9.5 + float(i) * 1.45
		var alt: float = (8.0 + 7.0 * (0.5 + 0.5 * sin(fase))) * k
		var osc: float = sin(fase * 1.3) * 3.5
		var base_l = Vector2(bx - passo * 0.55, r.position.y + 1.0)
		var base_r = Vector2(bx + passo * 0.55, r.position.y + 1.0)
		var ponta = Vector2(bx + osc, r.position.y - alt)
		draw_colored_polygon(PackedVector2Array([base_l, ponta, base_r]), Color(0.88, 0.26, 0.08, 0.82 * k))
		var ponta_in = Vector2(bx + osc * 0.6, r.position.y - alt * 0.58)
		draw_colored_polygon(PackedVector2Array([
			Vector2(bx - passo * 0.3, r.position.y + 1.0),
			ponta_in,
			Vector2(bx + passo * 0.3, r.position.y + 1.0)
		]), Color(0.98, 0.72, 0.2, 0.88 * k))
	draw_rect(r, Color(0.96, 0.48, 0.12, 0.95 * k), false, 2.2)

func _desenhar_ferro(r: Rect2, k: float) -> void:
	var aco = Color(0.68, 0.7, 0.72, 0.95 * k)
	var aco_esc = Color(0.2, 0.22, 0.24, 0.95 * k)
	var brilho_aco = Color(0.94, 0.92, 0.86, 0.85 * k)
	draw_rect(r, aco, false, 2.5)
	var br: float = 11.0
	var cantos = [
		[r.position, Vector2(1.0, 0.0), Vector2(0.0, 1.0)],
		[Vector2(r.end.x, r.position.y), Vector2(-1.0, 0.0), Vector2(0.0, 1.0)],
		[Vector2(r.position.x, r.end.y), Vector2(1.0, 0.0), Vector2(0.0, -1.0)],
		[r.end, Vector2(-1.0, 0.0), Vector2(0.0, -1.0)]
	]
	for c in cantos:
		var p0: Vector2 = c[0]
		var dx: Vector2 = c[1]
		var dy: Vector2 = c[2]
		draw_line(p0, p0 + dx * br, aco_esc, 5.0)
		draw_line(p0, p0 + dy * br, aco_esc, 5.0)
		draw_line(p0, p0 + dx * br, brilho_aco, 2.2)
		draw_line(p0, p0 + dy * br, brilho_aco, 2.2)
		draw_circle(p0 + dx * 3.5 + dy * 3.5, 2.2, aco_esc)
		draw_circle(p0 + dx * 3.5 + dy * 3.5, 1.2, Color(0.96, 0.78, 0.34, k))
	var ciclo: float = fmod(_tempo * 1.4, 2.2)
	if ciclo < 1.0:
		var sx: float = lerpf(r.position.x + 4.0, r.end.x - 4.0, ciclo)
		draw_line(Vector2(sx, r.position.y), Vector2(sx - 10.0, r.position.y), Color(1.0, 0.96, 0.85, 0.85 * k), 2.8)
		draw_line(Vector2(r.end.x - (sx - r.position.x), r.end.y), Vector2(r.end.x - (sx - r.position.x) + 10.0, r.end.y), Color(1.0, 0.96, 0.85, 0.75 * k), 2.4)

func _desenhar_gelo(r: Rect2, k: float) -> void:
	var gelo_ext = Color(0.58, 0.76, 0.88, 0.92 * k)
	var gelo_claro = Color(0.86, 0.94, 0.98, 0.94 * k)
	draw_rect(r, gelo_ext, false, 2.2)
	var esp: float = 11.0 * k
	var cantos = [
		[r.position, Vector2(-1.0, -1.0)],
		[Vector2(r.end.x, r.position.y), Vector2(1.0, -1.0)],
		[Vector2(r.position.x, r.end.y), Vector2(-1.0, 1.0)],
		[r.end, Vector2(1.0, 1.0)]
	]
	for c in cantos:
		var p: Vector2 = c[0]
		var d: Vector2 = c[1].normalized()
		var perp = Vector2(-d.y, d.x)
		var cristal = PackedVector2Array([
			p - perp * 4.5,
			p + d * esp,
			p + perp * 4.5,
			p - d * 3.0
		])
		draw_colored_polygon(cristal, gelo_ext)
		draw_line(p, p + d * esp, gelo_claro, 1.5)
	var qtd: int = clampi(int(r.size.x / 28.0), 2, 12)
	for i in range(qtd):
		var tx: float = lerpf(r.position.x + 12.0, r.end.x - 12.0, float(i + 0.5) / float(qtd))
		var h_c: float = (5.0 + 3.0 * sin(_tempo * 3.0 + float(i))) * k
		draw_colored_polygon(PackedVector2Array([
			Vector2(tx - 3.5, r.position.y),
			Vector2(tx, r.position.y - h_c),
			Vector2(tx + 3.5, r.position.y)
		]), gelo_claro)

func _desenhar_vento(r: Rect2, k: float) -> void:
	var cor_v = Color(0.78, 0.88, 0.8, 0.78 * k)
	draw_rect(r, Color(0.72, 0.84, 0.75, 0.72 * k), false, 1.8)
	var perim: float = (r.size.x + r.size.y) * 2.0
	for trilha in range(2):
		var pts = PackedVector2Array()
		var base_t: float = fposmod(_tempo * 180.0 + float(trilha) * perim * 0.5, perim)
		for s in range(10):
			var d: float = fposmod(base_t + float(s) * 9.0, perim)
			var pt: Vector2 = _ponto_no_perimetro(r, d)
			var onda: float = sin(_tempo * 10.0 + float(s) * 0.8) * 3.0
			pts.append(pt + (pt - r.get_center()).normalized() * (3.0 + onda))
		if pts.size() >= 2:
			draw_polyline(pts, cor_v, 2.2, true)

func _ponto_no_perimetro(r: Rect2, dist: float) -> Vector2:
	if dist < r.size.x:
		return Vector2(r.position.x + dist, r.position.y)
	dist -= r.size.x
	if dist < r.size.y:
		return Vector2(r.end.x, r.position.y + dist)
	dist -= r.size.y
	if dist < r.size.x:
		return Vector2(r.end.x - dist, r.end.y)
	dist -= r.size.x
	return Vector2(r.position.x, r.end.y - dist)

func _desenhar_meteoro(r: Rect2, k: float) -> void:
	var pulso: float = 0.65 + 0.35 * sin(_tempo * 6.5)
	draw_rect(r, Color(0.92, 0.34, 0.12, 0.95 * k * pulso), false, 2.8)
	draw_rect(Rect2(r.position + Vector2(2.0, 2.0), r.size - Vector2(4.0, 4.0)), Color(0.98, 0.64, 0.2, 0.65 * k * pulso), false, 1.2)
	var qtd: int = clampi(int(r.size.x / 20.0), 3, 14)
	for i in range(qtd):
		var bx: float = lerpf(r.position.x + 6.0, r.end.x - 6.0, float(i + 0.5) / float(qtd))
		var h: float = (6.0 + 4.5 * sin(_tempo * 8.0 + float(i) * 1.9)) * k
		draw_colored_polygon(PackedVector2Array([
			Vector2(bx - 5.0, r.end.y),
			Vector2(bx, r.end.y + h),
			Vector2(bx + 5.0, r.end.y)
		]), Color(0.92, 0.38, 0.1, 0.85 * k))

func _desenhar_cura(r: Rect2, k: float) -> void:
	var pulso: float = 0.72 + 0.28 * sin(_tempo * 4.5)
	draw_rect(Rect2(r.position - Vector2(2.0, 2.0), r.size + Vector2(4.0, 4.0)), Color(0.86, 0.82, 0.42, 0.34 * k * pulso), false, 3.0)
	draw_rect(r, Color(0.68, 0.84, 0.44, 0.92 * k), false, 2.0)

func _desenhar_alma(r: Rect2, k: float) -> void:
	draw_rect(r, Color(0.56, 0.78, 0.7, 0.88 * k), false, 2.2)
	var qtd: int = clampi(int(r.size.x / 22.0), 3, 12)
	for i in range(qtd):
		var bx: float = lerpf(r.position.x + 8.0, r.end.x - 8.0, float(i + 0.5) / float(qtd))
		var fase: float = _tempo * 4.8 + float(i) * 1.7
		var alt: float = (9.0 + 5.0 * sin(fase)) * k
		var pts = PackedVector2Array([
			Vector2(bx, r.position.y),
			Vector2(bx + sin(fase) * 4.5, r.position.y - alt * 0.55),
			Vector2(bx - cos(fase) * 3.5, r.position.y - alt)
		])
		draw_polyline(pts, Color(0.64, 0.84, 0.76, 0.65 * k), 2.4, true)

func _desenhar_runa(r: Rect2, k: float) -> void:
	var ouro = Color(0.92, 0.76, 0.36, 0.92 * k)
	draw_rect(r, ouro, false, 2.0)
	var cantos = [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]
	for idx in range(4):
		var c: Vector2 = cantos[idx]
		var ang: float = _tempo * 2.2 + float(idx) * 0.8
		var pts = PackedVector2Array()
		for s in range(5):
			var a: float = ang + (TAU * float(s)) / 4.0
			pts.append(c + Vector2(cos(a), sin(a)) * (4.5 * k))
		draw_polyline(pts, ouro, 1.4, true)
