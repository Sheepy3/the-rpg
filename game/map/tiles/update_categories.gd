@tool
extends EditorScript

const SOURCE_SCENE := "res://map/tiles/tiles.tscn"
const ID_REGISTRY := "res://map/tiles/tile_ids.txt"
const MESH_LIBRARY := "res://map/tiles.meshlib"
const LEGACY_LIBRARY_UID := "uid://bww40fl6eyr7j"
# GridMap stores each cell's item ID in an unsigned 16-bit field.
const MAX_TILE_ID := 65535
const RESERVED_PREFIX := "# Reserved:"


func _run() -> void:
	if rebuild_library() == OK:
		EditorInterface.get_resource_filesystem().update_file(MESH_LIBRARY)


static func rebuild_library() -> Error:
	var ids := _read_ids()
	if ids.is_empty():
		return ERR_INVALID_DATA
	if ids.get("Empty", -1) != 0:
		push_error("The base grid requires Empty:0 in " + ID_REGISTRY)
		return ERR_INVALID_DATA

	var source := ResourceLoader.load(SOURCE_SCENE, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if source == null:
		push_error("Could not load " + SOURCE_SCENE)
		return ERR_CANT_OPEN

	var root := source.instantiate()
	if not root is Node3D:
		root.free()
		push_error("The tile scene must have a Node3D root.")
		return ERR_INVALID_DATA
	var library := MeshLibrary.new()
	var result := _populate_library(root, ids, library)
	root.free()
	if result != OK:
		return result

	if Engine.is_editor_hint() and DisplayServer.get_name() != "headless":
		_generate_previews(library)
	result = _save_library(library)
	if result != OK:
		push_error("Could not replace %s: %s" % [MESH_LIBRARY, error_string(result)])
		return result
	print("Rebuilt %s with %d tiles from %s." % [MESH_LIBRARY, library.get_item_count(), ID_REGISTRY])
	return OK


static func _read_ids() -> Dictionary[String, int]:
	var ids: Dictionary[String, int] = {}
	var used_ids: Dictionary[int, String] = {}
	var file := FileAccess.open(ID_REGISTRY, FileAccess.READ)
	if file == null:
		push_error("Could not open " + ID_REGISTRY)
		return {}

	var line_number := 0
	while file.get_position() < file.get_length():
		line_number += 1
		var line := file.get_line().strip_edges()
		var reserved := line.begins_with(RESERVED_PREFIX)
		if line.is_empty() or (line.begins_with("#") and not reserved):
			continue
		var fields := line.split(":")
		var name := fields[0].strip_edges()
		var id_text := fields[1].strip_edges() if fields.size() == 2 else ""
		var location := "%s line %d" % [ID_REGISTRY, line_number]
		if name.is_empty() or not id_text.is_valid_int():
			push_error("%s: expected TileName:ID or # Reserved: ID." % location)
			return {}
		var id := id_text.to_int()
		if id < 0 or id > MAX_TILE_ID:
			push_error("%s: ID must be between 0 and %d." % [location, MAX_TILE_ID])
			return {}
		if used_ids.has(id):
			push_error("%s: ID %d is already assigned to %s." % [location, id, used_ids[id]])
			return {}
		if not reserved and ids.has(name):
			push_error("%s: duplicate tile name %s." % [location, name])
			return {}
		used_ids[id] = name
		if not reserved:
			ids[name] = id
	return ids


static func _populate_library(root: Node3D, ids: Dictionary[String, int], library: MeshLibrary) -> Error:
	var seen: Dictionary[String, bool] = {}
	for category: Node in root.get_children():
		for tile: MeshInstance3D in category.find_children("*", "MeshInstance3D", true, false):
			var tile_name := String(tile.name)
			if seen.has(tile_name):
				push_error("Duplicate mesh name in the tile scene: " + tile_name)
				return ERR_INVALID_DATA
			if not ids.has(tile_name):
				push_error("Add an ID for %s to %s." % [tile_name, ID_REGISTRY])
				return ERR_INVALID_DATA
			if tile.mesh == null:
				push_error("Tile is missing its mesh: " + tile_name)
				return ERR_INVALID_DATA
			seen[tile_name] = true
			_add_tile(library, ids[tile_name], tile, root, String(category.name))
	for tile_name: String in ids:
		if not seen.has(tile_name):
			push_error("No mesh named %s in %s. Check its name or reserve its ID if it was retired." % [tile_name, SOURCE_SCENE])
			return ERR_INVALID_DATA
	return OK


static func _add_tile(library: MeshLibrary, id: int, tile: MeshInstance3D, root: Node3D, category: String) -> void:
	# The mesh and collider transforms are relative to the tile scene's origin.
	var mesh_transform := _transform_in_scene(tile, root)
	var mesh := tile.mesh.duplicate() as Mesh
	for surface in mesh.get_surface_count():
		mesh.surface_set_material(surface, tile.get_active_material(surface))

	var shapes: Array = []
	for child: Node in tile.get_children():
		if child is StaticBody3D:
			for collider: Node in child.get_children():
				if collider is CollisionShape3D and not collider.disabled and collider.shape != null:
					shapes.append(collider.shape)
					shapes.append(mesh_transform * child.transform * collider.transform)

	library.create_item(id)
	library.set_item_name(id, tile.name)
	library.set_item_category(id, category)
	library.set_item_mesh(id, mesh)
	library.set_item_mesh_transform(id, mesh_transform)
	library.set_item_mesh_cast_shadow(id, tile.cast_shadow as RenderingServer.ShadowCastingSetting)
	library.set_item_shapes(id, shapes)


static func _transform_in_scene(node: Node3D, root: Node3D) -> Transform3D:
	var result := node.transform
	var parent := node.get_parent()
	while parent != root:
		if parent is Node3D:
			result = parent.transform * result
		parent = parent.get_parent()
	return result


static func _generate_previews(library: MeshLibrary) -> void:
	var ids: Array[int] = []
	var meshes: Array[Mesh] = []
	for id: int in library.get_item_list():
		var mesh := library.get_item_mesh(id)
		if mesh.get_surface_count() > 0:
			ids.append(id)
			meshes.append(mesh)
	var previews := EditorInterface.make_mesh_previews(meshes, 64)
	for index in previews.size():
		library.set_item_preview(ids[index], previews[index])


static func _save_library(library: MeshLibrary) -> Error:
	var staging := "res://map/.tile_build_%d.meshlib" % ResourceUID.create_id()
	var uid := ResourceLoader.get_resource_uid(MESH_LIBRARY)
	if uid == ResourceUID.INVALID_ID:
		uid = ResourceUID.text_to_id(LEGACY_LIBRARY_UID)
	var result := ResourceSaver.save(library, staging)
	if result == OK:
		result = ResourceSaver.set_uid(staging, uid)
	if result == OK:
		result = DirAccess.rename_absolute(staging, MESH_LIBRARY)
	if result != OK and FileAccess.file_exists(staging):
		DirAccess.remove_absolute(staging)
	return result
