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
	Sync_spawned_entites.rpc(NetworkingController.Pack_Resource_data(Entity))

func _get_selected_node(hit_position: Vector3, collider: Node3D, body_rid: RID, shape_index: int) -> void:
	if collider == floor_grid:
		var cell := floor_grid.local_to_map(floor_grid.to_local(hit_position))
		var cell_basis := floor_grid.get_cell_item_basis(cell).scaled(Vector3.ONE * floor_grid.cell_scale)
		var cell_transform := Transform3D(cell_basis, floor_grid.map_to_local(cell))
		tile_selection.global_transform = floor_grid.global_transform * cell_transform
		floor_outline.show()
		wall_outline.hide()
	elif collider == wall_grid:
		var body_transform: Transform3D = PhysicsServer3D.body_get_state(body_rid, PhysicsServer3D.BODY_STATE_TRANSFORM)
		var wall_transform := body_transform * PhysicsServer3D.body_get_shape_transform(body_rid, shape_index)
		var hit_side := signf((wall_transform.affine_inverse() * hit_position).z)
		wall_transform.origin += wall_transform.basis.z.normalized() * hit_side * 0.01
		tile_selection.global_transform = wall_transform
		floor_outline.hide()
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
