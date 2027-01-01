extends CanvasLayer

signal command_requested(action: StringName)

const LAYERS: Array[String] = ["Walls", "Floor"]
var current_tool: String = "Draw"
var layer_index: int = 0

const BUTTON_ACTIONS: Dictionary[NodePath, StringName] = {
	^"Load_Tileset": &"Load_Tileset",
	^"Save_Map": &"Save_Map",
	^"Load_Map": &"Load_Map",
	^"New_Map": &"New_Map",
	^"Cycle_Tile": &"Cycle_Tile",
	^"Rotate_Tile": &"Rotate_Tile_Forward",
	^"Draw": &"Draw",
	^"Erase": &"Erase",
	^"Switch Layer": &"Switch Layer",
}

@onready var buttons: VBoxContainer = $PanelContainer/VBoxContainer
@onready var debug_log: PanelContainer = $Debug_Log
@onready var log_container: VBoxContainer = %Log_Container
@onready var file_dialog: FileDialog = $PanelContainer/FileDialog
@onready var map_label: Label = $PanelContainer/VBoxContainer/Map_Selected
@onready var tool_label: Label = $PanelContainer/VBoxContainer/Tool_Selected
@onready var mode_label: Label = $PanelContainer/VBoxContainer/Mode_Selected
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
		if event.is_action_pressed(action, false, true):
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
	var new_log:Label = Label.new()
	new_log.text = "%s requested" % String(action).replace("_", " ")
	%Log_Container.add_child(new_log)
	command_requested.emit(action)


func _file_selected(path: String) -> void:
	if dialog_action == &"Load_Map":
		_load_map(path)
	elif dialog_action == &"Load_Tileset":
		var new_log := Label.new()
		if map.load_tileset(path):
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
