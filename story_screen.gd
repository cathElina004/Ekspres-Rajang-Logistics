
extends Control

@onready var background = $TextureRect
@onready var title_banner = $TitleBanner
@onready var dialogue_panel = $DialoguePanel
@onready var story_text = $DialoguePanel/StoryText
@onready var page_number = $DialoguePanel/PageNumber
@onready var story_button = $DialoguePanel/StoryButton

var current_page = 1
var is_typing = false
var typing_tween: Tween

const TYPE_SPEED = 35.0

var backgrounds = [
	"res://assets/STORYLINE/opening_story_1.png",
	"res://assets/STORYLINE/opening_page2.png",
	"res://assets/STORYLINE/background_story_3.png"
]

var titles = [
	"res://assets/STORYLINE/opening_title.png",
	"res://assets/STORYLINE/title_banner_2.png",
	"res://assets/STORYLINE/title_banner_3.png"
]

var stories = [
	"The Rajang River is the lifeline of many communities in Sarawak. For generations, people have depended on river transport to receive essential supplies such as food, medicine and daily necessities.",

	"Your mission is to deliver food and medicine to communities along the Rajang River. But changing river conditions will make every journey a challenge.",

	"Along the way, you will face several challenges, such as low water levels, high water and storms. Plan your journey wisely and deliver the supplies safely to complete your mission!"
]


func _ready():
	AudioManager.stop_all_audio()
	AudioManager.play_bgm("Opening_Story_BGM.mp3")

	dialogue_panel.gui_input.connect(_on_dialogue_panel_input)
	story_button.pressed.connect(_on_story_button_pressed)
	update_story_page()


func update_story_page():
	if typing_tween and typing_tween.is_running():
		typing_tween.kill()

	background.texture = load(backgrounds[current_page - 1])
	title_banner.texture = load(titles[current_page - 1])

	story_text.text = stories[current_page - 1]
	story_text.visible_characters = 0

	page_number.text = "Page %d / 3" % current_page

	if current_page == 3:
		story_button.text = "START JOURNEY"
	else:
		story_button.text = "CONTINUE"

	is_typing = true

	typing_tween = create_tween()

	var total_chars = story_text.get_total_character_count()

	typing_tween.tween_property(
		story_text,
		"visible_characters",
		total_chars,
		float(total_chars) / TYPE_SPEED
	)

	typing_tween.finished.connect(_on_typing_finished)


func _on_typing_finished():
	is_typing = false


func _on_dialogue_panel_input(event):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			reveal_full_text()

	elif event is InputEventScreenTouch:
		if event.pressed:
			reveal_full_text()


func reveal_full_text():
	if is_typing:
		if typing_tween and typing_tween.is_running():
			typing_tween.kill()

		story_text.visible_characters = -1
		is_typing = false


func _on_story_button_pressed():
	if current_page < 3:
		current_page += 1
		update_story_page()
	else:
		AudioManager.stop_all_audio()
		get_tree().change_scene_to_file("res://GameWorld.tscn")
