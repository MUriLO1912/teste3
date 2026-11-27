extends CharacterBody2D

var SPEED: float = 15.0
var SPEED_max: float = 15.0
var Vida: float = 50
var Vida_max: float = 50
var knockback: Vector2

func _physics_process(delta: float) -> void:
	if knockback != Vector2.ZERO:
		knockback = knockback.move_toward(Vector2.ZERO, 1200 * delta)
	
	$ProgressBar.value = (self.Vida * 100) / self.Vida_max
	
	var inimigos = get_tree().get_nodes_in_group("inimigos")
	inimigos = Global.Limpar(inimigos)
	if len(inimigos) > 0:
		$NavigationAgent2D.target_position = inimigos[0].global_position
		var next = $NavigationAgent2D.get_next_path_position()
		if next != Vector2.ZERO:
			velocity = global_position.direction_to(next) * 200
			if $NavigationAgent2D.distance_to_target() < 20:
				inimigos[0].LevarDano(SPEED, "alma", global_position)
				LevarDano(SPEED, "normal", inimigos[0].global_position)
		else:
			velocity = velocity.move_toward(Vector2.ZERO, 1200 * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, 1200 * delta)
	
	velocity += knockback
	
	move_and_slide()

func Criar(vida, vel):
	SPEED = vel
	SPEED_max = vel
	Vida = vida
	Vida_max = vida

func LevarDano(dano, tipo, p):
	if not $Timer.is_stopped():
		return
	$Timer.start()
	knockback = -(global_position.direction_to(p)) * 80
	var dano_f = dano
	if tipo == "alma":
		dano_f += dano / 2
	Vida -= dano_f
	if Vida <= 0:
		queue_free()
