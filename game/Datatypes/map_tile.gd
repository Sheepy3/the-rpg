class_name MapTile
extends RefCounted

var cell: Vector3i
var axis:int = 0
var item_id: int
var orientation: int


func _init(
	param_cell: Vector3i,
	param_axis: int,
	param_item_id: int,
	param_orientation: int
) -> void:
	cell = param_cell
	axis = param_axis
	item_id = param_item_id
	orientation = param_orientation
