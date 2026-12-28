These scripts extend the existing Godot 4.7.2 mobile export. Run from the repository root with Python 3, Godot 4.7.2 and Node 22 or newer. The build takes the gameplay scripts and river and cycling shaders from the repository root, retaining the mobile streaming, HUD and graphics overrides. The baseline must be the original export, before applying the overrides. Keep the matching perf/original-title.ctex.bin with the source to recover the original title when extracting that export. Run the import first so the route baker has the Malayalam font.

```sh
godot --headless --import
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

Append `?stats=1` on desktop or mobile web, or pass `-- --stats` to Godot, to enable the local frame meter. It collects at most 256 rendered intervals per two-second window and clears the window across pauses and focus changes. Process and physics times are separate engine measurements. Static and graphics memory are estimates. Unavailable counters are omitted. The GL Compatibility renderer does not report GPU frame time. No samples leave the device.

## Visual regression checks

Use a clean save directory and the same renderer, size and preset on each revision. These scripts use a native Godot 4.7.2 display with the actual exported pack. The profile times exclude gameplay logic and browser overhead. Compare the same scene between builds and check both draw calls and submitted primitives. Use real hardware for FPS targets. The screenshot pass freezes the simulation, fixes vehicle paint using the in-game palette, steps the village clock and saves matching camera poses. Use the same capture script for both builds. Keep separate output folders for the previous and current phase. Add `--stats` for a street capture of the meter or `--sequence` for a short fixed-step sunset sequence. Combine `--stats --all` to save the street with and without the readout and continue through the lighting views.

```sh
godot --headless --script tests/frame_meter.gd
godot --headless --script tests/daylight.gd
godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/daylight.gd" -- --stream-terrain --phone
godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/river_batches.gd" -- --stream-terrain --phone
godot --audio-driver Dummy --disable-vsync --resolution 740x338 --main-pack /tmp/mobile.pck --script "$PWD/tests/scene_profile.gd" -- --stream-terrain --phone
godot --audio-driver Dummy --disable-vsync --resolution 1152x648 --main-pack /tmp/mobile.pck --script "$PWD/tests/phase_views.gd" -- /tmp/kadavu-views --stream-terrain
```
Check the graphical run for shader errors as well as the exit code. A headless pass cannot validate the rendered sky.

| View | Village time | Check |
| --- | --- | --- |
| sunrise | 6:11 am | Dawn haze over the river and light near the horizon |
| street | 12:05 pm | Clear daylight on tiled roofs and vehicles |
| rain | 3:59 pm | Reduced direct sun in the storm |
| sunset | 6:32 pm | Muted colour under cloud cover |
| evening | 6:40 pm | Warm cloud edges at the tea shop |
| night | 11:59 pm | Stars, cool moonlight and lit interiors |

Smooth, phone Auto, recovery and adaptive fallback use fewer sky samples. A phone starts with a 256 px cloud texture and desktop starts at 512 px. Raising quality adds samples without rebuilding that texture. The sun and moon share one directional light. Interior exposure follows the house entry flag and settles gradually. This avoids reading the screen back from the GPU.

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

## Contact shadows

The game submits soft ground contacts in one depth-tested batch. Smooth and recovery use at most 64 planes, other presets use at most 128. The sun shadow switch still controls the directional shadow map. The contact layer samples the terrain and veranda support under live foot and wheel pivots. It is a local approximation and can miss unmapped platforms. A service bus already has tyre patches and a borrowed vehicle already shades its chassis. The contact batch avoids duplicating those marks.

The building meshes use vertex colours for shade beneath eaves, around pillars and at stair risers. Check the position and footprint of those features when changing a house template.

For a matched comparison, run the same script with each exported pack in its own output directory. Omit `--phone` to compare Auto. Replace `--contacts` with `--steps` to capture a controlled four-second walk at 24 fps using the in-game stride solver. These shots freeze schedules and vehicles to isolate foot contact. The capture rate is independent of real gameplay FPS.

```sh
godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/ground_contacts.gd" -- --stream-terrain --phone
godot --audio-driver Dummy --disable-vsync --resolution 1152x648 --main-pack /tmp/mobile.pck --script "$PWD/tests/phase_views.gd" -- /tmp/kadavu-contacts --stream-terrain --phone --contacts
```

## Phase 3 vegetation

The central village and the distant districts share coconut and plantain builders. Keep their random draws stable because the map generator continues with the same stream when it places lots and paths. Paddy strips share six meshes, with simplified indices for distant crops.

The arbor shader uses the vertex alpha byte as material data. Canopy lobes carry tile counts and UVs. Plantain blades carry a coordinate for the fine veins. Bark uses a separate marker. All rendered surfaces stay opaque with a cutout for gaps between leaves. The shared grass shader uses local height on instanced crops and encoded root height on baked roadside plants.

The canopy tile is baked once with `godot --headless --script res://art/bake_leaves.gd`. Keep the resulting `art/canopy.res` in source control and in the web build. The player never runs the bake.

Use a clean save folder for comparison. Omit `--show` for the full set and add `--phone` to compare the Smooth preset. The selected cameras use the same Day 1, 12.05 pm sky in both builds.

```sh
godot --headless --script res://tests/foliage.gd
godot --headless --script res://tests/yard_plants.gd
godot --headless --script res://groves_checks.gd
godot --headless --script res://paddy_checks.gd
godot --audio-driver Dummy --disable-vsync --resolution 1152x648 --main-pack /tmp/mobile.pck --script "$PWD/tests/phase_views.gd" -- /tmp/kadavu-foliage --stream-terrain --foliage --show=palm-top,green,paddy,trunk
```

## Phase 4 wind

Trees and crops sample one advected 32 by 32 wind texture in world coordinates. A single simulation clock drives both materials. Weather changes the strength without jumping to a different part of the field. Gust direction comes from the village breeze. The orchard keeps its own local sample for the stone and falling fruit.

Wind attributes are optional. On a rigged mesh the integer part of UV.x selects fixed geometry (0), the palm trunk and attached fruit (1), fronds (2), plantains (3), broadleaf branches (4), low shrubs (5), or plantains above parking (6). Twice the fractional part is longitudinal progress. UV.y gives the free edge weight. UV2 stores the frond direction in local XZ. Builders clear these channels on flush. The field is procedural, with no per-tree updates or physics bodies.

Use the Phase 4 capture script for both the old and new packs. It freezes the camera and village at 12.05 pm, ramps wind from fair weather to storm strength and back, and leaves rain particles off for visibility. The actual storm response is checked separately through the village clock. Each shot covers five seconds at 15 captured frames per second. Add `--phone` for Smooth, or `--frames=3` for a short smoke test.

```sh
godot --headless --script res://tests/plant_wind.gd
godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/plant_wind.gd" -- --stream-terrain --phone
godot --audio-driver Dummy --disable-vsync --resolution 1152x648 --main-pack /tmp/mobile.pck --script "$PWD/tests/phase_views.gd" -- /tmp/kadavu-wind --stream-terrain --wind --show=palm,rice,yard
```

## Phase 5 terrain

The ground shader takes its road centre lines and bank positions from the same half-metre samples as the survey. In the middle row of the route texture, red and green carry the two village splines and blue and alpha carry the west and east river rims. The raised bridge deck still overrides the shore and verge. The ground and river floor share the dry sand and damp clay profile across the rim. The paddy ridges retain their shape and use a shared material. No new collision meshes or scenery nodes are needed.

Three tiled, linear images are baked offline and shared by the village. The gravel texture packs the horizontal normal components in RG, aggregate reflectance in B and roughness in A. The shader blends two scales of gravel and rotates the fine normal back into the world frame. The asphalt fissure mask uses the red channel. Grass and straw share a monochrome texture. All three have full mip chains. The relief affects lighting only. The road still reads the monsoon depression map, rain, wheel and footstep events.

To regenerate the images after changing the procedural recipes, run these scripts using Godot 4.7.2 before rebuilding the pack. The checked-in images are ready to use.

```sh
godot --headless --script res://art/bake_gravel.gd
godot --headless --script res://art/bake_road.gd
godot --headless --script res://art/bake_thatch.gd
```

Use the same Phase 5 camera script with each pack. The camera and simulation are held stationary for each shot. Daylight views use 12.05 pm. The wet road uses 3.59 pm and a fixed 85% surface water level so that the puddles stay comparable. Add `--phone` for Smooth. Omit `--show` for all terrain cameras.

```sh
godot --headless --script res://tests/terrain.gd
godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/terrain.gd" -- --stream-terrain --phone
godot --audio-driver Dummy --disable-vsync --resolution 1152x648 --main-pack /tmp/mobile.pck --script "$PWD/tests/phase_views.gd" -- /tmp/kadavu-terrain --stream-terrain --terrain --show=road,verge,footway,jetty,rain-road
```

## Phase 6 surface depth

The same offline recipes now also bake relief. `art/bake_gravel.gd` writes an aligned RG8 profile. Red stores height with the soil plane at 0.26. The full range is 11/512 of the tile width, about 28 mm at the main scale. Green stores ambient visibility from a wrapped horizon search in 16 directions. `art/bake_road.gd` preserves the original red crack mask, encodes depth up to 24 mm in green and packs the two normal components of the fractured edge into blue and alpha. Rebuild both before packaging if the profile definitions change.

On desktop, the material follows the camera ray down to its first crossing of the height field. It interpolates between the two samples bracketing the crossing. The asphalt pass tests the cut only within the fracture mask. Projected texture derivatives come from the original surface, so adjacent pixels can hit different depths without changing the mip level. The effect tapers off between 2.8 and 7.5 m and beneath standing water. At the waterline the bank and ground meet at the same reduced strength. None of this moves collision shapes or writes a new depth to the scene.

Smooth and phone profiles use a bounded single offset calculated from the initial sample, with a 3.65 m cutoff. Desktop adaptive pressure drops full detail to this option. Phone pressure and compatibility mode bypass the effect. The settings code changes uniforms on the existing materials and keeps them in sync through preview, cancellation and recovery.

Capture with the same external camera script on both packs. The first two examples use a low camera to expose the relief. The next two are standard walking views. The optional dolly moves the camera 46 cm per shot while the simulation is paused. Add `--phone` to compare the Smooth profile on the host renderer. This does not measure device frame times.

```sh
godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/settings.gd" -- --stream-terrain
godot --audio-driver Dummy --disable-vsync --resolution 1152x648 --main-pack /tmp/mobile.pck --script "$PWD/tests/phase_views.gd" -- /tmp/kadavu-relief --stream-terrain --relief --show=cut,rut,asphalt,shoulder
godot --audio-driver Dummy --disable-vsync --resolution 1152x648 --main-pack /tmp/mobile.pck --script "$PWD/tests/phase_views.gd" -- /tmp/kadavu-dolly --stream-terrain --relief --dolly --show=cut,rut
```

## Phase 7 building finishes

Tiled roofs, plastered walls, woodwork and red oxide verandahs share one
material per world. Small unrelated objects continue to use the original
plaster material. The building shader uses the existing graphics budget.
Smooth skips the second tile pattern and the fine plaster and wood samples.
The minimum mode also skips slope normals and large-scale roof staining.

The existing Craft batch can use its optional UV channels for either
vegetation or architecture. Keep the two in separate meshes. Roof UVs
span eight pans per 1.792 m and six courses per 2.07 m, rounded to whole
pans and courses at each eave. The second UV channel selects the finish
and stores the floor datum for damp marks. Moving doors and shutters sample
in their own coordinates. The same slope builder handles the two-storey
mosque and the long church roof. The temple's copper roof is separate.

Regenerate the linear, mipmapped masks with Godot 4.7.2 when a recipe changes.
The normal build uses the checked-in resources.

```sh
godot --headless --script res://art/bake_tiles.gd
godot --headless --script res://art/bake_finishes.gd
godot --headless --script res://tests/buildings.gd
godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/buildings.gd" -- --stream-terrain --phone
godot --audio-driver Dummy --disable-vsync --resolution 1152x648 --main-pack /tmp/mobile.pck --script "$PWD/tests/phase_views.gd" -- /tmp/kadavu-houses --stream-terrain --buildings --show=masonry,entry,tiles,window,market,letter,school,church,temple,mosque
```

Use the same capture script on both packs. Add `--phone` to check Smooth
at 65% internal scale. The camera, game clock and weather stay matched.
The worship sites activate on approach, so these views also move the observer
and give the terrain streamer time to catch up.

## Phase 8 ageing and deterioration

The shared building material uses a single extra 256 × 256 texture with
mipmaps. Its linear channels contain flaking, runoff, fine cracks and pit
height. Regenerate it with Godot 4.7.2 only after changing the recipe.

Chips, rust, oxidation and lichen describe existing wear. They remain fixed
to surfaces when a door swings or a gate folds. Rain response is dynamic.
The active shower changes the sheen. The village water reservoir keeps the
base of porous walls damp while the ground dries. There is no permanent
daily decay counter in saved games.

Finish tags live in UV2.x. On masonry, UV2.y holds the local ground level.
On routed timber, it carries the signed turning angle of adjacent bevels.
UV1 supplies signed distances on cut faces or coordinates relative to an
outside window sill. Preserve roof tile coordinates and keep rods with
shared cap vertices out of the quad edge pass. The metal tags distinguish
iron, corrugated sheet and brass. The garage mask follows the actual
189 mm rib spacing. The police station uses the same four roof pitches
as houses, with clearance above the top of the wall at the hips.

Smooth keeps one filtered ageing sample on the main surfaces while
omitting secondary metal scale, brass tarnish and fine fracture details.
Compatibility mode skips all samples of the extra texture.

```sh
godot --headless --script res://art/bake_patina.gd
godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/buildings.gd" -- --stream-terrain --phone
godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/police_station.gd" -- --test --stream-terrain
godot --audio-driver Dummy --disable-vsync --resolution 1152x648 --main-pack /tmp/mobile.pck --script "$PWD/tests/phase_views.gd" -- /tmp/kadavu-age --stream-terrain --buildings --show=repair,gates,picket,bay,joinery,jamb,ridge,station,soaked,drying
```

Use the same external camera script with both packs. The drying view sets
the stopped simulation's reservoir using 12 seconds of rain followed by
45 seconds of drainage. Add `--phone` to check the Smooth profile on desktop.
Movement in the background can differ between runs.

## Phase 9 river

The river and floating leaves share three Gerstner components. The fishing
float, canoe, fish and swim camera invert the horizontal wave displacement
when sampling height. The flow map is a vertex attribute on the 12 existing
channel strips. Red encodes the bend tangent, green the speed fraction,
and blue the still depth in units of two metres. The two offset samples of
the slope tile fade into one another before their UVs reset. Paddies keep
their own still water and footstep events.

The surface samples the opaque colour and depth buffers to refract the
bed, attenuate colour by distance and find reflected geometry. The same
cloud tile serves the sky and the water. Screen-space reflections can lose
occluded and off-screen detail. There is an analytic fallback for the five
bridge decks and the sky. Desktop quality checks up to eight depths and
refines a hit twice, Smooth uses at most four, and safe mode skips the
reflection search. No additional scene render is needed. The sun direction
and cloud cover drive caustics on submerged stones, plants and sand.

The slope tile is committed. Regenerate it only when changing the spectrum
with `godot --headless --script res://art/bake_ripples.gd`.

```sh
godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/river_flow.gd" -- --stream-terrain --phone
godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/river_shuttle.gd" -- --stream-terrain --phone
godot --audio-driver Dummy --disable-vsync --resolution 1152x648 --main-pack /tmp/mobile.pck --script "$PWD/tests/phase_views.gd" -- /tmp/kadavu-water --stream-terrain --water --show=landing,river,shallows,fish,bridge,gold,rain
```

Use the same external script on Phase 8 and Phase 9. Add `--phone` for
Smooth and `--current` for 60 frames per view at a fixed 20 Hz water
clock. In that sequence the camera, traffic and fish remain stationary
so the effects of the waves and caustics can be inspected separately.

## Phase 10 water physics

A 16 m square of moving water follows the player. A damped height field
combines the displacement from hulls, paddles, swimmers, landings, fishing
and wading vehicles. Each strike displaces the centre and an opposing rim.
The current carries both time levels of the field. Grid shifts preserve the
world positions of existing waves, and the boundary absorbs outgoing energy.
Desktop uses 96 × 96 cells. Lower tiers use 64 × 64. The simulation sleeps
after four seconds without a nearby input and drops its history after a
large position change. The existing river shader reads the local height
and slope on top of the travelling waves.

Each canoe records its own last 3.1 seconds of bow positions, speed and
current, with at most twelve samples. The trail can bend, widen and drift
after the hull stops. The blade, hands and feet produce separate contacts.
The splash sheet and falling droplets share one instanced mesh with at most
three, six or ten concurrent bursts. The loader warms this draw with one
transparent instance. Switching quality during a burst preserves the
strongest remaining impacts.

The canoe and shuttle sample seven water heights across the hull. Crew
weight and seat position affect draft and trim. A damped spring integrates
heave, pitch and roll with bounded substeps. Horizontal steering and
collisions still belong to the existing navigation systems. This is a
local surface model. It does not solve three-dimensional fluid flow,
simulate floods or calculate structural stresses in the hull.

Run from the project root. The first three checks cover propagation and
damping, hull balance and simultaneous wakes, including graphics changes.

```sh
godot --headless --script tests/river_field.gd
godot --headless --script tests/hull_motion.gd
godot --headless --script tests/river_response.gd
godot --headless --main-pack /tmp/mobile.pck --script "$PWD/river_motion_checks.gd" -- --test
godot --headless --main-pack /tmp/mobile.pck --script "$PWD/bridge_jump_checks.gd" -- --test
godot --audio-driver Dummy --disable-vsync --fixed-fps 30 --resolution 928x522 --main-pack /tmp/mobile.pck --script "$PWD/tests/water_replay.gd" -- /tmp/kadavu-action --stream-terrain jump swim wake turn bow --video
```

Use the same external replay script with each exported pack and a different
output folder for each run. Omit `--video` to save only selected frames.
Add `--phone` to exercise the Smooth profile at 65% render scale on desktop.
Each shot uses fixed actions, time of day and camera rules. The swimming
and tracking cameras follow the actual player, so changed motion can shift
the framing slightly. The 30 Hz clock controls playback timing. Measure
device frame rates separately during normal gameplay.

## Phase 11 dynamic monsoon

Rain feeds three stored values. The surface film changes the colour and
roughness of exposed aggregate first. Standing water fills the low spots
of the road more slowly. Roof channels keep draining for a few seconds
after a shower. Sun and cloud cover change the drying rate. Save files
store all three levels. Older saves use their existing rainwater level
for both ground stores and start with drained eaves.

The road material and tyre contact code use two samples of the same
depression map in world coordinates. Fine gravel breaks up the rendered
edge, and the shader reduces pooling on steep slopes. At medium and
high detail, nearby puddles sample the opaque scene and depth buffer.
As with the river, rays that miss the screen fade into the sky. Low
detail keeps the wetness, rings and local spray in a single terrain
pass. Dry roads release the extra pass on all profiles.

A falling streak is a tapered quad. A separate near-camera sample of
drops lands on the surface height, excluding points under the existing
shelter boxes, including pitched vehicle cabins. One instanced draw
holds at most 42 impacts. Nearby tiled houses, shops and the school
use roof-edge samples with measured fall distances. Streams and their
splash droplets share a draw with limits of 48, 88 and 164 streams.
Tyre and foot splashes use 12, 24 or 48 active bursts. Each remains
anchored to the contact point as the wheel moves on.

These are local effects. The game samples a subset of the rain for
ground collisions and uses a fixed map of hollows. It does not route
runoff between properties or flood the village.

Run the checks and replay from the project root with an exported pack.

```sh
for test in monsoon rain_impacts road_spray eaves terrain buildings; do
  godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/$test.gd" -- --stream-terrain --phone || exit 1
done
# Start on desktop. The settings test switches to phone mode itself.
godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/settings.gd" -- --stream-terrain
godot --audio-driver Dummy --disable-vsync --fixed-fps 24 --resolution 928x522 --main-pack /tmp/mobile.pck --script "$PWD/tests/monsoon_replay.gd" -- /tmp/kadavu-weather --stream-terrain rain eaves pass tyre dry step --video
```

Use a separate output folder for each pack. Omit `--video` to capture
selected still frames. Add `--phone` for the Smooth profile at 65%
internal render scale on desktop. The replay holds background activity,
uses a scripted taxi path and advances rain, wheel contacts and effects
at 24 Hz. Only accumulation (3.6×) and drying (39×) use accelerated
surface time. The replay clock is independent of device frame rates.

## Phase 12 vehicle materials

The 14 road models use a shared set of finishes in the village and garage.
`vehicle_finish.gd` selects them by model, part and surface. The compact
meshes, streamed detail and repainted meshes keep the same profiles.
Riders, steering wheels and boats retain their original materials.

Paint and metal reuse the existing grain and roughness textures. A local
coordinate on the undeformed mesh keeps the grain and fine paint flakes
attached when a panel moves or dents. The lighting model uses GGX with
a separate clear coat for enamel and directional highlights on brushed
metal. Coach paint is rougher and less glossy. A crash distorts the
highlight and reduces the clear coat locally. Repair releases the
temporary materials without resetting a custom livery.

Outside reflections follow the view angle, daylight, weather and the
sky colours already supplied to the water. An approximate tree line
and ground stand in for distant scenery. Nearby buildings and other
vehicles are not reflected individually. The garage uses fixed studio
lights. Glass uses a two-interface Fresnel approximation and reduces
interior reflection so a driver can see out. Cracks and wipers retain
their own effects.

Wheel surfaces use the actual hub radius. Grooves, scuffs and clay
rotate with each wheel and follow the casing through a puncture.
The initial clay load depends on vehicle type. Rain darkens it, but
the route taken does not yet change how much clay is on the tyre.
The lowest tier folds the coat into one highlight, drops directional
brushing and skips flakes, fine mud, grooves and sidewall ridges.

Run these checks from the project root with the rebuilt pack. The
glass test and the replay require a graphics device.

```sh
for test in vehicle_finish tyre_finish fleet_damage wheel_damage glass_impact streamed_fleet; do
  godot --headless --main-pack /tmp/mobile.pck --script "$PWD/tests/$test.gd" -- "$PWD/docs" || exit 1
done
godot --audio-driver Dummy --resolution 256x144 --main-pack /tmp/mobile.pck --script "$PWD/tests/vehicle_glass.gd"
godot --audio-driver Dummy --disable-vsync --fixed-fps 24 --resolution 928x522 --main-pack /tmp/mobile.pck --script "$PWD/tests/finish_replay.gd" -- /tmp/kadavu-fleet "$PWD/docs" --stream-terrain taxi grille paint lorry wheel glass repair bullet bus --video
```

Use an empty output directory for each pack. The nine shots use fixed
cameras or orbits, with background traffic hidden and the simulation
paused. The wheel shot moves the lorry 2.85 m. The repair shot restores
a saved impact before filming. Omit `--video` for selected frames or
use `--preview` for three frames per shot. Add `--phone` for the Smooth
profile with compact meshes at 65% internal scale on desktop. Frame
timing is fixed at 24 Hz and does not measure device performance.

## Long sessions

Use `--soak` to drive the same 360 m stretch out and back every minute, alternating chase and cabin views. Let the test run for at least 12 minutes to cover the first lighting change. Add `--safe` for compatibility mode. The route moves the jeep directly to keep each lap comparable. Test steering and collision response separately.

Compare samples at the same point on successive laps. `GPU_MiB` is Godot's estimate of video memory. The engine's static memory counter can read zero on release exports. The WebGL object counts track creations minus deletions. `buffersCreated` is cumulative, so compare its change per rendered frame to measure allocation frequency. The test keeps no references to the GL objects.

Routine touch HUD redraws target 15 Hz. Prompt and view changes redraw immediately. Input, physics and menus keep their usual cadence.

## Progressive startup

The three starter chunks form a single gzip stream. The pack contains playable, articulated versions of the fleet. Keep all 13 optional vehicle files with the export. The build uses them to reconstruct the original base when running `--extract-base`. To check reproducibility, extract again after building and compare both base files with `cmp`.

The browser stages one optional model at a time after the village becomes playable. The game prioritizes nearby vehicles, swaps geometry on existing pivots and releases distant detail. Smooth on phones holds one detailed vehicle, other phone profiles hold two, and desktop holds four. Compatibility mode skips the optional requests. A failed request leaves the starter model in place.

For a local 20-second frame interval report, run `python3 tests/startup_profile.py --uploads` and open the printed URL. Choose Play now and leave the tab in front. Use a fresh origin for each run. Add `--baseline` for the previous release or `--phone` to exercise phone graphics settings. The latter still uses the host GPU and memory limits. The frame report measures browser animation callbacks. Verify device stability separately on a physical phone.

## Phase 13 — environment reflections

Phase 12's generic reflection horizon is augmented by 64 static, world-space
panoramas of the actual village. The atlas covers the main streets, road
junctions and river spans; a local sphere approximation adds parallax.
High uses four nearby sites and a bounded live screen-space trace for
exterior glass; Smooth uses two sites and no glass trace; Compatibility
keeps the previous inexpensive fallback. Water and puddles retain their
existing screen-space reflection and blend the site image on misses.
No runtime probe cameras or per-frame texture uploads. The garage keeps its
studio lighting. Panoramas are static: moving traffic outside the camera,
weather-driven scene changes and isolated distant routes are approximated.
The atlas is loaded from art/road_probes.kv; open sky is transparent.

For the deterministic comparison, use the same 4.7.2 runtime and packed
Phase 12/13 data with tests/reflection_replay.gd. The replay uses fixed
simulation ticks and identical cameras; the final motion comparison samples
every fourth frame. Use tests/reflection_field_checks.gd for site selection
and atlas checks, and tests/glass_reflection.gd on a graphics device for
glass transmission and screen-trace tests. Physical iPhone FPS is not
measured by these captures.

## Phase 14 — terrain dirt and impact finish

The road grime manager samples nearby wheel contact every 120 ms. Distance
and surface moisture feed separate bounded dust, adhered mud, dampness and
spray reach histories. Asphalt rain removes the deposits more quickly than
dry road travel. Player vehicle slots serialize bounded history; NPC cars
retain it on the live instance. Dirty meshes use lazily cloned surface
materials, so identical clean vehicles still share the original finish.
Distant vehicles release those copies while retaining the history. Damaged
paint, tyre casings and laminated glass inherit the same mask; repaired
panels reveal the previous dirt state. No extra per-instance shader buffer
allocation or per-frame texture uploads are required.
A shared 384-segment MultiMesh holds braking/skidding and carried-mud traces,
fading faster in the rain. The game retains the established collision
deformation and uses velocity-dependent procedural scratches and paint
transfer on the impact decal. Track history is transient across reloads.

Run tests/road_grime_checks.gd and tests/grime_material_checks.gd in a
Phase 14 pack, plus tests/vehicle_finish.gd and tests/fleet_damage.gd.
tests/grime_replay.gd drives a 90 m deterministic shoulder path, applies
hard braking and a contact hit using the actual game terrain and damage
model. It records 928 x 522 Godot frames. The camera replay compares
matching camera paths and take samples, not physical-device frame rate.
