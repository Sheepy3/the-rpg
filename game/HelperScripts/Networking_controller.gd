extends Node

func create_unique_id() -> String:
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

func pack_resource_data(gift:Resource) -> Dictionary:
	var wrapped_gift:Dictionary
	for indexes:Dictionary in gift.get_property_list():
		if indexes["usage"] == 4102:
			wrapped_gift["Resource_type"] = gift.get_script().get_global_name().split("&")[0]
			if gift.get(indexes["name"]) is PackedScene:
				wrapped_gift[indexes["name"]] = gift.get(indexes["name"]).resource_path
			elif typeof(gift.get(indexes["name"])) == TYPE_ARRAY:
				var recursive_dictionary:Dictionary
				for entries:Resource in gift.get(indexes["name"]):
					recursive_dictionary[create_unique_id()] = pack_resource_data(entries)
				wrapped_gift[indexes["name"]] = recursive_dictionary
			else:
				wrapped_gift[indexes["name"]] = gift.get(indexes["name"])
	return wrapped_gift
