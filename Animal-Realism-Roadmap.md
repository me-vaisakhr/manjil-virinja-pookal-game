# Kadavu animal and bird realism

## Integrated New Year build

The release combines the A1 dogs, A8 routines, A9 rendering and later animal,
hospital and market fixes on top of `e5c2b14`. A2–A7 were reconstructed from
the surviving comparison captures and current source. The original commits
were unavailable. The historical preview timings below refer to their
respective previews.

* A2 covers Manju, Malli, the palm squirrel, Lakshmi, Kannan and the cart
  oxen. The calf rig can also be instantiated for tests.
* A3 adds stance anchors while turning, contact on slopes, weight transfer
  and a longer galloping stride. A4 and A5 add layered fur, coat patterns,
  eye detail and moving gaze. The tabby stripes follow the face surface.
* A6 and A7 cover the crow, myna, pigeon, kuyil, little egret and Indian
  pond heron. The outer flight feathers flex during recovery and straighten
  during a glide. The pond heron has a buff neck and white flight feathers.
* The current web release keeps shop handovers, the station desk, payment
  receipts, the lower-left map, cart lifts and touch controls from main.

### Build and test the current version

Use Godot 4.8 and Python 3 from the repository root. Run the first command
once in a fresh checkout to import the Malayalam font before baking roads.

```sh
godot --headless --import
work=$(mktemp -d)
python3 perf/build.py --extract-base "$work/base.pck"
python3 perf/build.py "$work/base.pck" "$work/kadavu.pck" --web
node web/check-loader.cjs
for test in tests/animal_recovery tests/canine_motion tests/small_mammal_checks fauna_checks tests/cart_harness tests/a9_birds; do
  godot --headless --fixed-fps 60 --main-pack "$work/kadavu.pck" --script "$PWD/$test.gd" -- --stream-terrain --phone || exit 1
done
```

## Phase guide

| Phase | Work | What to check |
|---|---|---|
| A1 | Village dog and Kuttu | Distinct puppy, adolescent and adult proportions, continuous facial contours, grounded paws and working petting and feeding |
| A2 | Cat, kitten, cattle, ox and palm squirrel | Species silhouettes, age, reachable head and harness anchors, tail clearance |
| A3 | Weight and movement | Muscle shape during stride, toe contact on slopes, planted feet during turns, transitions to rest |
| A4 | Fur | Direction and clumping along the coat, localized tufts on ears and tails, simpler shading at distance |
| A5 | Markings and eyes | Natural pigment variation, eyelids and gaze, moving corneal highlights under changing light |
| A6 | Bird anatomy | Recognizable head, beak, feet and layered feather groups for crow, myna, pigeon, koel and wading birds |
| A7 | Flight | Articulated wing folds, flight feathers, species-specific wingbeats, takeoff and contact with perches |
| A8 | Behaviour | Hunger, fatigue, weather, people, other animals, shelter and return routes across a full village day |
| A9 | Rendering and performance | Budget geometry by screen size, test indirect light approximations and optional depth of field in close-ups, measure on mobile |
| A10 | Field checks | Replay normal play and close-ups across weather, age and device settings, compare frame times and document remaining problems |

## Historical A1 review

The village dog and Kuttu share the same pose and foot solver. Kuttu grows over
14 in-game days. His ears unfold while the relative size of his head and paws
decreases. The head, eyes, ears, neck, jaw and body have two prebuilt levels of
detail. Switching uses separate distance thresholds to avoid flicker. The four
legs and tail retain their moving pivots at both levels.

The studio comparisons use the game rigs in Godot. A1 still needs a village
playthrough and device profiling before release. The broader fauna tests
already fail for Kannan's approach and hand contact and for the palm squirrel's
tail on the New Year build. Retest both in A2.

### Reproduce from the New Year web build

From the repository root, start with the unmodified release chunks in
`docs/`. The commands below leave the published files untouched.

```sh
work=$(mktemp -d)
cat docs/assets-*.bin | gzip -dc > "$work/release.pck"
python3 perf/overlay_npc2.py . "$work/release.pck" "$work/a1.pck" --a1
for test in tests/animal_a1.gd dog_checks.gd fauna_checks.gd; do
  godot --headless --fixed-fps 60 --main-pack "$work/a1.pck" --script "$PWD/$test" -- --stream-terrain --phone
done
```

## A8 behaviour preview

This preview started from the available H2 source and recovered A1 dogs. The
benchmarks and recordings use the New Year Festival export with A1 dogs
as the control. The A7 source at 89a2fa0 was unavailable. These results
do not measure the A2 through A7 models or validate integration with them.

* Individual hunger and fatigue drive grazing, foraging and naps. Young
  animals follow adults. An interested animal can approach a player with
  food. Inventory transfers still use the existing feed interaction.
* The tea yard dog shelters under a tiled roof during rain, sleeps on a
  mat and visits a rice bowl at meal times. The roof masks rain particles.
* Village birds react in sequence to a cat or dog, choose separate places
  under mango trees in heavy rain and return to perches near dusk.
* The herd uses recent paths for the return home. The tests include a
  gate detour, dusk, rain, rest, feeding cooldown and a full simulated day.
  Feeding stamps survive saves. Momentary needs and trails are runtime state.

Run `python3 perf/animal_routines.py --source /path/to/game` from a copy
of this update to integrate the hooks into compatible source. For a Godot
4.8 export containing the four plain controllers and A1 or later dog rigs,
use `python3 perf/animal_routines.py --pack control.pck a8-test.pck`.
Both steps preflight the expected controller text. Check the resulting
build before release. The separate preview runs locally on port 8818.

### Matched village timings

Godot 4.8, Mesa llvmpipe software rendering, four renderer threads,
740 × 338 viewport at 65% 3D scale, shadows off. The camera and actors use
the same 24 Hz simulation step on each side. Each of five scenes has 12
warm-up frames and two consecutive 24-frame samples. FPS is the number of
timed frames divided by elapsed wall time. Captures, encoding, unrelated
traffic updates and the normal player loop are excluded. The recording uses
a separate 736 × 490 view per side with shadows. The results apply to this
short replay on the test host. Mobile and normal gameplay remain unmeasured.

| Encounter | A1 control FPS | A8 preview FPS |
|---|---:|---:|
| Tea yard in rain | 3.86 | 5.20 |
| Cat at the paddy | 6.70 | 5.45 |
| Flock and cat | 4.21 | 4.37 |
| Grazing cow | 5.11 | 5.60 |
| Kitten and adult | 4.49 | 4.96 |
| All 240 timed frames | 4.70 | 5.08 |

In a separate headless run, the herd, yard dog and village bird controllers
took 1.205 ms and 1.349 ms per update respectively, averaged across
daylight, rain and dusk. The test uses 120 warm-up and 1,200 measured
updates per condition at a simulated 60 Hz. Each run loads the same
village and uses its normal distance-based animal update frequencies.

## A9 rendering preview

The available A8 preview is the control. Both builds use the New Year
Festival village, A1 dogs and A8 routines. The A2 through A7 models and
corrected egret were unavailable for integration. The local preview uses
port 8819. No changes were made to the published game or saved progress.

- Nearby animals share weather-sensitive materials. Directional grain,
  soft highlights, cool sky light and warm reflected light from the soil
  approximate coat and feather lighting. Paws and hooves track the ground
  on the existing contact batch, even when sun shadows are off. Birds cast
  a small mark on landing. The per-frame animal limit is 16 marks on
  compact and 32 on standard, within the existing total of 64 or 128.
- Visible size drives detail. Mammals change below 40 projected pixels
  and return above 52. The two thresholds keep small camera movements
  from toggling detail. Birds use thresholds suited to their wingspan.
  The original skeleton drives the simpler meshes. The village dog and
  handled animals retain detail during an interaction.
- In desktop Director mode, F10 then F selects a visible animal within
  ten metres. F returns to the player, H hides the guide and Esc exits.
  The depth pass runs only while focused. The compact and phone paths
  skip it. Director still pauses the world. The film replays the live
  poses using the same depth shader and a moving test camera.

### Rendering checks

The isolated mesh tests count indexed triangles and visible mesh surfaces
in full and distant detail on the same A9 rigs. Seven mammals go from
48,332 triangles to 7,012 and 177 surfaces to 12. Twenty birds in flight
go from 22,336 triangles to 2,888 and 88 surfaces to 20. The whole village
has additional rendering costs.

Godot 4.8 with Mesa llvmpipe, four renderer threads, a 740 × 338 viewport
and 65% 3D scale. The replay uses the compact preset without sun shadows
or depth of field. Each scene warms up for 12 frames and times two
24-frame windows at a fixed 24 Hz simulation step. Both builds ran twice,
first A8 then A9, followed by A9 then A8. FPS is frames divided
by elapsed wall time. Draws are mean visible draw calls per frame. The
same rigs, clock, camera moves and poses run in both packs. These figures
exclude media encoding and unrelated gameplay updates. This short
software-rendered replay cannot predict physical phone performance.

| Shot | A8 FPS | A9 FPS | A8 draws | A9 draws |
|---|---:|---:|---:|---:|
| Cat at the paddy | 5.02 | 6.02 | 359 | 359 |
| Grazing cow | 5.80 | 5.63 | 346 | 347 |
| Herd and flock, path view | 3.82 | 3.34 | 857 | 746 |
| Herd and flock, cross-field view | 4.09 | 4.21 | 768 | 646 |
| All 384 timed frames | 4.56 | 4.54 | 583 | 525 |

The first pass measured 4.45 FPS on A8 and 4.28 on A9. The second measured
4.67 FPS on A8 and 4.84 on A9. The combined result includes both passes.

A10 should include a real device pass on iPhone Safari, normal gameplay
through the village and a check against the later animal assets when
their sources are available.

## A9 follow-up • village birds and cats

The comparison starts at the original A9 preview from 5193c95. The new
rock pigeon, common myna, house crow and male Asian koel use different
body contours, eyes, bills, wings, feet and tails. Each has a head pivot
with a blended neck, a bill-length correction for feeding and a pair of
flight wings. The little egret (kokku) folds its neck in flight and extends
it when fishing. Distant birds use the same poses as their close models.
Both tabbies have forehead and cheek stripes in the fur colours. The old
raised stripes are gone. This recording predates the A2–A7 reconstruction.

The 20-bird test measures 111,040 triangles at rest and 93,600 in flight
at full detail. The distant flock uses 4,256 triangles and 20 surfaces
in both poses. The full-detail cost has increased, especially up close.

Run `python3 perf/aviary.py a9.pck birds.pck` from this directory to try the integrated rigs on
the archived A9 web pack. Use a new output path. The comparison harness
is `tests/aviary_replay.gd`. It uses matched angles and simulation clocks,
adjusting the wader lens distance for body scale. The pigeon flight shot
runs at 42% speed. The local preview also includes the subsequent hospital
change. Rebuild it with `python3 perf/dispensary.py birds.pck preview.pck`.

### Replay timing

One pass per build, original A9 then revised, on Godot 4.8 with Mesa
llvmpipe, four threads, 740 × 338 viewport and 65% render scale.
Use `--bench pigeon myna egret cat` with a writable output directory as
the first user argument. Each scene runs 12 warm-up frames and two 24-frame
samples without captures, dynamic resolution, sun shadows or lens effects.
The total is 192 timed frames per build divided by elapsed wall time.
This compact replay excludes normal traffic updates. It does not measure
phone FPS. A10 still needs real-device testing.

| Scene | Original A9 FPS | Revised FPS |
|---|---:|---:|
| Pigeon | 5.71 | 5.11 |
| Myna | 6.71 | 6.14 |
| Egret | 6.53 | 5.96 |
| Cat | 5.89 | 6.00 |
| Overall | 6.18 | 5.77 |
