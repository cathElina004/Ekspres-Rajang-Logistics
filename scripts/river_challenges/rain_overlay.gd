extends Control
## Screen-space rain stays visible as the camera moves.

var drops: Array[Vector2] = []

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8124
	for index in range(65):
		drops.append(Vector2(rng.randf(), rng.randf()))

func _process(delta: float) -> void:
	for index in range(drops.size()):
		drops[index] = Vector2(fposmod(drops[index].x - delta * 0.36, 1.0), fposmod(drops[index].y + delta * 1.3, 1.0))
	queue_redraw()

func _draw() -> void:
	for drop in drops:
		var point := drop * size
		draw_line(point, point + Vector2(-8, 16), Color(0.72, 0.85, 1.0, 0.28), 1.0)