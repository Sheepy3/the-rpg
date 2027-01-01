@tool
extends EditorScript

const SOURCE_SCENE := "res://map/tiles/tiles.tscn"
const MESH_LIBRARY := "res://map/tiles.meshlib"


func _run() -> void:
	var source := load(SOURCE_SCENE) as PackedScene
	var library := load(MESH_LIBRARY) as MeshLibrary
	if source == null or library == null:
		push_error("Could not load the tiles scene or MeshLibrary.")
		return

	var root := source.instantiate()
	var categories: Dictionary = {}
	for category_node: Node in root.get_children():
		for mesh_node: Node in category_node.find_children("*", "MeshInstance3D", true, false):
			var item_name := String(mesh_node.name)
			if categories.has(item_name):
				push_error("Duplicate tile name in the source scene: " + item_name)
				root.free()
				return
			categories[item_name] = String(category_node.name)
	root.free()

	for id: int in library.get_item_list():
		var item_name := library.get_item_name(id)
		if not categories.has(item_name):
			push_error("No matching source mesh for tile: " + item_name)
			return

	for id: int in library.get_item_list():
		library.set_item_category(id, categories[library.get_item_name(id)])
	var error := ResourceSaver.save(library, MESH_LIBRARY)
	if error != OK:
		push_error("Could not save MeshLibrary categories: %s" % error)
		return
	print("Updated MeshLibrary categories from the tiles scene.")
