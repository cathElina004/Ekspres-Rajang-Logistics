extends Control


func _on_level_pressed(level_number: int) -> void:
	GameSession.selected_level = level_number
	get_tree().change_scene_to_file("res://GameWorld.tscn")


func _on_level_1_pressed() -> void:
	_on_level_pressed(1)


func _on_level_2_pressed() -> void:
	_on_level_pressed(2)


func _on_level_3_pressed() -> void:
	_on_level_pressed(3)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://MainMenu.tscn")
