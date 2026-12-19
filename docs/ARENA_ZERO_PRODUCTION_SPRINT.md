# Arena Zero production sprint: Relay 01

**Baseline:** `feature/arena-zero-godot-android` at `1c37caf840e761e5b0bf66c28902aa9d0e56350e`. This is the newer native branch, not the Three.js 2.1 branch. Continue with Godot 4.8, GDScript, landscape Android and desktop mouse/keyboard verification. Keep the browser edition, VTK pipeline, existing PRs and release settings intact.

## Target

One polished FPS slice with a recognizable location and understandable progression, not a full AAA release. **Relay 01** is an industrial communications bay. The player enters on the south side, identifies the relay landmark across the room, survives readable robot waves, and uses between-wave modules to adjust how the run plays. Preserve existing controls, navigation, wave upgrades, and the ability to redeploy. Steel and graphite carry the environment; cyan marks usable spaces and amber marks structural edges. Keep the existing enemy warning colors and don't hide robots behind glow or darkness.

## Work order and exit checks

1. **Baseline and art anchor.** Verify native scene import and smoke suite. Add the first original, reusable environmental asset without adding gameplay collision.
2. **Environment and staging.** Build a consistent modular bay kit (wall trim, service jamb, command console) and a composed approach/reveal. Use few material families, local geometry and separate colliders. Preserve walkable width, spawn clearance, cover and navigation. Confirm the bay remains understandable without reading decorative text.
3. **Encounter readability and progression.** Improve arrival and wave cues, role recognition, intermission choices and meaningful run progression. Keep state deterministic and provide a replay/reset test. Make one change at a time; only add an interaction that can be tested through the actual scene.
4. **Feedback and production art.** Then add original sci-fi audio/FX and high-value visual refinements with usable desktop and landscape touch feedback. For GLB assets, preserve source, provenance, scale, materials and named attachment points. Don't call an unrigged blockout final.
5. **Verification and handoff.** Repeat pinned headless tests plus fresh-game, transition, active combat and respawn tests in the native project. Verify desktop and Android layouts on actual renderers when possible. Record what ran, what didn't, and an evidence link or exact commit. No device FPS claims without a device and measured results.

Scheduled work passes every 30 minutes, 07:30–22:00 PKT on Dec 16, 2026. Adapt to actual findings; close with a recap, not a last-minute change. Keep only small fast-forward commits on `agent/arena-zero-production-sprint`. Review with the Git diff; revert one pass with `git revert <sha>`. No merge, deployment or signing changes.

## Progress log

### 01 — Relay Bay landmark and baseline

- Built `godot/assets/environment/relay_bay_sign.tscn`: an original, reusable wall sign with a steel frame, ceramic caps, recessed graphite face, steady cyan indicator and readable location ID. Five shared-resource meshes plus a built-in-font label. No added textures, lights, shadows, navigation blockers or collisions. Asset provenance is recorded in `godot/assets/README.md`.
- Mounted the landmark on the north wall in the live arena. Added checks that the scene and label instantiate and that the asset adds no collision objects or navigation group.
- Verification: official Godot 4.8 binary checksum checked. Baseline and changed build passed clean headless editor import and `res://tests/headless_smoke.gd`. Eight legacy browser/VTK regression scripts and `scripts/smoke-check.mjs` passed; `git diff --check` clean. No fresh APK, rendered screenshot, or physical-device playtest was performed.
- Next: start the modular service entrance in the existing scene, verify floor clearance from the spawn position and keep the current combat layout unchanged until a rendered test can cover it.

### 02 — Sealed service entrance

- Added `godot/assets/environment/service_gate.tscn`: an editable, original 3.2-metre industrial facade with reusable jambs, door leaves, a threshold, cyan inserts and an amber edge cue. Ten meshes, shared materials/geometry and one world-space label. No dynamic lighting, shadows or physics.
- Installed it on the south wall behind the current spawn. Replaced the overlapping centre visual panel only. The existing south wall collider, spawn, combat layout and navigation data remain authoritative. This is a sealed facade, not an interactive door.
- Clean official Godot 4.8 headless import and gameplay suite, including gate/label load, absence of gate colliders, preserved south wall blocker and four walkable samples between spawn and the gate. Legacy browser smoke and `git diff --check` passed. No rendered screenshot or APK/device run.
- Next: make a distinct first-person arrival beat that teaches the room and the first wave, without trapping the player or blocking the touch HUD. Verify transition and replay/reset behavior before adding new combat rules. A rendered desktop check remains an open gate before judging visual composition.

### 03 — Arrival and wave readout

- The existing top HUD label now shows `RELAY 01 // HOLD THE BAY` on arrival for 3.2 seconds, then the live wave number. Later waves retain their incoming identification for 1.8 seconds instead of losing it on the first processing frame. Upgrade, redeploy and intermission statuses supersede the cue where appropriate.
- `godot/scripts/wave_readout.gd` is presentation only: one existing passive label, no overlay, no camera control, no new input handlers and no change to spawn, movement, weapon or upgrade timing.
- Official Godot 4.8 headless import and gameplay suite passed. Integrated checks cover fresh scene and replay, arrival expiry, upgrade priority, countdown, wave-two cue and expiry, plus non-intercepting input and a respawn-message priority check. Browser smoke and `git diff --check` passed. No rendered layout, touch or device test.
- Next: check the integrated arrival in a rendered desktop session, if available. Then build a second environmental cue at the bay's command end or add a focused accessibility/feedback improvement supported by that check.

### 04 — Command-bay prop and rendered-check attempt

- Built and installed `godot/assets/environment/relay_console.tscn` beneath the north-wall sign. The recessed display and quiet status lamps pair with the south service facade as a second room landmark. Original Godot scene, no external model or texture. Decorative status only; no input prompt, collision or navigation.
- Godot 4.8 headless import and native gameplay suite, legacy browser smoke and `git diff --check` passed. The new test verifies scene and label instantiation, alignment under Relay 01 and absence of collision/navigation blockers.
- Render gate still open: the cloud X server could not open its local sockets. Headless Movie Maker used the dummy texture backend and could not capture a frame. No screenshot, device or layout claims were made; normal headless tests passed separately.
- Next: add an original short non-verbal wave/upgrade cue and a mute/quiet path without changing combat timing, then verify replay, focus and absence of duplicate cues. Continue visual polish once a real renderer is available.

### 05 — Original encounter chimes and in-game mute

- `godot/scripts/encounter_cues.gd` synthesizes short original mono wave and upgrade chimes in memory; no downloaded samples. A quiet single player suppresses stale or duplicate events, stops when muted or backgrounded, and does not replay cues on focus return. Existing visual captions remain sufficient with sound off.
- Desktop **M** (non-repeating key press) and Android **CUES ON/OFF** toggle the session's cue audio. The mobile surface owns the control in the existing touch layout; duplicate contacts do not double-toggle. No gameplay timing, sound settings persistence or combat simulation changes.
- Godot 4.8 headless import and smoke passed, with checks for PCM format, duration and envelope edges, wave wiring, duplicate/muted/unfocused events, and keyboard/touch action routing. Browser smoke and `git diff --check` passed. No claim of audible desktop mix, Android ergonomics, controller support or physical-device focus behavior yet.
- Next: focus on a meaningful gameplay loop increment with a separate test, such as a replayable Relay objective that uses existing wave and upgrade events; keep the standard survival loop intact.

### 06 — Optional Relay Link objective

- In wave two and later, the marker near the north console offers a 2.5-second optional sync and one repair of up to 25 HP per fresh run. The ring and captions show progress, reward and completion; survival and upgrades work normally if the player ignores it.
- The renderer-free state resets incomplete progress if the player leaves the radius or height band, is downed, enters intermission, or the app loses focus. A long frame cannot skip the charge. A separate clamped player repair cannot revive a downed player or exceed their current maximum.
- Original `godot/assets/environment/relay_link_marker.tscn` has a low-segment torus and label, no collision or navigation. Logic is in `godot/scripts/relay_link.gd` and the existing arena/controller; no new input binding.
- Godot 4.8 clean headless import and gameplay smoke passed, including early availability, walkable marker, uninterrupted charge, reset conditions, reward capped and consumed once, and fresh scene reset. Legacy browser smoke and `git diff --check` passed. Visual readability, combat balance and native touch remain unverified.
- Next: verify the scene and control layouts where possible; improve completion feedback without adding a modal, and consider a real run-restart affordance with tests before adding more progression.

### 07 — Relay repair standby and result feedback

- The north ring no longer spends its one-use repair while the player is at full health. Its marker and existing HUD explain that the repair is on standby. A successful sync shows the health actually restored (in the same whole HP as VITALS) for 2.4 seconds, then returns to the online state. Backgrounding clears the temporary notice. No added control, modal, scene or combat tuning.
- Verified on official Godot 4.8: headless editor import and native gameplay suite cover waiting more than a full charge at full health, then receiving a 12 HP capped repair, seeing the exact result, and returning to ONLINE without a second repair. Legacy browser smoke and diff hygiene also passed. No new renderer, APK or physical device check.
- Next: implement an explicit confirmed restart or build a new original production asset; keep the review-branch cadence and native tests.

### 08 — First review-branch Android debug APK

- Branch-only trigger commit `8257ff1` launched [GitHub Actions run 49726984707](https://github.com/frshtagl/test/actions/runs/49726984707). It only matches changes to the Android debug workflow file on the review branch; ordinary game commits do not trigger another APK build. No PR, deploy, release signing or main changes.
- The exact snapshot exported and uploaded an ARM64 debug APK. Confirmed archive integrity, Android API 24 minimum and 36 target, package ID and v2/v3 signatures in the successful job. [Download the artifact](https://github.com/frshtagl/test/actions/runs/49726984707/artifacts/16965728440); follow the [physical-device smoke checklist](ARENA_ZERO_ANDROID_DEVICE_SMOKE.md). This is not a device test or FPS claim.
- This pass changes documentation only. Next: keep the APK snapshot reproducible while improving replay or original assets on the review branch.

### 09 — Distinct robot rear silhouettes

- Replaced the generic rear box with original, editable native scenes: a Scout fin, paired Gunner cassettes and a broad Heavy pack with two horizontal status bars. Shape as well as color distinguishes each role. Three to five simple meshes per pack, mirrored pieces share geometry, no lights, shadows or physics. This is a visual iteration, not a rig or animation pass.
- Mounted under the existing enemy visual transform. Controller, enemy health and attack behavior, collision and combat hit-zone code are unchanged. The existing Android APK remains the earlier exact snapshot, not a build of these assets.
- Official Godot 4.8 editor import and headless gameplay tests cover live role mounts and visual-only nodes. Browser smoke and whitespace checks also passed. Side/rear readability and cost on a physical device still need a rendered run.
- Next: implement and verify the replay flow, then consider previewing silhouettes before advancing to a full character rig.

### 10 — Confirmed restart between waves

- Added **Restart Run** to the shared upgrade screen. **Keep Run** restores the same upgrade choices; **Start Again** loads a fresh arena, wave one, clean upgrades and an unused Relay Link. Only the current session's cue mute choice carries across. The outgoing scene stops its cue audio before disposal. Clearing a wave still leads to the same upgrade and countdown when restart is not used.
- The upgrade screen releases held touch actions and suspends gameplay input. Desktop frees the pointer during the menu and restores its previous mode when play resumes. Backgrounding disarms an unconfirmed restart. No new binding or control over the combat HUD.
- Official Godot 4.8 headless editor import and gameplay smoke passed, including a real SceneTree reload, cancellation, blocked unarmed confirmation, held-touch release and fresh run state. Browser smoke and diff checks passed. APK snapshot 8257ff1 predates this change. Desktop pointer/touch behavior still needs a rendered playtest.
- Next: broaden device-ready presentation or encounter variety without rebuilding the published APK unless requested.

### 11 — Live environmental relay display

- The north console now mirrors the existing objective instead of showing permanent standby: locked in wave one, on standby or ready, syncing with numeric progress, and repair used. A compact left-to-right bar pairs with the text, so color alone isn't required. Original scene gains just two box meshes with no lights, shadows or collision.
- `relay_console_display.gd` only presents state. The existing zone, repair limit, damage rules and HUD results remain authoritative. There is no new interaction or frame-by-frame animation when state is unchanged.
- Godot 4.8 editor import and headless smoke checks verified locked and full-health states, live 50% fill, leaving the ring, and used state at full health. Legacy browser smoke and diff checks passed. Readability in motion, Android visuals, and new APK export were not validated in this pass.
- Next: add a more substantial encounter or scene increment, keeping the first test APK snapshot separate from later branch commits.

### 12 — Two-stage third wave

- Wave three keeps its seven existing robots and role mix, but starts with five. When two or fewer opening robots remain, a two-second warning announces the reserve Scout and Gunner. The reserve group enters once and the normal upgrade opens only after both groups are defeated. Other waves retain their normal composition and flow.
- The reserve placement prefers existing walkable points clear of the player and active robots, checking them in deterministic order. There is no added AI, weapon behavior, objective reward or arena collision. HUD warning and arrival lines use the existing label and preserve priority for redeploy and upgrades.
- Official Godot 4.8 headless suite exercises the real wave-three transition, trigger threshold, immediate first-group clear, warning and expiration, reserve positions, one-time spawn and final upgrade. Also checked browser smoke and diff hygiene. No new APK, device balance or pacing assessment.
- Next: consider a visual cue at reserve entry points or an optional distinct arena beat, after checking the existing wave three behavior on a rendered client if one becomes available.

### 13 — Reinforcement warning in the room

- Added a pair of original wall annunciators on the north and south sides. Their steady amber inserts and text appear only while wave-three reserves are inbound. These are general room warnings, not spawn markers; they add no light nodes, shadows, collision, flashing or input.
- A short original descending cue plays once at countdown start using the existing cue mute and focus controls. The existing HUD countdown and arrival text remain available without audio. No change to wave timing, reserve selection, or reward.
- Godot 4.8 native smoke now checks exact ordering and suppression of the chime, steady alarm visibility with audio muted, and clearing both alarms at deployment. Clean headless editor import, legacy browser smoke and diff checks passed. No rendered visibility, speaker mix, physical-device playtest or new APK was verified.
- Next: shift from this encounter's feedback to a different gameplay or scene milestone; keep the existing APK snapshot for device comparison.

### 14 — Local best wave record

- The upgrade screen shows the highest fully cleared wave and flags a new saved record. The value is one versioned integer in private Godot app storage; no account, leaderboard, telemetry or resumable run. Restart still drops current-run progress without clearing the best.
- Only a fully cleared wave updates the record, never the gap between reserve groups. A same/lower wave cannot replace a higher value. Saves stage a small file before replacing the previous record, and malformed, missing or unavailable storage does not block play. A failed write is labeled NOT SAVED during that run.
- Godot 4.8 headless tests exercise the actual wave-one and wave-three UI, reserve gap, write/readback through a fresh record instance, lower-wave rejection, and invalid or unwritable test paths. Browser smoke and diff hygiene also passed. No new APK or device storage test.
- Next: prototype a larger presentation or gameplay milestone; keep the separate debug APK snapshot unchanged.

### 15 — West coolant bay landmark

- Dressed the otherwise unmarked west wall with an original 2.65-metre coolant bank. W-02 has paired graphite-blue cylinders, amber collars, short cross-pipes and a compact label, giving this side a distinct silhouette from the north console and south service gate. The assembly uses eleven small meshes and one label; paired details share mesh resources.
- The entire assembly stays within 0.45 m of the west wall. No new physics, navigation blockers, dynamic lighting, textures, or game behavior. The status lens is decorative; this is not another interactable.
- Godot 4.8 headless checks load the live instance and verify heading, wall-side bounds, shadow flags, and three adjacent walkable samples. Browser smoke and diff checks likewise passed. No rendered composition, device performance or new APK was claimed.
- Next: consider making the opposite side distinct, or a verified visual capture that shows how these landmarks read together.

### 16 — Articulated Scout body, first pass

- Replaced the Scout's generic blockout with an original angular chassis, cyan sensor visor and 17-part articulated model. It retains the earlier back pack. Gunner and Heavy have not been rerigged.
- Named hip, knee and shoulder pivots drive a subtle idle and directional stepping using actual planar displacement. The rig has no root motion, hit rules or collision. The existing Scout's dimensions, health and telegraph stay authoritative, and chest damage tint is per instance.
- Godot 4.8 headless import and live-scene tests verified the model mounts, independent materials, idle/stepping/settling and unchanged hit zones. Browser smoke and diff checks passed. No rendered gait review, authored skeletal GLB, device animation test or APK export. This is the first animated character pass, not a final production asset.
- Next: use the available Blender CLI to check the silhouette and prototype a reusable DCC skeletal export, or capture rendered evidence before expanding to the other robot roles.

### 17 — Reproducible Scout art proof

- Exported the actual live Scout visual subtree in two static poses from Godot 4.8, with all 20 mesh nodes including the rear pack, then rendered front stride and rear idle views in Blender 4.3.2. [Images, reproduction instructions, and review notes](art/SCOUT_STUDIO_PROOF.md) are in the repo. Both images were inspected.
- The visor and rear spine distinguish the two angles, but the render exposed a floating-head gap and boxy shoulders and boots. Start the next art pass at the neck bearing and sleeve/boot edges, not another archetype.
- Clean Godot import and gameplay suite, browser smoke, and diff checks passed. This is an offline render of runtime geometry with review lighting, not a game screenshot, continuous-animation review, skinned rig, device run, or new APK.

### 18 — Scout machined armour pass

- Closed the visible helmet gap with a tapered neck bearing. Added shoulder guards and replaced the flat boots with shared bevel-cut armour. The new original OBJ is reproducible from its Python source, with 24 geometric vertices, 44 outward-wound triangles and two incident triangles per edge. Only three mesh nodes were added to the body; the four armour mounts share one mesh.
- The live Godot test verifies that the bearing overlaps both helmet and torso bounds, and that the shoulder plate and boot share the imported mesh. Idle and gait, hit zones and other archetypes remain unchanged. Official Godot 4.8 import and native smoke, generator reproducibility, legacy browser smoke and whitespace checks passed.
- New front/rear studio stills are under [Scout proof pass 2](art/SCOUT_STUDIO_PROOF.md#pass-2-neck-and-armour), kept separately from the first pass. They show 23 actual live mesh nodes including the detachable pack. No gameplay render, device run or APK export.

### 19 — Relay 01 environment proof

- Exported the real arena subtree with 92 visible mesh nodes and two review cameras, then rendered an eye-height command-bay view and an overhead layout in Blender 4.3.2. [Preview and repeatable commands](art/RELAY_01_ENVIRONMENT_PROOF.md). Inactive nodes are pruned only from the static export for Blender compatibility.
- The view supports the north relay/ring sightline, and reveals that the east wall and central cover still lack distinct detail. Geometry is exact; Blender review lighting is not the native renderer. No player HUD, game labels, animation, phone test or APK export.
- Official Godot 4.8 editor import, static export, headless gameplay smoke, legacy browser smoke and diff hygiene passed. Runtime game files are unchanged.

### 20 — East signal rack

- Mounted the original E-03 signal rack on the east wall to break up the blank wall seen in the environment proof. Three repeated signal cassettes and muted amber rails distinguish this service fixture from the cyan Relay Link. This is backdrop dressing, not a new objective.
- Fourteen native mesh nodes share seven mesh resources. Geometry extends less than 0.46 m into the room, with no colliders, nav blockers, dynamic lights, or shadows. Verified the live scene, inward orientation, bounds and three side-lane navigation samples on Godot 4.8; native smoke, browser smoke and diff checks passed.
- No new render, Android build, or phone test. Keep the prior arena proof as a dated baseline; next, capture the new rack in context or refine cover readability without expanding hit or movement bounds.

### 21 — East rack visual proof

- Exported the actual arena at `d3edd78` and added a reproducible eye-height [east rack render](art/RELAY_01_ENVIRONMENT_PROOF.md#east-service-wall-second-pass). The three amber-edged bays read as a single service prop; the wall still looks sparse, but central cover is the higher-value next art pass.
- Godot 4.8 import, static export and headless smoke passed, as did browser smoke and whitespace checks. The inspected 880 × 495 Blender image is a mesh study with review lighting. No gameplay files were changed and no APK or phone run was performed.

### 22 — Segmented barricades

- Replaced the plain faces of the four destructible crates with an original kit: recessed steel faces, centre seams, a ceramic top strip, and the original frame with its damage tint. The same five-piece trim scene scales to all four crate sizes.
- Visuals fit within the unchanged collider and disappear when their parent frame is hidden on destruction. No change to damage, obstacle registration or encounter rules. Godot 4.8 import and live regression tests confirmed fit, intact/critical visibility, disappearance on destruction and removal from navigation. Legacy browser smoke and diff checks passed.
- No new APK, render or device check. Next: inspect cover in an eye-height render against the original arena proof before adding any more trim.

### 23 — Controlled barricade art comparison

- Rendered the scenes before and after the barricade pass from the same eye-height camera and review lighting. The [comparison](art/RELAY_01_ENVIRONMENT_PROOF.md#barricade-comparison) shows the front seams and amber top edges at a glance, with no material change to the overall silhouette. The geometry exports had 106 and 126 visible mesh nodes respectively, as expected for four five-piece kits.
- Both static exports, current Godot headless smoke, browser smoke, and diff checks passed. Runtime game files, APK and device verification are unchanged. Prioritize a distinguishable Gunner or Heavy body next rather than another unchanged-lighting render.

### 24 — Gunner body, first pass

- The live Gunner now has an original 15-piece body: bronze slab shoulders, a low wedge helmet with paired amber optics, dark chest plate and reinforced boots. It shares the Scout's original chamfer mesh resource, but not the Scout's shape or gait. The Gunner's cassette pack, telegraph and existing game rules stay in place; Heavy is still a blockout.
- Clean Godot 4.8 import and gameplay smoke, legacy browser smoke and diff checks passed. Integrated checks verify the fixed mesh count, shared optics, absence of lights and bodies, and that the helmet matches the original targeting center without resizing the movement capsule. The check caught a 4 mm helmet offset, corrected before publishing.
- No new animation, in-game lighting review, APK or physical device test. Next: judge Gunner versus Scout and Heavy together under identical review lighting and decide if the new Gunner shape reads clearly without relying on colour.

### 25 — Matched robot lineup

- Exported the live wave-one Scout, Gunner and Heavy visual trees at their relative runtime scale and inspected the [neutral studio lineup](art/ROBOT_ROLE_LINEUP.md). Blender verified 59 mesh nodes across the actual three subtrees; no substitutions. Scout and Gunner read as distinct forms. Heavy's round blockout hides the middle of its visor and is the next body to replace.
- Godot 4.8 import, static export and gameplay smoke, browser smoke and diff checks passed. This commit changes only review tooling and evidence. No gameplay capture, phone test or APK export.

### 26 — Heavy shell and face-cue correction

- Replaced the round Heavy blockout with an original wide 18-piece plate shell. Layered shoulder ribs and broad treads keep the role visibly larger; a vertical red optic sits in front of the shield helmet instead of inside the old sphere. Scout and Gunner remain unchanged.
- Godot 4.8 import, headless gameplay smoke, legacy browser smoke and diff checks passed. Live tests confirm the optic clears the helmet locally, the helmet stays centred on the original hit zone, and the capsule dimensions and role pack are unchanged.
- No new animation, render, Android export or phone test. Update the role-lineup renderer for the new Heavy mesh count, preserve the historical image, and compare the updated result under the same lighting.

### 27 — Heavy lineup verification

- Reran the matched [role lineup](art/ROBOT_ROLE_LINEUP.md#pass-2-heavys-plate-shell) with 70 source meshes. The full red optic is now visible; the frontal shoulder silhouette stays noticeably wider than the other two robots. Kept the old image for comparison.
- Godot 4.8 import, static export and gameplay smoke, plus browser smoke and diff checks passed. Only proof tooling and review assets changed. The installed APK predates the three updated bodies; no device or lighting result is implied.
- Next priority: stage a locked review snapshot and a short acceptance checklist for the first fresh Android test, rather than increasing mesh counts before measuring.

### 28 — Pinned Android handoff

- Pinned `e67819a` for the next debug export and added the [candidate acceptance checklist](ARENA_ZERO_ANDROID_REVIEW_CANDIDATE.md). Separates the earlier installable build from the later source and calls out checks for robot readability, reserves, restart and local records.
- Rechecked the earlier APK artifact metadata: exact commit `8257ff1`, available through December 30 at 05:31 UTC. Docs only; no new workflow run, signing changes or device tests.

### 29 — Final source regression pass

- From a clean checkout at `fd789f1`, the checksum-verified official Godot 4.8 editor import and native gameplay suite passed. JavaScript syntax, all ten browser/legacy scripts (including three VTK mesh validations and the desktop Node pathfinding benchmark), and base-to-tip whitespace checks passed. The benchmark is not an Android performance result.
- Confirmed that the pinned Android candidate `e67819a` and the checked source have identical runtime files and workflow, and that legacy `src/`, `scripts/`, `assets/vtk/` and `tools/vtk/` still match the sprint baseline. This entry changes documentation only. No new APK, native renderer run or physical-device result.
