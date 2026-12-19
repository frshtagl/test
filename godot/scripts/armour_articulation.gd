extends Node3D
## Poses the existing rigid robot pieces in local space. Never moves collision.

var _leg_l: Node3D
var _leg_r: Node3D
var _phase: float = 0.0
var _blend: float = 0.0
var _heavy: bool
var _frame: Node3D
var _recoil: float = 0.0
var _barrel: Node3D
var _muzzle: Node3D
var _barrel_z: float
var _muzzle_z: float
var _brace: float = 0.0


func bind(armour: Node3D, heavy: bool, barrel: Node3D, muzzle: Node3D) -> void:
	_frame = armour
	_heavy = heavy
	_barrel = barrel
	_muzzle = muzzle
	_barrel_z = barrel.position.z
	_muzzle_z = muzzle.position.z
	_leg_l = _build_leg("Left", -1.0)
	_leg_r = _build_leg("Right", 1.0)


func _build_leg(side: String, sign_x: float) -> Node3D:
	var joint := Node3D.new()
	joint.name = side + "HipServo"
	_frame.add_child(joint)
	joint.position = Vector3(sign_x * (0.221 if _heavy else 0.176), -0.31, 0.015)
	var pieces := ["Greave", "Tread", "ToeCap", "GreaveShield"] if _heavy else ["Shin", "Boot", "ShinGuard", "ShinNotch"]
	for suffix: String in pieces:
		var piece := _frame.get_node_or_null(side + suffix) as Node3D
		if piece != null:
			piece.reparent(joint, true)
	return joint


func animate_pose(delta: float, motion: Vector2, speed: float, telegraph: bool, fired: bool) -> void:
	if delta <= 0.0 or not motion.is_finite():
		return
	var stride := 0.19 if _heavy else 0.33
	var gain := clampf(motion.length() / maxf(0.1, speed), 0.0, 1.0)
	_blend = move_toward(_blend, gain, delta * 5.0)
	_phase = fposmod(_phase + delta * ((4.7 if _heavy else 6.8) + 5.0 * _blend), TAU)
	var step := sin(_phase) * _blend
	var travel := motion.normalized()
	var pitch := -travel.y * step * stride
	var roll := travel.x * step * stride * 0.50
	_leg_l.rotation = Vector3(pitch, 0, roll)
	_leg_r.rotation = -_leg_l.rotation
	_leg_l.position.y = -0.31 + maxf(0.0, step) * 0.042
	_leg_r.position.y = -0.31 + maxf(0.0, -step) * 0.042
	var brace_target := -0.042 if telegraph else 0.0
	_brace = move_toward(_brace, brace_target, delta * 0.6)
	_barrel.rotation.x = _brace
	_recoil = (0.105 if _heavy else 0.075) if fired else move_toward(_recoil, 0.0, delta * 0.50)
	_barrel.position.z = _barrel_z + _recoil
	_muzzle.position.z = _muzzle_z + _recoil
