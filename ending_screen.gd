
extends Control

@onready var story_button: Button = $StoryButton


func _ready() -> void:
	AudioManager.stop_all_audio()
	AudioManager.play_bgm("ending_audio.mp3")

	story_button.pressed.connect(_on_story_button_pressed)


func _on_story_button_pressed() -> void:
	AudioManager.stop_all_audio()
	get_tree().change_scene_to_file("res://MainMenu.tscn")
