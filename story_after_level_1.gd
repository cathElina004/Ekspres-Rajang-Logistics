
extends Control

@onready var story_text: Label = $StoryText
@onready var story_button: Button = $StoryButton


func _ready() -> void:
	AudioManager.stop_all_audio()
	AudioManager.play_bgm("Main_Menu.mp3")

	story_text.text = "Thank you, Captain, for bringing supplies to our community. We are truly grateful for your help. However, the river is rising, and other communities still need your support. Please continue your journey and help them in Level 2!"

	story_button.pressed.connect(_on_story_button_pressed)


func _on_story_button_pressed() -> void:
	AudioManager.stop_all_audio()
	GameSession.selected_level = 2
	get_tree().change_scene_to_file("res://GameWorld.tscn")
