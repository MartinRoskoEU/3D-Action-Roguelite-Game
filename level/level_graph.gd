class_name LevelGraph
extends RefCounted
## Room IDs index slots in a connected lattice. Edges are unordered room pairs.

var slots: Array[Vector2i] = []
var edges: Array[Vector2i] = []
var start_room: int
var lock_room: int


static func generate(count: int, extra_connections: int, rng: RandomNumberGenerator) -> LevelGraph:
	var graph := LevelGraph.new()
	var columns := ceili(sqrt(float(count)))
	var candidates: Array[Vector2i] = []
	var components := PackedInt32Array()
	for id in range(count):
		@warning_ignore("integer_division")
		graph.slots.append(Vector2i(id % columns, id / columns))
		components.append(id)
		if id % columns + 1 < columns and id + 1 < count:
			candidates.append(Vector2i(id, id + 1))
		if id + columns < count:
			candidates.append(Vector2i(id, id + columns))

	var unused: Array[Vector2i] = []
	# Randomized Kruskal produces a spanning tree before optional cycles are added.
	while not candidates.is_empty():
		var index := rng.randi_range(0, candidates.size() - 1)
		var edge := candidates[index]
		candidates[index] = candidates.back()
		candidates.pop_back()
		var component_a := components[edge.x]
		var component_b := components[edge.y]
		if component_a == component_b:
			unused.append(edge)
			continue
		graph.edges.append(edge)
		for id in range(count):
			if components[id] == component_b:
				components[id] = component_a

	for index in range(mini(extra_connections, unused.size())):
		graph.edges.append(unused[index])
	graph.start_room = rng.randi_range(0, count - 1)
	graph.lock_room = graph._farthest_room()
	return graph


func _farthest_room() -> int:
	var distances := PackedInt32Array()
	distances.resize(slots.size())
	distances.fill(-1)
	distances[start_room] = 0
	var pending: Array[int] = [start_room]
	var farthest := start_room
	var cursor := 0
	while cursor < pending.size():
		var room := pending[cursor]
		cursor += 1
		farthest = room
		for edge in edges:
			var neighbor := -1
			if edge.x == room:
				neighbor = edge.y
			elif edge.y == room:
				neighbor = edge.x
			if neighbor >= 0 and distances[neighbor] == -1:
				distances[neighbor] = distances[room] + 1
				pending.append(neighbor)
	return farthest
