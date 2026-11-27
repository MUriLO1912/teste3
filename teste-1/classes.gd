extends Node2D

const EfeitoMagiaUiScript = preload("res://efeito_magia_ui.gd")

var _transicao: bool = false
var _fade: ColorRect
var _botoes: Array[Button] = []

func _ready() -> void:
	_montar_fundo()
	_montar_cabecalho()
	_estilizar_carta($Button, "MAGO", "Vida 75  •  Mana 100  •  Arm. 0\n\nGrimório Elemental\nFogo, Gelo, Meteoro,\nVento e Cura", Color(0.86, 0.56, 0.22), "fogo", Vector2(140.0, 154.0), 0.0)
	_estilizar_carta($Button2, "GUERREIRO", "Vida 100  •  Mana 80  •  Arm. 15\n\nLâmina de Aço\nCombo de 3 Golpes\ne Contra-Defesa", Color(0.76, 0.74, 0.68), "ferro", Vector2(484.0, 154.0), 0.08)
	_estilizar_carta($Button3, "NECROMANTE", "Vida 60  •  Mana 100  •  Arm. 2\n\nArtes Sombrias\nOrbe Espectral\ne Invocação de Almas", Color(0.46, 0.72, 0.62), "alma", Vector2(828.0, 154.0), 0.16)
	_criar_fade()

func _montar_fundo() -> void:
	var bg = ColorRect.new()
	bg.color = Color(0.09, 0.07, 0.055, 1.0)
	bg.position = Vector2(-200.0, -200.0)
	bg.size = Vector2(2200.0, 1400.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	move_child(bg, 0)

	var p = CPUParticles2D.new()
	p.position = Vector2(576.0, 680.0)
	p.amount = 34
	p.lifetime = 5.5
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(620.0, 20.0)
	p.direction = Vector2.UP
	p.spread = 22.0
	p.gravity = Vector2(0.0, -14.0)
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 58.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.5
	var grad = Gradient.new()
	grad.set_color(0, Color(0.88, 0.56, 0.2, 0.0))
	grad.add_point(0.28, Color(0.95, 0.7, 0.3, 0.55))
	grad.set_color(grad.get_point_count() - 1, Color(0.76, 0.34, 0.12, 0.0))
	p.color_ramp = grad
	add_child(p)
	move_child(p, 1)

func _montar_cabecalho() -> void:
	var titulo = Label.new()
	titulo.text = "ESCOLHA SUA CLASSE"
	titulo.position = Vector2(0.0, 52.0)
	titulo.size = Vector2(1152.0, 56.0)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 36)
	titulo.add_theme_color_override("font_color", Color(0.92, 0.84, 0.66))
	titulo.add_theme_color_override("font_outline_color", Color(0.07, 0.04, 0.02, 1.0))
	titulo.add_theme_constant_override("outline_size", 6)
	add_child(titulo)

func _estilizar_carta(btn: Button, titulo: String, descricao: String, cor_magia: Color, tipo_magia: String, pos_alvo: Vector2, atraso: float) -> void:
	_botoes.append(btn)
	btn.position = pos_alvo + Vector2(0.0, 32.0)
	btn.size = Vector2(214.0, 336.0)
	btn.pivot_offset = btn.size * 0.5
	btn.text = titulo + "\n\n" + descricao
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.add_theme_font_size_override("font_size", 15)
	btn.add_theme_color_override("font_color", Color(0.9, 0.83, 0.68))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.82))
	btn.add_theme_color_override("font_pressed_color", cor_magia.lightened(0.25))

	var normal = StyleBoxFlat.new()
	normal.bg_color = Color(0.16, 0.12, 0.09, 0.97)
	normal.border_color = Color(0.52, 0.4, 0.24, 0.95)
	normal.set_border_width_all(3)
	normal.set_corner_radius_all(6)
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	normal.shadow_size = 10
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 22
	normal.content_margin_bottom = 22

	var hover = normal.duplicate()
	hover.bg_color = Color(0.22, 0.17, 0.12, 1.0)
	hover.border_color = cor_magia

	var pressed = hover.duplicate()
	pressed.bg_color = Color(0.13, 0.095, 0.07, 1.0)
	pressed.border_color = cor_magia.lightened(0.25)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)

	var efeito = EfeitoMagiaUiScript.new()
	efeito.configurar(tipo_magia, false)
	btn.add_child(efeito)

	btn.modulate.a = 0.0
	var tw = btn.create_tween()
	if atraso > 0.0:
		tw.tween_interval(atraso)
	tw.tween_property(btn, "position:y", pos_alvo.y, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(btn, "modulate:a", 1.0, 0.26)

	btn.mouse_entered.connect(func():
		if _transicao:
			return
		Global.som("ui_hover", -14.0, 0.92, 1.04)
		efeito.ativo = true
		var t = btn.create_tween()
		t.set_parallel(true)
		t.tween_property(btn, "scale", Vector2(1.05, 1.05), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(btn, "position:y", pos_alvo.y - 6.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func():
		if _transicao:
			return
		efeito.ativo = false
		var t = btn.create_tween()
		t.set_parallel(true)
		t.tween_property(btn, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(btn, "position:y", pos_alvo.y, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)

func _criar_fade() -> void:
	var layer = CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.color = Color(0.05, 0.035, 0.025, 0.0)
	layer.add_child(_fade)

func _selecionar_classe(btn: Button, nome_classe: String, vida: float, energia: float, armadura: float, cor_efeito: Color) -> void:
	if _transicao:
		return
	_transicao = true
	Player.classe = nome_classe
	Player.DefinirEstatisticas(vida, energia, armadura)
	Global.som("ui_click", -8.0, 0.92, 1.02)
	Global.particulas(btn.global_position + btn.size * 0.5, cor_efeito, 24, 90.0, 240.0, 4.8, 0.45)
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(btn, "scale", Vector2(1.1, 1.1), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_fade, "color:a", 1.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		get_tree().change_scene_to_file("res://node_2d.tscn")
	)

func _on_button_pressed() -> void:
	_selecionar_classe($Button, "mago", 75, 100, 0, Color(0.88, 0.56, 0.22))

func _on_button_2_pressed() -> void:
	_selecionar_classe($Button2, "guerreiro", 100, 80, 15, Color(0.86, 0.68, 0.28))

func _on_button_3_pressed() -> void:
	_selecionar_classe($Button3, "necromante", 60, 100, 2, Color(0.46, 0.72, 0.62))
