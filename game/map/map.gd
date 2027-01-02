extends Node3D

@onready var floor_grid: GridMap = $Floor
@onready var wall_grid_x: GridMap = $Wall_X
@onready var wall_grid_z: GridMap = $Wall_Z
@onready var tile_selection: Node3D = $Tile_Selection
@onready var floor_outline: MeshInstance3D = $Tile_Selection/MeshInstance3D
@onready var wall_outline: MeshInstance3D = $Tile_Selection/MeshInstance3D2


func _ready() -> void:
	EntityManager.entity_spawned.connect(add_spawned_entity_visual)
	EventManager.event_listener_bus.connect(_parse_event)
	InputHandler.camera = $Camera3D
	InputHandler.mouse_moved.connect(_get_selected_node)
	var floor_data:Array[MapTile] = SqController.query_floor_data()
	for tile in floor_data:
		floor_grid.set_cell_item(tile.cell, tile.item_id, tile.orientation)
	var wall_data:Array[MapTile] = SqController.query_wall_data()
	for tile in wall_data:
		if tile.axis == 1:
			wall_grid_z.set_cell_item(tile.cell, tile.item_id, tile.orientation)
		else:
			wall_grid_x.set_cell_item(tile.cell, tile.item_id, tile.orientation)


func add_spawned_entity_visual(entity:AbstractEntity) -> void:
	var entity_node:Node = entity.visual.instantiate()
	add_child(entity_node)
	_move_entity(entity_node,entity.position)
	EntityManager.entity_visuals[entity.id] = entity_node
	sync_spawned_entity.rpc(NetworkingController.pack_resource_data(entity))

func _move_entity(entity:Node3D, position:Vector3i) -> void:
	entity.global_position = floor_grid.to_global(floor_grid.map_to_local(position))

func _parse_event(event_type:String, data:Dictionary) -> void:
	if event_type == "Entity_moved":
		var id:String = data["entity_id"]
		var entity_visual:Node3D = EntityManager.entity_visuals[id]
		_move_entity(entity_visual,data["position"])



func _get_selected_node(hit_position: Vector3, hit_normal: Vector3, collider: Node3D) -> void:
	floor_outline.hide()
	wall_outline.hide()
	match collider:
		floor_grid:
			var cell := floor_grid.local_to_map(floor_grid.to_local(hit_position))
			tile_selection.global_transform = Transform3D(
				Basis.IDENTITY,
				floor_grid.to_global(floor_grid.map_to_local(cell))
			)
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

@rpc("authority","call_remote")
func sync_spawned_entity(passed_server_data:Dictionary) -> void:
	var ent_resource:Resource = LivingEntity.new()
	for keys:String in passed_server_data.keys():
		if keys in ent_resource:
			if passed_server_data[keys] == null:
				pass
			elif keys == "visual":
				ent_resource[keys] = load(passed_server_data[keys])
			else:
				ent_resource[keys] = passed_server_data[keys]
	var entity:Node3D =  ent_resource.visual.instantiate()
	add_child(entity)
	entity.global_position = floor_grid.to_global(floor_grid.map_to_local(ent_resource.position))
