extends Node3D
## Rigid mechanical joints; never changes combat, root motion, or collision.

const SCOUT_SPEED: float = 4.7
var _stride_phase: float = 0.0
var _idle_phase: float = 0.0
var _motion_blend: float = 0.0
var _gait_axis: Vector2 = Vector2.ZERO

@onready var _chassis: Node3D = $Chassis
@onready var _hip_l: Node3D = $HipL
@onready var _hip_r: Node3D = $HipR
@onready var _knee_l: Node3D = $HipL/Knee
@onready var _knee_r: Node3D = $HipR/Knee
@onready var _arm_l: Node3D = $Chassis/ShoulderL
@onready var _arm_r: Node3D = $Chassis/ShoulderR


func animate_motion(delta: float, local_planar_velocity: Vector2) -> void:
	if not is_finite(delta) or delta <= 0.0 or not local_planar_velocity.is_finite():
		return
	var dt: float = minf(delta, 0.05)
	var speed: float = local_planar_velocity.length()
	var weight: float = clampf((speed - 0.12) / (SCOUT_SPEED - 0.12), 0.0, 1.0)
	_motion_blend = move_toward(_motion_blend, weight, dt * 6.0)
	_stride_phase = fposmod(_stride_phase + dt * (4.0 + 8.0 * _motion_blend), TAU)
	_idle_phase = fposmod(_idle_phase + dt * 2.1, TAU)
	var step: float = sin(_stride_phase) * _motion_blend
	if speed > 0.12:
		_gait_axis = _gait_axis.move_toward(local_planar_velocity.normalized(), dt * 8.0)
	var pitch: float = -_gait_axis.y * 0.32
	var side: float = _gait_axis.x * 0.24
	_hip_l.rotation = Vector3(step * pitch, 0.0, step * side)
	_hip_r.rotation = -_hip_l.rotation
	_knee_l.rotation.x = maxf(0.0, -step) * 0.31
	_knee_r.rotation.x = maxf(0.0, step) * 0.31
	_arm_l.rotation.x = -step * 0.20 + sin(_idle_phase) * 0.027
	_arm_r.rotation.x = -_arm_l.rotation.x
	_chassis.position.y = sin(_idle_phase) * 0.017 * (1.0 - _motion_blend) + absf(step) * 0.031
