extends Control

@onready var story_button: Button = $StoryButton


func _ready() -> void:
	story_button.pressed.connect(_on_story_button_pressed)
	AudioManager.play_bgm("ending_audio.mp3")


func _on_story_button_pressed() -> void:
	get_tree().change_scene_to_file("res://MainMenu.tscn")
