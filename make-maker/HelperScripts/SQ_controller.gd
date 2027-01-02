extends Control

func Save_map_data(path: String, source_path: String, floors: Array, walls: Array) -> bool:
	var save_as := source_path.is_empty() or path.simplify_path() != source_path.simplify_path()
	var destination := path
	if save_as:
		destination = path.get_base_dir().path_join(".map-save-%s-%s.db" % [Time.get_ticks_usec(), randi()])
		if FileAccess.file_exists(destination):
			return false
		if not source_path.is_empty():
			var source := SQLite.new()
			source.path = source_path
			source.read_only = true
			if not source.open_db():
				return false
			var copied: bool = source.backup_to(destination)
			source.close_db()
			if not copied:
				DirAccess.remove_absolute(destination)
				return false

	var database := SQLite.new()
	database.path = destination
	if not database.open_db():
		if save_as and FileAccess.file_exists(destination):
			DirAccess.remove_absolute(destination)
		return false

	var ok: bool = database.query("BEGIN IMMEDIATE")
	if ok:
		ok = database.query("CREATE TABLE IF NOT EXISTS Floor (x INTEGER NOT NULL, y INTEGER NOT NULL, z INTEGER NOT NULL, tile_ID TEXT, orientation INTEGER NOT NULL, PRIMARY KEY (x, y, z))")
	if ok:
		ok = database.query("CREATE TABLE IF NOT EXISTS Wall (x INTEGER NOT NULL, y INTEGER NOT NULL, z INTEGER NOT NULL, axis INTEGER NOT NULL, tile_ID TEXT, orientation INTEGER NOT NULL, PRIMARY KEY (x, y, z, axis))")
	if ok:
		ok = database.query("CREATE TABLE IF NOT EXISTS Room (x INTEGER NOT NULL, y INTEGER NOT NULL, z INTEGER NOT NULL, room_ID TEXT, PRIMARY KEY (x, y, z))")
	if ok:
		ok = database.query("DELETE FROM Floor") and database.query("DELETE FROM Wall")
	for row: Array in floors:
		if not ok:
			break
		ok = database.query_with_bindings("INSERT INTO Floor (x, y, z, tile_ID, orientation) VALUES (?, ?, ?, ?, ?)", row)
	for row: Array in walls:
		if not ok:
			break
		ok = database.query_with_bindings("INSERT INTO Wall (x, y, z, axis, tile_ID, orientation) VALUES (?, ?, ?, ?, ?, ?)", row)
	if ok:
		ok = database.query("COMMIT")
	if not ok:
		database.query("ROLLBACK")
	database.close_db()
	if save_as:
		if ok:
			ok = DirAccess.rename_absolute(destination, path) == OK
		if not ok and FileAccess.file_exists(destination):
			DirAccess.remove_absolute(destination)
	return ok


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
