extends Node3D

@onready var floor_grid: GridMap = $Floor
@onready var wall_grid_x: GridMap = $Wall_X
@onready var wall_grid_z: GridMap = $Wall_Z
@onready var tile_selection: Node3D = $Tile_Selection
@onready var floor_outline: MeshInstance3D = $Tile_Selection/MeshInstance3D
@onready var wall_outline: MeshInstance3D = $Tile_Selection/MeshInstance3D2


func _ready() -> void:
	EntityManager.Entity_spawned.connect(Add_spawned_entity)
	EventManager.Event_Listener_Bus.connect(_Parse_event)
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


func Add_spawned_entity(Entity:Abstract_Entity) -> void:
	var The_entity:Node = Entity.visual.instantiate()
	add_child(The_entity)
	_Move_Entity(The_entity,Entity.position)
	EntityManager.Entity_Visual[Entity.id] = The_entity
	Sync_spawned_entites.rpc(NetworkingController.Pack_Resource_data(Entity))

func _Move_Entity(Entity:Node3D, Position:Vector3i) -> void:
	Entity.global_position = floor_grid.to_global(floor_grid.map_to_local(Position))

func _Parse_event(event_type:String, data:Dictionary) -> void:
	if event_type == "Entity_moved":
		var id:String = data["entity_id"]
		var entity_visual:Node3D = EntityManager.Entity_Visual[id]
		_Move_Entity(entity_visual,data["position"])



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

@rpc("authority","call_remote")
func Sync_spawned_entites(Passed_server_data:Dictionary) -> void:
	var ent_resource:Resource = Living_Entity.new()
	for keys:String in Passed_server_data.keys():
		if keys in ent_resource:
			if Passed_server_data[keys] == null:
				pass
			elif keys == "visual":
				ent_resource[keys] = load(Passed_server_data[keys])
			else:
				ent_resource[keys] = Passed_server_data[keys]
	var entity:Node3D =  ent_resource.visual.instantiate()
	add_child(entity)
	entity.global_position = floor_grid.to_global(floor_grid.map_to_local(ent_resource.position))
