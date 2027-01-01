extends Control


func _ready() -> void:
	# Play Main Menu Background Music
	AudioManager.play_bgm("Main_Menu.mp3")

	# Hide Story popup elements only
	$StoryDimmer.hide()
	$StoryPanel.hide()

	# Make sure both buttons are visible
	$StartGameButton.show()
	$StoryButton.show()


func _on_start_game_pressed() -> void:
	AudioManager.play_sfx("UI_Button_Click.mp3")

	# Stop Main Menu music
	AudioManager.stop_bgm()

	# Open Game World
	get_tree().change_scene_to_file("res://GameWorld.tscn")


func _on_story_pressed() -> void:
	AudioManager.play_sfx("UI_Button_Click.mp3")

	# Open Story Screen
	get_tree().change_scene_to_file("res://story_screen.tscn")


func _on_story_back_pressed() -> void:
	AudioManager.play_sfx("UI_Button_Click.mp3")

	# Hide Story popup
	$StoryDimmer.hide()
	$StoryPanel.hide()

	$StartGameButton.show()
	$StoryButton.show()
