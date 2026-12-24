extends Control

@export var large_map: bool = false

var destination_positions: Dictionary = {
	"longhouse_1": Vector2(0.28, 0.72),
	"longhouse_2": Vector2(0.56, 0.46),
	"longhouse_3": Vector2(0.82, 0.22),
}
const DESTINATION_IDS: Array[String] = ["longhouse_1", "longhouse_2", "longhouse_3"]

var boat_position: Vector2 = Vector2(0.12, 0.82)
var active_destination_id: String = "longhouse_1"
var delivered_ids: Array[String] = []
var route_points_normalized := PackedVector2Array([
	Vector2(0.03, 0.78), Vector2(0.20, 0.80), Vector2(0.32, 0.61),
	Vector2(0.43, 0.53), Vector2(0.57, 0.46), Vector2(0.69, 0.34),
	Vector2(0.82, 0.22), Vector2(0.97, 0.17),
])


func set_boat_position(normalized_position: Vector2) -> void:
	boat_position = Vector2(clampf(normalized_position.x, 0.0, 1.0), clampf(normalized_position.y, 0.0, 1.0))
	queue_redraw()


func set_mission_markers(active_id: String, completed_ids: Array[String]) -> void:
	active_destination_id = active_id
	delivered_ids = completed_ids.duplicate()
	queue_redraw()


func set_destination_positions(positions: Dictionary) -> void:
	if positions.is_empty():
		return
	destination_positions = positions.duplicate(true)
	queue_redraw()


func set_route_points(points: PackedVector2Array) -> void:
	if points.size() >= 2:
		route_points_normalized = points.duplicate()
		queue_redraw()


func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO, size)
	draw_rect(bounds, Color("355332"))

	# Simple draft route graphic. Replace its path/coordinates with the shared
	# GameWorld map data when the world scene is ready for integration.
	var route_points := PackedVector2Array()
	for point in route_points_normalized:
		route_points.append(Vector2(point.x * size.x, point.y * size.y))
	var bank_width: float = 18.0 if large_map else 12.0
	var water_width: float = 11.0 if large_map else 7.0
	var destination_radius: float = 9.0 if large_map else 6.0
	draw_polyline(route_points, Color("d9ba76"), bank_width, true)
	draw_polyline(route_points, Color("2588b5"), water_width, true)

	var destination_number: int = 1
	for destination_id in destination_positions:
		var marker_position: Vector2 = destination_positions[destination_id]
		var marker_color := Color("e0c35b")
		if delivered_ids.has(destination_id):
			marker_color = Color("72d267")
		elif destination_id == active_destination_id:
			marker_color = Color("f05649")
		var marker_point := Vector2(marker_position.x * size.x, marker_position.y * size.y)
		draw_circle(marker_point, destination_radius, Color("1a1422"))
		draw_circle(marker_point, destination_radius - 1.5, marker_color)
		var marker_text := str(destination_number)
		if large_map:
			marker_text = "Longhouse " + marker_text
		var text_size: int = 11 if large_map else 8
		var text_width: float = 75.0 if large_map else 10.0
		var text_offset := Vector2(11.0, 4.0) if large_map else Vector2(-5.0, 3.0)
		var text_color := Color("fff0cf") if large_map else Color("1a1422")
		draw_string(ThemeDB.fallback_font, marker_point + text_offset, marker_text, HORIZONTAL_ALIGNMENT_LEFT, text_width, text_size, text_color)
		destination_number += 1

	var boat_point := Vector2(boat_position.x * size.x, boat_position.y * size.y)
	var boat_radius: float = 6.0 if large_map else 4.0
	var boat_inner_radius: float = 4.0 if large_map else 2.5
	draw_circle(boat_point, boat_radius, Color("17243a"))
	draw_circle(boat_point, boat_inner_radius, Color("74dcff"))
	if large_map:
		draw_string(ThemeDB.fallback_font, boat_point + Vector2(9.0, 4.0), "Boat", HORIZONTAL_ALIGNMENT_LEFT, 40.0, 11, Color("74dcff"))
