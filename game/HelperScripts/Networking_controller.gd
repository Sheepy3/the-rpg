extends Node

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

func Pack_Resource_data(Gift:Resource) -> Dictionary:
	var Wrapped_gift:Dictionary
	for indexes:Dictionary in Gift.get_property_list():
		if indexes["usage"] == 4102:
			Wrapped_gift["Resource_type"] = Gift.get_script().get_global_name().split("&")[0]
			if Gift.get(indexes["name"]) is PackedScene:
				Wrapped_gift[indexes["name"]] = Gift.get(indexes["name"]).resource_path
			elif typeof(Gift.get(indexes["name"])) == TYPE_ARRAY:
				var recursive_dictionary:Dictionary
				for entries:Resource in Gift.get(indexes["name"]):
					recursive_dictionary[Create_unique_ID()] = Pack_Resource_data(entries)
				Wrapped_gift[indexes["name"]] = recursive_dictionary
			else:
				Wrapped_gift[indexes["name"]] = Gift.get(indexes["name"])
	return Wrapped_gift
