extends Node

signal entity_spawned(entity:Resource)

var entity_list:Dictionary = {}
var map_by_controller:Dictionary = {}
var entity_visuals:Dictionary = {}

var Human:Resource = load("res://Resources/Entities/Human.tres")

func _ready() -> void:
	##todo: reconsider.
	get_parent().find_child("Spawn_Entity_Button",true,false).pressed.connect(spawn_player)
	get_parent().find_child("Move_Player_Button",true,false).pressed.connect(move_player)

func spawn_player(id:int = randi_range(0,100000000000)) -> void:
	#hardcoded to spawn a player entity right now
	var new_entity:Resource = Human.duplicate(true)
	new_entity.display_name = "Dracula"
	new_entity.id = NetworkingController.create_unique_id()
	var query_engine:SQLite = SQLite.new()
	query_engine.path = "res://Databases/Test_map.db"
	query_engine.open_db()
	query_engine.query("SELECT x, y, z FROM Floor ORDER BY RANDOM() LIMIT 1;")
	var results:Dictionary = query_engine.query_result[0]
	new_entity.position = Vector3i(results["x"],results["y"],results["z"])
	entity_spawned.emit(new_entity)

	entity_list[new_entity.id] = new_entity
	map_by_controller[id] = new_entity.id

	query_engine.close_db()

func move_player() -> void:
	var player_entity:LivingEntity = entity_list[map_by_controller[1]]
	var event_data:Dictionary
	event_data["position"] = Vector3i(0,0,0)
	event_data["entity_id"] = player_entity.id
	EventManager.add_event("Entity_moved",event_data)