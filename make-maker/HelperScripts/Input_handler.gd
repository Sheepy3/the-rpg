extends Node3D
var mouse_position: Vector2
@export var camera:Camera3D
@export var camera_move_speed: float = 10.0
var _raycast_pending: bool = false
var _has_mouse_position: bool = false
var _click_positions: Array[Vector2] = []
var _dragging: bool = false
var _last_drag_position: Vector2
signal mouse_moved(position: Vector3, normal: Vector3, collider: Node3D)
signal map_clicked(position: Vector3, normal: Vector3, collider: Node3D)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_dragging = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_dragging = false


func _unhandled_input(event:InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_position = event.position
		_has_mouse_position = true
		_raycast_pending = true
		if _dragging and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			var distance := _last_drag_position.distance_to(event.position)
			if distance >= 8.0:
				var steps := ceili(distance / 8.0)
				for step in range(1, steps + 1):
					_click_positions.append(_last_drag_position.lerp(event.position, float(step) / steps))
				_last_drag_position = event.position

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		mouse_position = event.position
		_has_mouse_position = true
		_raycast_pending = true
		_dragging = true
		_last_drag_position = event.position
		_click_positions.append(event.position)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(camera) or not camera.is_inside_tree():
		_click_positions.clear()
		return
	var focused := get_viewport().gui_get_focus_owner()
	if not (focused is LineEdit or focused is TextEdit) and not Input.is_key_pressed(KEY_CTRL) and not Input.is_key_pressed(KEY_META):
		var movement := Input.get_vector("Move_Left", "Move_Right", "Move_Up", "Move_Down")
		if movement != Vector2.ZERO:
			var right := camera.global_basis.x
			var back := camera.global_basis.z
			right.y = 0.0
			back.y = 0.0
			var direction := right.normalized() * movement.x + back.normalized() * movement.y
			camera.global_position += direction * camera_move_speed * delta
			if _has_mouse_position:
				_raycast_pending = true
	for position in _click_positions:
		var hit := _raycast(position)
		if hit:
			map_clicked.emit(hit["position"], hit["normal"], hit["collider"])
	_click_positions.clear()
	if _raycast_pending:
		_raycast_pending = false
		var hit := _raycast(mouse_position)
		mouse_moved.emit(hit.get("position", Vector3.ZERO), hit.get("normal", Vector3.ZERO), hit.get("collider"))


func _raycast(position: Vector2) -> Dictionary:
	var origin: Vector3 = camera.project_ray_origin(position)
	var target: Vector3 = origin + camera.project_ray_normal(position) * 1000.0
	var ray_params := PhysicsRayQueryParameters3D.create(origin, target)
	return camera.get_world_3d().direct_space_state.intersect_ray(ray_params)
