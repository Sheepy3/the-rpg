extends Node

#move_entity , position_to: vector3



signal event_listener_bus(event_type:String, data:Dictionary)

var event_queue:Array = []
var event_data:Array = []

func add_event(event_type: String, data:Dictionary) -> void:
	event_queue.append(event_type)
	event_data.append(data)


func _process(_delta: float) -> void:
	if event_queue.size() == 0:
		return

	# process da queue
	var event_type:String = event_queue.pop_front()
	var particular_event_data:Dictionary = event_data.pop_front()
	event_listener_bus.emit(event_type,particular_event_data)
