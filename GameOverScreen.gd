extends Control

const GAME_WORLD_SCENE := "res://GameWorld.tscn"
const MAIN_MENU_SCENE := "res://MainMenu.tscn"

@onready var restart_button: Button = $Buttons/RestartButton
@onready var main_menu_button: Button = $Buttons/MainMenuButton


func _ready() -> void:
	restart_button.pressed.connect(_on_restart_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)


func _on_restart_pressed() -> void:
	get_tree().change_scene_to_file(GAME_WORLD_SCENE)


func _on_main_menu_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
