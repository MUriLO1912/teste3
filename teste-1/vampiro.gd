extends CharacterBody2D

@onready var bola = preload("res://bola_fogo.tscn")
var Vida: float = 500
var Vida_max: float = 500
var can: bool = false
var can2: bool = false
var parado: bool = false

func _ready() -> void:
	$Timer2.start()

func _physics_process(delta: float) -> void:
	$ProgressBar.value = (Vida * 100) / Vida_max
	if ((can and $Timer.is_stopped()) or can2) and not parado:
		$Sprite.play("andar")
		var player = get_tree().get_first_node_in_group("player") as Node2D
		$NavigationAgent2D.target_position = player.global_position
		if $NavigationAgent2D.distance_to_target() < 50:
			player.LevarDano(50, "sangue", self.global_position)
		var dir = global_position.direction_to($NavigationAgent2D.get_next_path_position())
		if dir.x < 0:
			$Sprite.flip_h = true
		else:
			$Sprite.flip_h = false
		velocity = dir * 180
	else:
		velocity = velocity.move_toward(Vector2.ZERO, 1200 * delta)
		$Sprite.play("parado")
	move_and_slide()

func LevarDano(dano, t, p):
	can2 = true
	$Timer.start()
	$Timer3.start()
	if t == "fogo":
		dano *= 1.5
	Vida -= dano
	Global.particulas(global_position, Color(1.0, 0.608, 0.0, 1.0), 10, 65.0, 190.0, 4.0, 0.28, Vector2(1, 1), 60.0)
	Global.texto_flutuante(global_position, "%d" % int(roundf(dano)), Color(1.0, 0.608, 0.0, 1.0), 19, false)
	if Vida <= 0:
		Global.hitstop(0.06, 0.065)
		Global.onda_choque(global_position, 10.0, 64.0, Color(0.3, 0.92, 0.35), 6.0, 0.3)
		Global.particulas(global_position, Color(0.22, 0.72, 0.22), 24, 80.0, 260.0, 5.5, 0.45)
		Global.som("morte", -7.0, 0.9, 1.08)
		Player.Mortes.append({"vida": 500, "dano": 50})
		queue_free()

func _on_timer_3_timeout() -> void:
	can2 = false

func _on_timer_2_timeout() -> void:
	if not can:
		return
	var escolha = randf()
	if escolha < 0.25:
		var inimigos = Global.Limpar(get_tree().get_nodes_in_group("player"))
		var no_alcance: Array = []
		for i in inimigos:
			if global_position.distance_to(i.global_position) < 500.0:
				no_alcance.append(i)
		no_alcance.sort_custom(func(a, b): return global_position.distance_squared_to(a.global_position) < global_position.distance_squared_to(b.global_position))
		var count: int = min(len(no_alcance), 3)
		for i in range(count):
			no_alcance[i].stun(0.5)
			Global.onda_choque(no_alcance[i].global_position, 8.0, 42.0, Color(0.68, 0.82, 0.92), 3.6, 0.28)
			Global.particulas(no_alcance[i].global_position, Color(0.76, 0.88, 0.95), 14, 50.0, 150.0, 4.0, 0.36)
			Global.texto_flutuante(no_alcance[i].global_position, "CONGELADO!", Color(0.76, 0.88, 0.96), 15)
		Global.onda_choque(global_position, 18.0, 490.0, Color(0.68, 0.82, 0.92, 0.72), 4.5, 0.42, 36)
		Global.particulas(global_position, Color(0.78, 0.88, 0.95), 18, 80.0, 220.0, 4.0, 0.35)
		get_tree().call_group("camera", "abalar", 1.8, 0.26)
		Global.som("gelo", -8.0, 0.94, 1.08)
		$MeshInstance2D.visible = true
		Global.squash($MeshInstance2D, Vector2.ONE * Vector2(1.18, 0.84), Vector2.ONE)
	else:
		for i in range(3):
			var clone = bola.instantiate()
			get_tree().current_scene.add_child(clone)
			if is_instance_valid(clone):
				clone.global_position = global_position
				clone.Mirar(get_tree().get_first_node_in_group("player").global_position, self)
				clone.tipo("alma")
				Global.som("fogo", -9.0, 0.94, 1.12)
			await get_tree().create_timer(0.5).timeout

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		can = true

func stun(time, motivo: String = "gelo"):
	parado = true
	$Timer4.wait_time = time
	$Timer4.start()
	if motivo == "gelo":
		$Sprite.self_modulate = Color(0.54, 0.7, 0.82, 1.0)
	else:
		$Sprite.self_modulate = Color(0.86, 0.72, 0.34, 1.0)

func _on_timer_4_timeout() -> void:
	parado = false
	$Sprite.self_modulate = Color(1.0, 1.0, 1.0, 1.0)
