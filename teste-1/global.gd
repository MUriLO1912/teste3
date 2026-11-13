extends Node

func Limpar(lista: Array):
	return lista.filter(func(i): return is_instance_valid(i))

func Zerar(vetor: Vector2, passo):
	return vetor.move_toward(Vector2.ZERO, passo)
