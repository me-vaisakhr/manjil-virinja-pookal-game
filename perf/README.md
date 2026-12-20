These scripts extend the existing Godot 4.7.2 mobile export. Run from the repository root with Python 3. The build takes the gameplay scripts and river and cycling shaders from the repository root, retaining the mobile streaming, HUD and graphics overrides. The baseline must be the original export, before applying the overrides.

```sh
python3 perf/build.py --extract-base /tmp/mobile-base.pck
python3 perf/build.py /tmp/mobile-base.pck /tmp/mobile.pck --web
node tests/touch.cjs
node web/check-loader.cjs
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/river_motion_checks.gd" -- --test
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/tea_bench.gd"
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/route.gd" -- --stream-terrain --phone
```

The route test exercises terrain streaming and the render scale settings. It does not measure browser FPS. The tea benchmark compares the original and updated liquid geometry on the same CPU.

Use the same pack to simulate frame pressure, recovery and entering a jeep at eight renders per second.

```sh
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/mobile.gd" -- --stream-terrain --phone
```

Use `?stats=1` on a touch browser for the local two-second frame interval meter. It samples browser animation frames. It sends no measurements off the device.

Run the mobile interaction checks and the optional WebGL route with the same base pack.

```sh
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/mobile_cafe.gd" -- --stream-terrain --phone
HOME=/tmp godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/mobile_mirrors.gd" -- --phone
python3 tests/transitions/run.py /tmp/mobile-base.pck
```

The browser test runs in a temporary copy with a separate local origin. Press Start Game and leave the tab in the foreground. It stages a tea pour, turns the camera, boards the jeep, alternates views and accelerates for 3.7 seconds. The test is intentionally hands-free and may end in the river. Stop the server with Ctrl+C.

The table reports the 95th percentile and longest interval in milliseconds between simulation updates on distinct rendered frames, plus peak physics time, draw calls, thousands of primitives, shader compile calls per phase, peak buffer and texture uploads, slowest monitored GL call in milliseconds, and highest graphics tier number. Compare like-sized windows and repeat runs because GPU caches and background activity can affect timings. The test uses the phone profile and a 740 × 338 viewport. Actual Safari performance depends on the device.
