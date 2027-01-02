extends Node3D

@onready var floor_grid: GridMap = $Floor
@onready var wall_grid_x: GridMap = $Wall_X
@onready var wall_grid_z: GridMap = $Wall_Z
@onready var Base_Grid: GridMap = $Base_Grid
@onready var tile_selection: Node3D = $Tile_Selection
@onready var floor_outline: MeshInstance3D = $Tile_Selection/MeshInstance3D
@onready var wall_outline: MeshInstance3D = $Tile_Selection/MeshInstance3D2
@onready var editor_gui: CanvasLayer = $CanvasLayer
var map_path: String = ""


func _ready() -> void:
	InputHandler.camera = $Camera3D
	InputHandler.mouse_moved.connect(_get_selected_node)
	InputHandler.map_clicked.connect(_on_map_clicked)
	var default_tileset := ProjectSettings.globalize_path("res://").path_join("../game/map/tiles.meshlib").simplify_path()
	load_tileset(default_tileset)
	editor_gui.refresh_selection()
	$CanvasLayer/PanelContainer/VBoxContainer/Map_Selected.text = "Map: New Map"

	for i in range(-100,101):
		for j in range(-100,101):
			Base_Grid.set_cell_item(Vector3i(i,0,j),0,0)


func clear_map() -> void:
	floor_grid.clear()
	wall_grid_x.clear()
	wall_grid_z.clear()
	map_path = ""


func load_tileset(path: String) -> bool:
	if not FileAccess.file_exists(path) or not DirAccess.dir_exists_absolute(path.get_base_dir().path_join("tiles")):
		return false

	# Supply the selected project's textures while Godot loads the library.
	var textures: Dictionary = {}
	for dependency: String in ResourceLoader.get_dependencies(path):
		var resource_path := dependency.get_slice("::", dependency.get_slice_count("::") - 1)
		var marker := resource_path.find("/tiles/")
		if marker < 0:
			return false
		var image_path := path.get_base_dir().path_join("tiles").path_join(resource_path.substr(marker + 7))
		var image := Image.new()
		if image.load(image_path) != OK:
			return false
		if image.generate_mipmaps() != OK:
			return false
		textures[resource_path] = ImageTexture.create_from_image(image)

	var previous: Dictionary = {}
	for resource_path: String in textures:
		if ResourceLoader.has_cached(resource_path):
			previous[resource_path] = ResourceLoader.get_cached_ref(resource_path)
		textures[resource_path].take_over_path(resource_path)

	var library := ResourceLoader.load(path, "MeshLibrary", ResourceLoader.CACHE_MODE_IGNORE) as MeshLibrary
	for resource_path: String in textures:
		if previous.has(resource_path):
			previous[resource_path].take_over_path(resource_path)
		else:
			textures[resource_path].resource_path = ""
	if library == null:
		return false
	for grid: GridMap in [floor_grid, wall_grid_x, wall_grid_z]:
		grid.mesh_library = library
	return true


func _on_map_clicked(hit_position: Vector3, hit_normal: Vector3, collider: Node3D) -> void:
	var layer: String = editor_gui.LAYERS[editor_gui.layer_index]
	if editor_gui.current_tool == "Draw":
		var item_id: int = editor_gui.selected_tiles.get(layer, -1)
		if item_id < 0:
			return
		var is_floor_hit := collider == floor_grid or collider == Base_Grid
		if not is_floor_hit and collider != wall_grid_x and collider != wall_grid_z:
			return
		var rotation: int = editor_gui.rotations[layer]
		if layer == "Floor":
			if not is_floor_hit:
				return
			var cell := _floor_hit_cell(hit_position)
			var orientations := [0, 16, 10, 22]
			floor_grid.set_cell_item(cell, item_id, orientations[rotation])
		else:
			var grid := wall_grid_x if rotation == 0 else wall_grid_z
			var position := hit_position + Vector3.UP * 0.001
			if not is_floor_hit:
				var hit_grid := collider as GridMap
				var hit_cell := _wall_hit_cell(hit_grid, hit_position, hit_normal)
				position = hit_grid.to_global(hit_grid.map_to_local(hit_cell))
			var cell := grid.local_to_map(grid.to_local(position))
			grid.set_cell_item(cell, item_id, 16 if rotation == 0 else 0)
		return
	if editor_gui.current_tool != "Erase":
		return
	if layer == "Floor" and (collider == floor_grid or collider == Base_Grid):
		var cell := _floor_hit_cell(hit_position)
		if floor_grid.get_cell_item(cell) != GridMap.INVALID_CELL_ITEM:
			floor_grid.set_cell_item(cell, GridMap.INVALID_CELL_ITEM)
	elif layer == "Walls" and (collider == wall_grid_x or collider == wall_grid_z):
		var grid := collider as GridMap
		var cell := _wall_hit_cell(grid, hit_position, hit_normal)
		grid.set_cell_item(cell, GridMap.INVALID_CELL_ITEM)


func _floor_hit_cell(hit_position: Vector3) -> Vector3i:
	return floor_grid.local_to_map(floor_grid.to_local(hit_position + Vector3.UP * 0.001))


func _wall_hit_cell(grid: GridMap, hit_position: Vector3, hit_normal: Vector3) -> Vector3i:
	# The collision face can sit just outside the cell that owns the wall.
	return grid.local_to_map(grid.to_local(hit_position - hit_normal * 0.001))


func save_map(path: String) -> bool:
	var floors: Array = []
	var walls: Array = []
	for cell: Vector3i in floor_grid.get_used_cells():
		floors.append([cell.x, cell.y, cell.z, floor_grid.get_cell_item(cell), floor_grid.get_cell_item_orientation(cell)])
	for axis in 2:
		var grid := wall_grid_x if axis == 0 else wall_grid_z
		for cell: Vector3i in grid.get_used_cells():
			walls.append([cell.x, cell.y, cell.z, axis, grid.get_cell_item(cell), grid.get_cell_item_orientation(cell)])
	if not SqController.Save_map_data(path, map_path, floors, walls):
		return false
	map_path = path
	return true


func load_map(path: String) -> bool:
	var data: Dictionary = SqController.Load_map_data(path)
	if data.is_empty():
		return false
	clear_map()
	for row: Dictionary in data["floors"]:
		floor_grid.set_cell_item(Vector3i(row["x"], row["y"], row["z"]), int(row["tile_ID"]), row["orientation"])
	for row: Dictionary in data["walls"]:
		var grid := wall_grid_z if int(row["axis"]) == 1 else wall_grid_x
		grid.set_cell_item(Vector3i(row["x"], row["y"], row["z"]), int(row["tile_ID"]), row["orientation"])
	map_path = path
	return true


func _get_selected_node(hit_position: Vector3, hit_normal: Vector3, collider: Node3D) -> void:
	floor_outline.hide()
	wall_outline.hide()
	var layer: String = editor_gui.LAYERS[editor_gui.layer_index]
	var erasing: bool = editor_gui.current_tool == "Erase"
	match collider:
		floor_grid, Base_Grid:
			var cell := _floor_hit_cell(hit_position)
			if erasing and (layer != "Floor" or floor_grid.get_cell_item(cell) == GridMap.INVALID_CELL_ITEM):
				return
			if not erasing and layer == "Walls":
				var rotation: int = editor_gui.rotations["Walls"]
				var grid := wall_grid_x if rotation == 0 else wall_grid_z
				var wall_cell := grid.local_to_map(grid.to_local(hit_position + Vector3.UP * 0.001))
				tile_selection.global_transform = grid.global_transform * Transform3D(
					grid.get_basis_with_orthogonal_index(16 if rotation == 0 else 0),
					grid.map_to_local(wall_cell)
				)
				wall_outline.show()
			else:
				tile_selection.global_transform = Transform3D(Basis.IDENTITY, floor_grid.to_global(floor_grid.map_to_local(cell)))
				floor_outline.show()
		wall_grid_x, wall_grid_z:
			if erasing and layer != "Walls":
				return
			var grid := collider as GridMap
			var cell := _wall_hit_cell(grid, hit_position, hit_normal)
			if grid.get_cell_item(cell) == GridMap.INVALID_CELL_ITEM:
				return
			tile_selection.global_transform = grid.global_transform * Transform3D(
				grid.get_cell_item_basis(cell),
				grid.map_to_local(cell)
			)
			tile_selection.global_position += InputHandler.camera.global_basis.z * 0.01
			wall_outline.show()
