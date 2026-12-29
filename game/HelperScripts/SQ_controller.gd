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
	populate_with_data()

# Temporary function for testing purposes
func populate_with_data() -> void:
	var x:int = 0
	for i:int in range(0,9):
		var fake_data: Dictionary = {
			"UUID": Create_unique_ID(),
			"Name":"Dracula #"+str(x)
		}
		x += 1
		Mastertable.insert_row("Entities",fake_data)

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
		"tile_ID": {"data_type": "text"},
		"orientation": {"data_type": "int", "not_null": true},
	}
	var Room_Table: Dictionary = {
		"x": {"data_type": "int", "primary_key": true, "not_null": true},
		"y": {"data_type": "int", "primary_key": true, "not_null": true},
		"z": {"data_type": "int", "primary_key": true, "not_null": true},
		"room_ID": {"data_type": "text"},
   	}
