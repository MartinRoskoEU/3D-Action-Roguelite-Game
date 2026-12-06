class_name GuardianEquipment
extends Node

@export var skeleton: Skeleton3D
@export var default_accessories: Dictionary[StringName, PackedScene]

var _sockets: Dictionary[StringName, Node3D] = {}
var _accessories: Dictionary[StringName, Node3D] = {}


func _ready() -> void:
	for attachment in skeleton.get_children():
		if attachment is BoneAttachment3D:
			for child in attachment.get_children():
				if child is Node3D:
					_sockets[child.name] = child
	for socket_name in default_accessories:
		var error := set_accessory(socket_name, default_accessories[socket_name])
		if error != OK:
			push_error("Guardian accessory at %s: %s" % [socket_name, error_string(error)])


## Replace a socket's rigid accessory, or pass null to clear it.
## The scene root must be a Node3D authored in the target socket's local space.
func set_accessory(socket_name: StringName, scene: PackedScene) -> Error:
	var socket: Node3D = _sockets.get(socket_name)
	if socket == null:
		return ERR_DOES_NOT_EXIST

	var accessory: Node3D
	if scene != null:
		if not scene.can_instantiate():
			return ERR_INVALID_DATA
		var instance := scene.instantiate()
		accessory = instance as Node3D
		if accessory == null:
			instance.free()
			return ERR_INVALID_DATA

	var previous: Node3D = _accessories.get(socket_name)
	if is_instance_valid(previous):
		socket.remove_child(previous)
		previous.queue_free()
	_accessories.erase(socket_name)
	if accessory != null:
		socket.add_child(accessory)
		_accessories[socket_name] = accessory
	return OK
