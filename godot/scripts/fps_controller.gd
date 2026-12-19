extends RefCounted
class_name ArenaZeroFPSController

const TUNING: Dictionary = {
	"walkSpeed": 5.6,
	"sprintSpeed": 8.6,
	"crouchSpeed": 3.1,
	"slideStartSpeed": 9.4,
	"slideEndSpeed": 2.8,
	"slideDuration": 0.68,
	"slideCooldown": 1.2,
	"groundAcceleration": 22.0,
	"airAcceleration": 7.0,
	"groundFriction": 20.0,
	"airFriction": 1.6,
	"gravity": 22.0,
	"jumpVelocity": 8.25,
	"sprintDrain": 27.0,
	"staminaRegen": 21.0,
	"staminaRegenDelay": 0.9,
	"crouchBlendSpeed": 10.0,
	"maxDelta": 0.05
}


static func create_state() -> Dictionary:
	return {
		"velocityX": 0.0,
		"velocityZ": 0.0,
		"verticalVelocity": 0.0,
		"height": 0.0,
		"grounded": true,
		"crouchBlend": 0.0,
		"slideRemaining": 0.0,
		"slideCooldown": 0.0,
		"slideDirectionX": 0.0,
		"slideDirectionZ": -1.0,
		"stamina": 100.0,
		"staminaRegenDelay": 0.0,
		"bobPhase": 0.0
	}


static func _approach(value: float, target: float, amount: float) -> float:
	if value < target:
		return minf(target, value + amount)
	return maxf(target, value - amount)


static func step(state: Dictionary, input: Dictionary, delta_seconds: float, speed_multiplier: float = 1.0) -> Dictionary:
	var dt: float = minf(float(TUNING["maxDelta"]), maxf(0.0, delta_seconds))
	var yaw: float = float(input.get("yaw", 0.0))
	state["slideCooldown"] = maxf(0.0, float(state["slideCooldown"]) - dt)
	state["staminaRegenDelay"] = maxf(0.0, float(state["staminaRegenDelay"]) - dt)

	var axis_x: float = clampf(float(input.get("moveX", 0.0)), -1.0, 1.0)
	var axis_forward: float = clampf(float(input.get("moveForward", 0.0)), -1.0, 1.0)
	var axis_length: float = Vector2(axis_x, axis_forward).length()
	if axis_length > 1.0:
		axis_x /= axis_length
		axis_forward /= axis_length

	var forward_x: float = -sin(yaw)
	var forward_z: float = -cos(yaw)
	var right_x: float = cos(yaw)
	var right_z: float = -sin(yaw)
	var desired_x: float = forward_x * axis_forward + right_x * axis_x
	var desired_z: float = forward_z * axis_forward + right_z * axis_x
	var desired_length: float = Vector2(desired_x, desired_z).length()
	if desired_length > 0.000001:
		desired_x /= desired_length
		desired_z /= desired_length

	var horizontal_speed: float = Vector2(float(state["velocityX"]), float(state["velocityZ"])).length()
	if bool(input.get("slidePressed", false)) \
	and bool(input.get("sprint", false)) \
	and bool(state["grounded"]) \
	and float(state["slideRemaining"]) <= 0.0 \
	and float(state["slideCooldown"]) <= 0.0 \
	and horizontal_speed > 2.2:
		state["slideRemaining"] = float(TUNING["slideDuration"])
		state["slideCooldown"] = float(TUNING["slideCooldown"])
		if horizontal_speed > 0.1:
			state["slideDirectionX"] = float(state["velocityX"]) / horizontal_speed
			state["slideDirectionZ"] = float(state["velocityZ"]) / horizontal_speed
		else:
			state["slideDirectionX"] = desired_x
			state["slideDirectionZ"] = desired_z

	var sliding: bool = float(state["slideRemaining"]) > 0.0
	var moving: bool = desired_length > 0.00001 or sliding
	var wants_sprint: bool = bool(input.get("sprint", false)) \
	and desired_length > 0.00001 \
	and not bool(input.get("crouch", false)) \
	and not sliding \
	and float(state["stamina"]) > 0.0

	if wants_sprint:
		state["stamina"] = maxf(0.0, float(state["stamina"]) - float(TUNING["sprintDrain"]) * dt)
		state["staminaRegenDelay"] = float(TUNING["staminaRegenDelay"])
	elif float(state["staminaRegenDelay"]) <= 0.0:
		state["stamina"] = minf(100.0, float(state["stamina"]) + float(TUNING["staminaRegen"]) * dt)

	if sliding:
		state["slideRemaining"] = maxf(0.0, float(state["slideRemaining"]) - dt)
		var progress: float = float(state["slideRemaining"]) / float(TUNING["slideDuration"])
		var slide_speed: float = float(TUNING["slideEndSpeed"]) + (float(TUNING["slideStartSpeed"]) - float(TUNING["slideEndSpeed"])) * progress
		state["velocityX"] = _approach(float(state["velocityX"]), float(state["slideDirectionX"]) * slide_speed, float(TUNING["groundAcceleration"]) * 1.25 * dt)
		state["velocityZ"] = _approach(float(state["velocityZ"]), float(state["slideDirectionZ"]) * slide_speed, float(TUNING["groundAcceleration"]) * 1.25 * dt)
	else:
		var crouching: bool = bool(input.get("crouch", false))
		var multiplier: float = maxf(0.25, speed_multiplier)
		var max_speed: float = (float(TUNING["crouchSpeed"]) if crouching else float(TUNING["sprintSpeed"]) if wants_sprint else float(TUNING["walkSpeed"])) * multiplier
		# Preserve analog stick pressure; full keyboard/diagonal input is still capped.
		var throttle: float = minf(1.0, desired_length)
		var target_x: float = desired_x * max_speed * throttle
		var target_z: float = desired_z * max_speed * throttle
		var acceleration: float = float(TUNING["groundAcceleration"]) if bool(state["grounded"]) else float(TUNING["airAcceleration"])
		var friction: float = float(TUNING["groundFriction"]) if bool(state["grounded"]) else float(TUNING["airFriction"])
		if desired_length > 0.00001:
			state["velocityX"] = _approach(float(state["velocityX"]), target_x, acceleration * dt)
			state["velocityZ"] = _approach(float(state["velocityZ"]), target_z, acceleration * dt)
		else:
			state["velocityX"] = _approach(float(state["velocityX"]), 0.0, friction * dt)
			state["velocityZ"] = _approach(float(state["velocityZ"]), 0.0, friction * dt)

	if bool(input.get("jumpPressed", false)) and bool(state["grounded"]):
		state["verticalVelocity"] = float(TUNING["jumpVelocity"])
		state["grounded"] = false
		state["slideRemaining"] = 0.0

	state["verticalVelocity"] = float(state["verticalVelocity"]) - float(TUNING["gravity"]) * dt
	state["height"] = maxf(0.0, float(state["height"]) + float(state["verticalVelocity"]) * dt)
	if float(state["height"]) <= 0.0 and float(state["verticalVelocity"]) <= 0.0:
		state["height"] = 0.0
		state["verticalVelocity"] = 0.0
		state["grounded"] = true

	var crouching_result: bool = bool(input.get("crouch", false)) or float(state["slideRemaining"]) > 0.0
	state["crouchBlend"] = _approach(float(state["crouchBlend"]), 1.0 if crouching_result else 0.0, float(TUNING["crouchBlendSpeed"]) * dt)
	var speed: float = Vector2(float(state["velocityX"]), float(state["velocityZ"])).length()
	state["bobPhase"] = float(state["bobPhase"]) + dt * (13.0 if speed > 0.25 and wants_sprint else 7.0 if speed > 0.25 and crouching_result else 10.0 if speed > 0.25 else 2.0)

	return {
		"dx": float(state["velocityX"]) * dt,
		"dz": float(state["velocityZ"]) * dt,
		"height": float(state["height"]),
		"moving": moving or speed > 0.25,
		"sprinting": wants_sprint,
		"crouching": crouching_result,
		"sliding": float(state["slideRemaining"]) > 0.0,
		"grounded": bool(state["grounded"]),
		"speed": speed,
		"stamina": float(state["stamina"]),
		"crouchBlend": float(state["crouchBlend"]),
		"bobPhase": float(state["bobPhase"])
	}


static func restore_movement_state(state: Dictionary) -> Dictionary:
	state.clear()
	state.merge(create_state(), true)
	return state
