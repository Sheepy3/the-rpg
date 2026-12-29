extends Node3D

@onready var floor_grid: GridMap = $Floor
@onready var wall_grid: GridMap = $Wall


func _ready() -> void:
	var floor_data:Array[MapTile] = SqController.Query_Floor_Data()
	for tile in floor_data:
		floor_grid.set_cell_item(tile.cell, tile.item_id, tile.orientation)
	var wall_data:Array[MapTile] = SqController.Query_Wall_Data()
	for tile in wall_data:
		wall_grid.set_cell_item(tile.cell, tile.item_id, tile.orientation)
