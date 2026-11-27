extends Node2D

var _transicao: bool = false
var _fade: ColorRect
var _botoes: Array[Button] = []

func _ready() -> void:
	_montar_fundo()
	_montar_cabecalho()
	_estilizar_carta($Button, "MAGO", "HP 75  |  MP 100  |  ARM 0\n\n5 Magias Elementais\nFogo, Gelo, Meteoro,\nVento e Cura\n\n[Tab / Scroll] Trocar", Color(0.28, 0.64, 1.0), Vector2(140.0, 150.0), 0.0)
	_estilizar_carta($Button2, "GUERREIRO", "HP 100  |  MP 80  |  ARM 15\n\nCombo de Espada 3x\nContra-Ataque & Parry\ncom Cura Tardia\n\n[E / M2] Parry", Color(1.0, 0.72, 0.22), Vector2(484.0, 150.0), 0.08)
	_estilizar_carta($Button3, "NECROMANTE", "HP 60  |  MP 100  |  ARM 2\n\nOrbe de Alma\nColeta Almas Caídas\nInvoca Fantasmas\n\n[E / M2] Invocar", Color(0.32, 0.95, 0.88), Vector2(828.0, 150.0), 0.16)
	_criar_fade()

func _montar_fundo() -> void:
	var bg = ColorRect.new()
	bg.color = Color(0.06, 0.065, 0.095, 1.0)
	bg.position = Vector2(-200.0, -200.0)
	bg.size = Vector2(2200.0, 1400.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	move_child(bg, 0)

	var p = CPUParticles2D.new()
	p.position = Vector2(576.0, 680.0)
	p.amount = 36
	p.lifetime = 5.5
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(620.0, 20.0)
	p.direction = Vector2.UP
	p.spread = 18.0
	p.gravity = Vector2(0.0, -14.0)
	p.initial_velocity_min = 24.0
	p.initial_velocity_max = 68.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 5.0
	var grad = Gradient.new()
	grad.set_color(0, Color(0.45, 0.75, 1.0, 0.0))
	grad.add_point(0.25, Color(0.65, 0.82, 1.0, 0.45))
	grad.set_color(grad.get_point_count() - 1, Color(0.95, 0.75, 0.45, 0.0))
	p.color_ramp = grad
	add_child(p)
	move_child(p, 1)

func _montar_cabecalho() -> void:
	var titulo = Label.new()
	titulo.text = "ESCOLHA SUA CLASSE"
	titulo.position = Vector2(0.0, 42.0)
	titulo.size = Vector2(1152.0, 56.0)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 38)
	titulo.add_theme_color_override("font_color", Color(0.96, 0.96, 1.0))
	titulo.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 1.0))
	titulo.add_theme_constant_override("outline_size", 7)
	add_child(titulo)

	var dica = Label.new()
	dica.text = "WASD Mover   |   M1 Atacar   |   E / M2 Habilidade   |   Espaço Dash   |   Tab Magias"
	dica.position = Vector2(0.0, 560.0)
	dica.size = Vector2(1152.0, 32.0)
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.add_theme_font_size_override("font_size", 15)
	dica.add_theme_color_override("font_color", Color(0.66, 0.72, 0.82))
	add_child(dica)

func _estilizar_carta(btn: Button, titulo: String, descricao: String, destaque: Color, pos_alvo: Vector2, atraso: float) -> void:
	_botoes.append(btn)
	btn.position = pos_alvo + Vector2(0.0, 36.0)
	btn.size = Vector2(210.0, 340.0)
	btn.pivot_offset = btn.size * 0.5
	btn.text = titulo + "\n\n" + descricao
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.add_theme_font_size_override("font_size", 15)
	btn.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_pressed_color", destaque.lightened(0.35))

	var normal = StyleBoxFlat.new()
	normal.bg_color = Color(0.11, 0.12, 0.17, 0.96)
	normal.border_color = destaque.darkened(0.25)
	normal.set_border_width_all(3)
	normal.set_corner_radius_all(14)
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	normal.shadow_size = 10
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 18
	normal.content_margin_bottom = 18

	var hover = normal.duplicate()
	hover.bg_color = Color(0.15, 0.17, 0.24, 1.0)
	hover.border_color = destaque
	hover.shadow_color = Color(destaque.r, destaque.g, destaque.b, 0.35)
	hover.shadow_size = 18

	var pressed = hover.duplicate()
	pressed.bg_color = Color(0.09, 0.1, 0.15, 1.0)
	pressed.border_color = destaque.lightened(0.35)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)

	btn.modulate.a = 0.0
	var tw = btn.create_tween()
	if atraso > 0.0:
		tw.tween_interval(atraso)
	tw.tween_property(btn, "position:y", pos_alvo.y, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(btn, "modulate:a", 1.0, 0.26)

	btn.mouse_entered.connect(func():
		if _transicao:
			return
		Global.som("ui_hover", -14.0, 0.96, 1.08)
		var t = btn.create_tween()
		t.set_parallel(true)
		t.tween_property(btn, "scale", Vector2(1.06, 1.06), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(btn, "position:y", pos_alvo.y - 8.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func():
		if _transicao:
			return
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
	_fade.color = Color(0.03, 0.035, 0.05, 0.0)
	layer.add_child(_fade)

func _selecionar_classe(btn: Button, nome_classe: String, vida: float, energia: float, armadura: float, cor_efeito: Color) -> void:
	if _transicao:
		return
	_transicao = true
	Player.classe = nome_classe
	Player.DefinirEstatisticas(vida, energia, armadura)
	Global.som("ui_click", -8.0, 0.96, 1.05)
	Global.particulas(btn.global_position + btn.size * 0.5, cor_efeito, 24, 90.0, 260.0, 5.0, 0.42)
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(btn, "scale", Vector2(1.12, 1.12), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_fade, "color:a", 1.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		get_tree().change_scene_to_file("res://node_2d.tscn")
	)

func _on_button_pressed() -> void:
	_selecionar_classe($Button, "mago", 75, 100, 0, Color(0.35, 0.72, 1.0))

func _on_button_2_pressed() -> void:
	_selecionar_classe($Button2, "guerreiro", 100, 80, 15, Color(1.0, 0.78, 0.25))

func _on_button_3_pressed() -> void:
	_selecionar_classe($Button3, "necromante", 60, 100, 2, Color(0.35, 1.0, 0.92))
