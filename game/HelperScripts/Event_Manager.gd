extends Node

#move_entity , position_to: vector3



var Event_Queue:Array = []
var Event_Data:Array = []
signal Event_Listener_Bus(event_type:String, data:Dictionary)

func add_event(event_type: String, data:Dictionary) -> void:
	Event_Queue.append(event_type)
	Event_Data.append(data)
	
	
func _process(_delta: float) -> void:
	if Event_Queue.size() == 0:
		return
	
	# process da queue
	var Event:String = Event_Queue.pop_front()
	var Particular_event_data:Dictionary = Event_Data.pop_front()
	Event_Listener_Bus.emit(Event,Particular_event_data)
