# Kadavu · iPhone test 01

Open [the iPhone test page](https://me-vaisakhr.github.io/manjil-virinja-pookal-game/iphone-test/) in landscape on an iPhone. **D** combines both changes. The usual game at the site root keeps its existing assets and behavior.

| Test | School preparation | Distant walking pupils |
| --- | --- | --- |
| A | Original | Original |
| B | Deferred while away from campus | Original |
| C | Original | Simplified and animated |
| D | Deferred while away from campus | Simplified and animated |

1. Select D and tap **Start test D**. Leave automatic walking on and keep the tab visible. The walk begins after eight simulated seconds. It can take longer on a slow device. It ends after a short scripted run toward the road. The player can then move normally.
2. Tap **Results** after 60 seconds, or wait for the interruption panel if graphics stop. **Copy details** copies a compact report. **Full log** copies a longer trace including the most recent 30 seconds. Share it manually. The game sends no diagnostics to a server.
3. Select **New test** for another run. Compare A to D, then B to C to isolate the change. Leave automatic walking unchecked for a stationary test at Rajan’s counter or for manual controls. Each test starts at 3:40 pm with a temporary save. The normal game’s progress is untouched.

The screen timer counts foreground wall time. The simulation clock, memory and frame intervals are separate measurements. Disabling persistent storage keeps the normal autosave code in memory and excludes IndexedDB synchronization from these tests. A hard tab exit can leave only the latest small checkpoint in session storage. The last checkpoint can be copied on the next visit in the same tab when available.

## Implementation

This is an isolated build on top of the exact production PCK. The page uses the production engine and existing compressed data files. It allocates one enlarged game buffer and appends the test scripts and directory from a small gzip payload. The production directory is left intact on disk. Only the lab page uses this alternate pack. Rebuild the page when changing the underlying release files.

The source changes in village.diff apply to temporary copies of the scripts inside the PCK. The two extra scripts live in overlay. The iPhone runtime uses the normal compatibility profile and does not activate Godot test mode. Variant flags are assigned on the first tap. The simulation still controls traffic, school attendance and household routines. Each run uses matching seeds for road paint and selected animals. The live panel counts selected WebGL calls without GPU readbacks. All variants use identical instrumentation. The lab is for comparison and does not establish iPhone performance until measured on hardware.

## Rebuild and verify

From the repository root with Python 3.10+, patch, Node.js 22+ and Godot 4.8, use temporary user directories for every headless run.

```bash
set -eu
work=$(mktemp -d)
python3 tests/iphone_phase1/build.py --pack "$work/lab.pck"
node tests/iphone_phase1/browser.cjs "$work/lab.pck"
node web/check-loader.cjs
run_iphone_check() {
    case_name="$1"
    shift
    profile=$(mktemp -d "$work/home.XXXXX")
    HOME="$profile" XDG_DATA_HOME="$profile/data" XDG_CONFIG_HOME="$profile/config" XDG_CACHE_HOME="$profile/cache" \
      godot --headless --fixed-fps 30 --main-pack "$work/lab.pck" \
      --script "$PWD/tests/iphone_phase1/$case_name.gd" -- --safe-gpu --iphone-start --stream-terrain --lab-trace "$@"
}
run_iphone_check trace
run_iphone_check campus --lab-campus
run_iphone_check pupils
run_iphone_check pupils --lab-pupils
run_iphone_check route --lab-walk
run_iphone_check route --lab-walk --lab-campus
run_iphone_check route --lab-walk --lab-pupils
run_iphone_check route --lab-walk --lab-campus --lab-pupils
```

The browser test exercises the generated HTML with an engine stub, real compressed game files and simulated loss. Headless checks use a simulated draw clock and explicitly enable web school scheduling. Their frame rates are synthetic. Check for script errors in addition to the process exit status.
