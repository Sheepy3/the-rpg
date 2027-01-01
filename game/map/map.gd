extends Node3D

@onready var floor_grid: GridMap = $Floor
@onready var wall_grid_x: GridMap = $Wall_X
@onready var wall_grid_z: GridMap = $Wall_Z
@onready var tile_selection: Node3D = $Tile_Selection
@onready var floor_outline: MeshInstance3D = $Tile_Selection/MeshInstance3D
@onready var wall_outline: MeshInstance3D = $Tile_Selection/MeshInstance3D2


func _ready() -> void:
	EntityManager.Entity_spawned.connect(Add_spawned_entity)
	InputHandler.camera = $Camera3D
	InputHandler.mouse_moved.connect(_get_selected_node)
	var floor_data:Array[MapTile] = SqController.Query_Floor_Data()
	for tile in floor_data:
		floor_grid.set_cell_item(tile.cell, tile.item_id, tile.orientation)
	var wall_data:Array[MapTile] = SqController.Query_Wall_Data()
	for tile in wall_data:
		if tile.axis == 1:
			wall_grid_z.set_cell_item(tile.cell, tile.item_id, tile.orientation)
		else:
			wall_grid_x.set_cell_item(tile.cell, tile.item_id, tile.orientation)


func Add_spawned_entity(Entity:Resource) -> void:
	var The_entity:Node = Entity.visual.instantiate()
	add_child(The_entity)
	The_entity.global_position = floor_grid.to_global(floor_grid.map_to_local(Entity.position))

func _get_selected_node(hit_position: Vector3, hit_normal: Vector3, collider: Node3D) -> void:
	floor_outline.hide()
	wall_outline.hide()
	match collider:
		floor_grid:
			var cell := floor_grid.local_to_map(floor_grid.to_local(hit_position))
			tile_selection.global_transform = Transform3D(Basis.IDENTITY, floor_grid.to_global(floor_grid.map_to_local(cell)))
			floor_outline.show()
		wall_grid_x, wall_grid_z:
			var grid := collider as GridMap
			# The collision face can sit just outside the cell that owns the wall.
			var cell := grid.local_to_map(grid.to_local(hit_position - hit_normal * 0.001))
			if grid.get_cell_item(cell) == GridMap.INVALID_CELL_ITEM:
				return
			tile_selection.global_transform = grid.global_transform * Transform3D(
				grid.get_cell_item_basis(cell),
				grid.map_to_local(cell)
			)
			tile_selection.global_position += InputHandler.camera.global_basis.z * 0.01
			wall_outline.show()
