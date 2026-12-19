extends RefCounted
## One optional charge per scene; out-of-zone time never banks progress.

const CHARGE_SECONDS: float = 2.5
const RADIUS: float = 1.5
const REPAIR_HP: float = 25.0
const MAX_STEP: float = 0.25

var charge: float = 0.0
var completed: bool = false


func step(delta: float, eligible: bool, offset: Vector3) -> bool:
	if completed:
		return false
	if not eligible or not offset.is_finite() or absf(offset.y) > 0.65 or Vector2(offset.x, offset.z).length_squared() > RADIUS * RADIUS:
		charge = 0.0
		return false
	if not is_finite(delta) or delta <= 0.0:
		return false
	charge = minf(CHARGE_SECONDS, charge + minf(delta, MAX_STEP))
	if charge + 0.0001 < CHARGE_SECONDS:
		return false
	charge = CHARGE_SECONDS
	completed = true
	return true


func percent() -> int:
	return floori(charge / CHARGE_SECONDS * 100.0)
