extends CharacterBody2D

# ---------------- MOVEMENT ----------------
@export var max_speed: float = 600.0
@export var walk_speed: float = 300.0
@export var acceleration: float = 3000.0
@export var friction: float = 2500.0
@export var gravity: float = 3000.0
@export var jump_force: float = 900.0
@export var air_accel: float = 1200.0

# ---------------- SPINDASH ----------------
@export var spindash_charge_rate: float = 800.0
@export var spindash_max_speed: float = 1200.0
@export var spindash_min_floor_dot := 0.95

# ---------------- ROLLING ----------------
@export var roll_enter_speed := 400.0
@export var roll_exit_speed := 120.0
@export var roll_friction := 400.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

# ---------------- STATE ----------------
var spindash_charging := false
var spindash_speed := 0.0
var rolling := false
var crouching := false
var turning := false
var facing := 1

# ------------------------------------------------

func _physics_process(delta: float) -> void:
	var input := Input.get_axis("move_left", "move_right")
	var down_pressed := Input.is_action_pressed("move_down")
	var jump_pressed := Input.is_action_just_pressed("jump")

	# -------- CROUCH / SPINDASH --------
	if is_on_floor() and not rolling:
		if spindash_charging:
			crouching = false  # Prevent crouch from overriding spindash
		elif down_pressed and absf(velocity.x) < 20.0 and is_floor_flat_enough():
			if jump_pressed:
				# Start spindash charge
				spindash_charging = true
				spindash_speed = 0.0
				crouching = false
			else:
				crouching = true
		else:
			crouching = false
	else:
		crouching = false

	# -------- SPINDASH CHARGE / RELEASE --------
	if spindash_charging:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

		if jump_pressed:
			spindash_speed = min(spindash_speed + spindash_charge_rate, spindash_max_speed)

		# Cancel if floor becomes too sloped
		if not is_floor_flat_enough():
			spindash_charging = false
			spindash_speed = 0.0

		# Release spindash by releasing down
		if not down_pressed:
			velocity.x = spindash_speed * facing
			rolling = true
			spindash_charging = false
			spindash_speed = 0.0

	# -------- ROLL ENTER --------
	if is_on_floor() and not rolling and not spindash_charging:
		if down_pressed and absf(velocity.x) >= roll_enter_speed:
			rolling = true

	# -------- ROLL EXIT --------
	if rolling and is_on_floor():
		if absf(velocity.x) < roll_exit_speed:
			rolling = false

	# -------- TURN / SKID DETECTION --------
	turning = false
	if is_on_floor() and not rolling and not spindash_charging:
		if input != 0.0 and velocity.x != 0.0:
			if sign(input) != sign(velocity.x):
				turning = true

	# -------- MOVEMENT --------
	if is_on_floor():
		if rolling:
			velocity.x = move_toward(velocity.x, 0.0, roll_friction * delta)
			if jump_pressed:
				velocity.y = -jump_force
		elif not spindash_charging:
			if input != 0.0:
				velocity.x = move_toward(velocity.x, input * max_speed, acceleration * delta)
			else:
				velocity.x = move_toward(velocity.x, 0.0, friction * delta)

			if jump_pressed:
				velocity.y = -jump_force
	else:
		velocity.x = move_toward(velocity.x, input * max_speed, air_accel * delta)

	# -------- GRAVITY --------
	if not is_on_floor():
		velocity.y += gravity * delta

	move_and_slide()

	_update_animation()
	_update_facing(input)

# ------------------------------------------------

func is_floor_flat_enough() -> bool:
	if not is_on_floor():
		return false
	return get_floor_normal().dot(Vector2.UP) >= spindash_min_floor_dot

func _update_animation() -> void:
	# Animation priority: Spindash > Turn/Skid > Crouch > Roll > Air > Walk/Run/Idle
	if spindash_charging:
		sprite.play("spindash_charge")
		return

	if turning:
		sprite.play("turn")
		return

	if crouching:
		sprite.play("crouch")
		return

	if rolling:
		sprite.play("roll")
		return

	if not is_on_floor():
		if velocity.y < 0.0:
			sprite.play("jump")
		else:
			sprite.play("fall")
		return

	var speed := absf(velocity.x)

	if speed < 10.0:
		sprite.play("idle")
	elif speed < walk_speed:
		sprite.play("walk")
	else:
		sprite.play("run")

func _update_facing(input: float) -> void:
	if input != 0.0 and not rolling and not spindash_charging:
		facing = sign(input)
		sprite.flip_h = facing < 0
