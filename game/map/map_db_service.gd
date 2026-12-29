extends RefCounted

const MapTile = preload("res://Datatypes/map_tile.gd")


func load_tiles(database_path: String, tiles: Array[MapTile]) -> Error:
	var db := SQLite.new()
	db.path = database_path
	db.read_only = true
	if not db.open_db():
		push_error("Could not open map database %s: %s" % [database_path, db.error_message])
		return ERR_CANT_OPEN

	var loaded_tiles: Array[MapTile] = []
	var result := _read_layer(db, "Floor", MapTile.Layer.FLOOR, loaded_tiles)
	if result == OK:
		result = _read_layer(db, "Wall", MapTile.Layer.WALL, loaded_tiles)
	db.close_db()

	if result == OK:
		tiles.assign(loaded_tiles)
	return result


func _read_layer(db: SQLite, table: String, layer: MapTile.Layer, tiles: Array[MapTile]) -> Error:
	if not db.query("SELECT x, y, z, tile_ID, orientation FROM " + table):
		push_error("Could not read %s tiles: %s" % [table, db.error_message])
		return ERR_FILE_CORRUPT

	for row: Dictionary in db.query_result:
		var tile_id := str(row["tile_ID"])
		var orientation: Variant = row["orientation"]
		if not tile_id.is_valid_int() or not orientation is int or orientation < 0 or orientation > 23:
			push_error("Invalid tile ID or orientation in the %s table." % table)
			return ERR_INVALID_DATA
		var cell := Vector3i(row["x"], row["y"], row["z"])
		tiles.append(MapTile.new(cell, tile_id.to_int(), orientation, layer))
	return OK
