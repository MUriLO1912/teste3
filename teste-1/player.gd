extends CharacterBody2D

@onready var bola_fogo = preload("res://bola_fogo.tscn")
@onready var meteoro = preload("res://pedra_gulosa.tscn")
@onready var corte_ar = preload("res://vento_guloso.tscn")
@onready var fantasma = preload("res://fantasma.tscn")
var knockback: Vector2
var dir_dash: Vector2
var dash: bool = false
var SPEED: float = 300.0
var tipo: String = "terrestre"
var ticks: int = 0
var parry: bool = false
var can_dano: bool = true
var recuperar: bool = false
var can: bool = true
var cor: Color = Color(1.0, 1.0, 1.0, 1.0)

func _process(delta: float) -> void:
	$ProgressBar.value = (100 * Player.Vida) / Player.Vida_max
	$ProgressBar2.value = (100 * Player.Energia) / Player.Energia_max
	
	if Player.classe == "mago" or Player.classe == "necromante":
		$cajado.show()
	else:
		$cajado.hide()
	
	if Player.classe == "mago":
		$Label.text = Player.Magias[Player.index]
	else:
		$Label.text = ""
	
	if Player.classe == "guerreiro":
		$espada.show()
		$MeshInstance2D.self_modulate = Color(0.569, 0.569, 0.569, 1.0)
	else:
		$espada.hide()
	
	if Input.is_action_just_pressed("M1"):
		if Player.classe == "mago":
			if Player.Magias[Player.index] == "bola de fogo":
				if Player.Energia > 15:
					Player.Energia -= 15
					var clone = bola_fogo.instantiate()
					get_tree().current_scene.add_child(clone)
					clone.Mirar(get_local_mouse_position(), self)
					clone.global_position = $cajado/Marker2D.global_position
			elif Player.Magias[Player.index] == "prisão de gelo":
				if Player.Energia >= 10:
					Player.Energia -= 10
					var inimigos = get_tree().get_nodes_in_group("inimigos")
					var count = min(len(inimigos), 3)
					for i in range(count):
						if global_position.distance_to(inimigos[i].global_position) < 500:
							inimigos[i].stun(2)
			elif Player.Magias[Player.index] == "meteoro":
				if Player.Energia >= 20:
					Player.Energia -= 20
					var clone = meteoro.instantiate() as Node2D
					get_tree().current_scene.add_child(clone)
					clone.global_position = $Marker2D.global_position
					clone.Mirar(get_global_mouse_position())
			elif Player.Magias[Player.index] == "corte de ar":
				if Player.Energia >= 10:
					Player.Energia -= 10
					var clone = corte_ar.instantiate() as Node2D
					get_tree().current_scene.add_child(clone)
					clone.global_position = $cajado/Marker2D.global_position
					clone.Mirar(get_global_mouse_position(), self)
			elif Player.Magias[Player.index] == "cura":
				if Player.Energia >= 50:
					Player.Energia -= 50
					Player.Vida += 20
		elif Player.classe == "guerreiro":
			if $Timer5.is_stopped():
				if Player.Energia >= 10:
					Player.Energia -= 10
					var inimigos = $espada/Area2D.get_overlapping_bodies()
					if len(inimigos) > 0:
						for i in inimigos:
							if i.is_in_group("inimigos"):
								if i.has_method("LevarDano"):
									i.LevarDano(15, "normal", global_position)
						$espada/Area2D.show()
						$Timer5.start()
		elif Player.classe == "necromante":
			if Player.Energia > 15:
				Player.Energia -= 15
				var clone = bola_fogo.instantiate()
				get_tree().current_scene.add_child(clone)
				clone.Mirar(get_local_mouse_position(), self)
				clone.global_position = $cajado/Marker2D.global_position
				clone.tipo("alma")
	
	if Input.is_action_just_pressed("tab"):
		if Player.index == len(Player.Magias) - 1:
			Player.index = 0
		else:
			Player.index += 1
	
	if Input.is_action_just_pressed("magia"):
		if Player.classe == "necromante":
			if len(Player.Mortes) > 0:
				if Player.Energia >= 25:
					var clone = fantasma.instantiate() as Node2D
					get_tree().current_scene.add_child(clone)
					clone.Criar(Player.Mortes[0]["vida"], Player.Mortes[0]["dano"])
					clone.global_position = self.global_position
					Player.Mortes.pop_at(0)
					Player.Energia -= 25
		elif Player.classe == "guerreiro":
			if Player.Energia >= 5:
				Player.Energia -= 5
				parry = true
	
	if parry:
		can = false
		ticks += 1
		if ticks <= 10:
			can_dano = false
			$MeshInstance2D.self_modulate = Color(1.0, 0.443, 1.0, 1.0)
		elif ticks <= 15:
			can_dano = true
			recuperar = true
			$MeshInstance2D.self_modulate = Color(1.0, 1.0, 0.212, 1.0)
		else:
			parry = false
			can = true
			can_dano = true
			recuperar = false
			ticks = 0
		print(ticks)
	
	if Player.Energia != Player.Energia_max:
		Player.Energia = move_toward(Player.Energia, Player.Energia_max, 5.0 * delta)

func _physics_process(delta: float) -> void:
	$cajado.look_at(get_global_mouse_position())
	$espada.look_at(get_global_mouse_position())
	
	if knockback != Vector2.ZERO:
		knockback = knockback.move_toward(Vector2.ZERO, 1200 * delta)
	
	var intput = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if intput != Vector2.ZERO and $Timer2.is_stopped():
		intput = intput.normalized()
		velocity = intput * SPEED
	else:
		velocity = velocity.move_toward(Vector2.ZERO, 1500 * delta)
	
	if Input.is_action_just_pressed("dash"):
		if not dash and $Timer4.is_stopped() and Player.Energia >= 10:
			dash = true
			dir_dash = intput.normalized()
			Player.Energia -= 10
			$Timer3.start()
			$Camera2D.abalar(1, 0.5)
	
	velocity += knockback
	
	if dash:
		velocity = dir_dash.normalized() * 700
	
	if can:
		move_and_slide()

func LevarDano(dano, tipo, p):
	if not $Timer.is_stopped():
		return
	if not can_dano:
		can_dano = true
		parry = false
		can = true
		Player.dar_energia(15)
		$MeshInstance2D.self_modulate = Color(1.0, 1.0, 1.0, 1.0)
		return
	if recuperar:
		can_dano = true
		parry = false
		can = true
		$Timer6.start()
		$MeshInstance2D.self_modulate = Color(1.0, 1.0, 1.0, 1.0)
		return
	var dir = (global_position.direction_to(p)).normalized()
	print(tipo)
	print("dano")
	dash = false
	knockback = -dir * 200
	velocity = Vector2.ZERO
	Player.Vida -= max(dano - Player.Armadura, 1)
	$Timer.start()
	$Timer2.start()
	$Camera2D.abalar(1.5, 0.5)
	$Timer4.start()
	if Player.Vida <= 0:
		Player.Vida = Player.Vida_max

func _on_timer_3_timeout() -> void:
	dash = false
	$Timer4.start()

func _on_timer_5_timeout() -> void:
	$espada/Area2D.hide()

func _on_timer_6_timeout() -> void:
	Player.dar_vida(10)
	recuperar = false
