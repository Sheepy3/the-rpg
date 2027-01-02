extends Node

signal Entity_spawned(entity:Resource)

var Entity_list:Dictionary = {}
var Map_by_Controller:Dictionary = {}
var Entity_Visual:Dictionary = {}

var Human:Resource = load("res://Resources/Entities/Human.tres")

func _ready() -> void:
	##todo: reconsider.
	get_parent().find_child("Spawn_Entity_Button",true,false).pressed.connect(spawn_player)
	get_parent().find_child("Move_Player_Button",true,false).pressed.connect(move_player)

func spawn_player(id:int = randi_range(0,100000000000)) -> void:
	#hardcoded to spawn a player entity right now
	print("hi!")
	var New_entity:Resource = Human.duplicate(true)
	New_entity.display_name = "Dracula"
	New_entity.id = NetworkingController.Create_unique_ID()
	var Query_Engine:SQLite = SQLite.new()
	Query_Engine.path = "res://Databases/Test_map.db"
	Query_Engine.open_db()
	Query_Engine.query("SELECT x, y, z FROM Floor ORDER BY RANDOM() LIMIT 1;")
	var results:Dictionary = Query_Engine.query_result[0]
	New_entity.position = Vector3i(results["x"],results["y"],results["z"])
	Entity_spawned.emit(New_entity)
	
	Entity_list[New_entity.id] = New_entity
	Map_by_Controller[id] = New_entity.id
	
	Query_Engine.close_db()

func move_player() -> void:
	var player_entity:Living_Entity = Entity_list[Map_by_Controller[1]]
	var event_data:Dictionary
	event_data["position"] = Vector3i(0,0,0)
	event_data["entity_id"] = player_entity.id
	EventManager.add_event("Entity_moved",event_data)
