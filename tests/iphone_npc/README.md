# Kadavu · iPhone school and district residents

[School road](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-npc/?variant=SCHOOL&walk=1) · [District only](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-npc/?variant=NPC&walk=1) · [Phase 3 All control](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-npc/?variant=BASE&walk=1) · [Manual](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-npc/?variant=SCHOOL&walk=0)

Run in landscape and keep the game visible. The walk stops for traffic and at the school office before heading north. The countdown follows game time and can run slowly under load. Wait for **Done ✓**, then tap **Results → Copy details**. The checkmark requires both a completed route and 90 seconds in the foreground. Compare runs on the same phone under similar conditions.

The builder checks the Phase 3 All pack against `e54666adab4ce222`. The three variants share the same gameplay flags, disposable save, extended walk to the fields and measurements. Only this iPhone test page receives the patch. Desktop and the regular game keep the released pack.

| Variant | Character loading |
| --- | --- |
| SCHOOL (default) | District range check and lighter models for the after-school team |
| NPC | District range check with the original school models |
| BASE | Phase 3 All with the original district and school models |

## School approach

The phone lost its WebGL context before the first district event. At 39.067 s the 24 Hz native replay had twelve hidden school actors. In NPC they generated seven more household templates. The same replay in SCHOOL generates none. The counts measure geometry prepared on the approach. Use the phone's report to compare graphics buffers, stalls and WebGL stability.

`--lab-school` requires `--iphone-start` and the small after-school roster. Keep the twelve players and coach on the same schedule with individual profiles, articulated models and equipment. Start a detailed body within 5 m of the player or camera, in five steps with one step per rendered frame. Retain at most three detailed after-school bodies. Release them beyond 9 m or on departure, keeping an injured actor's model until it can safely change. A very close character can replace one outside 5 m. If all three detailed characters are nearby, others keep their lighter appearance. Regular lessons can still load the full class.

Look for `campusLight` and `campusFull` at the school checkpoint. The counts include hidden models. Upgrades should only start as the player or camera gets close. `campusUpgrades` counts completed upgrades, `campusParts` counts steps including interrupted jobs and `campusPartMs` measures the longest step in each window.

## District approach

The original district system builds a character model within 116 m. The test keeps the timetable and identity but waits until 64 m at the default camera settings. That gives the camera room to see across the screen diagonally. The radius increases for longer view distances. Another 16 m separates the arrival and retirement thresholds to avoid repeated activation. The game checks distance again before using a queued slot and preserves tracked residents and road incident participants.

On the standard walk, expect one deferred district resident with no new district body. In the control, look for a cold build at roughly 115 m on the north road. The report includes a bounded list of district events, cumulative builds, unique residents ever deferred, the active count, and the largest measured build cost in each sample window with its distance and resident ID. The deferred count includes residents that may later approach. Build time covers model creation. Rendering and shader work can extend the frame. A first visit closer to a resident can still trigger synchronous work.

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
```

The route test checks movement and events with a synthetic draw clock. The optional `--test-school-path` flag holds the native simulation at 24 Hz after the first tick and checks the exact school checkpoint. The school test covers prefetch, a cancelled upgrade, a camera approach, retirement, equipment, joining a match, rain, departure and the next school day. The Phase 3 dining animation can emit an existing quaternion conversion error from `hunger.gd` in Godot debug builds. Compare the logs across variants and use the device report for performance.
