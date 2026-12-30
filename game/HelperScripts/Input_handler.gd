extends Node3D
var mouse_position: Vector2
@export var camera:Camera3D
var _raycast_pending: bool = false
signal mouse_moved(position: Vector3, collider: Node3D, body_rid: RID, shape_index: int)

func _unhandled_input(event:InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_position = event.position
		_raycast_pending = true

	if Input.is_action_just_pressed("ui_select"):
		pass


func _physics_process(_delta: float) -> void:
	if not _raycast_pending or not is_instance_valid(camera) or not camera.is_inside_tree():
		return
	_raycast_pending = false

	var origin: Vector3 = camera.project_ray_origin(mouse_position)
	var target: Vector3 = origin + camera.project_ray_normal(mouse_position) * 1000.0
	var ray_params := PhysicsRayQueryParameters3D.create(origin, target)
	var ray_result: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(ray_params)
	if ray_result:
		mouse_moved.emit(ray_result["position"], ray_result["collider"], ray_result["rid"], ray_result["shape"])
