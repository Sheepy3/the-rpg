extends CanvasLayer

signal command_requested(action: StringName)

const LAYERS: Array[String] = ["Walls", "Floor"]
var current_tool: String = "Draw"
var layer_index: int = 0
var selected_tiles: Dictionary = {}
var rotations: Dictionary = {"Walls": 0, "Floor": 0}

const BUTTON_ACTIONS: Dictionary[NodePath, StringName] = {
	^"Load/Load_Tileset": &"Load_Tileset",
	^"Save/Save_Map": &"Save_Map",
	^"Save/Save_As": &"Save_As",
	^"Load/Load_Map": &"Load_Map",
	^"Tools/New_Map": &"New_Map",
	^"Controls/Cycle_Tile": &"Cycle_Tile",
	^"Controls/Rotate_Tile": &"Rotate_Tile_Forward",
	^"Tools/Draw": &"Draw",
	^"Tools/Erase": &"Erase",
	^"Controls/Switch Layer": &"Switch Layer",
}

@onready var buttons: VBoxContainer = $PanelContainer/VBoxContainer
@onready var debug_log: PanelContainer = $Debug_Log
@onready var log_container: VBoxContainer = %Log_Container
@onready var file_dialog: FileDialog = $PanelContainer/FileDialog
@onready var map_label: Label = $PanelContainer/VBoxContainer/Map_Selected
@onready var tool_label: Label = $PanelContainer/VBoxContainer/Tool_Selected
@onready var mode_label: Label = $PanelContainer/VBoxContainer/Mode_Selected
@onready var tile_label: Label = $PanelContainer/VBoxContainer/Tile_Selected
@onready var rotation_label: Label = $PanelContainer/VBoxContainer/Rotation_Selected
@onready var map: Node3D = get_parent()
var dialog_action: StringName


func _ready() -> void:
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.file_selected.connect(_file_selected)
	log_container.minimum_size_changed.connect(_resize_debug_log)
	get_viewport().size_changed.connect(_resize_debug_log)
	_resize_debug_log()
	for button_path: NodePath in BUTTON_ACTIONS:
		var button: Button = buttons.get_node(button_path)
		button.pressed.connect(_request_command.bind(BUTTON_ACTIONS[button_path]))


func _resize_debug_log() -> void:
	var panel_padding := debug_log.get_theme_stylebox("panel").get_minimum_size().y
	var max_height := minf(1000.0, get_viewport().get_visible_rect().size.y)
	debug_log.custom_minimum_size.y = minf(log_container.get_combined_minimum_size().y + panel_padding, max_height)
	debug_log.size.y = debug_log.custom_minimum_size.y


func _unhandled_key_input(event: InputEvent) -> void:
	for action: StringName in BUTTON_ACTIONS.values():
		if InputMap.has_action(action) and event.is_action_pressed(action, false, true):
			get_viewport().set_input_as_handled()
			_request_command(action)
			return

	if event.is_action_pressed(&"Rotate_Tile_Backward", false, true):
		get_viewport().set_input_as_handled()
		_request_command(&"Rotate_Tile_Backward")


func _request_command(action: StringName) -> void:
	match action:
		&"Load_Tileset":
			dialog_action = action
			file_dialog.filters = PackedStringArray(["*.meshlib ; Mesh libraries"])
			file_dialog.popup_centered_ratio(0.7)
		&"Load_Map":
			dialog_action = action
			file_dialog.filters = PackedStringArray(["*.db, *.sqlite, *.sqlite3 ; SQLite databases"])
			file_dialog.popup_centered_ratio(0.7)
		&"New_Map":
			map.clear_map()
			map_label.text = "Map: New Map"
		&"Erase", &"Draw":
			current_tool = String(action)
			tool_label.text = "Tool: " + current_tool
		&"Switch Layer":
			layer_index = (layer_index + 1) % LAYERS.size()
			mode_label.text = "Mode: " + LAYERS[layer_index]
			refresh_selection()
		&"Cycle_Tile":
			var tiles := available_tiles()
			if not tiles.is_empty():
				var index := tiles.find(selected_tiles.get(LAYERS[layer_index], -1))
				selected_tiles[LAYERS[layer_index]] = tiles[(index + 1) % tiles.size()]
			refresh_selection()
		&"Rotate_Tile_Forward", &"Rotate_Tile_Backward":
			var layer := LAYERS[layer_index]
			var count := 2 if layer == "Walls" else 4
			var direction := 1 if action == &"Rotate_Tile_Forward" else -1
			rotations[layer] = posmod(rotations[layer] + direction, count)
			refresh_selection()
	var new_log:Label = Label.new()
	new_log.text = "%s requested" % String(action).replace("_", " ")
	%Log_Container.add_child(new_log)
	command_requested.emit(action)


func available_tiles() -> Array[int]:
	var result: Array[int] = []
	var library: MeshLibrary = map.floor_grid.mesh_library
	if library == null:
		return result
	var layer := LAYERS[layer_index].to_lower()
	for id: int in library.get_item_list():
		var category := library.get_item_category(id).to_lower()
		var mesh := library.get_item_mesh(id)
		if (category == layer or category.begins_with(layer + "/")) and mesh != null and mesh.get_surface_count() > 0:
			result.append(id)
	return result


func refresh_selection() -> void:
	var layer := LAYERS[layer_index]
	var tiles := available_tiles()
	if not tiles.has(selected_tiles.get(layer, -1)):
		selected_tiles[layer] = tiles[0] if not tiles.is_empty() else -1
	var id: int = selected_tiles[layer]
	if id < 0:
		tile_label.text = "Selected Tile: None"
	else:
		tile_label.text = "Selected Tile: ID%d %s" % [id, map.floor_grid.mesh_library.get_item_name(id)]
	if layer == "Walls":
		rotation_label.text = "Rotation: " + ("X+" if rotations[layer] == 0 else "Z+")
	else:
		rotation_label.text = "Rotation: %d°" % (rotations[layer] * 90)


func _file_selected(path: String) -> void:
	if dialog_action == &"Load_Map":
		_load_map(path)
	elif dialog_action == &"Load_Tileset":
		var new_log := Label.new()
		if map.load_tileset(path):
			selected_tiles.clear()
			refresh_selection()
			new_log.text = "Loaded tileset: " + path.get_file()
		else:
			new_log.text = "Could not load tileset: " + path.get_file()
		log_container.add_child(new_log)


func _load_map(path: String) -> void:
	if map.load_map(path):
		map_label.text = "Map: " + path.get_file().get_basename()
	else:
		var new_log := Label.new()
		new_log.text = "Could not load map: " + path.get_file()
		log_container.add_child(new_log)
