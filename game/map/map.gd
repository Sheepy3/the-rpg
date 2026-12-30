extends Node3D

@onready var floor_grid: GridMap = $Floor
@onready var wall_grid: GridMap = $Wall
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
		wall_grid.set_cell_item(tile.cell, tile.item_id, tile.orientation)

func Add_spawned_entity(Entity:Resource) -> void:
	var The_entity:Node = Entity.visual.instantiate()
	add_child(The_entity)
	The_entity.global_position = floor_grid.to_global(floor_grid.map_to_local(Entity.position))

func _get_selected_node(hit_position: Vector3, collider: Node3D, hit_normal:Vector3) -> void:
	if collider != floor_grid and collider != wall_grid:
		return
		
	var grid := collider as GridMap
	var cell := grid.local_to_map(grid.to_local(hit_position))
	if grid.get_cell_item(cell) == GridMap.INVALID_CELL_ITEM:
		return
		
	var placement:Transform3D = grid.global_transform * Transform3D(Basis.IDENTITY, grid.map_to_local(cell))
	if grid == wall_grid:
		var normal := hit_normal.normalized()
		var right := Vector3.UP.cross(normal).normalized()
		placement.basis = Basis(right, Vector3.UP, normal).scaled(Vector3.ONE * grid.cell_scale)
		var distance := (hit_position - placement.origin).dot(normal)
		placement.origin += normal * (distance + 0.01)
		
	tile_selection.global_transform = placement
	floor_outline.visible = grid == floor_grid
	wall_outline.visible = grid == wall_grid
	print(cell, " | ", grid.get_cell_item(cell))
	
