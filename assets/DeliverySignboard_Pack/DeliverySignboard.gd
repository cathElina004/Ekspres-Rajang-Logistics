extends Node2D
class_name DeliverySignboard

@export_enum("Medicine", "Food", "Supplies")
var cargo_type: String = "Medicine"

@export_range(0.05, 1.0, 0.01)
var sign_scale: float = 0.15

const MEDICINE_TEXTURE: Texture2D = preload("res://assets/DeliverySignboard_Pack/sign_medicine.png")
const FOOD_TEXTURE: Texture2D = preload("res://assets/DeliverySignboard_Pack/sign_food.png")
const SUPPLIES_TEXTURE: Texture2D = preload("res://assets/DeliverySignboard_Pack/sign_supplies.png")

@onready var sign_sprite: Sprite2D = $SignSprite
@onready var cargo_label: Label = $CargoLabel


func _ready() -> void:
	match cargo_type:
		"Medicine":
			sign_sprite.texture = MEDICINE_TEXTURE
		"Food":
			sign_sprite.texture = FOOD_TEXTURE
		"Supplies":
			sign_sprite.texture = SUPPLIES_TEXTURE
		_:
			sign_sprite.texture = MEDICINE_TEXTURE

	sign_sprite.scale = Vector2.ONE * sign_scale

	cargo_label.text = cargo_type.to_upper()
	cargo_label.add_theme_font_size_override("font_size", 6)
	cargo_label.add_theme_color_override("font_color", Color("#352116"))
	cargo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cargo_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cargo_label.z_index = 1
