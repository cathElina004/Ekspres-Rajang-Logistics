extends Control

@onready var story_button: Button = $StoryButton


func _ready() -> void:
	story_button.pressed.connect(_on_story_button_pressed)


func _on_story_button_pressed() -> void:
	GameSession.selected_level = 3
	get_tree().change_scene_to_file("res://GameWorld.tscn")
