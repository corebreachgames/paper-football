class_name FootballTuning
extends Resource
## Distances are measured on the 376 × 568 logical table, independent of pixels.

@export_group("Flick")
## Ignore presses and incidental movement shorter than this distance.
@export_range(0, 50, 1, "suffix:u") var minimum_swipe_distance: float = 12.0
## Reject launches slower than this after applying sensitivity.
@export_range(0, 2500, 1, "suffix:u/s") var minimum_flick_speed: float = 250.0
@export_range(1, 5000, 1, "suffix:u/s") var maximum_flick_speed: float = 1350.0
## Multiplier on the square root of adjusted pointer speed.
@export_range(0.1, 100, 0.1) var flick_sensitivity: float = 28.0
## Distance gain for fine adjustments. Blends back to full strength by 500 u/s.
@export_range(0, 1, 0.01) var light_gain: float = 1.0
## Reduce sensitivity to speed variation around a strong swipe (1080 u/s).
@export_range(0, 0.9, 0.01) var strong_compression: float = 0.0
## Allow a short stationary delay between the last drag event and release.
@export_range(0, 40, 1, "suffix:ms") var release_grace_ms: float = 0.0

@export_group("Slide")
@export_range(1, 5000, 1, "suffix:u/s²") var linear_deceleration: float = 950.0
## Snap to rest at this speed, integrating only the moving part of the tick.
@export_range(0, 100, 0.1, "suffix:u/s") var minimum_stopping_velocity: float = 1.0

@export_group("Rotation")
## Zero links spin to sliding speed. Positive values brake spin independently.
@export_range(0, 100, 0.1, "suffix:rad/s²") var angular_deceleration: float = 0.0
@export_range(0, 0.002, 0.00001) var spin_sensitivity: float = 0.00023
@export_range(0, 100, 0.1, "suffix:rad/s") var maximum_angular_velocity: float = 18.0

@export_group("Geometry")
## Width and height of the triangle before rotation.
@export var football_size := Vector2(104, 54):
	set(value):
		football_size = value.max(Vector2.ONE)

## Distance between upright centers for both extra points and field goals.
@export_range(56, 200, 2) var post_spacing: int = 88
