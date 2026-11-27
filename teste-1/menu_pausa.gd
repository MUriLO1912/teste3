extends CanvasLayer

const EfeitoMagiaUiScript = preload("res://efeito_magia_ui.gd")

var _aberto: bool = false
var _pagina: String = "principal"
var _root: Control
var _fundo: ColorRect
var _cartao: PanelContainer
var _pagina_principal: VBoxContainer
var _pagina_comandos: VBoxContainer
var _label_status: Label
var _btn_som: Button

func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_construir_menu()
	_atualizar_geometria()
	get_viewport().size_changed.connect(_atualizar_geometria)
	_root.visible = false

func _exit_tree() -> void:
	if get_tree() != null and get_tree().paused:
		get_tree().paused = false
	Engine.time_scale = 1.0

func _tipo_magia_classe() -> String:
	if Player.classe == "guerreiro":
		return "ferro"
	elif Player.classe == "necromante":
		return "alma"
	return "fogo"

func _cor_magia_classe() -> Color:
	if Player.classe == "guerreiro":
		return Color(0.84, 0.64, 0.24)
	elif Player.classe == "necromante":
		return Color(0.46, 0.72, 0.62)
	return Color(0.86, 0.56, 0.22)

func _construir_menu() -> void:
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	_fundo = ColorRect.new()
	_fundo.color = Color(0.05, 0.035, 0.025, 0.0)
	_fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_fundo)

	_cartao = PanelContainer.new()
	var estilo = StyleBoxFlat.new()
	estilo.bg_color = Color(0.14, 0.105, 0.08, 0.97)
	estilo.border_color = Color(0.64, 0.5, 0.28, 1.0)
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(6)
	estilo.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	estilo.shadow_size = 18
	estilo.content_margin_left = 26
	estilo.content_margin_right = 26
	estilo.content_margin_top = 22
	estilo.content_margin_bottom = 22
	_cartao.add_theme_stylebox_override("panel", estilo)
	_root.add_child(_cartao)

	var container_paginas = MarginContainer.new()
	_cartao.add_child(container_paginas)

	_construir_pagina_principal(container_paginas)
	_construir_pagina_comandos(container_paginas)
	_pagina_comandos.visible = false

func _construir_pagina_principal(pai: Control) -> void:
	_pagina_principal = VBoxContainer.new()
	_pagina_principal.add_theme_constant_override("separation", 10)
	pai.add_child(_pagina_principal)

	var titulo = Label.new()
	titulo.text = "PAUSA"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 28)
	titulo.add_theme_color_override("font_color", Color(0.92, 0.84, 0.66))
	titulo.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.03, 1.0))
	titulo.add_theme_constant_override("outline_size", 4)
	_pagina_principal.add_child(titulo)

	_label_status = Label.new()
	_label_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_status.add_theme_font_size_override("font_size", 13)
	_label_status.add_theme_color_override("font_color", Color(0.78, 0.66, 0.44))
	_pagina_principal.add_child(_label_status)

	var sep = HSeparator.new()
	_pagina_principal.add_child(sep)

	var cor_magia: Color = _cor_magia_classe()
	_criar_botao(_pagina_principal, "Continuar", cor_magia, _tipo_magia_classe(), _ao_continuar)
	_criar_botao(_pagina_principal, "Comandos", Color(0.84, 0.7, 0.36), "runa", _ao_abrir_comandos)
	_criar_botao(_pagina_principal, "Reiniciar", Color(0.76, 0.86, 0.78), "vento", _ao_reiniciar)
	_criar_botao(_pagina_principal, "Trocar Classe", Color(0.68, 0.82, 0.92), "gelo", _ao_trocar_classe)
	_btn_som = _criar_botao(_pagina_principal, _texto_som(), Color(0.66, 0.82, 0.44), "cura", _ao_alternar_som)
	_criar_botao(_pagina_principal, "Sair do Jogo", Color(0.88, 0.32, 0.16), "fogo", _ao_sair)

func _construir_pagina_comandos(pai: Control) -> void:
	_pagina_comandos = VBoxContainer.new()
	_pagina_comandos.add_theme_constant_override("separation", 9)
	pai.add_child(_pagina_comandos)

	var titulo = Label.new()
	titulo.text = "COMANDOS"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 26)
	titulo.add_theme_color_override("font_color", Color(0.92, 0.84, 0.66))
	titulo.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.03, 1.0))
	titulo.add_theme_constant_override("outline_size", 4)
	_pagina_comandos.add_child(titulo)

	var sep = HSeparator.new()
	_pagina_comandos.add_child(sep)

	var lista_comandos = [
		["W A S D / Setas", "Mover personagem"],
		["Botão Esquerdo (M1)", "Atacar / Lançar magia"],
		["E / Botão Direito / X", "Parry ou Invocar"],
		["Espaço / Shift / Q", "Esquiva (Dash)"],
		["Tab / Scroll / 1-5", "Trocar magia (Mago)"],
		["M", "Expandir / Recolher mapa"],
		["+ / -", "Aproximar / Afastar mapa"],
		["ESC", "Abrir / Fechar menu"]
	]

	var caixa = VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 7)
	_pagina_comandos.add_child(caixa)

	for par in lista_comandos:
		var linha = HBoxContainer.new()
		linha.add_theme_constant_override("separation", 10)
		caixa.add_child(linha)

		var selo = PanelContainer.new()
		selo.custom_minimum_size = Vector2(158.0, 26.0)
		var est_s = StyleBoxFlat.new()
		est_s.bg_color = Color(0.22, 0.17, 0.12, 0.95)
		est_s.border_color = Color(0.62, 0.48, 0.28, 0.85)
		est_s.set_border_width_all(1)
		est_s.set_corner_radius_all(4)
		est_s.content_margin_left = 8
		est_s.content_margin_right = 8
		est_s.content_margin_top = 3
		est_s.content_margin_bottom = 3
		selo.add_theme_stylebox_override("panel", est_s)
		linha.add_child(selo)

		var lbl_tecla = Label.new()
		lbl_tecla.text = par[0]
		lbl_tecla.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_tecla.add_theme_font_size_override("font_size", 12)
		lbl_tecla.add_theme_color_override("font_color", Color(0.94, 0.86, 0.66))
		selo.add_child(lbl_tecla)

		var lbl_acao = Label.new()
		lbl_acao.text = par[1]
		lbl_acao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_acao.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_acao.add_theme_font_size_override("font_size", 13)
		lbl_acao.add_theme_color_override("font_color", Color(0.84, 0.78, 0.68))
		linha.add_child(lbl_acao)

	var espaco = Control.new()
	espaco.custom_minimum_size = Vector2(0.0, 6.0)
	_pagina_comandos.add_child(espaco)

	_criar_botao(_pagina_comandos, "Voltar", Color(0.84, 0.68, 0.34), "ferro", _ao_voltar_principal)

func _criar_botao(pai: VBoxContainer, texto: String, cor_magia: Color, tipo_magia: String, acao: Callable) -> Button:
	var btn = Button.new()
	btn.text = texto
	btn.custom_minimum_size = Vector2(332.0, 42.0)
	btn.add_theme_font_size_override("font_size", 15)
	btn.add_theme_color_override("font_color", Color(0.9, 0.83, 0.68))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.8))
	btn.add_theme_color_override("font_pressed_color", cor_magia.lightened(0.25))

	var normal = StyleBoxFlat.new()
	normal.bg_color = Color(0.2, 0.15, 0.11, 0.96)
	normal.border_color = Color(0.46, 0.35, 0.21, 0.95)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(4)

	var hover = normal.duplicate()
	hover.bg_color = Color(0.28, 0.21, 0.14, 1.0)
	hover.border_color = cor_magia

	var pressed = hover.duplicate()
	pressed.bg_color = Color(0.15, 0.11, 0.08, 1.0)
	pressed.border_color = cor_magia.lightened(0.25)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)

	var efeito = EfeitoMagiaUiScript.new()
	efeito.configurar(tipo_magia, false)
	btn.add_child(efeito)

	btn.mouse_entered.connect(func():
		btn.pivot_offset = btn.size * 0.5
		Global.som("ui_hover", -14.0, 0.92, 1.04)
		efeito.ativo = true
		var tw = btn.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(btn, "scale", Vector2(1.03, 1.03), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func():
		btn.pivot_offset = btn.size * 0.5
		efeito.ativo = false
		var tw = btn.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	btn.pressed.connect(acao)
	pai.add_child(btn)
	return btn

func _atualizar_geometria() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(1152.0, 648.0)
	_root.position = Vector2.ZERO
	_root.size = vp
	_fundo.position = Vector2.ZERO
	_fundo.size = vp
	var tam_c = Vector2(400.0, 426.0)
	_cartao.size = tam_c
	_cartao.position = (vp - tam_c) * 0.5
	_cartao.pivot_offset = tam_c * 0.5

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if _aberto and _pagina == "comandos":
				_mostrar_pagina("principal")
			else:
				alternar()
			get_viewport().set_input_as_handled()

func _mostrar_pagina(nome: String) -> void:
	_pagina = nome
	_pagina_principal.visible = nome == "principal"
	_pagina_comandos.visible = nome == "comandos"
	_cartao.scale = Vector2(0.95, 0.95)
	var tw = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_cartao, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func alternar() -> void:
	if _aberto:
		_fechar()
	else:
		_abrir()

func _abrir() -> void:
	_aberto = true
	Engine.time_scale = 1.0
	get_tree().paused = true
	_atualizar_geometria()
	_pagina = "principal"
	_pagina_principal.visible = true
	_pagina_comandos.visible = false
	_label_status.text = "%s  •  Vida %d/%d  •  Mana %d/%d" % [
		Player.classe.capitalize(),
		int(ceilf(Player.Vida)),
		int(Player.Vida_max),
		int(floorf(Player.Energia)),
		int(Player.Energia_max)
	]
	_btn_som.text = _texto_som()
	_root.visible = true
	_fundo.color.a = 0.0
	_cartao.scale = Vector2(0.88, 0.88)
	_cartao.modulate.a = 0.0
	Global.som("troca", -11.0, 0.82, 0.92)
	var tw = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(_fundo, "color:a", 0.72, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_cartao, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_cartao, "modulate:a", 1.0, 0.16)

func _fechar() -> void:
	_aberto = false
	Global.som("troca", -12.0, 0.96, 1.06)
	var tw = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(_fundo, "color:a", 0.0, 0.12)
	tw.tween_property(_cartao, "scale", Vector2(0.92, 0.92), 0.12)
	tw.tween_property(_cartao, "modulate:a", 0.0, 0.12)
	tw.chain().tween_callback(func():
		_root.visible = false
		get_tree().paused = false
	)

func _texto_som() -> String:
	return "Som: Desligado" if AudioServer.is_bus_mute(0) else "Som: Ligado"

func _ao_continuar() -> void:
	Global.som("ui_click", -10.0, 0.96, 1.06)
	_fechar()

func _ao_abrir_comandos() -> void:
	Global.som("ui_click", -10.0, 0.96, 1.06)
	_mostrar_pagina("comandos")

func _ao_voltar_principal() -> void:
	Global.som("ui_click", -11.0, 0.86, 0.96)
	_mostrar_pagina("principal")

func _ao_reiniciar() -> void:
	Global.som("ui_click", -9.0, 0.92, 1.02)
	_aberto = false
	_root.visible = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	Player.DefinirEstatisticas(Player.Vida_max, Player.Energia_max, Player.Armadura)
	get_tree().reload_current_scene()

func _ao_trocar_classe() -> void:
	Global.som("ui_click", -9.0, 0.88, 0.98)
	_aberto = false
	_root.visible = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file("res://classes.tscn")

func _ao_alternar_som() -> void:
	var mudo: bool = not AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, mudo)
	_btn_som.text = _texto_som()
	if not mudo:
		Global.som("ui_click", -10.0, 0.96, 1.06)

func _ao_sair() -> void:
	Global.som("ui_click", -9.0, 0.8, 0.9)
	get_tree().paused = false
	get_tree().quit()
