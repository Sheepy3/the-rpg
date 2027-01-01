extends Control
func Create_map_table(path: String) -> void:
	var map_db: SQLite = SQLite.new()
	map_db.path = path
	map_db.open_db()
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
	map_db.create_table("Floor",Floor_Table)
	map_db.create_table("Wall",Wall_Table)
	map_db.create_table("Room",Room_Table)
	map_db.close_db()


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
