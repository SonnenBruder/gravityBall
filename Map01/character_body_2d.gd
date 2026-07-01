extends CharacterBody2D

@export_group("Movement")
# "The normal maximum horizontal speed while moving on flat ground.")
@export var max_speed: float = 500.0

# "How quickly the character gains horizontal speed while touching the ground.")
@export var acceleration: float = 900.0

# "How quickly the character can steer horizontally while in the air.")
@export var air_acceleration: float = 450.0

# "How quickly the character slows down when no movement key is pressed on the ground.")
@export var friction: float = 260.0

@export_group("Gravity")
# "Gravity strength while the heavy button is not being held.")
@export var normal_gravity_multiplier: float = 1.0

# "Gravity strength while the heavy button is being held.")
@export var heavy_gravity_multiplier: float = 3.0

# "The fastest downward falling speed during normal gravity.")
@export var max_fall_speed: float = 1200.0

# "The fastest downward falling speed while heavy gravity is active.")
@export var heavy_max_fall_speed: float = 2200.0

# "Extra downward speed gained over time while falling.")
@export var fall_speed_gain: float = 700.0

@export_group("Slope Momentum")
# "How strongly slopes push the character downhill.")
@export var downhill_acceleration: float = 850.0

# "Extra maximum speed gained from moving downhill during normal gravity.")
@export var downhill_max_speed_bonus: float = 450.0

# "Multiplier applied to downhill acceleration while heavy gravity is active.")
@export var heavy_downhill_acceleration_multiplier: float = 2.0

# "Extra downhill maximum speed while heavy gravity is active.")
@export var heavy_downhill_speed_bonus: float = 650.0

@export_group("Visuals")
# "The character color when heavy gravity is inactive.")
@export var normal_color: Color = Color.WHITE

# "The character color while heavy gravity is active.")
@export var heavy_color: Color = Color(1.4, 1.8, 2.4, 1.0)

# Tracks whether the heavy gravity button is currently being held.
var _is_heavy: bool = false


func _physics_process(delta: float) -> void:
    var direction := Input.get_axis("ui_left", "ui_right")

    _is_heavy = Input.is_action_pressed("ui_accept")
    _update_heavy_visual()

    if is_on_floor():
        _apply_ground_movement(direction, delta)
        _apply_slope_momentum(delta)
        _apply_ground_stick_force(delta)
    else:
        _apply_air_movement(direction, delta)
        _apply_falling_momentum(delta)

    move_and_slide()


func _apply_ground_movement(direction: float, delta: float) -> void:
    if direction != 0.0:
        velocity.x = move_toward(
            velocity.x,
            direction * max_speed,
            acceleration * delta
        )
    else:
        velocity.x = move_toward(
            velocity.x,
            0.0,
            friction * delta
        )


func _apply_air_movement(direction: float, delta: float) -> void:
    velocity += get_gravity() * _get_gravity_multiplier() * delta

    if direction != 0.0:
        velocity.x = move_toward(
            velocity.x,
            direction * max_speed,
            air_acceleration * delta
        )


func _apply_falling_momentum(delta: float) -> void:
    if velocity.y <= 0.0:
        return

    var current_max_fall_speed := heavy_max_fall_speed if _is_heavy else max_fall_speed

    velocity.y = minf(
        velocity.y + fall_speed_gain * _get_gravity_multiplier() * delta,
        current_max_fall_speed
    )


func _apply_slope_momentum(delta: float) -> void:
    var floor_normal := get_floor_normal()
    var downhill_direction := signf(floor_normal.x)

    if downhill_direction == 0.0:
        return

    var slope_strength := absf(floor_normal.x)
    var gravity_bonus := heavy_downhill_acceleration_multiplier if _is_heavy else 1.0
    var speed_bonus := heavy_downhill_speed_bonus if _is_heavy else 0.0
    var slope_bonus_speed := downhill_max_speed_bonus * slope_strength + speed_bonus * slope_strength
    var slope_target_speed := downhill_direction * (max_speed + slope_bonus_speed)

    velocity.x = move_toward(
        velocity.x,
        slope_target_speed,
        downhill_acceleration * gravity_bonus * slope_strength * delta
    )


func _apply_ground_stick_force(delta: float) -> void:
    if not _is_heavy:
        return

    velocity += get_gravity() * heavy_gravity_multiplier * delta


func _get_gravity_multiplier() -> float:
    if _is_heavy:
        return heavy_gravity_multiplier

    return normal_gravity_multiplier


func _update_heavy_visual() -> void:
    modulate = heavy_color if _is_heavy else normal_color