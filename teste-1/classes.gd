extends Node2D

func _on_button_pressed() -> void:
	get_tree().change_scene_to_file("res://node_2d.tscn")
	Player.classe = "mago"
	Player.DefinirEstatisticas(75, 100, 0)

func _on_button_2_pressed() -> void:
	get_tree().change_scene_to_file("res://node_2d.tscn")
	Player.classe = "guerreiro"
	Player.DefinirEstatisticas(100, 80, 15)

func _on_button_3_pressed() -> void:
	get_tree().change_scene_to_file("res://node_2d.tscn")
	Player.classe = "necromante"
	Player.DefinirEstatisticas(60, 100, 2)
