extends Control
var Mastertable: SQLite

func _ready() -> void:
	Mastertable = SQLite.new()
	Mastertable.path = "res://Databases/Mastertable.db"
	Mastertable.open_db()
	var entity_table: Dictionary = {
		"UUID": {"data_type": "text", "primary_key": true, "not_null": true},
		"name": {"data_type": "text"} 
	}
	Mastertable.create_table("Entities",entity_table)

func Create_unique_ID() -> String: 
	var hex_values:Array = [0,1,2,3,4,5,6,7,8,9,"a","b","c","d","e","f"]
	var random_hex_string:String
	for i:int in range(0,36):
		if i == 8 or i == 13 or i == 18 or i == 23:
			random_hex_string += "-"
		elif i == 14:
			random_hex_string +=str(hex_values[4])
		elif i == 19:
			random_hex_string +=str(hex_values[randi_range(8,11)])
		else:
			random_hex_string +=str(hex_values[randi_range(0,15)])
	return random_hex_string


func Create_map_table() -> void:
	var Test_map:SQLite = SQLite.new()
	Test_map.path = "res://Databases/Test_map.db"
	Test_map.open_db()
	var Floor_Table: Dictionary = {
		"x": {"data_type": "int", "primary_key": true, "not_null": true},
		"y": {"data_type": "int", "primary_key": true, "not_null": true},
		"z": {"data_type": "int", "primary_key": true, "not_null": true},
		"tile_ID": {"data_type": "text"},
		"orientation": {"data_type": "int", "not_null": true},
	}
	var Wall_Table: Dictionary = {
		"x": {"data_type": "int", "primary_key": true, "not_null": true},
		"y": {"data_type": "int", "primary_key": true, "not_null": true},
		"z": {"data_type": "int", "primary_key": true, "not_null": true},
		"axis": {"data_type": "int", "primary_key": true, "not_null": true}, # 0 = x, 1 = Z
		"tile_ID": {"data_type": "text"},
		"orientation": {"data_type": "int", "not_null": true}
	}
	var Room_Table: Dictionary = {
		"x": {"data_type": "int", "primary_key": true, "not_null": true},
		"y": {"data_type": "int", "primary_key": true, "not_null": true},
		"z": {"data_type": "int", "primary_key": true, "not_null": true},
		"room_ID": {"data_type": "text"},
   	}
	Test_map.create_table("Floor",Floor_Table)
	Test_map.create_table("Wall",Wall_Table)
	Test_map.create_table("Room",Room_Table)
	Test_map.close_db()


func Load_map_data(path: String) -> Dictionary:
	var database := SQLite.new()
	database.path = path
	database.read_only = true
	if not database.open_db():
		return {}
	if not database.query("SELECT x, y, z, tile_ID, orientation FROM Floor"):
		database.close_db()
		return {}
	var floors := database.query_result.duplicate(true)
	if not database.query("SELECT x, y, z, axis, tile_ID, orientation FROM Wall"):
		database.close_db()
		return {}
	var walls := database.query_result.duplicate(true)
	database.close_db()
	return {"floors": floors, "walls": walls}


func Query_Floor_Data() -> Array[MapTile]:
	var tiles: Array[MapTile] = []
	var Query_Engine:SQLite = SQLite.new()
	Query_Engine.path = "res://Databases/Test_map.db"
	Query_Engine.open_db()
	Query_Engine.query("SELECT x, y, z, tile_ID, orientation FROM Floor")
	for row: Dictionary in Query_Engine.query_result:
		var cell := Vector3i(row["x"], row["y"], row["z"])
		tiles.append(MapTile.new(cell, -1, int(row["tile_ID"]), row["orientation"]))
	Query_Engine.close_db()
	return tiles
	
func Query_Wall_Data() -> Array[MapTile]:
	var tiles: Array[MapTile] = []
	var Query_Engine:SQLite = SQLite.new()
	Query_Engine.path = "res://Databases/Test_map.db"
	Query_Engine.open_db()
	Query_Engine.query("SELECT x, y, z, axis, tile_ID, orientation FROM Wall")
	for row: Dictionary in Query_Engine.query_result:
		var cell := Vector3i(row["x"], row["y"], row["z"])
		tiles.append(MapTile.new(cell, row["axis"], int(row["tile_ID"]), row["orientation"]))
	Query_Engine.close_db()
	return tiles
