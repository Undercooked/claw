class_name ConnectionOverlay
extends CanvasLayer
## Covers the game while it connects to the other players, so the player can't
## play until they're in. Shows a loading indicator while connecting. If the
## online server can't be reached, says so, with a button to try again.

## The session whose connection this shows.
@export var session: GameSession

@onready var _dim: ColorRect = $Dim
@onready var _message: Label = %Message
@onready var _spinner: ProgressBar = %Spinner
@onready var _retry: Button = %RetryButton


func _ready() -> void:
	session.state_changed.connect(_show)
	_retry.pressed.connect(session.start)
	_show(session.state)


## Whether the overlay is covering the game.
func is_covering() -> bool:
	return _dim.visible


func _show(state: GameSession.State) -> void:
	match state:
		GameSession.State.SEARCHING, GameSession.State.JOINING:
			_dim.visible = true
			_spinner.visible = true
			_retry.visible = false
			_message.text = "Looking for a game on the local network…" if session.local else "Connecting to the server…"
		GameSession.State.FAILED:
			_dim.visible = true
			_spinner.visible = false
			_retry.visible = true
			_message.text = "Couldn't connect to the server."
		_:
			_dim.visible = false
