extends Camera3D

@export var speed: float = 10.0
@export var fast_speed: float = 20.0
@export var slow_speed: float = 5.0
@export var mouse_sensitivity: float = 0.003

var velocity: Vector3 = Vector3.ZERO
var mouse_captured: bool = false

func _ready():
	# Capture mouse on start
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	mouse_captured = true

func _input(event):
	# Toggle mouse capture with Escape
	if event.is_action_pressed("ui_cancel"):
		toggle_mouse_capture()
	
	# Handle mouse movement for camera rotation
	if mouse_captured and event is InputEventMouseMotion:
		handle_mouse_movement(event.relative)

func _physics_process(delta):
	handle_movement(delta)

func toggle_mouse_capture():
	if mouse_captured:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		mouse_captured = false
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		mouse_captured = true

func handle_mouse_movement(relative_movement: Vector2):
	# Rotate camera based on mouse movement
	rotate_y(-relative_movement.x * mouse_sensitivity)
	rotate_object_local(Vector3.RIGHT, -relative_movement.y * mouse_sensitivity)
	
	# Clamp vertical rotation to prevent flipping
	rotation.x = clamp(rotation.x, -PI/2, PI/2)

func handle_movement(delta: float):
	var input_vector = Vector3.ZERO
	var current_speed = speed
	
	# Get movement input
	if Input.is_action_pressed("move_forward"):
		input_vector -= transform.basis.z
	if Input.is_action_pressed("move_backward"):
		input_vector += transform.basis.z
	if Input.is_action_pressed("move_left"):
		input_vector -= transform.basis.x
	if Input.is_action_pressed("move_right"):
		input_vector += transform.basis.x
	if Input.is_action_pressed("move_up"):
		input_vector += transform.basis.y
	if Input.is_action_pressed("move_down"):
		input_vector -= transform.basis.y
	
	# Speed modifiers
	if Input.is_action_pressed("move_fast"):
		current_speed = fast_speed
	elif Input.is_action_pressed("move_slow"):
		current_speed = slow_speed
	
	# Normalize and apply movement
	if input_vector.length() > 0:
		input_vector = input_vector.normalized()
		velocity = input_vector * current_speed
	else:
		velocity = Vector3.ZERO
	
	# Move the camera
	position += velocity * delta
