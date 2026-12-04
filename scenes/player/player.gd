class_name Player
extends CharacterBody3D
## The character the player controls. Walks in a straight line to the point
## on the ground that the player right-clicks.

## The physics layer that ground bodies are on, named "ground" in the
## project settings. Only ground can be right-clicked to walk to.
const GROUND_LAYER := 1 << 1

## Emitted when the character reaches where it was walking to and stops.
## Not emitted when a new destination replaces the current one mid-walk.
signal arrived

## Walking speed in metres per second.
@export var move_speed := 5.0

## Where the character is walking to, or null when standing still.
var _target: Variant = null


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("move_to"):
		return
	var camera := get_viewport().get_camera_3d()
	var point: Variant = ground_point_under(camera, get_viewport().get_mouse_position())
	if point != null:
		move_to(point)
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if _target == null:
		return
	var offset: Vector3 = _target - global_position
	offset.y = 0.0
	var distance := offset.length()
	if distance <= move_speed * delta:
		# Close enough to arrive this frame: land exactly on the target.
		velocity = offset / delta
		move_and_slide()
		velocity = Vector3.ZERO
		_target = null
		arrived.emit()
		return
	velocity = offset / distance * move_speed
	move_and_slide()


## Starts walking to the given point. Only its X and Z are used: the
## character stays at its current height.
func move_to(point: Vector3) -> void:
	_target = Vector3(point.x, global_position.y, point.z)


func is_moving() -> bool:
	return _target != null


## Returns the point on the ground under the given screen position, or null
## if that position doesn't point at the ground, for example when it's on the
## sky or past the ground's edge. Only physics bodies on the ground layer count
## as ground.
static func ground_point_under(camera: Camera3D, screen_position: Vector2) -> Variant:
	var from := camera.project_ray_origin(screen_position)
	var to := from + camera.project_ray_normal(screen_position) * camera.far
	var query := PhysicsRayQueryParameters3D.create(from, to, GROUND_LAYER)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	return hit.position
