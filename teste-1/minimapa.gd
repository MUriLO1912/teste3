extends Control

var jogador: Node2D
var _tex_livia: AtlasTexture
var _textura_mapa: ImageTexture
var _bounds_tiles: Rect2 = Rect2()
var _bounds_geral: Rect2 = Rect2()
var _tem_tiles: bool = false
var _tem_bounds: bool = false
var _nav_poligonos: Array = []
var _nav_bordas: Array = []
var _paredes_rects: Array = []
var _paredes_circulos: Array = []
var _cache_imagens: Dictionary = {}
var _cache_cores_tile: Dictionary = {}
var _tilemaps_conectados: Dictionary = {}
var _sujo: bool = true
var _tempo_recheck: float = 0.0
var _tempo_pulso: float = 0.0
var _tela_cheia: bool = false
var _zoom_radar: float = 0.14
var _tam_compacto: Vector2 = Vector2(194.0, 194.0)
var _margem: Vector2 = Vector2(18.0, 16.0)
var _label_info: Label

func configurar(alvo_jogador: Node2D) -> void:
	jogador = alvo_jogador

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_carregar_icone_livia()
	_criar_info()
	_sincronizar_geometria()
	var arvore = get_tree()
	if arvore != null:
		arvore.node_added.connect(_ao_alterar_arvore)
		arvore.node_removed.connect(_ao_alterar_arvore)
	call_deferred("atualizar_mapa")

func _exit_tree() -> void:
	var arvore = get_tree()
	if arvore != null:
		if arvore.node_added.is_connected(_ao_alterar_arvore):
			arvore.node_added.disconnect(_ao_alterar_arvore)
		if arvore.node_removed.is_connected(_ao_alterar_arvore):
			arvore.node_removed.disconnect(_ao_alterar_arvore)

func _carregar_icone_livia() -> void:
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

func _criar_info() -> void:
	_label_info = Label.new()
	_label_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label_info.add_theme_font_size_override("font_size", 11)
	_label_info.add_theme_color_override("font_color", Color(0.92, 0.85, 0.68, 0.95))
	_label_info.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.03, 1.0))
	_label_info.add_theme_constant_override("outline_size", 3)
	add_child(_label_info)

func _sincronizar_geometria() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(1152.0, 648.0)
	if _tela_cheia:
		var pad = Vector2(56.0, 44.0)
		position = pad
		size = Vector2(maxf(vp.x - pad.x * 2.0, 260.0), maxf(vp.y - pad.y * 2.0, 220.0))
	else:
		size = _tam_compacto
		position = Vector2(vp.x - _tam_compacto.x - _margem.x, _margem.y)
	if is_instance_valid(_label_info):
		_label_info.position = Vector2(8.0, size.y - 22.0)
		_label_info.size = Vector2(size.x - 16.0, 18.0)

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M:
			_tela_cheia = not _tela_cheia
			_sincronizar_geometria()
			Global.som("troca", -13.0, 0.95 if _tela_cheia else 0.78, 1.05 if _tela_cheia else 0.88)
		elif event.keycode == KEY_EQUAL or event.keycode == KEY_KP_ADD:
			_zoom_radar = clampf(_zoom_radar * 1.25, 0.06, 0.45)
			Global.som("ui_hover", -16.0, 1.05, 1.15)
		elif event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT:
			_zoom_radar = clampf(_zoom_radar / 1.25, 0.06, 0.45)
			Global.som("ui_hover", -16.0, 0.8, 0.9)

func _ao_alterar_arvore(no: Node) -> void:
	if no is TileMapLayer or no.get_class() == "TileMap" or no is NavigationRegion2D or no.is_in_group("parede"):
		_sujo = true

func _ao_mudar_tilemap() -> void:
	_sujo = true

func _process(delta: float) -> void:
	_tempo_pulso += delta * 4.2
	_tempo_recheck += delta
	_sincronizar_geometria()
	if _tempo_recheck >= 1.2:
		_tempo_recheck = 0.0
		_verificar_novos_tilemaps()
	if _sujo:
		_sujo = false
		atualizar_mapa()
	var qtd_inimigos: int = len(Global.Limpar(get_tree().get_nodes_in_group("inimigos")))
	_label_info.text = "%d Inimigo%s" % [qtd_inimigos, "" if qtd_inimigos == 1 else "s"] if qtd_inimigos > 0 else "Área Segura"
	queue_redraw()

func _verificar_novos_tilemaps() -> void:
	var cena = get_tree().current_scene
	if cena == null:
		return
	var encontrados: Array = []
	_coletar_tilemaps(cena, encontrados)
	for item in encontrados:
		var tm = item["tm"]
		var iid: int = tm.get_instance_id()
		if not _tilemaps_conectados.has(iid):
			_sujo = true
			return

func _coletar_tilemaps(no: Node, lista: Array) -> void:
	if no is CanvasLayer:
		return
	if no is TileMapLayer:
		if no.visible and no.enabled and no.tile_set != null:
			lista.append({"tm": no, "ordem": lista.size()})
	elif no.get_class() == "TileMap":
		if no.visible and no.get("tile_set") != null:
			lista.append({"tm": no, "ordem": lista.size()})
	for filho in no.get_children():
		_coletar_tilemaps(filho, lista)

func _expandir_bounds(p: Vector2) -> void:
	if not _tem_bounds:
		_bounds_geral = Rect2(p, Vector2.ZERO)
		_tem_bounds = true
	else:
		_bounds_geral = _bounds_geral.expand(p)

func _coletar_nav_e_paredes(no: Node) -> void:
	if no is CanvasLayer:
		return
	if no is NavigationRegion2D and no.visible and no.navigation_polygon != null:
		var np: NavigationPolygon = no.navigation_polygon
		var verts: PackedVector2Array = np.vertices
		for i in range(np.get_polygon_count()):
			var idxs: PackedInt32Array = np.get_polygon(i)
			var pts = PackedVector2Array()
			for idx in idxs:
				if idx >= 0 and idx < verts.size():
					var gp: Vector2 = no.to_global(verts[idx])
					pts.append(gp)
					_expandir_bounds(gp)
			if pts.size() >= 3:
				_nav_poligonos.append(pts)
		for i in range(np.get_outline_count()):
			var out: PackedVector2Array = np.get_outline(i)
			var pts = PackedVector2Array()
			for p in out:
				var gp: Vector2 = no.to_global(p)
				pts.append(gp)
				_expandir_bounds(gp)
			if pts.size() >= 3:
				_nav_bordas.append(pts)
	if no.is_in_group("parede") and no is Node2D and no.visible:
		_coletar_formas_parede(no)
	for filho in no.get_children():
		_coletar_nav_e_paredes(filho)

func _coletar_formas_parede(no: Node) -> void:
	for filho in no.get_children():
		if filho is CollisionShape2D and not filho.disabled and filho.shape != null:
			var forma: Shape2D = filho.shape
			var xf: Transform2D = filho.global_transform
			if forma is RectangleShape2D:
				var h: Vector2 = forma.size * 0.5
				var pts = PackedVector2Array([
					xf * Vector2(-h.x, -h.y),
					xf * Vector2(h.x, -h.y),
					xf * Vector2(h.x, h.y),
					xf * Vector2(-h.x, h.y)
				])
				for p in pts:
					_expandir_bounds(p)
				_paredes_rects.append(pts)
			elif forma is CircleShape2D:
				var esc: Vector2 = filho.global_scale.abs()
				var raio: float = forma.radius * maxf(esc.x, esc.y)
				_expandir_bounds(filho.global_position - Vector2(raio, raio))
				_expandir_bounds(filho.global_position + Vector2(raio, raio))
				_paredes_circulos.append({"pos": filho.global_position, "raio": raio})
			elif forma is ConvexPolygonShape2D:
				var pts = PackedVector2Array()
				for p in forma.points:
					var gp: Vector2 = xf * p
					pts.append(gp)
					_expandir_bounds(gp)
				if pts.size() >= 3:
					_paredes_rects.append(pts)
		elif filho is CollisionPolygon2D and not filho.disabled and filho.polygon.size() >= 3:
			var xf: Transform2D = filho.global_transform
			var pts = PackedVector2Array()
			for p in filho.polygon:
				var gp: Vector2 = xf * p
				pts.append(gp)
				_expandir_bounds(gp)
			_paredes_rects.append(pts)

func atualizar_mapa() -> void:
	var cena = get_tree().current_scene
	if cena == null:
		return
	_nav_poligonos.clear()
	_nav_bordas.clear()
	_paredes_rects.clear()
	_paredes_circulos.clear()
	_cache_imagens.clear()
	_cache_cores_tile.clear()
	_tem_bounds = false
	_bounds_geral = Rect2()
	_coletar_nav_e_paredes(cena)

	var tilemaps: Array = []
	_coletar_tilemaps(cena, tilemaps)
	tilemaps.sort_custom(func(a, b):
		if a["tm"].z_index == b["tm"].z_index:
			return a["ordem"] < b["ordem"]
		return a["tm"].z_index < b["tm"].z_index
	)

	var apenas_nos: Array = []
	for item in tilemaps:
		var tm = item["tm"]
		apenas_nos.append(tm)
		var iid: int = tm.get_instance_id()
		if not _tilemaps_conectados.has(iid):
			_tilemaps_conectados[iid] = true
			if tm.has_signal("changed") and not tm.is_connected("changed", _ao_mudar_tilemap):
				tm.connect("changed", _ao_mudar_tilemap)

	_gerar_textura_tiles(apenas_nos)

	if _tem_tiles:
		_bounds_geral = _bounds_tiles
		_tem_bounds = true
	elif not _tem_bounds:
		var centro: Vector2 = jogador.global_position if is_instance_valid(jogador) else Vector2.ZERO
		_bounds_geral = Rect2(centro - Vector2(600.0, 600.0), Vector2(1200.0, 1200.0))
		_tem_bounds = true

func _gerar_textura_tiles(tilemaps: Array) -> void:
	var entradas: Array = []
	var tem_b: bool = false
	var min_p: Vector2 = Vector2.ZERO
	var max_p: Vector2 = Vector2.ZERO
	var menor_tile: float = 9999.0

	for tm in tilemaps:
		var ts: TileSet = tm.tile_set if tm is TileMapLayer else tm.get("tile_set")
		if ts == null:
			continue
		var tam_tile: Vector2 = Vector2(ts.tile_size) * tm.global_scale.abs()
		if tam_tile.x <= 0.0 or tam_tile.y <= 0.0:
			continue
		menor_tile = minf(menor_tile, minf(tam_tile.x, tam_tile.y))
		if tm is TileMapLayer:
			var celulas = tm.get_used_cells()
			for c in celulas:
				var sid: int = tm.get_cell_source_id(c)
				if sid == -1:
					continue
				var ac: Vector2i = tm.get_cell_atlas_coords(c)
				var alt: int = tm.get_cell_alternative_tile(c)
				var td: TileData = tm.get_cell_tile_data(c)
				var info: Dictionary = _obter_cor_tile(ts, sid, ac, alt, td, tm.modulate)
				if info["cor"].a < 0.05:
					continue
				var centro: Vector2 = tm.to_global(tm.map_to_local(c))
				var r = Rect2(centro - tam_tile * 0.5, tam_tile)
				if not tem_b:
					min_p = r.position
					max_p = r.end
					tem_b = true
				else:
					min_p = Vector2(minf(min_p.x, r.position.x), minf(min_p.y, r.position.y))
					max_p = Vector2(maxf(max_p.x, r.end.x), maxf(max_p.y, r.end.y))
				entradas.append({"rect": r, "cor": info["cor"], "parede": info["parede"]})
		else:
			var camadas: int = int(tm.call("get_layers_count"))
			for camada in range(camadas):
				if not bool(tm.call("is_layer_enabled", camada)):
					continue
				var mod_camada: Color = tm.call("get_layer_modulate", camada) * tm.modulate
				var celulas = tm.call("get_used_cells", camada)
				for c in celulas:
					var sid: int = int(tm.call("get_cell_source_id", camada, c))
					if sid == -1:
						continue
					var ac: Vector2i = tm.call("get_cell_atlas_coords", camada, c)
					var alt: int = int(tm.call("get_cell_alternative_tile", camada, c))
					var td: TileData = tm.call("get_cell_tile_data", camada, c)
					var info: Dictionary = _obter_cor_tile(ts, sid, ac, alt, td, mod_camada)
					if info["cor"].a < 0.05:
						continue
					var centro: Vector2 = tm.to_global(tm.call("map_to_local", c))
					var r = Rect2(centro - tam_tile * 0.5, tam_tile)
					if not tem_b:
						min_p = r.position
						max_p = r.end
						tem_b = true
					else:
						min_p = Vector2(minf(min_p.x, r.position.x), minf(min_p.y, r.position.y))
						max_p = Vector2(maxf(max_p.x, r.end.x), maxf(max_p.y, r.end.y))
					entradas.append({"rect": r, "cor": info["cor"], "parede": info["parede"]})

	if not tem_b or entradas.is_empty():
		_tem_tiles = false
		_textura_mapa = null
		_bounds_tiles = Rect2()
		return

	_tem_tiles = true
	_bounds_tiles = Rect2(min_p, max_p - min_p)
	var dim_mundo: Vector2 = _bounds_tiles.size
	var px_por_tile: float = 2.0
	var escala_ideal: float = px_por_tile / maxf(menor_tile, 8.0)
	var maior_lado: float = maxf(dim_mundo.x, dim_mundo.y)
	var escala_px: float = minf(escala_ideal, 512.0 / maxf(maior_lado, 1.0))
	escala_px = clampf(escala_px, 0.03, 0.5)
	var w: int = clampi(int(ceilf(dim_mundo.x * escala_px)), 16, 512)
	var h: int = clampi(int(ceilf(dim_mundo.y * escala_px)), 16, 512)
	var img: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var sx: float = float(w) / maxf(dim_mundo.x, 1.0)
	var sy: float = float(h) / maxf(dim_mundo.y, 1.0)

	for e in entradas:
		var r: Rect2 = e["rect"]
		var x0: int = clampi(int(floorf((r.position.x - min_p.x) * sx)), 0, w - 1)
		var y0: int = clampi(int(floorf((r.position.y - min_p.y) * sy)), 0, h - 1)
		var x1: int = clampi(int(ceilf((r.end.x - min_p.x) * sx)), x0 + 1, w)
		var y1: int = clampi(int(ceilf((r.end.y - min_p.y) * sy)), y0 + 1, h)
		var cor: Color = e["cor"]
		if e["parede"]:
			cor = cor.darkened(0.24)
			cor.a = 1.0
		_pintar_retangulo(img, x0, y0, x1, y1, cor)

	_textura_mapa = ImageTexture.create_from_image(img)

func _pintar_retangulo(img: Image, x0: int, y0: int, x1: int, y1: int, cor: Color) -> void:
	if cor.a >= 0.98:
		img.fill_rect(Rect2i(x0, y0, x1 - x0, y1 - y0), cor)
	else:
		for py in range(y0, y1):
			for px in range(x0, x1):
				var base: Color = img.get_pixel(px, py)
				img.set_pixel(px, py, base.blend(cor))

func _obter_cor_tile(ts: TileSet, sid: int, ac: Vector2i, alt: int, td: TileData, mod_camada: Color) -> Dictionary:
	var chave: String = "%d:%d:%d,%d:%d:%s" % [ts.get_instance_id(), sid, ac.x, ac.y, alt, mod_camada.to_html()]
	if _cache_cores_tile.has(chave):
		return _cache_cores_tile[chave]

	var eh_parede: bool = false
	var mod_tile: Color = mod_camada
	if td != null:
		mod_tile *= td.modulate
		for p_idx in range(ts.get_physics_layers_count()):
			if td.get_collision_polygons_count(p_idx) > 0:
				eh_parede = true
				break

	var cor_media: Color = Color(0.42, 0.54, 0.34, 1.0)
	var fonte: TileSetSource = ts.get_source(sid)
	if fonte is TileSetAtlasSource:
		var tex: Texture2D = fonte.texture
		if tex != null:
			var tid: int = tex.get_instance_id()
			var img: Image = null
			if _cache_imagens.has(tid):
				img = _cache_imagens[tid]
			else:
				img = tex.get_image()
				if img != null and img.is_compressed():
					img.decompress()
				_cache_imagens[tid] = img
			if img != null:
				var reg: Rect2i = fonte.get_tile_texture_region(ac)
				if reg.size.x > 0 and reg.size.y > 0:
					cor_media = _amostrar_regiao(img, reg)
	elif fonte is TileSetScenesCollectionSource:
		cor_media = Color(0.55, 0.45, 0.32, 1.0)

	cor_media = Color(
		clampf(cor_media.r * mod_tile.r, 0.0, 1.0),
		clampf(cor_media.g * mod_tile.g, 0.0, 1.0),
		clampf(cor_media.b * mod_tile.b, 0.0, 1.0),
		clampf(cor_media.a * mod_tile.a, 0.0, 1.0)
	)
	var resultado: Dictionary = {"cor": cor_media, "parede": eh_parede}
	_cache_cores_tile[chave] = resultado
	return resultado

func _amostrar_regiao(img: Image, reg: Rect2i) -> Color:
	var passos_x: int = mini(reg.size.x, 5)
	var passos_y: int = mini(reg.size.y, 5)
	var r_soma: float = 0.0
	var g_soma: float = 0.0
	var b_soma: float = 0.0
	var a_soma: float = 0.0
	var peso: float = 0.0
	var total: int = 0
	var max_x: int = img.get_width() - 1
	var max_y: int = img.get_height() - 1
	for iy in range(passos_y):
		var py: int = clampi(reg.position.y + int(((float(iy) + 0.5) / float(passos_y)) * float(reg.size.y)), 0, max_y)
		for ix in range(passos_x):
			var px: int = clampi(reg.position.x + int(((float(ix) + 0.5) / float(passos_x)) * float(reg.size.x)), 0, max_x)
			var c: Color = img.get_pixel(px, py)
			total += 1
			if c.a > 0.2:
				r_soma += c.r * c.a
				g_soma += c.g * c.a
				b_soma += c.b * c.a
				a_soma += c.a
				peso += c.a
	if peso <= 0.001 or total <= 0:
		return Color(0.0, 0.0, 0.0, 0.0)
	return Color(r_soma / peso, g_soma / peso, b_soma / peso, clampf(a_soma / float(total) * 1.35, 0.3, 1.0))

func _mundo_para_mapa(pos_mundo: Vector2, centro_mundo: Vector2, centro_tela: Vector2, escala: float) -> Vector2:
	return centro_tela + (pos_mundo - centro_mundo) * escala

func _desenhar_moldura_terraria(tam: Vector2) -> void:
	var madeira_esc = Color(0.16, 0.1, 0.06, 1.0)
	var madeira = Color(0.36, 0.24, 0.14, 1.0)
	var ouro = Color(0.76, 0.58, 0.24, 1.0)
	var ouro_claro = Color(0.92, 0.78, 0.42, 1.0)
	draw_rect(Rect2(Vector2(0.0, 0.0), tam), madeira_esc, false, 2.0)
	draw_rect(Rect2(Vector2(2.0, 2.0), tam - Vector2(4.0, 4.0)), madeira, false, 4.0)
	draw_rect(Rect2(Vector2(5.0, 5.0), tam - Vector2(10.0, 10.0)), ouro, false, 2.0)
	draw_rect(Rect2(Vector2(7.0, 7.0), tam - Vector2(14.0, 14.0)), madeira_esc, false, 1.5)
	var cantos = [
		Vector2(2.0, 2.0),
		Vector2(tam.x - 10.0, 2.0),
		Vector2(2.0, tam.y - 10.0),
		Vector2(tam.x - 10.0, tam.y - 10.0)
	]
	for c in cantos:
		draw_rect(Rect2(c, Vector2(8.0, 8.0)), ouro, true)
		draw_rect(Rect2(c + Vector2(1.0, 1.0), Vector2(3.0, 3.0)), ouro_claro, true)
		draw_rect(Rect2(c, Vector2(8.0, 8.0)), madeira_esc, false, 1.5)

func _draw() -> void:
	var tam: Vector2 = size
	if tam.x <= 4.0 or tam.y <= 4.0:
		return

	var area_mapa = Rect2(Vector2(8.0, 8.0), Vector2(tam.x - 16.0, tam.y - 30.0))
	var centro_tela: Vector2 = area_mapa.position + area_mapa.size * 0.5
	var centro_mundo: Vector2 = jogador.global_position if is_instance_valid(jogador) else _bounds_geral.get_center()
	var escala: float = _zoom_radar

	if _tela_cheia:
		var bw: float = maxf(_bounds_geral.size.x, 400.0)
		var bh: float = maxf(_bounds_geral.size.y, 400.0)
		escala = minf((area_mapa.size.x - 24.0) / bw, (area_mapa.size.y - 24.0) / bh)
		centro_mundo = _bounds_geral.get_center()

	draw_rect(Rect2(Vector2.ZERO, tam), Color(0.08, 0.09, 0.12, 0.88 if _tela_cheia else 0.92), true)

	if not _tem_tiles:
		for poly in _nav_poligonos:
			var pts = PackedVector2Array()
			for p in poly:
				pts.append(_mundo_para_mapa(p, centro_mundo, centro_tela, escala))
			draw_colored_polygon(pts, Color(0.24, 0.34, 0.22, 1.0))
		for borda in _nav_bordas:
			var pts = PackedVector2Array()
			for p in borda:
				pts.append(_mundo_para_mapa(p, centro_mundo, centro_tela, escala))
			if pts.size() >= 3:
				pts.append(pts[0])
				draw_polyline(pts, Color(0.14, 0.18, 0.12, 1.0), 2.5, false)

	if _tem_tiles and _textura_mapa != null:
		var pos_tex: Vector2 = _mundo_para_mapa(_bounds_tiles.position, centro_mundo, centro_tela, escala)
		var tam_tex: Vector2 = _bounds_tiles.size * escala
		draw_texture_rect(_textura_mapa, Rect2(pos_tex, tam_tex), false)

	for poly in _paredes_rects:
		var pts = PackedVector2Array()
		for p in poly:
			pts.append(_mundo_para_mapa(p, centro_mundo, centro_tela, escala))
		draw_colored_polygon(pts, Color(0.36, 0.34, 0.32, 1.0))
		var contorno = PackedVector2Array(pts)
		contorno.append(pts[0])
		draw_polyline(contorno, Color(0.14, 0.13, 0.12, 1.0), 1.5, false)

	for circ in _paredes_circulos:
		var pos_c: Vector2 = _mundo_para_mapa(circ["pos"], centro_mundo, centro_tela, escala)
		var r_c: float = maxf(circ["raio"] * escala, 2.0)
		draw_circle(pos_c, r_c, Color(0.36, 0.34, 0.32, 1.0))

	var min_x: float = area_mapa.position.x + 6.0
	var max_x: float = area_mapa.end.x - 6.0
	var min_y: float = area_mapa.position.y + 6.0
	var max_y: float = area_mapa.end.y - 6.0

	for aliado in Global.Limpar(get_tree().get_nodes_in_group("player")):
		if aliado == jogador or not (aliado is Node2D):
			continue
		var pa: Vector2 = _mundo_para_mapa(aliado.global_position, centro_mundo, centro_tela, escala)
		if area_mapa.has_point(pa):
			draw_rect(Rect2(pa - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), Color(0.06, 0.08, 0.08, 1.0), true)
			draw_rect(Rect2(pa - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Color(0.56, 0.78, 0.72, 1.0), true)

	for inimigo in Global.Limpar(get_tree().get_nodes_in_group("inimigos")):
		if not (inimigo is Node2D):
			continue
		var pi: Vector2 = _mundo_para_mapa(inimigo.global_position, centro_mundo, centro_tela, escala)
		var cor_i: Color = Color(0.84, 0.2, 0.18, 1.0)
		if "parado" in inimigo and inimigo.parado:
			cor_i = Color(0.58, 0.76, 0.88, 1.0)
		elif "_estado" in inimigo and (inimigo._estado == "preparar" or inimigo._estado == "bote"):
			cor_i = Color(0.95, 0.56, 0.16, 1.0)
		var dentro: bool = area_mapa.has_point(pi)
		var px: Vector2 = pi if dentro else Vector2(clampf(pi.x, min_x, max_x), clampf(pi.y, min_y, max_y))
		var r_box: float = 4.0 if dentro else 3.0
		draw_rect(Rect2(px - Vector2(r_box, r_box), Vector2(r_box * 2.0, r_box * 2.0)), Color(0.08, 0.04, 0.04, 1.0), true)
		draw_rect(Rect2(px - Vector2(r_box - 1.0, r_box - 1.0), Vector2((r_box - 1.0) * 2.0, (r_box - 1.0) * 2.0)), cor_i, true)

	if is_instance_valid(jogador):
		var pj: Vector2 = _mundo_para_mapa(jogador.global_position, centro_mundo, centro_tela, escala)
		pj = Vector2(clampf(pj.x, min_x, max_x), clampf(pj.y, min_y, max_y))
		if _tex_livia != null:
			var tam_ic: Vector2 = Vector2(18.0, 18.0)
			draw_rect(Rect2(pj - tam_ic * 0.5 - Vector2(1.0, 1.0), tam_ic + Vector2(2.0, 2.0)), Color(0.08, 0.05, 0.03, 0.9), true)
			draw_texture_rect(_tex_livia, Rect2(pj - tam_ic * 0.5, tam_ic), false)
		else:
			draw_rect(Rect2(pj - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), Color(0.08, 0.05, 0.03, 1.0), true)
			draw_rect(Rect2(pj - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Color(0.94, 0.78, 0.34, 1.0), true)

	draw_rect(Rect2(Vector2(6.0, area_mapa.end.y), Vector2(tam.x - 12.0, tam.y - area_mapa.end.y - 6.0)), Color(0.14, 0.095, 0.065, 0.96), true)
	draw_line(Vector2(7.0, area_mapa.end.y), Vector2(tam.x - 7.0, area_mapa.end.y), Color(0.62, 0.46, 0.22, 0.9), 1.5)
	_desenhar_moldura_terraria(tam)
