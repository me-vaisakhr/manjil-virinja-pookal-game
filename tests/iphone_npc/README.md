# Kadavu · iPhone district residents

[Nearby only](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-npc/?variant=NPC&walk=1) · [Phase 3 All control](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-npc/?variant=BASE&walk=1) · [Manual](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-npc/?variant=NPC&walk=0)

Run in landscape and keep the game visible. The walk stops for traffic and at the school office before heading north. The countdown follows game time and can run slowly under load. Wait for **Done ✓**, then tap **Results → Copy details**. The checkmark requires both a completed route and 90 seconds in the foreground. Compare runs on the same phone under similar conditions.

The builder verifies Phase 3 All pack `e54666adab4ce222`. Both choices share its gameplay flags, a disposable save, the extended walk to the fields and the same measurements. Only the NPC choice passes `--lab-district`. The game also checks `--iphone-start` and deferred character loading. No changes to the main release, existing test URLs, shaders, meshes or other character systems are required.

## What to compare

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
check_residents route --iphone-start --lab-walk
check_residents route --iphone-start --lab-walk --lab-district
```

The route test checks movement and events with a synthetic draw clock. The Phase 3 dining animation can emit an existing quaternion conversion error from `hunger.gd` in Godot debug builds. Compare the two arms and use the device report for performance.
