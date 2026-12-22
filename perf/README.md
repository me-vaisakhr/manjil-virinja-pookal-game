These scripts extend the existing Godot 4.7.2 mobile export. Run from the repository root with Python 3, Godot 4.7.2 and Node 22 or newer. The build takes the gameplay scripts and river and cycling shaders from the repository root, retaining the mobile streaming, HUD and graphics overrides. The baseline must be the original export, before applying the overrides.

```sh
python3 perf/build.py --extract-base /tmp/mobile-base.pck
python3 perf/build.py /tmp/mobile-base.pck /tmp/mobile.pck --web
node tests/launch.cjs
node tests/vehicle-stream.cjs
node tests/touch.cjs
node tests/graphics.cjs
node tests/settings.cjs
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/settings.gd" -- --stream-terrain
node web/check-loader.cjs
TEST_UA=iPhone node web/check-loader.cjs
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/streamed_fleet.gd" -- "$PWD/docs"
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/mobile_district.gd" -- --stream-terrain --phone
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/river_motion_checks.gd" -- --test
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/tea_bench.gd"
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/tea_benches.gd" -- --stream-terrain --safe-gpu --desktop-safe
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/route.gd" -- --stream-terrain --phone
```

The route test exercises terrain streaming and the render scale settings. It does not measure browser FPS. The tea benchmark compares the original and updated liquid geometry on the same CPU.

The web loader reserves the game canvas before downloading the pack. Both the engine feature check and Godot's WebGL display check reuse that canvas. Keep those checks in sync when replacing `docs/index.js`, update its SHA-256 prefix in `docs/index.html`, and run `node web/check-loader.cjs`. The graphics test also covers two delayed attempts on fresh canvases after transient failures. An explicitly disabled renderer stops immediately.

Use the same pack to simulate frame pressure, recovery and entering a jeep at eight renders per second.

```sh
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/mobile.gd" -- --stream-terrain --phone
```

Use `?stats=1` on a touch browser for the local two-second frame interval meter. It samples browser animation frames. It sends no measurements off the device.

The kitchen scripts are shared by the editable project and the web build. The browser wrappers for the café and dining animations inherit from those shared files. The pack builder keeps the compiled originals for base recovery.

Run the mobile interaction checks and the optional WebGL route with the same base pack.

```sh
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/mobile_cafe.gd" -- --stream-terrain --phone
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/kitchen.gd" -- --stream-terrain --phone
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/cafe_walls.gd" -- --stream-terrain --phone
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/table_recovery.gd" -- --stream-terrain --safe-gpu --restore-table
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/mobile_mirrors.gd" -- --phone
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/mesh_budget.gd"
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/hud_cadence.gd" -- --stream-terrain --phone
python3 tests/transitions/run.py /tmp/mobile-base.pck
python3 tests/transitions/run.py /tmp/mobile-base.pck --safe --notch
python3 tests/transitions/run.py /tmp/mobile-base.pck --soak
```

The browser test runs in a temporary copy with a separate local origin. Press Play now and leave the tab in the foreground. It stages a tea pour, turns the camera, boards the jeep, alternates views and accelerates for 3.7 seconds. The test is intentionally hands-free and may end in the river. Stop the server with Ctrl+C.

`--safe` adds a camera pan at the tea shop before the pour and forces a slow frame sample during the turn. Check that the initial turn reaches tier 2 without allocating new framebuffers (FBO column). `--notch` simulates a 59 px left inset for the loader and touch HUD. The phone and recovery Smooth profiles adapt range and vehicle detail while keeping render scale fixed. A user-requested recovery starts on Smooth even after saving a higher compatibility preset. Normal launches still read saved settings.

The table reports the 95th percentile and longest interval in milliseconds between simulation updates on distinct rendered frames, plus peak physics time, draw calls, thousands of primitives, shader compile calls per phase, peak buffer and texture uploads, slowest monitored GL call in milliseconds, and highest graphics tier number. Compare like-sized windows and repeat runs because GPU caches and background activity can affect timings. The test uses the phone profile and a 740 × 338 viewport. Actual Safari performance depends on the device.

## Long sessions

Use `--soak` to drive the same 360 m stretch out and back every minute, alternating chase and cabin views. Let the test run for at least 12 minutes to cover the first lighting change. Add `--safe` for compatibility mode. The route moves the jeep directly to keep each lap comparable. Test steering and collision response separately.

Compare samples at the same point on successive laps. `GPU_MiB` is Godot's estimate of video memory. The engine's static memory counter can read zero on release exports. The WebGL object counts track creations minus deletions. `buffersCreated` is cumulative, so compare its change per rendered frame to measure allocation frequency. The test keeps no references to the GL objects.

Routine touch HUD redraws target 15 Hz. Prompt and view changes redraw immediately. Input, physics and menus keep their usual cadence.

## Progressive startup

The three starter chunks form a single gzip stream. The pack contains playable, articulated versions of the fleet. Keep all 13 optional vehicle files with the export. The build uses them to reconstruct the original base when running `--extract-base`. To check reproducibility, extract again after building and compare both base files with `cmp`.

The browser stages one optional model at a time after the village becomes playable. The game prioritizes nearby vehicles, swaps geometry on existing pivots and releases distant detail. Smooth on phones holds one detailed vehicle, other phone profiles hold two, and desktop holds four. Compatibility mode skips the optional requests. A failed request leaves the starter model in place.

For a local 20-second frame interval report, run `python3 tests/startup_profile.py --uploads` and open the printed URL. Choose Play now and leave the tab in front. Use a fresh origin for each run. Add `--baseline` for the previous release or `--phone` to exercise phone graphics settings. The latter still uses the host GPU and memory limits. The frame report measures browser animation callbacks. Verify device stability separately on a physical phone.
