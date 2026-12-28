# Kadavu iPhone test 03 · The school road

[Walk with Phase 3 All](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-phase3/?variant=ALL&walk=1) · [Repeat with Phase 2 All](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-phase3/?variant=BASE&walk=1) · [Play manually](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-phase3/?variant=ALL&walk=0)

1. Open a fresh tab on an iPhone in landscape. Tap **Start Phase 3**. Keep the page visible and leave the controls alone.
2. The character waits eight game seconds, walks to the traffic stop and pauses there. At about 37 game seconds the walk resumes along the road toward the school office. Switching away during the walk cancels it.
3. Once the Results timer passes **90 seconds** and the walk ends, tap **Results → Copy details**. Check for `route done`. In a slow run, allow extra time for the character to finish. For a failure, copy the interruption report. A reload in the same tab can recover the last checkpoint if session storage is available.
4. Use **New test** and **02** to repeat the same route with Phase 2 All. Use the same browser, settings and orientation. For a longer test, continue playing after the walk and reopen Results for a fresh report.

Each run starts with a disposable save. The game keeps running behind the report. No automatic upload takes place. **Full log** includes the last 30 seconds of samples. The desktop game, regular saves, previous test pages and production assets are unchanged.

## What changes

Every button starts with Phase 2 All pack `2266d9875cdb97e6` including its pupil, school, vehicle, bird, scenery and shop changes. The route and measurement code are shared across all buttons on this page.

| Button | Additional behavior |
| --- | --- |
| All | P, R, S and B together |
| 02 | Phase 2 All control |
| P | Keep lightweight walking pupils until either player or camera is within 5 m. Switch back beyond 7 m. Riders and interactions keep the existing exceptions. |
| R | After dismissal, load the 12 scheduled participants and their teacher, share unposed household templates and leave other school IDs available. Prepare the full roster for lessons. |
| S | Activate the chalk surface within 8 m facing the camera, or unconditionally within 3.5 m. Use a 10 m exit distance. Retain one idle surface for revisits. |
| B | Reuse the touch mini-map when position, bearing, route and layout are unchanged. Use the original drawing order for overlapping markers, pursuits and other modes. |

The compact report includes checkpoints in simulation time and up to six slow gameplay windows with gaps of at least 100 ms. The foreground timer starts when controls are enabled. Shader labels use source markers. Timings measure the CPU time in calls the engine already made, including queries. A group of links or a vehicle change in a slow window is only a correlation. Memory figures are engine estimates. WebGL transfer totals are cumulative requested bytes. Real-device testing is needed to assess frame times, memory and context loss.

## Local checks

Run from the repository root with Python 3.10+, patch, Node 22+ and Godot 4.8. The builder checks the Phase 2 pack hash before applying the patches in a temporary directory. It appends one compressed script overlay to the released assets in memory.

```bash
set -eu
work=$(mktemp -d)
lab=tests/iphone_phase3
python3 "$lab/build.py" --pack "$work/test.pck"
node web/check-loader.cjs
node tests/iphone_phase2/metrics.test.cjs
node "$lab/browser.cjs" "$work/test.pck"
check_school_road() {
  script="$1"
  shift
  home=$(mktemp -d "$work/profile.XXXXXX")
  HOME="$home" XDG_CONFIG_HOME="$home/config" XDG_DATA_HOME="$home/data" XDG_CACHE_HOME="$home/cache" \
    godot --headless --fixed-fps 30 --main-pack "$work/test.pck" \
    --script "$PWD/$lab/$script.gd" -- --safe-gpu --iphone-start --stream-terrain \
    --lab-trace --lab-campus --lab-pupils --lab-paint --lab-bikes --lab-animation --lab-world "$@"
}
check_school_road route --lab-walk
check_school_road route --lab-walk --lab-close --lab-roster --lab-slate --lab-buffers
check_school_road slate_test --lab-slate
check_school_road roster_test --lab-roster
check_school_road buffers_test --lab-buffers
```

The route test uses a synthetic draw clock. Compare builds, endpoint, board allocations and state transitions. Disregard the simulated FPS.
