# New Year in Kadavu

## Playing

For the Mac launcher, extract Kadavu-NewYear-Web.zip and open Kadavu.command. Leave Terminal open while playing. If the file opens as text, run `python3 kadavu_server.py` in the extracted folder. The launcher checks the files, serves the game on the local computer and prints the address to use. Saves are specific to the browser profile, host and port. For your old local save use the same browser profile and port.

| What to try | How it works |
| --- | --- |
| Tea shop | Lanterns and an overhead banner leave the entrance clear. The Christmas sign, carols and seasonal decorations are hidden. The places of worship remain open for visits. |
| Midnight | On foot, open F6 and choose Start the countdown. This advances village time to just before midnight, including everyone's schedules. The fireworks last about 11 seconds. |
| Screen details | F4 toggles between compact and detailed. The same choice is under F6. On touch screens use More. |
| School match | From 3:30 to 5:20 PM use F7 and press E beside the pitch. Watch, join directly, or press E while watching to take part without restarting. Esc leaves. Storms can interrupt play and cricket needs a dry pitch. |
| Cart ride | Talk to the driver with E during rounds. Choose Ask for a lift. Press E again to request a stop at a clear verge. The driver can be busy during deliveries or a dispute. |
| Rain | Weather changes more gradually. A roof or umbrella protects you. Sustained exposure builds up to a cold that lasts two village days and persists across saves. Choose Directions to the hospital under F6 and use E at the dispensary for free medicine. |
| Traffic | Drivers have different following distances, speeds and patience. They can pass a slower vehicle on clear stretches and wait when the road is unsafe. Contact causes braking with momentum. A vehicle can still come to a stop. |
| Roadside help | Available adult bystanders help an injured person and can go to the station. For serious impacts, a helper can flag down a suitable passing vehicle for a hospital trip. Help depends on people and traffic in the area. |
| Police | M shows the reported incident and patrol area. One to three stars reflect unresolved reports. On foot, press E near the constable or at the station to pay compensation or surrender. Ignoring a nearby constable on foot for eight seconds can lead to custody. Release leaves any unpaid balance on the record. |

## Characters and loading

The mundu wraps closer at the waist, the hem swings less when walking, and the front follows the knees into the seated pose. The head turns on a lower pivot. Recovery from a fall now moves through intermediate poses. Nearby residents can finish a shift in view even when the shop stops serving. Distant streaming and large clock changes can still change the visible crowd.

Safe graphics warms three views before control passes to the player and skips the opening flyover. This shifts some work into loading. Test startup and frame pacing on the target device before drawing performance conclusions.

## Source update for H12

The update archive contains a Git bundle with the game code, tests and rebuilt web files, a readable copy of changed source files, a source-only patch, the local launcher and test logs. It requires the existing H12 project at commit `00d1e1c51c935b676506292b106d5eb26663533d`. From a clean checkout at that commit, set BUNDLE to the extracted bundle's absolute path.

```sh
BUNDLE=/absolute/path/to/Kadavu-NewYear.bundle
git bundle verify "$BUNDLE"
git fetch "$BUNDLE" HEAD
git merge --ff-only FETCH_HEAD
```

To review only the source, inspect NewYear.patch. It omits the compiled asset chunks and generated index. Apply either the bundle or the patch once. To use the local launcher from the update archive, copy the contents of local-launcher beside the updated docs directory.

### Rebuild the pack if needed

Run in the updated repository root with H12 in Git history. Use a disposable checkout for rebuilding because --web replaces the existing compressed game chunks in docs.

```sh
WORK=$(mktemp -d)
export WORK
python3 - <<'PY'
import gzip, os, subprocess
from pathlib import Path
base = '00d1e1c51c935b676506292b106d5eb26663533d'
chunks = [subprocess.check_output(['git', 'show', f'{base}:docs/assets-4ab59f85f68a62b9-{i}.bin']) for i in range(3)]
Path(os.environ['WORK'], 'H12.pck').write_bytes(gzip.decompress(b''.join(chunks)))
PY
python3 perf/overlay_npc2.py . "$WORK/H12.pck" "$WORK/ny.pck" --newyear --web
node web/check-loader.cjs
node tests/launch.cjs
node tests/graphics.cjs
```

### Reproduce the targeted checks

Godot 4.8 was used for the native checks. Each test needs an isolated save directory. After the preceding build, run the following in the same shell.

```sh
set -e
for test in cart_lift kadavu_newyear moving_pass npc10_weather npc11_school npc12_day npc12_run_input rain_reaction school_day village_fit village_incidents
do
  profile=$(mktemp -d)
  HOME="$profile" XDG_DATA_HOME="$profile/data" XDG_CONFIG_HOME="$profile/config" XDG_CACHE_HOME="$profile/cache" \
    godot --headless --main-pack "$WORK/ny.pck" --script "$PWD/tests/$test.gd" -- --stream-terrain --phone
done
```

The supplied logs cover these eleven suites, a rendered village test and local launcher checks. The before and after character clips use matched scripted poses. The incident screenshots use staged gameplay scenarios. A WebKitGTK software-rendering run reached the village over loopback. This is not a physical iPhone or Mac benchmark. The full legacy world sweep was not validated with all assets loaded.
