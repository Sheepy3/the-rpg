extends Control
var master_table: SQLite

func _ready() -> void:
	master_table = SQLite.new()
	master_table.path = "res://Databases/Mastertable.db"
	master_table.open_db()
	var entity_table: Dictionary = {
		"UUID": {"data_type": "text", "primary_key": true, "not_null": true},
		"name": {"data_type": "text"}
	}
	master_table.create_table("Entities",entity_table)

func create_map_table() -> void:
	var test_map:SQLite = SQLite.new()
	test_map.path = "res://Databases/Test_map.db"
	test_map.open_db()
	var floor_table: Dictionary = {
		"x": {"data_type": "int", "primary_key": true, "not_null": true},
		"y": {"data_type": "int", "primary_key": true, "not_null": true},
		"z": {"data_type": "int", "primary_key": true, "not_null": true},
		"tile_ID": {"data_type": "text"},
		"orientation": {"data_type": "int", "not_null": true},
	}
	var wall_table: Dictionary = {
		"x": {"data_type": "int", "primary_key": true, "not_null": true},
		"y": {"data_type": "int", "primary_key": true, "not_null": true},
		"z": {"data_type": "int", "primary_key": true, "not_null": true},
		"axis": {"data_type": "int", "primary_key": true, "not_null": true}, # 0 = x, 1 = Z
		"tile_ID": {"data_type": "text"},
		"orientation": {"data_type": "int", "not_null": true}
	}
	var room_table: Dictionary = {
		"x": {"data_type": "int", "primary_key": true, "not_null": true},
		"y": {"data_type": "int", "primary_key": true, "not_null": true},
		"z": {"data_type": "int", "primary_key": true, "not_null": true},
		"room_ID": {"data_type": "text"},
	}
	test_map.create_table("Floor",floor_table)
	test_map.create_table("Wall",wall_table)
	test_map.create_table("Room",room_table)
	test_map.close_db()


func query_floor_data() -> Array[MapTile]:
	var tiles: Array[MapTile] = []
	var query_engine:SQLite = SQLite.new()
	query_engine.path = "res://Databases/Test_map.db"
	query_engine.open_db()
	query_engine.query("SELECT x, y, z, tile_ID, orientation FROM Floor")
	for row: Dictionary in query_engine.query_result:
		var cell := Vector3i(row["x"], row["y"], row["z"])
		tiles.append(MapTile.new(cell, -1, int(row["tile_ID"]), row["orientation"]))
	query_engine.close_db()
	return tiles

func query_wall_data() -> Array[MapTile]:
	var tiles: Array[MapTile] = []
	var query_engine:SQLite = SQLite.new()
	query_engine.path = "res://Databases/Test_map.db"
	query_engine.open_db()
	query_engine.query("SELECT x, y, z, axis, tile_ID, orientation FROM Wall")
	for row: Dictionary in query_engine.query_result:
		var cell := Vector3i(row["x"], row["y"], row["z"])
		tiles.append(MapTile.new(cell, row["axis"], int(row["tile_ID"]), row["orientation"]))
	query_engine.close_db()
	return tiles
