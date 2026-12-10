extends CharacterBody2D

@onready var bola_fogo = preload("res://bola_fogo.tscn")
@onready var meteoro = preload("res://pedra_gulosa.tscn")
@onready var corte_ar = preload("res://vento_guloso.tscn")
@onready var fantasma = preload("res://fantasma.tscn")
const MinimapaScript = preload("res://minimapa.gd")
const MenuPausaScript = preload("res://menu_pausa.gd")
const HudJogoScript = preload("res://hud_jogo.gd")

var knockback: Vector2 = Vector2.ZERO
var dir_dash: Vector2 = Vector2.RIGHT
var dash: bool = false
var SPEED: float = 310.0
var tipo: String = "terrestre"
var ticks: int = 0
var parry: bool = false
var can_dano: bool = true
var recuperar: bool = false
var can: bool = true
var cor: Color = Color(1.0, 1.0, 1.0, 1.0)

var _movimento: Vector2 = Vector2.ZERO
var _ultima_dir: Vector2 = Vector2.RIGHT
var _visual: Node2D
var _escala_visual_base: Vector2 = Vector2.ONE
var _tempo_passo: float = 0.0
var _tempo_rastro: float = 0.0
var _dash_progresso: float = 0.0
var _dash_buffer: float = 0.0
var _ataque_buffer: float = 0.0
var _cast_cd: float = 0.0
var _parry_tempo: float = 0.0
var _parry_cd: float = 0.0
var _circulo_parry: Node2D
var _anel_parry_ext: Line2D
var _anel_parry_runa: Line2D
var _combo_espada: int = 0
var _combo_espada_tempo: float = 0.0
var _espada_angulo_offset: float = 0.0
var _espada_atacando: bool = false
var _cajado_recuo: float = 0.0
var _cajado_pos_base: Vector2 = Vector2.ZERO
var _tempo_sem_gastar: float = 0.0
var _vida_visual: float = 100.0
var _vida_rastro: float = 100.0
var _energia_visual: float = 100.0
var _pos_barra_energia_base: Vector2 = Vector2(22.0, 50.0)
var _pos_barra_vida_base: Vector2 = Vector2(22.0, 18.0)

var _hud_layer: CanvasLayer
var _hud_root: Control
var _barra_vida: ProgressBar
var _barra_vida_rastro: ProgressBar
var _barra_energia: ProgressBar
var _barra_dash: ProgressBar
var _label_info: Label
var _label_vida: Label
var _label_energia: Label
var _label_combo: Label
var _vinheta_dano: Panel
var _vinheta_estilo: StyleBoxFlat
var _flash_tela: ColorRect
var _pulso_vinheta: float = 0.0
var _minimapa: Control
var _menu_pausa: CanvasLayer
var _hud_jogo: Control
var _guia_cabeca: Node2D
var _tempo_guia: float = 0.0

func _ready() -> void:
	if Player.classe == "":
		Player.classe = "mago"
		Player.DefinirEstatisticas(75, 100, 0)
	$Timer.wait_time = 0.65
	$Timer2.wait_time = 0.2
	$Timer3.wait_time = 0.19
	$Timer4.wait_time = 0.62
	$Timer5.wait_time = 0.3
	$Timer6.wait_time = 2.6
	_cajado_pos_base = $cajado.position
	_configurar_visual()
	_criar_sombra()
	_criar_anel_parry()
	_configurar_hud()
	_criar_guia_cabeca()
	call_deferred("_criar_limites_mapa")
	_atualizar_visual_classe()
	_atualizar_cor_cajado()
	_vida_visual = (100.0 * Player.Vida) / maxf(Player.Vida_max, 1.0)
	_vida_rastro = _vida_visual
	_energia_visual = (100.0 * Player.Energia) / maxf(Player.Energia_max, 1.0)

func _configurar_visual() -> void:
	var spr: AnimatedSprite2D = $AnimatedSprite2D
	if spr.sprite_frames == null or spr.sprite_frames.get_frame_count("andar") == 0:
		var tex = load("res://livia andar-Sheet.png") as Texture2D
		if tex != null:
			var sf = SpriteFrames.new()
			sf.add_animation("andar")
			sf.set_animation_speed("andar", 11.0)
			sf.set_animation_loop("andar", true)
			sf.add_animation("default")
			sf.set_animation_speed("default", 5.0)
			sf.set_animation_loop("default", true)
			var largura_frame: int = 79
			var altura_frame: int = tex.get_height()
			var qtd: int = max(int(tex.get_width() / largura_frame), 1)
			for i in range(qtd):
				var atlas = AtlasTexture.new()
				atlas.atlas = tex
				atlas.region = Rect2(i * largura_frame, 0, largura_frame, altura_frame)
				sf.add_frame("andar", atlas)
				if i == 0:
					sf.add_frame("default", atlas)
			spr.sprite_frames = sf
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			spr.scale = Vector2(2.15, 2.15)
			spr.play("default")
	if spr.sprite_frames != null and spr.sprite_frames.get_frame_count("andar") > 0:
		spr.visible = true
		$MeshInstance2D.visible = false
		_visual = spr
		_escala_visual_base = spr.scale
	else:
		$MeshInstance2D.visible = true
		_visual = $MeshInstance2D
		_escala_visual_base = $MeshInstance2D.scale

func _criar_sombra() -> void:
	var sombra = Polygon2D.new()
	var pts = PackedVector2Array()
	for i in range(16):
		var a: float = (TAU * float(i)) / 16.0
		pts.append(Vector2(cos(a) * 14.0, sin(a) * 6.0))
	sombra.polygon = pts
	sombra.color = Color(0.0, 0.0, 0.0, 0.34)
	sombra.position = Vector2(0.0, 17.0)
	sombra.z_index = -2
	add_child(sombra)

func _criar_anel_parry() -> void:
	_circulo_parry = Node2D.new()
	_circulo_parry.visible = false
	_circulo_parry.z_index = 25
	add_child(_circulo_parry)

	_anel_parry_ext = Line2D.new()
	_anel_parry_ext.width = 2.6
	_anel_parry_ext.default_color = Color(0.92, 0.76, 0.36, 0.92)
	var pts_ext = PackedVector2Array()
	for i in range(29):
		var a: float = (TAU * float(i)) / 28.0
		pts_ext.append(Vector2(cos(a), sin(a)) * 30.0)
	_anel_parry_ext.points = pts_ext
	_circulo_parry.add_child(_anel_parry_ext)

	_anel_parry_runa = Line2D.new()
	_anel_parry_runa.width = 1.8
	_anel_parry_runa.default_color = Color(0.96, 0.86, 0.56, 0.82)
	var pts_runa = PackedVector2Array()
	for i in range(9):
		var a: float = (TAU * float(i)) / 8.0
		var r: float = 28.0 if i % 2 == 0 else 18.0
		pts_runa.append(Vector2(cos(a), sin(a)) * r)
	_anel_parry_runa.points = pts_runa
	_circulo_parry.add_child(_anel_parry_runa)

func _criar_guia_cabeca() -> void:
	_guia_cabeca = Node2D.new()
	_guia_cabeca.position = Vector2(0.0, -56.0)
	_guia_cabeca.z_index = 90
	add_child(_guia_cabeca)

	var texto_classe: String = "M1 Magia  •  Tab Trocar"
	if Player.classe == "guerreiro":
		texto_classe = "M1 Espada  •  E / M2 Parry"
	elif Player.classe == "necromante":
		texto_classe = "M1 Alma  •  E / M2 Invocar"

	var painel = PanelContainer.new()
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var est = StyleBoxFlat.new()
	est.bg_color = Color(0.14, 0.1, 0.07, 0.86)
	est.border_color = Color(0.68, 0.54, 0.3, 0.92)
	est.set_border_width_all(1)
	est.set_corner_radius_all(4)
	est.content_margin_left = 10
	est.content_margin_right = 10
	est.content_margin_top = 4
	est.content_margin_bottom = 4
	painel.add_theme_stylebox_override("panel", est)

	var lbl = Label.new()
	lbl.text = "WASD Mover  •  %s\nEspaço Dash  •  M Mapa  •  ESC Menu" % texto_classe
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.94, 0.87, 0.7))
	lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.03, 0.95))
	lbl.add_theme_constant_override("outline_size", 3)
	painel.add_child(lbl)
	_guia_cabeca.add_child(painel)
	painel.position = Vector2(-132.0, -24.0)
	painel.custom_minimum_size = Vector2(264.0, 34.0)

	_guia_cabeca.modulate.a = 0.0
	var tw = _guia_cabeca.create_tween()
	tw.tween_property(_guia_cabeca, "modulate:a", 1.0, 0.45)
	tw.tween_interval(18.5)
	tw.tween_property(_guia_cabeca, "modulate:a", 0.0, 1.05)
	tw.tween_callback(func():
		if is_instance_valid(_guia_cabeca):
			_guia_cabeca.queue_free()
	)

func _configurar_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10
	add_child(_hud_layer)
	_hud_root = Control.new()
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(_hud_root)
	var root = _hud_root

	_flash_tela = ColorRect.new()
	_flash_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_tela.color = Color(0.62, 0.08, 0.06, 0.0)
	root.add_child(_flash_tela)

	_vinheta_dano = Panel.new()
	_vinheta_dano.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vinheta_estilo = StyleBoxFlat.new()
	_vinheta_estilo.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	_vinheta_estilo.border_width_left = 10
	_vinheta_estilo.border_width_right = 10
	_vinheta_estilo.border_width_top = 10
	_vinheta_estilo.border_width_bottom = 10
	_vinheta_estilo.border_color = Color(0.64, 0.08, 0.06, 0.0)
	_vinheta_dano.add_theme_stylebox_override("panel", _vinheta_estilo)
	root.add_child(_vinheta_dano)

	_barra_vida = $ProgressBar
	_barra_energia = $ProgressBar2
	_label_info = $Label
	_barra_vida.visible = false
	_barra_energia.visible = false
	_label_info.visible = false

	_hud_jogo = HudJogoScript.new()
	_hud_jogo.configurar(self)
	root.add_child(_hud_jogo)

	_minimapa = MinimapaScript.new()
	_minimapa.configurar(self)
	root.add_child(_minimapa)

	_menu_pausa = MenuPausaScript.new()
	add_child(_menu_pausa)

	_atualizar_tamanho_hud()
	get_viewport().size_changed.connect(_atualizar_tamanho_hud)

func _criar_limites_mapa() -> void:
	var cena = get_tree().current_scene
	if cena == null or cena.has_node("LimitesMapaAuto"):
		return
	var regioes: Array = []
	_coletar_regioes_nav(cena, regioes)
	if regioes.is_empty():
		return
	var corpo = StaticBody2D.new()
	corpo.name = "LimitesMapaAuto"
	corpo.collision_layer = 3
	corpo.collision_mask = 3
	corpo.add_to_group("limite_mapa")
	var adicionou: bool = false
	for reg in regioes:
		var np: NavigationPolygon = reg.navigation_polygon
		if np == null:
			continue
		for i in range(np.get_outline_count()):
			var out: PackedVector2Array = np.get_outline(i)
			if out.size() < 3:
				continue
			var pts = PackedVector2Array()
			for p in out:
				pts.append(reg.to_global(p))
			if not Geometry2D.is_point_in_polygon(global_position, pts):
				continue
			var espessura: float = 72.0
			var recuo_interno: float = 10.0
			for j in range(pts.size()):
				var a: Vector2 = pts[j]
				var b: Vector2 = pts[(j + 1) % pts.size()]
				var comp: float = a.distance_to(b)
				if comp < 1.0:
					continue
				var meio: Vector2 = (a + b) * 0.5
				var dir_aresta: Vector2 = (b - a) / comp
				var normal: Vector2 = Vector2(-dir_aresta.y, dir_aresta.x)
				if Geometry2D.is_point_in_polygon(meio + normal * 6.0, pts):
					normal = -normal
				var col = CollisionShape2D.new()
				var forma = RectangleShape2D.new()
				forma.size = Vector2(comp + espessura, espessura)
				col.shape = forma
				col.position = meio + normal * (espessura * 0.5 - recuo_interno)
				col.rotation = dir_aresta.angle()
				corpo.add_child(col)
				adicionou = true
	if adicionou:
		cena.add_child(corpo)
	else:
		corpo.queue_free()

func _coletar_regioes_nav(no: Node, lista: Array) -> void:
	if no is NavigationRegion2D and no.visible and no.navigation_polygon != null:
		lista.append(no)
	for filho in no.get_children():
		_coletar_regioes_nav(filho, lista)

func _atualizar_tamanho_hud() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(1152.0, 648.0)
	if is_instance_valid(_hud_root):
		_hud_root.position = Vector2.ZERO
		_hud_root.size = vp
	if is_instance_valid(_flash_tela):
		_flash_tela.position = Vector2.ZERO
		_flash_tela.size = vp
	if is_instance_valid(_vinheta_dano):
		_vinheta_dano.position = Vector2.ZERO
		_vinheta_dano.size = vp

func _unhandled_input(event: InputEvent) -> void:
	if Player.classe == "mago":
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				_trocar_magia(1)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_trocar_magia(-1)
		elif event is InputEventKey and event.pressed and not event.echo:
			var idx_tecla: int = -1
			match event.keycode:
				KEY_1:
					idx_tecla = 0
				KEY_2:
					idx_tecla = 1
				KEY_3:
					idx_tecla = 2
				KEY_4:
					idx_tecla = 3
				KEY_5:
					idx_tecla = 4
			if idx_tecla >= 0 and idx_tecla < len(Player.Magias) and idx_tecla != Player.index:
				Player.index = idx_tecla
				_atualizar_cor_cajado()
				Global.particulas($cajado/Marker2D.global_position, _cor_magia_atual(), 7, 25.0, 85.0, 3.2, 0.28)
				Global.som("troca", -11.0, 0.92, 1.08)

func _process(delta: float) -> void:
	_cast_cd = maxf(_cast_cd - delta, 0.0)
	_parry_cd = maxf(_parry_cd - delta, 0.0)
	_dash_buffer = maxf(_dash_buffer - delta, 0.0)
	_ataque_buffer = maxf(_ataque_buffer - delta, 0.0)
	_tempo_sem_gastar += delta
	if is_instance_valid(_guia_cabeca):
		_tempo_guia += delta
		_guia_cabeca.position.y = -56.0 + sin(_tempo_guia * 2.6) * 3.5
	if _combo_espada_tempo > 0.0:
		_combo_espada_tempo -= delta
		if _combo_espada_tempo <= 0.0:
			_combo_espada = 0

	_atualizar_visual_classe()
	_atualizar_hud(delta)

	if Input.is_action_just_pressed("M1"):
		_ataque_buffer = 0.15
	if Input.is_action_just_pressed("dash"):
		_dash_buffer = 0.14
	if Input.is_action_just_pressed("tab") and Player.classe == "mago":
		_trocar_magia(1)
	if Input.is_action_just_pressed("magia"):
		_usar_habilidade_secundaria()

	if _ataque_buffer > 0.0:
		if _tentar_ataque_primario():
			_ataque_buffer = 0.0

	if parry:
		_atualizar_parry(delta)

	if Player.Energia < Player.Energia_max:
		var taxa_regen: float = 11.5 if _tempo_sem_gastar > 0.75 else 6.5
		Player.Energia = move_toward(Player.Energia, Player.Energia_max, taxa_regen * delta)

func _atualizar_visual_classe() -> void:
	if Player.classe == "mago" or Player.classe == "necromante":
		$cajado.show()
	else:
		$cajado.hide()

	if Player.classe == "guerreiro":
		$espada.show()
		if not parry:
			$MeshInstance2D.self_modulate = Color(0.569, 0.569, 0.569, 1.0)
	else:
		$espada.hide()

	if Player.classe == "mago":
		_label_info.text = "Feitiço: " + Player.Magias[Player.index].capitalize()
	elif Player.classe == "necromante":
		_label_info.text = "Almas: %d" % len(Player.Mortes)
	elif Player.classe == "guerreiro":
		if recuperar and not $Timer6.is_stopped():
			_label_info.text = "Bênção: %.1fs" % $Timer6.time_left
		else:
			_label_info.text = "Defesa Pronta" if _parry_cd <= 0.0 and not parry else "Recuperando..."
	else:
		_label_info.text = ""

func _atualizar_hud(delta: float) -> void:
	var vida_pct: float = (100.0 * Player.Vida) / maxf(Player.Vida_max, 1.0)
	if vida_pct < 35.0:
		_pulso_vinheta += delta * 5.2
		var alfa: float = 0.2 + (sin(_pulso_vinheta) * 0.5 + 0.5) * 0.28
		_vinheta_estilo.border_color = Color(0.64, 0.08, 0.06, alfa)
	else:
		_vinheta_estilo.border_color = Color(0.64, 0.08, 0.06, lerpf(_vinheta_estilo.border_color.a, 0.0, minf(8.0 * delta, 1.0)))

func _cor_magia_atual() -> Color:
	if Player.classe == "necromante":
		return Color(0.54, 0.78, 0.68, 1.0)
	var magia: String = Player.Magias[Player.index]
	match magia:
		"bola de fogo":
			return Color(0.92, 0.44, 0.14, 1.0)
		"prisão de gelo":
			return Color(0.68, 0.82, 0.92, 1.0)
		"meteoro":
			return Color(0.84, 0.3, 0.14, 1.0)
		"corte de ar":
			return Color(0.74, 0.86, 0.76, 1.0)
		"cura":
			return Color(0.62, 0.82, 0.42, 1.0)
		_:
			return Color(0.72, 0.62, 0.38, 1.0)

func _trocar_magia(passo: int) -> void:
	Player.index = posmod(Player.index + passo, len(Player.Magias))
	_atualizar_cor_cajado()
	var cor_m: Color = _cor_magia_atual()
	Global.particulas($cajado/Marker2D.global_position, cor_m, 7, 25.0, 85.0, 3.2, 0.28)
	Global.som("troca", -11.0, 0.92, 1.08)

func _atualizar_cor_cajado() -> void:
	$cajado/MeshInstance2D2.self_modulate = _cor_magia_atual()

func _gastar_energia(custo: float) -> bool:
	if Player.Energia < custo:
		_feedback_sem_energia()
		return false
	Player.Energia -= custo
	_tempo_sem_gastar = 0.0
	return true

func _feedback_sem_energia() -> void:
	Global.som("erro", -10.0, 0.92, 1.04)
	Global.texto_flutuante(global_position, "SEM MANA", Color(0.64, 0.74, 0.92), 14)
	if is_instance_valid(_hud_jogo):
		_hud_jogo.sacudir_mana()

func _tentar_ataque_primario() -> bool:
	if parry:
		return false
	if Player.classe == "mago":
		if _cast_cd > 0.0:
			return false
		var magia: String = Player.Magias[Player.index]
		var dir_mouse: Vector2 = global_position.direction_to(get_global_mouse_position())
		if dir_mouse == Vector2.ZERO:
			dir_mouse = _ultima_dir
		if magia == "bola de fogo":
			if not _gastar_energia(15.0):
				return true
			_cast_cd = 0.22
			var clone = bola_fogo.instantiate()
			get_tree().current_scene.add_child(clone)
			clone.global_position = $cajado/Marker2D.global_position
			clone.Mirar(get_global_mouse_position(), self)
			_efeito_cast(dir_mouse, Color(0.92, 0.46, 0.14), 10.0)
			Global.som("fogo", -9.0, 0.94, 1.12)
			return true
		elif magia == "prisão de gelo":
			if not _gastar_energia(10.0):
				return true
			_cast_cd = 0.45
			var inimigos = Global.Limpar(get_tree().get_nodes_in_group("inimigos"))
			var no_alcance: Array = []
			for i in inimigos:
				if global_position.distance_to(i.global_position) < 500.0:
					no_alcance.append(i)
			no_alcance.sort_custom(func(a, b): return global_position.distance_squared_to(a.global_position) < global_position.distance_squared_to(b.global_position))
			var count: int = min(len(no_alcance), 3)
			for i in range(count):
				no_alcance[i].stun(2.4)
				Global.onda_choque(no_alcance[i].global_position, 8.0, 42.0, Color(0.68, 0.82, 0.92), 3.6, 0.28)
				Global.particulas(no_alcance[i].global_position, Color(0.76, 0.88, 0.95), 14, 50.0, 150.0, 4.0, 0.36)
				Global.texto_flutuante(no_alcance[i].global_position, "CONGELADO!", Color(0.76, 0.88, 0.96), 15)
			Global.onda_choque(global_position, 18.0, 490.0, Color(0.68, 0.82, 0.92, 0.72), 4.5, 0.42, 36)
			Global.particulas(global_position, Color(0.78, 0.88, 0.95), 18, 80.0, 220.0, 4.0, 0.35)
			$Camera2D.abalar(1.2, 0.22)
			Global.som("gelo", -8.0, 0.94, 1.08)
			Global.squash(_visual, _escala_visual_base * Vector2(1.18, 0.84), _escala_visual_base)
			return true
		elif magia == "meteoro":
			if not _gastar_energia(20.0):
				return true
			_cast_cd = 0.62
			var destino: Vector2 = get_global_mouse_position()
			var clone = meteoro.instantiate() as Node2D
			get_tree().current_scene.add_child(clone)
			clone.global_position = destino + Vector2(-340.0, -440.0)
			clone.Mirar(destino, self)
			_efeito_cast(dir_mouse, Color(0.88, 0.34, 0.14), 12.0)
			Global.som("meteoro_caindo", -9.0, 0.92, 1.06)
			return true
		elif magia == "corte de ar":
			if not _gastar_energia(10.0):
				return true
			_cast_cd = 0.25
			var clone = corte_ar.instantiate() as Node2D
			get_tree().current_scene.add_child(clone)
			clone.global_position = $cajado/Marker2D.global_position
			clone.Mirar(get_global_mouse_position(), self)
			_efeito_cast(dir_mouse, Color(0.78, 0.88, 0.78), 9.0)
			Global.som("vento", -9.0, 0.95, 1.15)
			return true
		elif magia == "cura":
			if Player.Vida >= Player.Vida_max:
				Global.texto_flutuante(global_position, "VIDA CHEIA", Color(0.76, 0.86, 0.56), 14)
				Global.som("erro", -12.0, 1.05, 1.15)
				return true
			if not _gastar_energia(50.0):
				return true
			_cast_cd = 0.45
			Player.dar_vida(20.0)
			Global.onda_choque(global_position, 10.0, 68.0, Color(0.72, 0.84, 0.44), 4.2, 0.38)
			Global.particulas(global_position, Color(0.88, 0.78, 0.38), 20, 45.0, 140.0, 4.2, 0.55, Vector2.UP, 70.0, Vector2(0.0, -140.0))
			Global.texto_flutuante(global_position, "+20 VIDA", Color(0.72, 0.88, 0.48), 20, true)
			Global.flash_no(_visual, Color(1.25, 1.35, 0.9, 1.0), Color.WHITE, 0.25)
			Global.squash(_visual, _escala_visual_base * Vector2(0.86, 1.18), _escala_visual_base)
			$Camera2D.pulso_zoom(0.035)
			Global.som("cura", -8.0, 0.96, 1.06)
			return true
	elif Player.classe == "guerreiro":
		if not $Timer5.is_stopped():
			return false
		if not _gastar_energia(10.0):
			return true
		_atacar_espada()
		return true
	elif Player.classe == "necromante":
		if _cast_cd > 0.0:
			return false
		if not _gastar_energia(15.0):
			return true
		_cast_cd = 0.24
		var dir_mouse: Vector2 = global_position.direction_to(get_global_mouse_position())
		if dir_mouse == Vector2.ZERO:
			dir_mouse = _ultima_dir
		var clone = bola_fogo.instantiate()
		get_tree().current_scene.add_child(clone)
		clone.global_position = $cajado/Marker2D.global_position
		clone.Mirar(get_global_mouse_position(), self)
		clone.tipo("alma")
		_efeito_cast(dir_mouse, Color(0.56, 0.78, 0.7), 10.0)
		Global.som("alma", -9.0, 0.92, 1.12)
		return true
	return false

func _efeito_cast(dir: Vector2, cor_efeito: Color, recuo: float) -> void:
	_cajado_recuo = recuo
	Global.particulas($cajado/Marker2D.global_position, cor_efeito, 8, 50.0, 150.0, 3.5, 0.22, dir, 40.0)
	Global.squash(_visual, _escala_visual_base * Vector2(1.14, 0.88), _escala_visual_base, 0.06, 0.14)
	$Camera2D.empurrar(-dir, 6.5)

func _atacar_espada() -> void:
	_combo_espada = (_combo_espada % 3) + 1
	_combo_espada_tempo = 1.05
	var forte: bool = _combo_espada == 3
	var invertido: bool = _combo_espada == 2
	var dir_mouse: Vector2 = global_position.direction_to(get_global_mouse_position())
	if dir_mouse == Vector2.ZERO:
		dir_mouse = _ultima_dir
	var angulo_base: float = dir_mouse.angle()
	var dano: float = 24.0 if forte else (17.0 if _combo_espada == 2 else 15.0)
	var cor_arco: Color = Color(0.92, 0.74, 0.32) if forte else Color(0.88, 0.86, 0.8)
	var alcance: float = 68.0 if forte else 56.0

	$Timer5.wait_time = 0.4 if forte else 0.26
	$Timer5.start()
	_espada_atacando = true

	var ang_ini: float = -1.25 if not invertido else 1.25
	var ang_fim: float = 1.25 if not invertido else -1.25
	if forte:
		ang_ini *= 1.2
		ang_fim *= 1.2
	_espada_angulo_offset = ang_ini
	var tw = create_tween()
	tw.tween_property(self, "_espada_angulo_offset", ang_fim, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_espada_angulo_offset", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func(): _espada_atacando = false)

	Global.arco_corte(global_position, angulo_base, alcance, cor_arco, invertido, forte)
	Global.som("espada_forte" if forte else "espada", -8.0 if forte else -10.0, 0.9, 1.12)
	Global.squash(_visual, _escala_visual_base * Vector2(1.2, 0.84), _escala_visual_base, 0.06, 0.14)
	_movimento += dir_mouse * (240.0 if forte else 160.0)
	$Camera2D.empurrar(dir_mouse, 8.0 if forte else 4.5)

	var atingidos: Array = []
	for b in $espada/Area2D.get_overlapping_bodies():
		if b.is_in_group("inimigos") and not atingidos.has(b):
			atingidos.append(b)
	for inimigo in Global.Limpar(get_tree().get_nodes_in_group("inimigos")):
		if atingidos.has(inimigo):
			continue
		var dist: float = global_position.distance_to(inimigo.global_position)
		if dist <= alcance + 18.0:
			var dir_i: Vector2 = global_position.direction_to(inimigo.global_position)
			if dir_i.dot(dir_mouse) >= (0.05 if forte else 0.22):
				atingidos.append(inimigo)

	if not atingidos.is_empty():
		Global.hitstop(0.06 if forte else 0.12, 0.065 if forte else 0.04)
		$Camera2D.abalar(2.0 if forte else 1.2, 0.24)
		if forte:
			$Camera2D.pulso_zoom(0.05)
		for i in atingidos:
			if i.has_method("LevarDano"):
				i.LevarDano(dano, "critico" if forte else "normal", global_position)
				Player.dar_energia(4.0 if forte else 3.0)
				Player.registrar_acerto()
				Global.particulas(i.global_position, cor_arco, 14 if forte else 9, 90.0, 230.0, 4.2, 0.26, dir_mouse, 55.0)

func _usar_habilidade_secundaria() -> void:
	if Player.classe == "necromante":
		if len(Player.Mortes) <= 0:
			Global.texto_flutuante(global_position, "SEM ALMAS", Color(0.62, 0.78, 0.72), 14)
			Global.som("erro", -11.0, 0.9, 1.02)
			return
		if not _gastar_energia(25.0):
			return
		var dir_mouse: Vector2 = global_position.direction_to(get_global_mouse_position())
		if dir_mouse == Vector2.ZERO:
			dir_mouse = _ultima_dir
		var clone = fantasma.instantiate() as Node2D
		get_tree().current_scene.add_child(clone)
		clone.Criar(Player.Mortes[0]["vida"], Player.Mortes[0]["dano"])
		clone.global_position = global_position + dir_mouse * 36.0
		Player.Mortes.pop_at(0)
		Global.onda_choque(clone.global_position, 8.0, 58.0, Color(0.56, 0.78, 0.7), 4.0, 0.38)
		Global.particulas(clone.global_position, Color(0.62, 0.82, 0.74), 18, 45.0, 150.0, 4.2, 0.45)
		Global.texto_flutuante(clone.global_position, "INVOCADO", Color(0.66, 0.86, 0.78), 16)
		Global.som("invocar", -8.0, 0.94, 1.08)
		$Camera2D.abalar(1.1, 0.2)
	elif Player.classe == "guerreiro":
		if parry or _parry_cd > 0.0:
			return
		if not _gastar_energia(5.0):
			return
		parry = true
		_parry_tempo = 0.0
		ticks = 0
		can = true
		can_dano = false
		recuperar = false
		_circulo_parry.visible = true
		_circulo_parry.scale = Vector2(0.75, 0.75)
		var tw = _circulo_parry.create_tween()
		tw.tween_property(_circulo_parry, "scale", Vector2(1.06, 1.06), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Global.particulas(global_position, Color(0.92, 0.76, 0.36), 8, 30.0, 90.0, 3.0, 0.25)
		Global.som("parry_ativar", -9.0, 0.96, 1.08)
		Global.squash(_visual, _escala_visual_base * Vector2(0.86, 1.16), _escala_visual_base, 0.06, 0.14)

func _atualizar_parry(delta: float) -> void:
	_parry_tempo += delta
	ticks = int(_parry_tempo * 60.0)
	_anel_parry_ext.rotation += delta * 2.8
	_anel_parry_runa.rotation -= delta * 3.8
	if _parry_tempo <= 0.24:
		can_dano = false
		recuperar = false
		_anel_parry_ext.default_color = Color(0.94, 0.78, 0.34, 0.94)
		_anel_parry_runa.default_color = Color(0.98, 0.88, 0.56, 0.86)
		_visual.modulate = Color(1.18, 1.08, 0.88, 1.0)
		$MeshInstance2D.self_modulate = Color(0.84, 0.68, 0.34, 1.0)
	elif _parry_tempo <= 0.38:
		can_dano = true
		recuperar = true
		_anel_parry_ext.default_color = Color(0.76, 0.62, 0.32, 0.76)
		_anel_parry_runa.default_color = Color(0.84, 0.72, 0.42, 0.64)
		_visual.modulate = Color(1.12, 1.06, 0.86, 1.0)
		$MeshInstance2D.self_modulate = Color(0.76, 0.64, 0.34, 1.0)
	else:
		_encerrar_parry(0.35)

func _encerrar_parry(cooldown: float) -> void:
	parry = false
	can = true
	can_dano = true
	recuperar = false
	ticks = 0
	_parry_tempo = 0.0
	_parry_cd = cooldown
	_circulo_parry.visible = false
	_visual.modulate = Color.WHITE

func _physics_process(delta: float) -> void:
	var mouse_pos: Vector2 = get_global_mouse_position()
	var angulo_mouse: float = global_position.direction_to(mouse_pos).angle()
	$cajado.rotation = lerp_angle($cajado.rotation, angulo_mouse, minf(24.0 * delta, 1.0))
	_cajado_recuo = lerpf(_cajado_recuo, 0.0, minf(18.0 * delta, 1.0))
	$cajado.position = _cajado_pos_base - Vector2.from_angle($cajado.rotation) * _cajado_recuo

	var alvo_rot_espada: float = angulo_mouse + _espada_angulo_offset
	if parry:
		alvo_rot_espada = angulo_mouse - 1.15
	$espada.rotation = lerp_angle($espada.rotation, alvo_rot_espada, minf(32.0 * delta, 1.0))

	if knockback != Vector2.ZERO:
		knockback = knockback.move_toward(Vector2.ZERO, 1450.0 * delta)

	var intput = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if intput != Vector2.ZERO:
		_ultima_dir = intput.normalized()
	
	if $Timer8.is_stopped():
		var vel_max: float = SPEED * (0.38 if parry else 1.0)
		if intput != Vector2.ZERO and $Timer2.is_stopped():
			_movimento = _movimento.move_toward(intput.normalized() * vel_max, 2500.0 * delta)
		else:
			_movimento = _movimento.move_toward(Vector2.ZERO, 2100.0 * delta)
	else:
		_movimento = _movimento.move_toward(Vector2.ZERO, 2100.0 * delta)

	if _dash_buffer > 0.0 and not dash and $Timer4.is_stopped():
		if _gastar_energia(10.0):
			_dash_buffer = 0.0
			if parry:
				_encerrar_parry(0.15)
			dash = true
			_dash_progresso = 0.0
			_tempo_rastro = 0.0
			if intput != Vector2.ZERO:
				dir_dash = intput.normalized()
			else:
				var d_mouse: Vector2 = global_position.direction_to(mouse_pos)
				dir_dash = d_mouse if d_mouse != Vector2.ZERO else _ultima_dir
			$Timer3.start()
			$Camera2D.abalar(0.9, 0.18)
			$Camera2D.empurrar(dir_dash, 10.0)
			$Camera2D.pulso_zoom(0.03)
			Global.som("dash", -9.0, 0.94, 1.12)
			Global.particulas(global_position + Vector2(0.0, 12.0), Color(0.82, 0.74, 0.58), 10, 40.0, 130.0, 3.8, 0.26, -dir_dash, 55.0)
			Global.squash(_visual, _escala_visual_base * Vector2(1.28, 0.76), _escala_visual_base, 0.06, 0.16)
		else:
			_dash_buffer = 0.0

	if dash:
		_dash_progresso = clampf(_dash_progresso + delta / maxf($Timer3.wait_time, 0.05), 0.0, 1.0)
		var vel_dash: float = lerpf(860.0, 430.0, _dash_progresso * _dash_progresso)
		velocity = dir_dash.normalized() * vel_dash
		_tempo_rastro += delta
		if _tempo_rastro >= 0.028:
			_tempo_rastro = 0.0
			Global.rastro_fantasma(_visual, Color(0.84, 0.76, 0.58), 0.2)
	else:
		velocity = _movimento + knockback

	if can:
		move_and_slide()

	_atualizar_animacao(delta, intput, mouse_pos)

func _atualizar_animacao(delta: float, intput: Vector2, mouse_pos: Vector2) -> void:
	if _visual is AnimatedSprite2D:
		var spr: AnimatedSprite2D = _visual
		if absf(mouse_pos.x - global_position.x) > 6.0:
			spr.flip_h = mouse_pos.x < global_position.x
		elif absf(intput.x) > 0.1:
			spr.flip_h = intput.x < 0.0
		if velocity.length() > 28.0:
			if spr.animation != "andar" or not spr.is_playing():
				spr.play("andar")
			spr.speed_scale = clampf(velocity.length() / SPEED, 0.8, 1.65)
		else:
			if spr.animation != "default":
				spr.play("default")
			spr.speed_scale = 1.0

	if velocity.length() > 60.0 and not dash:
		_tempo_passo += delta
		if _tempo_passo >= 0.24:
			_tempo_passo = 0.0
			Global.particulas(global_position + Vector2(0.0, 15.0), Color(0.7, 0.64, 0.54, 0.65), 3, 12.0, 42.0, 3.0, 0.22, -velocity.normalized(), 50.0)

func LevarDano(dano, tipo_dano, p):
	if dash:
		Global.texto_flutuante(global_position, "ESQUIVA", Color(0.9, 0.82, 0.64), 14)
		return
	if not $Timer.is_stopped():
		return
	if not can_dano:
		_encerrar_parry(0.0)
		Player.dar_energia(15)
		Player.registrar_acerto()
		Global.hitstop(0.05, 0.095)
		Global.onda_choque(global_position, 14.0, 96.0, Color(0.94, 0.78, 0.34), 5.5, 0.28)
		Global.particulas(global_position, Color(0.94, 0.78, 0.34), 24, 110.0, 290.0, 4.8, 0.38)
		Global.texto_flutuante(global_position, "PARRY!", Color(0.96, 0.82, 0.36), 22, true)
		Global.texto_flutuante(global_position + Vector2(0.0, 18.0), "+15 MANA", Color(0.64, 0.76, 0.94), 13)
		Global.flash_no(_visual, Color(1.6, 1.4, 0.9, 1.0), Color.WHITE, 0.2)
		Global.som("parry", -6.0, 0.96, 1.08)
		$Camera2D.abalar(2.6, 0.3)
		$Camera2D.pulso_zoom(0.075)
		for inimigo in Global.Limpar(get_tree().get_nodes_in_group("inimigos")):
			if global_position.distance_to(inimigo.global_position) < 105.0:
				if inimigo.has_method("stun"):
					inimigo.stun(1.5, "parry")
				if "knockback" in inimigo:
					inimigo.knockback = global_position.direction_to(inimigo.global_position) * 340.0
		return
	if recuperar:
		_encerrar_parry(0.25)
		recuperar = true
		$Timer6.start()
		Global.hitstop(0.09, 0.05)
		Global.onda_choque(global_position, 10.0, 62.0, Color(0.9, 0.74, 0.34), 4.0, 0.25)
		Global.texto_flutuante(global_position, "DEFESA!", Color(0.94, 0.82, 0.42), 17)
		Global.som("parry_ativar", -7.0, 0.85, 0.98)
		$Camera2D.abalar(1.2, 0.2)
		return

	var dir = (global_position.direction_to(p)).normalized()
	dash = false
	knockback = -dir * 310.0
	_movimento = Vector2.ZERO
	velocity = Vector2.ZERO
	var dano_final: float = maxf(dano - Player.Armadura, 1.0)
	Player.Vida -= dano_final
	Player.combo = 0
	Player.combo_tempo = 0.0
	$Timer.start()
	$Timer2.start()
	$Camera2D.abalar(2.3, 0.36)
	$Camera2D.empurrar(-dir, 14.0)
	$Camera2D.pulso_zoom(-0.03)
	Global.hitstop(0.07, 0.06)
	Global.flash_no(_visual, Color(2.2, 0.65, 0.6, 1.0), Color.WHITE, 0.2)
	Global.squash(_visual, _escala_visual_base * Vector2(1.28, 0.74), _escala_visual_base)
	Global.particulas(global_position, Color(0.76, 0.16, 0.14), 14, 70.0, 210.0, 4.2, 0.32, -dir, 65.0)
	Global.texto_flutuante(global_position, "-%d" % int(roundf(dano_final)), Color(0.88, 0.24, 0.2), 20)
	Global.som("dano_player", -7.0, 0.9, 1.06)
	_piscar_tela_dano()
	_sacudir_barra_vida()

	if Player.Vida <= 0.0:
		Player.Vida = Player.Vida_max
		Player.Energia = Player.Energia_max
		Global.onda_choque(global_position, 14.0, 110.0, Color(0.92, 0.78, 0.42), 5.5, 0.45)
		Global.particulas(global_position, Color(0.94, 0.8, 0.44), 26, 90.0, 260.0, 4.8, 0.5)
		Global.texto_flutuante(global_position, "RENASCEU!", Color(0.95, 0.82, 0.44), 22, true)
		Global.som("cura", -6.0, 0.85, 0.95)

func _piscar_tela_dano() -> void:
	_flash_tela.color = Color(0.62, 0.08, 0.06, 0.24)
	var tw = _flash_tela.create_tween()
	tw.tween_property(_flash_tela, "color:a", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _sacudir_barra_vida() -> void:
	if is_instance_valid(_hud_jogo):
		_hud_jogo.sacudir_vida()

func _on_timer_3_timeout() -> void:
	dash = false
	_movimento = dir_dash.normalized() * SPEED * 0.85
	$Timer4.start()
	Global.particulas(global_position + Vector2(0.0, 12.0), Color(0.76, 0.7, 0.56, 0.7), 6, 25.0, 75.0, 3.0, 0.2)

func _on_timer_4_timeout() -> void:
	Global.som("dash_pronto", -15.0, 0.95, 1.05)
	Global.particulas(global_position, Color(0.9, 0.74, 0.34), 6, 20.0, 65.0, 2.8, 0.26, Vector2.UP, 90.0)
	if is_instance_valid(_hud_jogo):
		_hud_jogo.pulsar_dash()

func _on_timer_5_timeout() -> void:
	$espada/Area2D.hide()

func _on_timer_6_timeout() -> void:
	Player.dar_vida(10.0)
	recuperar = false
	Global.onda_choque(global_position, 8.0, 52.0, Color(0.72, 0.84, 0.44), 3.6, 0.3)
	Global.particulas(global_position, Color(0.88, 0.78, 0.38), 14, 40.0, 120.0, 3.8, 0.4, Vector2.UP, 75.0, Vector2(0.0, -100.0))
	Global.texto_flutuante(global_position, "+10 VIDA", Color(0.72, 0.88, 0.48), 18)
	Global.som("cura", -9.0, 1.0, 1.12)

func stun(time, motivo: String = "gelo"):
	$Timer8.wait_time = time
	$Timer8.start()
