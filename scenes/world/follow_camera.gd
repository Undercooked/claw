class_name FollowCamera
extends Camera3D
## A camera that stays centred on a target by moving with it. It keeps the
## angle and distance it was placed at in the scene: only its position changes.

## The node to keep centred, normally the player's character.
@export var target: Node3D

## Where the camera sits relative to the target, taken from where it was
## placed in the scene.
var _offset := Vector3.ZERO


func _ready() -> void:
	_offset = global_position - target.global_position
	# The target moves during physics steps. Following it in the same step,
	# after it has moved, keeps it centred on every frame rather than one
	# step behind.
	process_physics_priority = target.process_physics_priority + 1


func _physics_process(_delta: float) -> void:
	global_position = target.global_position + _offset
