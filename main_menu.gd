
extends Control


func _ready() -> void:
	# Play Main Menu Background Music
	AudioManager.play_bgm("Main_Menu.mp3")

	# Hide Story elements
	for node_name in ["StoryButton", "StoryDimmer", "StoryPanel"]:
		var node = get_node_or_null(node_name)
		if node:
			node.hide()


func _on_start_game_pressed() -> void:
	AudioManager.play_sfx("UI_Button_Click.mp3")

	# Stop Main Menu music before entering the game
	AudioManager.stop_bgm()

	get_tree().change_scene_to_file("res://GameWorld.tscn")


# Keep these handlers to avoid errors from existing signal connections
func _on_story_pressed() -> void:
	pass


func _on_story_back_pressed() -> void:
	pass
