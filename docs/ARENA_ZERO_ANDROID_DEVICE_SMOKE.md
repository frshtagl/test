# Relay 01 Android device smoke test

Test [debug APK artifact 16965728440](https://github.com/frshtagl/test/actions/runs/49726984707/artifacts/16965728440) from [build 49726984707](https://github.com/frshtagl/test/actions/runs/49726984707), exact game snapshot `8257ff15d4c753bdbfa894245231e2fa48e87b4e`.

- Extract `arena-zero-debug.apk` from the ZIP. The build is ARM64, requires Android 7.0+ (API 24), and targets API 36. GitHub lists the artifact as expiring on December 30, 2026.
- This is a debug build, not a Play Store package. This workflow generates a temporary key. If a previously installed build has a different signature, Android will refuse an update. Use a spare test device or, if you choose, back up anything you need before removing an earlier install. Removing an app may erase its local data.
- Archive integrity, package `com.frshtagl.arenazero`, SDK levels and v2/v3 signatures passed in CI. APK SHA-256: `1a609daf2a6f860cdd1bf5fc8e4caf6b9c4e8485a9c1e125d8c5343918c06f6e`. This does not verify play on a device.

| Check | On-device procedure | Pass condition |
| --- | --- | --- |
| First launch | Launch on a supported phone in landscape. Check the south service gate and north sign/console. | No crash or black screen. Arrival cue and landmark labels are legible. HUD and controls stay clear of cutouts and system gestures. |
| Two-thumb controls | Hold the left joystick and drag to look on the right. Repeat while using FIRE, then release both fingers. Try RELOAD, SWAP, JUMP, SPRINT and CROUCH. | Movement and look coexist; release ends the relevant action. Buttons work without covering a vital readout. |
| Wave progression | Clear wave one, tap one upgrade, and wait for wave two. | One selection, no stuck touch, active play returns and the wave-two cue expires into the wave label. |
| Relay Link | In wave two, stand in the north ring at full health if possible. After taking nonlethal damage, try leaving the ring mid-charge; then stay in it for about 2.5 seconds. Return after taking more damage. | Full health doesn't spend the repair; leaving interrupts charge. HUD shows actual HP restored, then ONLINE. Returning doesn't heal twice. |
| Muting and lifecycle | Tap CUES OFF, background and return with a control held, then release. Resume play and check the next wave or upgrade cue. Repeat with CUES ON. | No stuck move/fire, old cue or accidental toggle; visual status is usable with cues off. Record any unexpected behavior. |
| Downed and re-entry | Let a wave down the player. After respawn, play a little, return to the launcher, then force stop and relaunch. | Respawn returns control. A fresh launch begins at wave one with unused Relay Link. |

Record phone model, Android version, build SHA, pass/fail per row, and the shortest reproduction for failures. Only attach screenshots/video if they don't show personal notifications. Note visible stutters separately; don't assign an FPS number without measuring it.

Physical-device results: **not yet recorded**.
