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

func DefinirEstatisticas(vida, energia, armadura):
	Vida = vida
	Vida_max = vida
	Energia = energia
	Energia_max = energia
	Armadura = armadura

func dar_energia(ener):
	Energia += ener
	if Energia > Energia_max:
		Energia = Energia_max

func dar_vida(vida):
	Vida += vida
	if Vida > Vida_max:
		Vida = Vida_max
