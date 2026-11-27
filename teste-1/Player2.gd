extends Node2D

var Vida_max: float = 100.0
var Energia_max: float = 100.0

var Vida: float = 100.0
var classe: String = ""
var Energia: float = 100.0
var Armadura: float = 0.0
var nome: String = "livia"

var Magias: Array = ["bola de fogo", "prisão de gelo", "meteoro", "corte de ar", "cura"]
var index: int = 0
var Mortes: Array = []
var combo: int = 0
var combo_tempo: float = 0.0

func _process(delta: float) -> void:
	if combo > 0:
		combo_tempo -= delta
		if combo_tempo <= 0.0:
			combo = 0
			combo_tempo = 0.0

func DefinirEstatisticas(vida, energia, armadura):
	Vida = vida
	Vida_max = vida
	Energia = energia
	Energia_max = energia
	Armadura = armadura
	index = 0
	Mortes.clear()
	combo = 0
	combo_tempo = 0.0

func dar_energia(ener):
	Energia = clampf(Energia + ener, 0.0, Energia_max)

func dar_vida(vida):
	Vida = clampf(Vida + vida, 0.0, Vida_max)

func registrar_acerto() -> int:
	combo += 1
	combo_tempo = 3.2
	return combo
