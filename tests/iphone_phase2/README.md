# Kadavu · iPhone rendering test 02

[Start Phase 2 at the tea shop](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-phase2/?variant=ALL&walk=0) or [run the traffic walk](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-phase2/?variant=ALL&walk=1). The regular game and the first iPhone test still use their original pages and assets.

1. Use an iPhone in landscape. Tap **Start Phase 2**. The default run leaves the player standing at the tea shop at 3:40 pm. Keep this tab visible.
2. Wait for the Results timer to reach 60 seconds after controls appear. Tap **Results** and **Copy details**. If rendering stops, use **Copy details** on the interruption screen. Only use **Full log** when a longer trace is useful.
3. Start a fresh run with the automatic walk checked. Leave the controls alone until the walk finishes. The route starts after eight simulation seconds. Focus loss during a download no longer cancels the route. Moving first or leaving during a walk cancels it.
4. To investigate a failure, repeat with the same walk setting and [D](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-phase2/?variant=D&walk=0), then isolate one group at a time. Keep camera, phone and browser the same. Compare time to failure and samples at matching game times. A single successful minute is an initial check.

## Variants

Every variant includes the school activation and lightweight walking pupils from Phase 1 D. All share the same start, disposable saves, paint and animal seeds, diagnostics and iPhone compatibility settings. The new meter adds some CPU overhead. Use the D option here as the control for new runs.

| Button | Extra changes over D |
| --- | --- |
| All | E, F, G and H together |
| D | Baseline behavior |
| E | Keep the painted shell longer and prepare at most two optional body panels per rendered frame. Immediate needs such as boarding and close views can finish synchronously. |
| F | Use simpler geometry on the existing commuter Bullet and scooter pivots at distance. Near views restore the detailed models. Rideable machines are unchanged. Both original models remain allocated. |
| G | Skip off-camera bird skeleton poses with a margin for wingtips. Keep the simulation running and account for mirrors. |
| H | Load decorative scenery in batches near the camera. Keep orchard records, collision and camera blockers. Use simpler models for snack jar contents and banana hands at a distance. |

The game continues while the results panel is open. The copied report describes the instant the panel opened. A temporary checkpoint in session storage can be recovered with **Copy last result** in the same tab when storage is available. Game saves stay in memory. Reports are never uploaded automatically.

## Reading the report

The foreground timer starts at controls enabled. The simulation advances separately. The per-window counters report samples over approximately 250 ms and can include delayed engine values. The compact report includes checkpoints, peaks and the last three samples. The longer report includes the latest 30 seconds. Scene events record wall time, simulation time, most recent vehicle finish transition, cumulative repaints, cumulative full household builds and peak panels in a frame.

The transfer meter observes calls through the existing WebGL context. It measures requested payload bytes using the supplied ranges, separates numeric buffer reservations, null texture texels and pixel buffer operations, and counts unknown sources. Object counts describe create and delete requests. These counters cannot measure driver memory or whether the GPU completed an operation. The play totals begin at controls enabled. The field sinceLastSample holds calls observed after the last packet. A context loss alone cannot establish which call or resource caused it.

## Reproduction

Use Python 3.10+, patch, Node 22+ and Godot 4.8 from the repository root. The builder verifies the Phase 1 pack revision, applies patches in a temporary directory, then embeds one compressed overlay on the test page. Rebuilding leaves the normal game assets unchanged.

```bash
set -eu
work=$(mktemp -d)
lab=tests/iphone_phase2
python3 "$lab/build.py" --pack "$work/lab.pck"
node "$lab/metrics.test.cjs"
node "$lab/browser.cjs" "$work/lab.pck"
node web/check-loader.cjs
check_iphone_rendering() {
  script="$1"
  shift
  home=$(mktemp -d "$work/profile.XXXXX")
  HOME="$home" XDG_CONFIG_HOME="$home/config" XDG_DATA_HOME="$home/data" XDG_CACHE_HOME="$home/cache" \
    godot --headless --fixed-fps 30 --main-pack "$work/lab.pck" \
    --script "$PWD/$lab/$script.gd" -- --safe-gpu --iphone-start --stream-terrain \
    --lab-trace --lab-campus --lab-pupils "$@"
}
check_iphone_rendering paint
check_iphone_rendering paint --lab-paint
check_iphone_rendering animation
check_iphone_rendering animation --lab-animation
check_iphone_rendering bikes --lab-bikes
check_iphone_rendering scenery
check_iphone_rendering scenery --lab-world
check_iphone_rendering replay
check_iphone_rendering replay --lab-paint --lab-bikes --lab-animation --lab-world --extended
check_iphone_rendering replay --lab-paint --lab-bikes --lab-animation --lab-world --lab-walk
```

Check logs for script errors and an explicit PASS. The browser harness uses real data files and a simulated engine boundary. The native replay uses a synthetic clock and estimates potential geometry before occlusion. Neither can certify iPhone WebGL performance.
