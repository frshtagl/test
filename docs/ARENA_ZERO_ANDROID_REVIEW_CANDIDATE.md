# Relay 01 Android test candidate

**Status: source verified, APK not built, test on a phone not started.**

Use [this candidate snapshot](https://github.com/frshtagl/test/tree/e67819af42c8ba051304829513031955653642fd) for the next Android debug export. It pins the source tested with Godot 4.8 plus the updated [robot lineup](art/ROBOT_ROLE_LINEUP.md#pass-2-heavys-plate-shell) and [barricade comparison](art/RELAY_01_ENVIRONMENT_PROOF.md#barricade-comparison).

The [earlier APK](https://github.com/frshtagl/test/actions/runs/49726984707/artifacts/16965728440) contains commit `8257ff15d4c753bdbfa894245231e2fa48e87b4e` and expires December 30, 2026, at 05:31 UTC. It can confirm the original touch controls and Relay Link, but **cannot** verify the updated robot bodies, later environment assets, reserve entrance, restart, or local record. Use that build's [separate checklist](ARENA_ZERO_ANDROID_DEVICE_SMOKE.md).

## Before installation

- Record the source SHA, build run, APK checksum, package ID, and minimum Android version. Require the standard archive and signature checks. If building from a later commit, verify the candidate's runtime tree remains identical or retest the changes.
- Use an ARM64 test phone. Note its model, Android version, display refresh setting, and whether it already has an Arena Zero debug build. Temporary debug signing keys may differ, so do not remove an existing install or its saved data by default.
- Confirm the first session actually has this candidate installed before interpreting any missing features as bugs.

## First ten-minute session

| Priority | Try this | Pass condition |
| --- | --- | --- |
| 1. Launch and touch | Launch in landscape. Move and look together; use the normal buttons, release, then background and return. | HUD stays within the usable display, touch releases cleanly, no black screen or crash. |
| 2. Read the room | From spawn, locate the command bay, the low cover, and the east and west fixtures. Identify each active robot before checking its colour. | Scout's slim frame, Gunner's square shoulders, and Heavy's wide plate silhouette and optic are distinguishable; the cyan floor ring reads as the interaction. |
| 3. Play three waves | Pick one upgrade, try the wave-two Relay Link, then clear wave three without skipping its reserve entrance. | Upgrade accepts one choice; relay repair is single-use; the reserve warning appears before two additions and the upgrade waits for both. |
| 4. Restart and relaunch | At a between-wave upgrade, cancel restart once, then confirm it. After a cleared wave, close and relaunch the app. | Cancel leaves the run intact. Confirm starts wave one and clears upgrades. The best cleared wave remains on relaunch. |
| 5. Look for regressions | Touch the CUES switch, move past both side fixtures, make a barricade disappear, and record visible stutter or severe heat. | No stuck touch, unexpected side-wall blocker or floating cover art. Report visible stutter as an observation, not a frame-rate number. |

Record Pass / Fail / Not Run per row. For failures, include the device, exact build SHA, the shortest reproduction and optional footage without notifications. Only report measured FPS or frame pacing if obtained from a real device, with device, settings and duration recorded.

## Build boundary

The review branch's workflow remains unchanged. A normal code or docs push will not create an APK. No signing settings, default branch, release state or upload destination changed. A fresh debug build requires a separate authorized run or a local export of the pinned snapshot.
