extends Control

const EfeitoMagiaUiScript = preload("res://efeito_magia_ui.gd")

var jogador: Node2D
var _tex_livia: AtlasTexture
var _vida_vis: float = 100.0
var _vida_rastro: float = 100.0
var _mana_vis: float = 100.0
var _dash_vis: float = 100.0
var _tremor_vida: float = 0.0
var _tremor_mana: float = 0.0
var _brilho_dash: float = 0.0
var _pulso: float = 0.0
var _ultimo_index: int = -1
var _faiscas_hotbar: Array = []
var _efeito_slot: Control
var _efeito_slot_2: Control

func configurar(alvo_jogador: Node2D) -> void:
	jogador = alvo_jogador

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_carregar_retrato()
	_vida_vis = _pct_vida()
	_vida_rastro = _vida_vis
	_mana_vis = _pct_mana()
	_ultimo_index = Player.index
	_efeito_slot = EfeitoMagiaUiScript.new()
	_efeito_slot.seguir_pai = false
	_efeito_slot.configurar(_tipo_efeito_atual(), true)
	add_child(_efeito_slot)
	_efeito_slot_2 = EfeitoMagiaUiScript.new()
	_efeito_slot_2.seguir_pai = false
	_efeito_slot_2.configurar("ferro", false)
	add_child(_efeito_slot_2)

func _carregar_retrato() -> void:
	var tex = load("res://livia andar-Sheet.png") as Texture2D
	if tex == null:
		return
	var img: Image = tex.get_image()
	if img == null:
		return
	if img.is_compressed():
		img.decompress()
	var frame_w: int = mini(79, img.get_width())
	var sub: Image = img.get_region(Rect2i(0, 0, frame_w, img.get_height()))
	var usado: Rect2i = sub.get_used_rect()
	if usado.size.x > 0 and usado.size.y > 0:
		_tex_livia = AtlasTexture.new()
		_tex_livia.atlas = tex
		_tex_livia.region = Rect2(usado)

func _pct_vida() -> float:
	return clampf((100.0 * Player.Vida) / maxf(Player.Vida_max, 1.0), 0.0, 100.0)

func _pct_mana() -> float:
	return clampf((100.0 * Player.Energia) / maxf(Player.Energia_max, 1.0), 0.0, 100.0)

func sacudir_vida() -> void:
	_tremor_vida = 1.0

func sacudir_mana() -> void:
	_tremor_mana = 1.0

func pulsar_dash() -> void:
	_brilho_dash = 1.0

func pulsar_slot_magia(cor: Color) -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var pos_slot: Vector2 = _pos_slot_ativo(vp)
	for i in range(10):
		_faiscas_hotbar.append({
			"pos": pos_slot + Vector2(randf_range(-20.0, 20.0), randf_range(-16.0, 16.0)),
			"vel": Vector2(randf_range(-26.0, 26.0), randf_range(-58.0, -22.0)),
			"cor": cor,
			"vida": randf_range(0.35, 0.65),
			"max_vida": 0.65,
			"tam": randf_range(2.0, 3.8)
		})

func _pos_slot_ativo(vp: Vector2) -> Vector2:
	var qtd: int = 5 if Player.classe == "mago" else 2
	var tam_s: float = 48.0
	var esp: float = 8.0
	var larg: float = qtd * tam_s + (qtd - 1) * esp
	var x0: float = (vp.x - larg) * 0.5
	var y0: float = vp.y - tam_s - 18.0
	var idx: int = Player.index if Player.classe == "mago" else 0
	return Vector2(x0 + idx * (tam_s + esp) + tam_s * 0.5, y0 + tam_s * 0.5)

func _process(delta: float) -> void:
	_pulso += delta * 4.5
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(1152.0, 648.0)
	position = Vector2.ZERO
	size = vp

	var pv: float = _pct_vida()
	var pm: float = _pct_mana()
	_vida_vis = lerpf(_vida_vis, pv, minf(16.0 * delta, 1.0))
	if _vida_rastro > _vida_vis:
		_vida_rastro = move_toward(_vida_rastro, _vida_vis, 34.0 * delta)
	else:
		_vida_rastro = _vida_vis
	_mana_vis = lerpf(_mana_vis, pm, minf(18.0 * delta, 1.0))

	if is_instance_valid(jogador) and jogador.has_node("Timer4"):
		var t4: Timer = jogador.get_node("Timer4")
		if t4.is_stopped():
			_dash_vis = lerpf(_dash_vis, 100.0, minf(20.0 * delta, 1.0))
		else:
			var pct_d: float = clampf((1.0 - (t4.time_left / maxf(t4.wait_time, 0.01))) * 100.0, 0.0, 100.0)
			_dash_vis = lerpf(_dash_vis, pct_d, minf(22.0 * delta, 1.0))

	_tremor_vida = maxf(_tremor_vida - delta * 5.0, 0.0)
	_tremor_mana = maxf(_tremor_mana - delta * 5.0, 0.0)
	_brilho_dash = maxf(_brilho_dash - delta * 3.0, 0.0)

	if Player.classe == "mago" and _ultimo_index != Player.index:
		_ultimo_index = Player.index
		pulsar_slot_magia(_cor_magia_idx(Player.index))

	_atualizar_efeitos_hotbar(vp)

	for i in range(_faiscas_hotbar.size() - 1, -1, -1):
		var f: Dictionary = _faiscas_hotbar[i]
		f["vida"] -= delta
		if f["vida"] <= 0.0:
			_faiscas_hotbar.remove_at(i)
		else:
			f["pos"] += f["vel"] * delta
			f["vel"].y -= 18.0 * delta

	queue_redraw()

func _tipo_efeito_atual() -> String:
	if Player.classe == "guerreiro":
		return "ferro"
	if Player.classe == "necromante":
		return "alma"
	match Player.index:
		0:
			return "fogo"
		1:
			return "gelo"
		2:
			return "meteoro"
		3:
			return "vento"
		4:
			return "cura"
		_:
			return "fogo"

func _atualizar_efeitos_hotbar(vp: Vector2) -> void:
	var qtd: int = 5 if Player.classe == "mago" else 2
	var tam_s: float = 48.0
	var esp: float = 8.0
	var larg: float = qtd * tam_s + (qtd - 1) * esp
	var x0: float = (vp.x - larg) * 0.5
	var y0: float = vp.y - tam_s - 18.0
	var pad: Vector2 = _efeito_slot._pad

	if Player.classe == "mago":
		var r_m = Rect2(x0 + Player.index * (tam_s + esp), y0 - 4.0, tam_s, tam_s)
		_efeito_slot.tipo_efeito = _tipo_efeito_atual()
		_efeito_slot.ativo = true
		_efeito_slot.position = r_m.position - pad
		_efeito_slot.size = r_m.size + pad * 2.0
		_efeito_slot_2.ativo = false
	elif Player.classe == "guerreiro":
		var r1 = Rect2(x0, y0, tam_s, tam_s)
		var r2 = Rect2(x0 + tam_s + esp, y0, tam_s, tam_s)
		var combo_g: int = jogador._combo_espada if is_instance_valid(jogador) and "_combo_espada" in jogador else 0
		var em_parry: bool = is_instance_valid(jogador) and "parry" in jogador and jogador.parry
		var parry_pronto: bool = is_instance_valid(jogador) and "_parry_cd" in jogador and jogador._parry_cd <= 0.0 and not em_parry
		_efeito_slot.tipo_efeito = "ferro"
		_efeito_slot.ativo = combo_g >= 2
		_efeito_slot.position = r1.position - pad
		_efeito_slot.size = r1.size + pad * 2.0
		_efeito_slot_2.tipo_efeito = "runa" if em_parry else "ferro"
		_efeito_slot_2.ativo = em_parry or parry_pronto
		_efeito_slot_2.position = r2.position - pad
		_efeito_slot_2.size = r2.size + pad * 2.0
	elif Player.classe == "necromante":
		var r1 = Rect2(x0, y0, tam_s, tam_s)
		var r2 = Rect2(x0 + tam_s + esp, y0, tam_s, tam_s)
		_efeito_slot.tipo_efeito = "alma"
		_efeito_slot.ativo = true
		_efeito_slot.position = r1.position - pad
		_efeito_slot.size = r1.size + pad * 2.0
		_efeito_slot_2.tipo_efeito = "alma"
		_efeito_slot_2.ativo = len(Player.Mortes) > 0
		_efeito_slot_2.position = r2.position - pad
		_efeito_slot_2.size = r2.size + pad * 2.0

func _cor_magia_idx(idx: int) -> Color:
	match idx:
		0:
			return Color(0.92, 0.44, 0.14)
		1:
			return Color(0.68, 0.82, 0.92)
		2:
			return Color(0.86, 0.32, 0.14)
		3:
			return Color(0.74, 0.86, 0.76)
		4:
			return Color(0.64, 0.84, 0.42)
		_:
			return Color(0.88, 0.72, 0.34)

func _draw() -> void:
	var fonte: Font = ThemeDB.fallback_font
	_desenhar_painel_heroi(fonte)
	_desenhar_hotbar(fonte)
	for f in _faiscas_hotbar:
		var a: float = clampf(f["vida"] / f["max_vida"], 0.0, 1.0)
		var c: Color = f["cor"]
		draw_rect(Rect2(f["pos"], Vector2(f["tam"], f["tam"])), Color(c.r, c.g, c.b, a), true)

func _desenhar_painel_heroi(fonte: Font) -> void:
	var ferro_esc = Color(0.11, 0.08, 0.06, 1.0)
	var madeira = Color(0.24, 0.16, 0.1, 0.96)
	var bronze = Color(0.62, 0.47, 0.24, 1.0)
	var ouro = Color(0.86, 0.7, 0.34, 1.0)
	var pergaminho = Color(0.95, 0.89, 0.74, 1.0)

	var ox_v: float = sin(_tremor_vida * 40.0) * 5.0 * _tremor_vida
	var ox_m: float = sin(_tremor_mana * 40.0) * 5.0 * _tremor_mana

	var bar_x: float = 72.0
	var bar_hp = Rect2(bar_x + ox_v, 20.0, 212.0, 22.0)
	var bar_mp = Rect2(bar_x + ox_m, 48.0, 180.0, 18.0)
	var bar_ds = Rect2(bar_x, 71.0, 122.0, 9.0)

	_desenhar_barra_medieval(bar_hp, _vida_vis / 100.0, _vida_rastro / 100.0, Color(0.68, 0.13, 0.12), Color(0.86, 0.26, 0.22), Color(0.88, 0.68, 0.3), true)
	_desenhar_barra_medieval(bar_mp, _mana_vis / 100.0, _mana_vis / 100.0, Color(0.2, 0.36, 0.64), Color(0.36, 0.54, 0.84), Color(0.2, 0.36, 0.64), false)
	var cor_d: Color = Color(0.76, 0.58, 0.24).lerp(Color(0.98, 0.86, 0.46), _brilho_dash)
	_desenhar_barra_medieval(bar_ds, _dash_vis / 100.0, _dash_vis / 100.0, cor_d, cor_d.lightened(0.24), cor_d, false)

	_desenhar_coracao(Vector2(bar_hp.position.x + 12.0, bar_hp.position.y + 11.0))
	_desenhar_cristal(Vector2(bar_mp.position.x + 11.0, bar_mp.position.y + 9.0))

	var txt_hp: String = "%d / %d" % [int(ceilf(Player.Vida)), int(Player.Vida_max)]
	var txt_mp: String = "%d / %d" % [int(floorf(Player.Energia)), int(Player.Energia_max)]
	_desenhar_texto(fonte, Vector2(bar_hp.position.x + 24.0, bar_hp.position.y + 15.0), txt_hp, 12, pergaminho, bar_hp.size.x - 28.0)
	_desenhar_texto(fonte, Vector2(bar_mp.position.x + 22.0, bar_mp.position.y + 13.0), txt_mp, 11, pergaminho, bar_mp.size.x - 26.0)

	var centro_med = Vector2(46.0, 48.0)
	var pts_ext = _octogono(centro_med, 32.0)
	var pts_med = _octogono(centro_med, 29.0)
	var pts_int = _octogono(centro_med, 24.0)
	draw_colored_polygon(pts_ext, ferro_esc)
	draw_colored_polygon(pts_med, bronze)
	draw_colored_polygon(pts_int, madeira)
	var contorno_ouro = PackedVector2Array(pts_med)
	contorno_ouro.append(pts_med[0])
	draw_polyline(contorno_ouro, ouro, 1.5, false)

	if _tex_livia != null:
		var r_ret = Rect2(centro_med - Vector2(18.0, 18.0), Vector2(36.0, 36.0))
		draw_texture_rect(_tex_livia, r_ret, false)

	var nome_classe: String = Player.classe.capitalize()
	var placa = Rect2(14.0, 77.0, 64.0, 17.0)
	draw_rect(placa, Color(0.14, 0.1, 0.07, 0.96), true)
	draw_rect(placa, bronze, false, 1.5)
	_desenhar_texto(fonte, Vector2(placa.position.x, placa.position.y + 12.5), nome_classe, 10, pergaminho, placa.size.x)

	if Player.combo >= 2:
		var banner = Rect2(20.0, 102.0, 116.0, 24.0)
		draw_rect(banner, Color(0.18, 0.12, 0.07, 0.94), true)
		draw_rect(banner, ouro, false, 1.8)
		_desenhar_texto(fonte, Vector2(banner.position.x, banner.position.y + 17.0), "%dx SEQUÊNCIA" % Player.combo, 12, ouro, banner.size.x)

func _desenhar_barra_medieval(r: Rect2, frac: float, frac_rastro: float, cor: Color, cor_topo: Color, cor_rastro: Color, com_marcas: bool) -> void:
	draw_rect(Rect2(r.position - Vector2(2.0, 2.0), r.size + Vector2(4.0, 4.0)), Color(0.09, 0.06, 0.04, 1.0), true)
	draw_rect(r, Color(0.13, 0.09, 0.07, 0.95), true)
	var w_rastro: float = clampf(frac_rastro, 0.0, 1.0) * (r.size.x - 4.0)
	if w_rastro > 0.5:
		draw_rect(Rect2(r.position + Vector2(2.0, 2.0), Vector2(w_rastro, r.size.y - 4.0)), cor_rastro, true)
	var w_val: float = clampf(frac, 0.0, 1.0) * (r.size.x - 4.0)
	if w_val > 0.5:
		draw_rect(Rect2(r.position + Vector2(2.0, 2.0), Vector2(w_val, r.size.y - 4.0)), cor, true)
		draw_rect(Rect2(r.position + Vector2(2.0, 2.0), Vector2(w_val, maxf((r.size.y - 4.0) * 0.34, 2.0))), cor_topo, true)
	if com_marcas:
		for i in range(1, 4):
			var mx: float = r.position.x + r.size.x * (float(i) / 4.0)
			draw_line(Vector2(mx, r.position.y + 2.0), Vector2(mx, r.end.y - 2.0), Color(0.1, 0.06, 0.04, 0.45), 1.0)
	draw_rect(r, Color(0.62, 0.48, 0.25, 1.0), false, 2.0)

func _desenhar_hotbar(fonte: Font) -> void:
	var qtd: int = 5 if Player.classe == "mago" else 2
	var tam_s: float = 48.0
	var esp: float = 8.0
	var larg: float = qtd * tam_s + (qtd - 1) * esp
	var x0: float = (size.x - larg) * 0.5
	var y0: float = size.y - tam_s - 18.0

	var moldura = Rect2(x0 - 8.0, y0 - 7.0, larg + 16.0, tam_s + 14.0)
	draw_rect(moldura, Color(0.12, 0.085, 0.06, 0.92), true)
	draw_rect(moldura, Color(0.56, 0.43, 0.22, 0.95), false, 2.0)

	if Player.classe == "mago":
		var titulo_m: String = Player.Magias[Player.index].capitalize()
		var faixa = Rect2(size.x * 0.5 - 86.0, y0 - 30.0, 172.0, 20.0)
		draw_rect(faixa, Color(0.14, 0.1, 0.07, 0.9), true)
		draw_rect(faixa, Color(0.64, 0.49, 0.26, 0.9), false, 1.2)
		_desenhar_texto(fonte, Vector2(faixa.position.x, faixa.position.y + 14.0), titulo_m, 12, Color(0.95, 0.88, 0.72), faixa.size.x)
		var custos = [15, 10, 20, 10, 50]
		for i in range(5):
			var ativo: bool = i == Player.index
			var ry: float = y0 - (4.0 if ativo else 0.0)
			var r_slot = Rect2(x0 + i * (tam_s + esp), ry, tam_s, tam_s)
			var cor_m: Color = _cor_magia_idx(i)
			_desenhar_moldura_slot(r_slot, ativo, cor_m)
			_desenhar_icone_magia(i, r_slot.get_center(), cor_m)
			_desenhar_texto_esq(fonte, Vector2(r_slot.position.x + 5.0, r_slot.position.y + 13.0), str(i + 1), 10, Color(0.76, 0.68, 0.52))
			var cor_custo: Color = Color(0.64, 0.76, 0.95) if Player.Energia >= custos[i] else Color(0.84, 0.34, 0.3)
			_desenhar_texto_dir(fonte, Vector2(r_slot.end.x - 5.0, r_slot.end.y - 5.0), str(custos[i]), 10, cor_custo)
	elif Player.classe == "guerreiro":
		var r1 = Rect2(x0, y0, tam_s, tam_s)
		var r2 = Rect2(x0 + tam_s + esp, y0, tam_s, tam_s)
		var combo_g: int = jogador._combo_espada if is_instance_valid(jogador) and "_combo_espada" in jogador else 0
		var parry_pronto: bool = is_instance_valid(jogador) and "_parry_cd" in jogador and jogador._parry_cd <= 0.0 and not jogador.parry
		var em_parry: bool = is_instance_valid(jogador) and "parry" in jogador and jogador.parry
		_desenhar_moldura_slot(r1, combo_g == 3, Color(0.92, 0.74, 0.32))
		_desenhar_icone_espada(r1.get_center())
		for k in range(3):
			var cor_pip: Color = Color(0.92, 0.74, 0.32) if k < combo_g else Color(0.24, 0.18, 0.13)
			draw_rect(Rect2(r1.position.x + 10.0 + k * 11.0, r1.end.y - 8.0, 7.0, 4.0), cor_pip, true)
		_desenhar_moldura_slot(r2, em_parry or parry_pronto, Color(0.88, 0.72, 0.32))
		_desenhar_icone_escudo(r2.get_center(), Color(0.92, 0.76, 0.36) if em_parry else Color(0.74, 0.68, 0.56))
	elif Player.classe == "necromante":
		var r1 = Rect2(x0, y0, tam_s, tam_s)
		var r2 = Rect2(x0 + tam_s + esp, y0, tam_s, tam_s)
		var almas: int = len(Player.Mortes)
		_desenhar_moldura_slot(r1, false, Color(0.56, 0.78, 0.7))
		_desenhar_icone_alma(r1.get_center())
		_desenhar_moldura_slot(r2, almas > 0, Color(0.56, 0.78, 0.7))
		_desenhar_icone_fantasma(r2.get_center())
		_desenhar_texto_dir(fonte, Vector2(r2.end.x - 5.0, r2.end.y - 5.0), str(almas), 12, Color(0.82, 0.94, 0.88) if almas > 0 else Color(0.52, 0.46, 0.4))

func _desenhar_moldura_slot(r: Rect2, destaque: bool, cor_magia: Color) -> void:
	draw_rect(r, Color(0.18, 0.13, 0.09, 0.98) if destaque else Color(0.14, 0.1, 0.075, 0.96), true)
	if destaque:
		var a: float = 0.25 + 0.15 * sin(_pulso)
		draw_rect(Rect2(r.position - Vector2(2.0, 2.0), r.size + Vector2(4.0, 4.0)), Color(cor_magia.r, cor_magia.g, cor_magia.b, a), false, 3.0)
		draw_rect(r, cor_magia, false, 2.2)
	else:
		draw_rect(r, Color(0.48, 0.37, 0.21, 0.95), false, 1.8)

func _desenhar_icone_magia(idx: int, c: Vector2, cor: Color) -> void:
	match idx:
		0:
			draw_circle(c + Vector2(0.0, 3.0), 9.0, cor)
			var chama = PackedVector2Array([c + Vector2(0.0, -13.0), c + Vector2(8.0, 1.0), c + Vector2(-8.0, 1.0)])
			draw_colored_polygon(chama, cor.lightened(0.28))
			draw_circle(c + Vector2(0.0, 4.0), 4.5, Color(0.98, 0.86, 0.45))
		1:
			for k in range(3):
				var a: float = (PI / 3.0) * float(k)
				var v = Vector2.from_angle(a) * 11.0
				draw_line(c - v, c + v, cor.lightened(0.15), 2.4)
			draw_circle(c, 3.5, Color(0.92, 0.96, 1.0))
		2:
			draw_line(c + Vector2(-11.0, -11.0), c + Vector2(2.0, 2.0), Color(0.96, 0.62, 0.22), 5.0)
			draw_circle(c + Vector2(3.0, 3.0), 8.5, Color(0.42, 0.24, 0.14))
			draw_circle(c + Vector2(3.0, 3.0), 6.0, cor)
		3:
			for off in [-5.0, 0.0, 5.0]:
				draw_line(c + Vector2(-10.0, off - 3.0), c + Vector2(10.0, off + 3.0), cor, 2.4)
		4:
			draw_rect(Rect2(c + Vector2(-3.0, -10.0), Vector2(6.0, 20.0)), cor, true)
			draw_rect(Rect2(c + Vector2(-10.0, -3.0), Vector2(20.0, 6.0)), cor, true)
			draw_rect(Rect2(c + Vector2(-2.0, -2.0), Vector2(4.0, 4.0)), Color(0.96, 0.9, 0.6), true)

func _desenhar_icone_espada(c: Vector2) -> void:
	draw_line(c + Vector2(-10.0, 10.0), c + Vector2(11.0, -11.0), Color(0.84, 0.84, 0.82), 4.0)
	draw_line(c + Vector2(-8.0, 2.0), c + Vector2(-2.0, 8.0), Color(0.86, 0.68, 0.28), 3.5)
	draw_line(c + Vector2(-11.0, 11.0), c + Vector2(-6.0, 6.0), Color(0.45, 0.26, 0.12), 4.0)

func _desenhar_icone_escudo(c: Vector2, cor: Color) -> void:
	var pts = PackedVector2Array([
		c + Vector2(-9.0, -10.0),
		c + Vector2(9.0, -10.0),
		c + Vector2(9.0, 1.0),
		c + Vector2(0.0, 12.0),
		c + Vector2(-9.0, 1.0)
	])
	draw_colored_polygon(pts, cor.darkened(0.35))
	var cont = PackedVector2Array(pts)
	cont.append(pts[0])
	draw_polyline(cont, cor, 2.2, false)
	draw_line(c + Vector2(0.0, -8.0), c + Vector2(0.0, 9.0), cor, 1.8)

func _desenhar_icone_alma(c: Vector2) -> void:
	draw_circle(c, 9.5, Color(0.44, 0.66, 0.58, 0.9))
	draw_circle(c, 5.5, Color(0.76, 0.9, 0.84, 0.95))

func _desenhar_icone_fantasma(c: Vector2) -> void:
	draw_circle(c + Vector2(0.0, -3.0), 8.5, Color(0.68, 0.84, 0.78))
	draw_rect(Rect2(c + Vector2(-8.5, -3.0), Vector2(17.0, 12.0)), Color(0.68, 0.84, 0.78), true)
	draw_circle(c + Vector2(-3.0, -3.0), 2.0, Color(0.12, 0.16, 0.15))
	draw_circle(c + Vector2(3.0, -3.0), 2.0, Color(0.12, 0.16, 0.15))

func _desenhar_coracao(c: Vector2) -> void:
	var cor = Color(0.84, 0.18, 0.18)
	draw_circle(c + Vector2(-3.0, -2.0), 3.8, cor)
	draw_circle(c + Vector2(3.0, -2.0), 3.8, cor)
	var b = PackedVector2Array([c + Vector2(-6.5, -0.5), c + Vector2(6.5, -0.5), c + Vector2(0.0, 6.5)])
	draw_colored_polygon(b, cor)

func _desenhar_cristal(c: Vector2) -> void:
	var pts = PackedVector2Array([
		c + Vector2(0.0, -6.5),
		c + Vector2(5.0, 0.0),
		c + Vector2(0.0, 6.5),
		c + Vector2(-5.0, 0.0)
	])
	draw_colored_polygon(pts, Color(0.38, 0.58, 0.9))
	draw_circle(c + Vector2(-1.0, -1.5), 1.6, Color(0.84, 0.92, 1.0))

func _octogono(centro: Vector2, raio: float) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in range(8):
		var a: float = (TAU * float(i)) / 8.0 + PI / 8.0
		pts.append(centro + Vector2(cos(a), sin(a)) * raio)
	return pts

func _desenhar_texto(fonte: Font, pos: Vector2, txt: String, tam: int, cor: Color, largura: float) -> void:
	draw_string_outline(fonte, pos, txt, HORIZONTAL_ALIGNMENT_CENTER, largura, tam, 3, Color(0.08, 0.05, 0.03, 0.96))
	draw_string(fonte, pos, txt, HORIZONTAL_ALIGNMENT_CENTER, largura, tam, cor)

func _desenhar_texto_esq(fonte: Font, pos: Vector2, txt: String, tam: int, cor: Color) -> void:
	draw_string_outline(fonte, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 3, Color(0.08, 0.05, 0.03, 0.96))
	draw_string(fonte, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)

func _desenhar_texto_dir(fonte: Font, pos: Vector2, txt: String, tam: int, cor: Color) -> void:
	draw_string_outline(fonte, Vector2(pos.x - 28.0, pos.y), txt, HORIZONTAL_ALIGNMENT_RIGHT, 28.0, tam, 3, Color(0.08, 0.05, 0.03, 0.96))
	draw_string(fonte, Vector2(pos.x - 28.0, pos.y), txt, HORIZONTAL_ALIGNMENT_RIGHT, 28.0, tam, cor)
