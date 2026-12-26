extends Control


func _on_start_game_pressed() -> void:
	get_tree().change_scene_to_file("res://LevelSelectScreen.tscn")


func _on_story_pressed() -> void:
	$StoryDimmer.show()
	$StoryPanel.show()


func _on_story_back_pressed() -> void:
	$StoryPanel.hide()
	$StoryDimmer.hide()
