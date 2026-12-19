extends Node3D
## World-space display only. The arena owns all charge and repair state.

@onready var _status: Label3D = $StatusText
@onready var _fill: MeshInstance3D = $ChargeFill
@onready var _width: float = (_fill.mesh as BoxMesh).size.x
var _shown_percent: int = -1


func _ready() -> void:
	for mesh_node in $BlenderShell.find_children("*", "MeshInstance3D", true, false):
		(mesh_node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func present(unlocked: bool, available: bool, completed: bool, percent: int) -> void:
	var shown: int = 0
	var caption: String = "REPAIR LOCKED\nWAVE 02"
	if unlocked:
		if completed:
			shown = 100
			caption = "LINK ONLINE\nREPAIR USED"
		elif available:
			shown = clampi(percent, 0, 99)
			caption = "SYNC IN PROGRESS\n%02d%%" % shown if shown > 0 else "REPAIR READY\nSTAND IN RING"
		else:
			caption = "REPAIR ON STANDBY\nLINK INACTIVE"
	if caption != _status.text:
		_status.text = caption
	if shown != _shown_percent:
		_shown_percent = shown
		_fill.visible = shown > 0
		if shown > 0:
			var fraction: float = float(shown) / 100.0
			_fill.scale.x = fraction
			_fill.position.x = _width * (fraction - 1.0) * 0.5
