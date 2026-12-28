# Kadavu iPhone test 04 · Across the fields

[Phase 4 All](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-phase4/?variant=ALL&walk=1) · [Phase 3 All control](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-phase4/?variant=BASE&walk=1) · [Manual play](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-phase4/?variant=ALL&walk=0)

1. Open the test in landscape on an iPhone. Tap **Start Phase 4**. Keep the tab visible and leave the controls alone.
2. The character waits for eight game seconds, pauses by traffic, visits the school office, continues north at game second 58 and turns toward the fields around second 77. There are intentional stops. Switching away during the walk cancels it.
3. After **Done** and at least **90 seconds** on the foreground timer, tap **Results → Copy details**. A slow run may take longer. If interrupted, copy the interruption report. Reloading the same tab can recover the last checkpoint if session storage works.
4. To compare, select **New test** and **03**. Repeat with the same orientation and settings. For a longer test, continue playing after the walk and reopen Results.

Each launch uses a disposable game save. Results stay in the tab until copied. The regular game and earlier labs do not load this page or any of its scripts.

## Experiments

The builder verifies Phase 3 All pack `e54666adab4ce222`. Every option keeps its flags and uses the same longer route and measurements.

| Button | Change |
| --- | --- |
| All | R, C, W and M together |
| 03 | Phase 3 All with the new route and measurements only |
| R | Split cold household and school character construction into seven steps. Share templates without keeping their hidden skin and expression meshes attached. Complete urgently for close encounters and boarding. Preserve wrist scale when blending dining poses. |
| C | Begin courtyard characters within 88 m of a site. Assemble hidden parts as the player approaches, abandon partial work past 92 m and finish immediately within 72 m. Direct arrivals can still cost a frame. |
| W | Draw small samples of water, field banks and rice during existing loading frames. This may add startup time. Check the first camera turn separately. |
| M | Reduce geometry around limbs, hair and facial features. Keep skeletons and expression channels. Check close-up detail. |

Compare pauses over 150 ms, memory estimates, loading time and the field turn across runs. The compact report separates the first paused draw from the wait for the next stage, groups gameplay windows by route segment and keeps up to nine slow windows of at least 100 ms. Each window is assigned to the segment at its end. Shader labels use source markers and CPU time in existing WebGL calls. Overlap with a slow frame does not establish its cause. Transfer bytes accumulate over time. **Full log** adds the last 30 seconds and detailed startup counters.

## Reproduce the checks

Run from the repository root with Python 3.10+, patch, Node 22+ and Godot 4.8. The page reuses the existing released assets. The builder writes a single compressed overlay and index into the separate HTML page. Keep local test packs outside the published directory.

```bash
set -eu
work=$(mktemp -d)
lab=tests/iphone_phase4
python3 "$lab/build.py" --pack "$work/test.pck"
node web/check-loader.cjs
node tests/iphone_phase2/metrics.test.cjs
node "$lab/browser.cjs" "$work/test.pck"
check_field_road() {
  script="$1"
  shift
  home=$(mktemp -d "$work/profile.XXXXXX")
  HOME="$home" XDG_CONFIG_HOME="$home/config" XDG_DATA_HOME="$home/data" XDG_CACHE_HOME="$home/cache" \
    godot --headless --fixed-fps 30 --main-pack "$work/test.pck" \
    --script "$PWD/$lab/$script.gd" -- --safe-gpu --iphone-start --stream-terrain \
    --lab-trace --lab-campus --lab-pupils --lab-paint --lab-bikes --lab-animation --lab-world \
    --lab-close --lab-roster --lab-slate --lab-buffers "$@"
}
check_field_road mesh_test
check_field_road shaders_test
for script in mesh_test rigs_test sites_test shaders_test route
do
  check_field_road "$script" --lab-rigs --lab-sites --lab-mesh --lab-shaders --lab-walk
done
```

The headless route uses a synthetic draw clock. Use it to verify the path, saves, loaded characters and input release. Collect performance and context-loss data on the device.
