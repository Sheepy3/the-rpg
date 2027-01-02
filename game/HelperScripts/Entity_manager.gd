extends Node

signal Entity_spawned(entity:Resource)

var Entity_list:Dictionary = {}
var Human:Resource = load("res://entities/Human.tres")

func _ready() -> void:
	get_parent().find_child("Spawn_Entity_Button",true,false).pressed.connect(spawn_entity)

func spawn_entity() -> void:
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
	Query_Engine.close_db()
