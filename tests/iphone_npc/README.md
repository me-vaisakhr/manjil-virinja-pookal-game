# Kadavu · iPhone school and district residents

[School walkers](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-npc/?variant=LANE&walk=1) · [Clothing steps](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-npc/?variant=CUT&walk=1) · [District walk](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-npc/?variant=NEAR&walk=1) · [Field warm-up](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-npc/?variant=WARM&walk=1) · [School road](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-npc/?variant=SCHOOL&walk=1) · [District only](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-npc/?variant=NPC&walk=1) · [Phase 3 All control](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-npc/?variant=BASE&walk=1) · [Manual](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-npc/?variant=LANE&walk=0)

Run in landscape and keep the game visible. The walk stops for traffic and at the school office before heading north. The countdown follows game time and can run slowly under load. Wait for **Done ✓**, then tap **Results → Copy details**. Every automatic test requires a completed walk and 90 seconds in the foreground. In LANE, CUT and NEAR, keep the game visible and leave the controls alone during **Waiting for NPC**. The test waits at the fields for the first district model to finish. If none arrives by 170 game seconds, it shows **No NPC**. Copy the report in either case. Compare runs on the same phone under similar conditions.

The builder checks the Phase 3 All pack against `e54666adab4ce222`. The eleven variants share the Phase 3 All flags, disposable save, extended walk to the fields and measurements. Only this iPhone test page receives the patch. Desktop and the regular game keep the released pack.

| Variant | Changes |
| --- | --- |
| SHADER (default) | HOME plus paused cycling, dent, scrape and riverside shader samples |
| GUARD | SHADER with dent and scuff rendering disabled, retaining physical damage and repairs |
| RADAR | SHADER with the retained map enabled while cycling |
| HOME | LANE plus staged adult household template builds and shader fingerprints |
| LANE | CUT with jointed walking pupils and at most two close-ups on the street |
| CUT | NEAR with separate steps for the upper body, including each pair of cloth poses |
| NEAR | WARM plus a camera-dependent district radius and eight steps for each new district model |
| WARM | SCHOOL plus a paused draw of sunlit rice and the paddy bank during loading |
| SCHOOL | District range check and lighter models for the after-school team |
| NPC | District range check with the original school models |
| BASE | Phase 3 All with the original district and school models |

## WebGL loss during manual cycling

[Guard](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-npc/?variant=GUARD&walk=0) · [Radar](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-npc/?variant=RADAR&walk=0) · [Shader control](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-npc/?variant=SHADER&walk=0) · [Homes control](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-npc/?variant=HOME&walk=0)

Open one link at a time in landscape. Keep auto walk off. Mount the bicycle by the tea shop, leave the controls alone for five seconds, then take the same route and camera turns. Copy **Results → Copy details** after a loss or at least 90 foreground seconds. Copy each report before starting the next test. The automatic route stays on foot and misses this sequence.

Two HOME losses occurred after 77.4 s and 19.8 s of foreground play. The longest shader checks were 877 ms and 19 ms. Both logs show the bicycle spawn followed by new vehicle programs. Peak graphics memory differed by about 53 MiB. The logs alone identify neither a memory limit nor a specific failing draw.

SHADER `85bb773dc6aef984` lost WebGL after 8.3 foreground seconds, about 3.46 seconds after mounting. The longest cycling check took 604 ms during loading. No cycling programs linked during play, and the trace recorded no hits, damage grids or damage uploads. Before the bicycle moved, the reported primitive count rose from 874,364 just before mounting to 1,243,637. The ride camera pulls back and turns during this interval. The report cannot identify the cause of the reset.

* SHADER draws the ride materials with sun and then a local lamp during paused loading. It also primes reeds and lilies outdoors. This can increase load time. Compare startup and play counts in `shaderLinks` against HOME.
* GUARD skips the deformation texture, dent and paint transfer passes including their warm-up. It keeps the mechanical impact records, rebound, damaged wheels, glass and hinges. Compare `lastHit`, `bikeDamage`, `damagePanels`, `dentGrids` and `play.latticeUploads`. The latter counts uploads matching the 7 × 60 RGBA half-float texture shape. Other textures with that shape would also count.
* RADAR retains the 46 m bicycle map. The chase camera keeps turning slightly towards the bicycle heading even at rest. The disc now tolerates less than 0.05 logical pixels of rotation at its rim relative to its last draw. Movement, compass visibility changes and rerouting still invalidate it. Existing alert, marker and target exclusions still apply. Compare `bikeMapDraws` (disc rebuilds), `bikeMapReuse` (cache hits) and `bikeMapDirect` (original drawing path) while stopped on the bike. Continuous riding may still cause redraws. The older `radarReuse` total includes walking.

The 24 Hz camera interpolation test with a 15 Hz HUD produced 270 redraws in 18 seconds with the original RADAR code. With the heading tolerance, the same stationary test produced 25 redraws and 245 reuses. This measures map invalidation in headless Godot. WebGL stability still needs device testing.

GUARD and RADAR branch independently from SHADER. Compare either to SHADER to vary one feature at a time. A single completed ride cannot establish a fix. The short loss report includes up to five seconds of recent windows in `crashWindows` and the browser status message when available. `mode` identifies the player's actual movement. `vehicle` tracks the last fleet repaint.

Read `crashWindows.columns` for the available measurements, including camera distance in metres (`viewDistance`), draws, primitives and framebuffer deletions. In compact checkpoints, constant board and district counts appear only in the first row. Full log retains all sampled fields.

## Reading foreground results

The NEAR phone trace reported 7.7 FPS and a 342,120 ms peak. Two trips away from the page took 372,846 ms. They overlapped two timing windows in the final segment. The automatic route through the turn was unaffected and covered 2,075 frames in 85.246 seconds (24.3 FPS).

All eleven variants now use only complete Godot windows inside an uninterrupted visible interval after controls are enabled. A draw can return while the document is already visible and the foreground event is still pending. The report waits for both signals. A long stall during uninterrupted play still counts. The JSON separates `hiddenMs` from `foregroundMs` and records skipped windows in `excludedWindows`. The run average uses the frame count and duration of accepted windows. Lifetime WebGL counters still include all recorded transfers.

## HOME: adult household construction

LANE reached 242 foreground seconds with the route complete, 23.5 FPS run average and 16 frames over 150 ms. The 708 ms and 627 ms stalls included unclassified shader status checks of 602 ms and 460 ms; several other stalls coincided with 195–256 ms household work. Peak graphics memory was 427.78 MiB (396.89 MiB buffers). This is the reference, not an A/B result for HOME.

HOME adds `--lab-home` to LANE. Only the adult household template cache is changed. It assembles one hidden template across process frames with a separate mesh batch and random stream. It requests a model inside the existing visibility radius, or up to 6 m ahead when the player is actually approaching it. It does not fill the cache when the player is standing still outside the range. Finished templates retain the original cache keys, profiles, clothing, meshes, and clone semantics. An urgent market or boarding request still builds synchronously if needed; that fallback is measured. The partial rig never enters the visible cast. The model may appear later than before if several new styles are needed together. It does not reduce the final geometry budget and is not a memory-leak fix.

Look for `homeBuilt` (completed staged templates), `homeParts` (steps), `homeSync` (synchronous cold cache misses, including child or travel requests), `homePending` (0/1), `homePartMs` and `homePart` (longest stage and its name). The shader monitor now fingerprints unknown programs using their source hashes, retaining no source or extra GL objects. `shaderKey` and `shaderDefines` identify a slow unclassified call in the stall report; `recentShaders` includes keys for recent unknown compile/link attempts. These identifiers help isolate the shader before a targeted warm-up. HOME does not claim to eliminate the two shader stalls.

After the same auto walk, wait for the district NPC (or timeout), then manually return toward the western homes to exercise adult households, as in the LANE reference. Capture the full results after roughly 240 foreground seconds. Compare the same route segments, household work, number of slow frames, and memory trend. The original LANE arm remains selectable. Do not treat the test as a production release until iPhone QA passes.

## School walkers at the traffic stop

CUT on iPhone lost WebGL in the traffic segment. At the last sample, 25.558 game seconds, neither the campus roster nor any district residents had started building. Between 8.058 s and 25.558 s, household builds rose from 4 to 17 and graphics buffers rose from 324.4 to 367.6 MiB. All nine of the longest reported stalls included 167–211 ms of household work. The report does not establish why WebGL stopped.

The native replay reproduced the stop near (−1.52, −3.53) when requesting 24 Hz after two initial 30 Hz ticks. Requesting it after one tick reproduced the earlier stop near (−3.36, −1.97). The small difference puts many scheduled walking routes within 5 m of the player. CUT creates a full body at that threshold and keeps a hidden template for every new style.

LANE adds `--lab-lane` to CUT. It keeps the same controls, routes, school timetable and bus riders. Distant pupils still use shared meshes. Walking pupils now get an articulated model at the usual transition. If the player or camera comes within 3.5 m, a five-step job builds a detailed body without caching a template. This check uses actual positions after pedestrians have made room for traffic. Two detailed street slots are available, including unfinished work. Moving 5.5 m away releases detail when safe. The swap preserves the same root, school bag, stride and conversation. Road reactions and recovery can postpone the swap.

In the native traffic replay, two pupils stepped closer while avoiding obstacles. Both temporary close-ups were released before the 25.558 s checkpoint.

| Measurement | CUT | LANE |
| --- | ---: | ---: |
| Pupils present, same IDs | 25 | 25 |
| Cumulative full household builds | 17 | 5 |
| Cached child templates | 10 | 1 |
| Unique vertices in pupil meshes and cached child templates | 341,387 | 59,815 |

This count includes hidden templates and counts shared meshes once. It does not predict iPhone graphics memory or FPS. Compare the position, `rigBuilds`, `buffers` and frame gaps during traffic. The LANE report also includes the cumulative number of articulated walkers created (`laneBuilt`), current number present (`laneActive`), current number with full detail (`laneFull`), cached child templates (`laneTemplates`) and the longest individual walker build or upgrade step (`laneMs`). The summary shows peak values.

## Field shaders on the school road

Both NPC and SCHOOL lost WebGL at 39.067 game seconds on the iPhone, around (−2.42, −12.76). In SCHOOL, all twelve campus actors were light and the last window reported 7 ms of school work. The engine checked one shader for 178 ms with no link recorded in that window. A context loss can also interrupt a check that is already in progress. The timing alone cannot establish the cause.

At 725 × 331, a local WebGL replay of SCHOOL at 24 Hz after the initial 30 Hz tick matched the sequence of 308 earlier program links. Five navigation programs and six paddy bank programs first linked around 38.5 s. Program 309 at 39.067 s drew 180 rice clumps with 42 indices each. The village already had an instanced crop program with local lighting, but this field uses sunlight without a nearby lamp.

In WARM, `--lab-field-sun` briefly raises the paused camera above the local lights before the normal distance ramp. One small coloured instance uses the shared rice mesh and wind material. A small quad uses the existing bank material. The camera returns to its exact transform and both samples are freed before the ramp continues. This adds a loading frame. It leaves the field geometry, gameplay camera, character schedules and route unchanged.

Compare WARM and SCHOOL. Look for **Sunlit rice links** in the report. On the tested route WARM should show one link during loading and zero during play. The counts record calls to link a program. The compact JSON includes `fieldLinks` and the last nine compile or link attempts in `recentShaders`, even if a frame stops before its next sample. Each attempt includes the status and check time when the engine requests it. These labels use source markers and can vary across renderers. The monitor retains no shader text and makes no extra graphics queries.

## School approach

The phone lost its WebGL context before the first district event. At 39.067 s the 24 Hz native replay had twelve hidden school actors. In NPC they generated seven more household templates. The same replay in SCHOOL generates none. The counts measure geometry prepared on the approach. Use the phone's report to compare graphics buffers, stalls and WebGL stability.

`--lab-school` requires `--iphone-start` and the small after-school roster. Keep the twelve players and coach on the same schedule with individual profiles, articulated models and equipment. Start a detailed body within 5 m of the player or camera, in five steps with one step per rendered frame. Retain at most three detailed after-school bodies. Release them beyond 9 m or on departure, keeping an injured actor's model until it can safely change. A very close character can replace one outside 5 m. If all three detailed characters are nearby, others keep their lighter appearance. Regular lessons can still load the full class.

Look for `campusLight` and `campusFull` at the school checkpoint. The counts include hidden models. Upgrades should only start as the player or camera gets close. `campusUpgrades` counts completed upgrades, `campusParts` counts steps including interrupted jobs and `campusPartMs` measures the longest step in each window.

## District approach

WARM on iPhone reached the fields and ran for 239 foreground seconds with one sunlit rice link during loading and none in play. During manual exploration at 181.633 game seconds, a 366 ms frame included 320 ms building district/112 at 63.7 m. The camera far plane was 24 m. At 61° vertical field of view and 725 × 331, the farthest corner was about 42 m away. Five longer stalls coincided with program checks, including an 838 ms riverbed call. NEAR leaves those shaders unchanged so the district change can be measured separately.

BASE loads a resident within 116 m. NPC, SCHOOL and WARM use a minimum of 64 m. NEAR requires all three switches `--iphone-start`, `--lab-district` and `--lab-near`. It estimates the far corner from the outdoor distance setting, field of view and viewport aspect ratio. It adds 8 m for movement during construction, rounds up and clamps the result to 50–116 m. The two tested outdoor settings of 24 m and 32 m give 50 m and 64 m. Inside the normal district search area, either the player or the camera can bring a resident into range. A further 16 m separates arrival and retirement. Tracked or injured residents keep their bodies.

NEAR still advances each timetable without a body. When a resident approaches and no compatible model is available, it assembles one hidden model over eight draws. The steps cover the upper body, facial skin, eyes, mouth, hair, lower body, fitted clothing and skin, and umbrella. Each step restores the shared builder and random state. Only the complete model joins the cast. A resident who leaves range, goes off duty or loses a safe arrival point abandons the job. The game can also reuse a newly freed model. Multiple physics ticks cannot advance construction twice in a single drawn frame.

### Clothing steps

On the NEAR phone walk, the first district resident reached the fields after 131 game seconds. The eight steps took 286 ms of work in total. The 137 ms torso step coincided with a 184 ms frame. The player was 67.1 m away at completion. That build recorded only player distance.

CUT adds `--lab-cut` to NEAR. It keeps the same range, timetable and final models. A private batch holds the unfinished bodice, trim and any cotton or free cloth. Each hanging panel gets one step for its base and three more for pairs of animation poses. The arms and watch finish the upper body. The remaining seven steps are the same as NEAR. A fresh, uninterrupted build of district/112 with both dupatta ends takes 19 draws. Leaving range or going off duty discards any partial mesh and pose arrays. More draws can delay a new model, so compare both the time of the first appearance and the longest individual step.

During the walk to the fields, expect one deferred resident and no district construction. Leave the player there for the first scheduled arrival. The compact report records the following measurements.

- `districtDeferred` counts distinct residents delayed at least once. They can still arrive later.
- `districtParts` counts completed steps, including steps in abandoned jobs. `districtCancels` counts abandoned jobs.
- `districtPartMs` and `districtPart` identify the most expensive step. Compare this with the frame gap in `districtEvents`.
- `districtTorsoMs` measures the longest individual upper-body step. Compare it with 137 ms on the original NEAR walk.
- `districtMs` measures total construction time for the most expensive completed model in a sample window. In NEAR, CUT and LANE this sums work across draws and excludes the waits between them. Rendering, initial pose and shader work can extend a frame.
- `districtRange` is the distance from the player at completion. The staged tests also record `districtCameraRange` from the camera, and include `districtRadius` and `far` in the corresponding event. `districtBuilds` counts new models, excluding pool reuse.

## Reproduce

Run from the repository root with Python 3.10+, patch, Node 22+ and Godot 4.8.

```bash
set -eu
lab=tests/iphone_npc
work=$(mktemp -d)
python3 "$lab/build.py" --pack "$work/test.pck"
node web/check-loader.cjs
node tests/iphone_phase2/metrics.test.cjs
node "$lab/browser.cjs" "$work/test.pck"
node "$lab/shaders.test.cjs"
check_residents() {
  script="$1"
  shift
  home=$(mktemp -d "$work/profile.XXXXXX")
  HOME="$home" XDG_DATA_HOME="$home/data" XDG_CONFIG_HOME="$home/config" XDG_CACHE_HOME="$home/cache" \
    godot --headless --fixed-fps 30 --main-pack "$work/test.pck" \
    --script "$PWD/$lab/$script.gd" -- --safe-gpu --stream-terrain \
    --lab-trace --lab-campus --lab-pupils --lab-paint --lab-bikes --lab-animation \
    --lab-world --lab-close --lab-roster --lab-slate --lab-buffers "$@"
}
check_residents clothing_test
check_residents field_test --lab-field-sun
check_residents field_test --iphone-start --lab-district --lab-school
check_residents field_test --iphone-start --lab-district --lab-school --lab-field-sun
check_residents near_test --lab-district --lab-near
check_residents near_test --iphone-start --lab-near
check_residents near_test --iphone-start --lab-district --lab-school --lab-field-sun
check_residents near_test --iphone-start --lab-district --lab-school --lab-field-sun --lab-near
check_residents near_test --iphone-start --lab-district --lab-school --lab-field-sun --lab-near --lab-cut
check_residents near_test --iphone-start --lab-district --lab-cut
check_residents district_test --iphone-start
check_residents district_test --iphone-start --lab-district
check_residents district_test --lab-district
check_residents school_test --lab-district --lab-school
check_residents school_test --iphone-start --lab-district
check_residents school_test --iphone-start --lab-district --lab-school
check_residents route --iphone-start --lab-walk
check_residents route --iphone-start --lab-walk --lab-district
check_residents route --iphone-start --lab-walk --lab-district --test-school-path
check_residents route --iphone-start --lab-walk --lab-district --lab-school --test-school-path
check_residents route --iphone-start --lab-walk --lab-district --lab-school --lab-field-sun --test-school-path
check_residents route --iphone-start --lab-walk --lab-district --lab-school --lab-field-sun --lab-near --test-school-path
check_residents route --iphone-start --lab-walk --lab-district --lab-school --lab-field-sun --lab-near --lab-cut --test-school-path
cut="--iphone-start --lab-district --lab-school --lab-field-sun --lab-near --lab-cut"
check_residents lane_test $cut --lab-lane
check_residents home_test $cut --lab-lane --lab-home
ride="$cut --lab-lane --lab-home --lab-shader"
check_residents ride_test $cut --lab-lane --lab-home
check_residents ride_test $ride
check_residents ride_test $ride --lab-guard
check_residents ride_test $ride --lab-radar
check_residents guard_test --lab-guard
check_residents guard_test $ride
check_residents guard_test $ride --lab-guard
check_residents radar_test $ride
check_residents radar_test $ride --lab-radar
check_residents route $ride --lab-walk --test-school-path
check_residents route $cut --lab-walk --test-traffic-path
check_residents route $cut --lab-lane --lab-walk --test-traffic-path
check_residents route $cut --lab-lane --lab-walk --test-school-path
```

The lane test checks camera and player approaches, a conversation, cancelling a partial build, the two-slot limit and bag handoff. The optional `--test-traffic-path` flag replays the two-tick approach and checks the same 25 pupil IDs at the iPhone checkpoint. Both approaches use the actual walk inputs and collision system.

The near test replays the 63.7 m crossing and a nearer approach with cancellations, catch-up ticks, identity and equipment checks, retirement and reuse. The route test checks movement and events with a synthetic draw clock. The optional `--test-school-path` flag holds the native simulation at 24 Hz after the first tick and checks the exact school checkpoint. The school test covers prefetch, a cancelled upgrade, a camera approach, retirement, equipment, joining a match, rain, departure and the next school day. The Phase 3 dining animation can emit an existing quaternion conversion error from `hunger.gd` in Godot debug builds. Compare the logs across variants and use the device report for performance.
