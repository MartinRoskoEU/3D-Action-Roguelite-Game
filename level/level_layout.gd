class_name LevelLayout
extends RefCounted
## All rectangles use integer X/Z coordinates and exclusive upper bounds.

# Room edges have space for a wall ring and a gap in the absence of an edge.
const ROOM_SLOT_GAP := 3

var rooms: Array[Rect2i] = []
## Corridor index matches the corresponding graph edge index.
var corridors: Array[Rect2i] = []
var bounds: Rect2i


static func generate(
	graph: LevelGraph, settings: LevelSettings, rng: RandomNumberGenerator
) -> LevelLayout:
	var layout := LevelLayout.new()
	var pitch := Vector2i(settings.room_max_width, settings.room_max_depth)
	pitch += Vector2i.ONE * ROOM_SLOT_GAP
	var centers: Array[Vector2i] = []
	for slot in graph.slots:
		var center := slot * pitch
		var dimensions := Vector2i(
			rng.randi_range(settings.room_min_width, settings.room_max_width),
			rng.randi_range(settings.room_min_depth, settings.room_max_depth)
		)
		@warning_ignore("integer_division")
		var room := Rect2i(center - dimensions / 2, dimensions)
		layout.bounds = room if layout.rooms.is_empty() else layout.bounds.merge(room)
		layout.rooms.append(room)
		centers.append(center)

	var width := settings.corridor_width
	@warning_ignore("integer_division")
	var half_width := width / 2
	for edge in graph.edges:
		var a := centers[edge.x]
		var b := centers[edge.y]
		var low := a.min(b)
		var span := (b - a).abs() + Vector2i.ONE
		if a.x == b.x:
			low.x -= half_width
			span.x = width
		else:
			low.y -= half_width
			span.y = width
		layout.corridors.append(Rect2i(low, span))

	layout.bounds = layout.bounds.grow(1)
	return layout
