extends RefCounted
## Text-only view of encounter state. This never owns gameplay timers or input.


static func format_line(wave: int, cue_seconds: float, upgrade_open: bool, intermission_seconds: float, respawn_seconds: float, reserve_seconds: float = -1.0, reserve_notice_seconds: float = 0.0) -> String:
	if upgrade_open:
		return "WAVE %02d  //  UPGRADE READY" % wave
	if respawn_seconds >= 0.0:
		return "REDEPLOY  //  %02ds" % ceili(respawn_seconds)
	if intermission_seconds >= 0.0:
		return "WAVE %02d  //  IN %02ds" % [wave + 1, ceili(intermission_seconds)]
	if reserve_seconds >= 0.0:
		return "WAVE %02d  //  REINFORCEMENTS IN %02ds" % [wave, ceili(reserve_seconds)]
	if reserve_notice_seconds > 0.0:
		return "WAVE %02d  //  REINFORCEMENTS ARRIVED" % wave
	if cue_seconds > 0.0:
		return "RELAY 01  //  HOLD THE BAY" if wave == 1 else "WAVE %02d  //  INCOMING" % wave
	return "RELAY 01  //  WAVE %02d" % wave
