extends Control

signal start_requested

const MultiplayerClient = preload("res://Networking/multiplayer_client.gd")
const PLAYER_COLORS := {
	"Red": Vector3(223, 0, 81) / 255.0,
	"Yellow": Vector3(186, 165, 0) / 255.0,
	"Orange": Vector3(235, 136, 41) / 255.0,
	"Green": Vector3(46, 197, 0) / 255.0,
	"Blue": Vector3(88, 167, 255) / 255.0,
	"Purple": Vector3(207, 118, 255) / 255.0,
}
const PLAYER_COLOR_ORDER := ["Red", "Yellow", "Orange", "Green", "Blue", "Purple"]

@onready var client: MultiplayerClient = $Client
@onready var connection_timeout: Timer = $ConnectionTimeout
@onready var address: LineEdit = %Address
@onready var room: LineEdit = %Room
@onready var join_button: Button = %JoinButton
@onready var leave_button: Button = %LeaveButton
@onready var start_button: Button = %StartButton
@onready var color_select: OptionButton = %ColorSelect
@onready var player_list: VBoxContainer = %PlayerList
@onready var status: Label = %Status

var _room_code := ""
var _joining := false
var _players: Dictionary[int, int] = {}


func _ready() -> void:
	client.connected.connect(_on_client_connected)
	client.disconnected.connect(_on_client_disconnected)
	client.lobby_joined.connect(_lobby_joined)
	multiplayer.peer_connected.connect(_peer_connected)
	multiplayer.peer_disconnected.connect(_peer_disconnected)
	multiplayer.server_disconnected.connect(_on_host_left)
	color_select.add_item("Select color")
	color_select.set_item_disabled(0, true)
	for color_name: String in PLAYER_COLOR_ORDER:
		color_select.add_item(color_name)
	_render_players()


func _on_join_button_pressed() -> void:
	if _joining or not _room_code.is_empty():
		return
	_joining = true
	status.text = "Connecting to signaling server…"
	_render_players()
	var error: Error = client.start(address.text.strip_edges(), room.text.strip_edges(), true)
	if error != OK:
		_leave_lobby("Could not connect: %s" % error_string(error))
		return
	connection_timeout.start()


func _on_room_text_changed(value: String) -> void:
	if value.strip_edges().is_empty():
		join_button.text = "Create Lobby"
	else:
		join_button.text = "Join Lobby"


func _lobby_joined(code: String) -> void:
	if not _joining:
		return
	_room_code = code
	room.text = code
	_enter_lobby()


func _on_client_connected(_id: int, _use_mesh: bool) -> void:
	_enter_lobby()


func _enter_lobby() -> void:
	if not _joining or _room_code.is_empty() or multiplayer.multiplayer_peer != client.rtc_mp:
		return
	_joining = false
	if multiplayer.is_server():
		connection_timeout.stop()
		_players[1] = -1
		for id: int in multiplayer.get_peers():
			_players[id] = -1
		status.text = "Share the room code to invite a player."
		_sync_players()
	else:
		status.text = "Connecting to lobby owner…"
		if 1 in multiplayer.get_peers():
			connection_timeout.stop()
		_render_players()


func _peer_connected(id: int) -> void:
	if _room_code.is_empty() or _joining:
		return
	if multiplayer.is_server():
		_players[id] = -1
		_sync_players()
	elif id == 1:
		connection_timeout.stop()


func _peer_disconnected(id: int) -> void:
	if _room_code.is_empty():
		return
	if id == 1:
		_on_host_left()
	elif multiplayer.is_server() and _players.erase(id):
		_sync_players()


func _sync_players() -> void:
	if _players.size() > 1:
		status.text = "Players connected."
	else:
		status.text = "Share the room code to invite a player."
	_render_players()
	if not multiplayer.get_peers().is_empty():
		_receive_players.rpc(_players)


@rpc("authority", "call_remote", "reliable")
func _receive_players(players: Dictionary) -> void:
	_players.assign(players)
	status.text = "Connected to lobby."
	_render_players()


func _render_players() -> void:
	var in_lobby := not _room_code.is_empty()
	var idle := not _joining and not in_lobby
	var own_id := 0
	if in_lobby and not _joining:
		own_id = multiplayer.get_unique_id()
	var is_host := own_id == 1 and _players.has(1)
	address.editable = idle
	room.editable = idle
	join_button.disabled = not idle
	leave_button.disabled = idle
	start_button.disabled = not is_host or _players.size() < 1
	color_select.disabled = not _players.has(own_id)
	color_select.select(_players.get(own_id, -1) + 1)
	for row: Node in player_list.get_children():
		player_list.remove_child(row)
		row.queue_free()
	for id: int in _players:
		var row := Label.new()
		row.text = "Player %d" % id
		if id == 1:
			row.text += " (Host)"
		if id == own_id:
			row.text += " (You)"
		var index: int = _players[id]
		if index >= 0:
			var color_name: String = PLAYER_COLOR_ORDER[index]
			var color: Vector3 = PLAYER_COLORS[color_name]
			row.text += " [" + color_name + "]"
			row.add_theme_color_override("font_color", Color(color.x, color.y, color.z))
		player_list.add_child(row)


func _on_color_selected(item: int) -> void:
	if _players.is_empty():
		return
	if multiplayer.is_server():
		_apply_player_color(1, item - 1)
	else:
		_update_player_color.rpc_id(1, item - 1)


@rpc("any_peer", "call_remote", "reliable")
func _update_player_color(index: int) -> void:
	if multiplayer.is_server():
		_apply_player_color(multiplayer.get_remote_sender_id(), index)


func _apply_player_color(id: int, index: int) -> void:
	if not _players.has(id) or index < 0 or index >= PLAYER_COLOR_ORDER.size():
		return
	if _players[id] == index:
		return
	if index in _players.values():
		if id == 1:
			_color_pick_failed()
		else:
			_color_pick_failed.rpc_id(id)
		return
	_players[id] = index
	_sync_players()


@rpc("authority", "call_remote", "reliable")
func _color_pick_failed() -> void:
	status.text = "That color is already taken."
	color_select.select(_players.get(multiplayer.get_unique_id(), -1) + 1)


func _on_start_button_pressed() -> void:
	if multiplayer.is_server() and not start_button.disabled:
		start_requested.emit()
		run_test_map.rpc()


func _on_host_left() -> void:
	if not _room_code.is_empty():
		_leave_lobby("The lobby owner left.")


func _on_client_disconnected() -> void:
	if _joining or not _room_code.is_empty():
		_leave_lobby("Disconnected from the signaling server.")


func _on_connection_timeout() -> void:
	_leave_lobby("Connection timed out.")


func _on_leave_button_pressed() -> void:
	_leave_lobby("Left the lobby.")


func _leave_lobby(message: String) -> void:
	connection_timeout.stop()
	_room_code = ""
	_joining = false
	_players.clear()
	client.stop()
	status.text = message
	_on_room_text_changed(room.text)
	_render_players()

@rpc("authority","call_local")
func run_test_map() -> void:
	self.hide()
	var map_node:Node = get_parent().get_parent()
	map_node.show()
	map_node.find_child("GUI",true,false).show()
	if multiplayer.is_server():
		map_node.find_child("Spawn_Entity_Button",true,false).show()
		map_node.find_child("Move_Player_Button",true,false).show()
		
		EntityManager.spawn_player(1)
		for i:int in multiplayer.get_peers():
			EntityManager.spawn_player(i)
		#for i:int in multiplayer.get_peers().size()+1: EntityManager.spawn_entity()
