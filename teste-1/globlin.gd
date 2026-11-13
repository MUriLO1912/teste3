extends CharacterBody2D

var can: bool = false
var can2: bool = false
var Vida: float = 50
var parado: bool = false
var timer: float = 0
var passo: float = 0
var tipo: String = "terrestre"
var knockback: Vector2

func _physics_process(delta: float) -> void:
	if knockback != Vector2.ZERO:
		knockback = knockback.move_toward(Vector2.ZERO, 1200 * delta)
	
	$ProgressBar.value = (100 * Vida) / 50
	if parado:
		passo += delta
		if passo >= timer:
			passo = 0
			timer = 0
			parado = false
		velocity = Vector2.ZERO
		return
	else:
		$MeshInstance2D2.self_modulate = Color("004d00")
	if (can and $Timer.is_stopped()) or can2:
		var players = get_tree().get_nodes_in_group("player")
		var player = players[0] as Node2D
		var fantasmas = get_tree().get_nodes_in_group("fantasma")
		var alvo = player
		if len(fantasmas) > 0:
			alvo = fantasmas[0]
		$NavigationAgent2D.target_position = alvo.global_position
		var dir = global_position.direction_to($NavigationAgent2D.get_next_path_position())
		if $NavigationAgent2D.distance_to_target() < 5:
			alvo.LevarDano(10, "normal", global_position)
		if dir != Vector2.ZERO:
			velocity = dir * 250
		else:
			velocity = velocity.move_toward(Vector2.ZERO, 1500 * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, 1500 * delta)
	
	velocity += knockback
	
	move_and_slide()

func LevarDano(dano, tipo, p):
	if not $Timer2.is_stopped():
		return
	print(tipo)
	knockback = -(global_position.direction_to(p)).normalized() * 50
	$Timer.start()
	$Timer2.start()
	$Timer3.start()
	can2 = true
	if parado:
		parado = false
	else:
		Vida -= max(dano, 1)
	if Vida <= 0:
		if Player.classe == "necromante":
			Player.Mortes.append({"vida": self.Vida, "dano": 10})
		queue_free()

func stun(time):
	passo = 0.0
	timer = time
	parado = true
	$MeshInstance2D2.self_modulate = Color("004d49ff")

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") or body.is_in_group("fantasma"):
		can = true

func _on_area_2d_body_exited(body: Node2D) -> void:
	if body.is_in_group("player") or body.is_in_group("fantasma"):
		can = false

func _on_timer_3_timeout() -> void:
	can2 = false
