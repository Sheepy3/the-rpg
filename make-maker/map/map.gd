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
	if load_map("res://Databases/Test_map.db"):
		$CanvasLayer/PanelContainer/VBoxContainer/Map_Selected.text = "Map: " + map_path.get_file().get_basename()
	else:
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
	if editor_gui.current_tool != "Erase":
		return
	var layer: String = editor_gui.LAYERS[editor_gui.layer_index]
	if layer == "Floor" and collider != floor_grid:
		return
	if layer == "Walls" and collider != wall_grid_x and collider != wall_grid_z:
		return
	var grid := collider as GridMap
	var cell := grid.local_to_map(grid.to_local(hit_position - hit_normal * 0.001))
	grid.set_cell_item(cell, GridMap.INVALID_CELL_ITEM)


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


func _get_selected_node(hit_position: Vector3, collider: Node3D) -> void:
	match collider:
		floor_grid,Base_Grid:
			var cell := floor_grid.local_to_map(floor_grid.to_local(hit_position))
			tile_selection.global_position = floor_grid.to_global(floor_grid.map_to_local(cell))
			floor_outline.show()
			wall_outline.hide()
		wall_grid_x, wall_grid_z:
			var grid := collider as GridMap
			var cell := grid.local_to_map(grid.to_local(hit_position))
			if grid.get_cell_item(cell) == GridMap.INVALID_CELL_ITEM:
				return
			tile_selection.global_transform = grid.global_transform * Transform3D(
				grid.get_cell_item_basis(cell),
				grid.map_to_local(cell)
			)
			tile_selection.global_position += InputHandler.camera.global_basis.z * 0.01
			floor_outline.hide()
			wall_outline.show()
