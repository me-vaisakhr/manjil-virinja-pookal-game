# Manjil Virinja Pookal — human realism roadmap
The H-series is separate from vehicle/world phases 0–18. This is an incremental production plan for the existing procedural Godot human rigs. No replacement external character assets.

| ID | Focus | Acceptance |
|---|---|---|
| H1 | Character proportions, face/skin and eyes | Age-sensitive silhouettes; original identity, hair, headwear, rest and interaction anchors; deterministic gaze |
| H2 | Continuous body anatomy and articulated joints | Smooth anatomical limb transitions, better shoulders/elbows/knees, preserve limb lengths and terrain contacts |
| H3 | Hands, grip and fingers | Contact-specific finger curl; no detached props; cup, tool, handlebars, steering and umbrella checks |
| H4 | Cloth and hair dynamics | Check the mundu wrap and tuck first, then cloth motion, wind and clipping for the mundu, lungi, sari, blouse, salwar and school uniforms |
| H5 | Locomotion realism | Walk/run/turn/start/stop, stairs, barefoot and chappals; actual travel pace; age-aware gait |
| H6 | Full-body actions | Sitting, floor sitting, kneeling, getting up, bending, working, climbing and swimming transitions |
| H7 | Facial performance | Navarasam, emotional context, gaze lead, blinking, speech rhythms and expression transitions |
| H8 | Social awareness | Personal space, acknowledgment, conversations, family relationships, respectful interactions, no repeated greeting loops |
| H9 | Contextual daily life | Work, school, home, tea stall, market, worship, weather, tiredness, rest and recovery |
| H10 | Vehicle and environment integration | Board/alight, cabin posture, hands, impacts, puddles/rain and physical prop contacts |
| H11 | Crowd optimization | Visibility, model LOD, animation cadence and mobile quality budgets without changing NPC schedules |
| H12 | Final validation | Full-day routines, close-up and normal gameplay camera, mobile regression, before/after evidence and documented limitations |

## H1 implementation
- Adult visual skull scale changes to (.80,.79,.82); younger profiles blend to (.93,.90,.94). The underlying neck joint is unchanged; the face and hair inherit the same visual mount, including low-detail proxy.
- Pigmentation and faint age mottling are baked into the existing vertex colors, seeded per identity; no new skin textures or extra draw calls.
- Reduced sclera aperture and catchlights, thinner lash line and iris motion projected against the sculpted surface.
- World-space gaze supplied by existing attention controller and consumed by nuance; expires when not refreshed. Existing scripted facial controls remain intact.
- Headwear fitted to portrait transform. Cup/dining, eye-camera, family eating/sleep, school gestures, river and umbrella contact points retargeted. Existing model art is still stylised; this is not a photorealistic scan.
- Tests use real game scripts and six archetypes. Runtime captures stage actual models by the tea stall under the same clock and camera, with simulated idle and talk movement. No fabricated gameplay visuals.

## H2 implementation
- A single weighted exposed-skin mesh per person replaces disconnected rigid arm, elbow, calf and knee surfaces. Twenty-four vertex rings follow age/build-sensitive contours; three skin bones per limb follow the existing solved pose, including a bend bisector to maintain the joint cross-section.
- The original wrist, ankle, hand, foot, IK and prop anchors remain unchanged. Long sleeves and trousers retain their cloth geometry; exposed skin starts under clothing. H3 and H4 address hands and cloth respectively.
- The H1/H2 comparison uses the actual same Godot village, camera, clock, identity and pose sequences (reach, in-place gait, seated). This is staged engine footage, not a performance benchmark.

## H2 visual revision
The comparison baseline is the original H2 release at d6230ff. The characters retain their outfit choice, face, underlying control rig and gameplay anchors.

- Body proportions use build and age to shape the rib cage, waist, trapezius and neck. Armholes and sleeve contours follow that silhouette. The cotton shirt has a placket, pocket, fitted collar and relief at the waist.
- A fourth bone per limb gives the biceps and calf local volume as the joint flexes. The elbow section follows the direction of the limb axes even when the forearm twists. Calf heads, shin, ankle bones, heel, arch and toes all have distinct forms. The heel and ball retain the original contact height.
- The skin samples the solved pose again after late gestures. This fixes disconnected hands during the rain shield and meal actions, along with drift on jumping. Copied pupils and household rigs bind to their own joints.
- tests/npc2_revision_checks.gd checks all 20 presets and two independently posed clones. The matched village replay in tests/npc2_revision_replay.gd uses the same cameras, poses and game clock for both builds. The eye-shield action is isolated from the rain particles to keep the arm visible. Some background vehicle paint varies between launches.
- H3 still covers hands and grip. The current garment contours are shaped geometry. H4 covers fabric and hair motion. The art remains stylized and mobile frame time still needs a device test.

### H2 banyan correction

The arm opening now ends below the shoulder crest. The front and back of each strap meet over the shoulder, with continuous binding around the neckline. The exposed upper arm is closed at the top.

- `tests/banyan_straps.gd` samples the bodice at 37 sections on each shoulder. It checks for a continuous strip of fabric at least 12 mm wide on both banyan presets across five builds.
- `tests/banyan_replay.gd` shows both shoulders on the moving character in a full camera orbit. Use the tea-stall stride from `tests/npc2_revision_replay.gd` for the normal village view.

## H3 hands and grips

The comparison baseline is the H2 banyan correction at `48899fa`. The existing wrist pivots and contact targets are unchanged.

- A tapered palm, finger webs, rounded joints, fingertips and curved nails share a single mesh on each free hand. Each instance blends separately between relaxed, spread and curled fingers. A familiar wave opens after the arm starts to rise, then relaxes on the way down. A run closes the hand more than a walk. The end of the forearm is rounded under the wrist.
- Glasses, steel tumblers, umbrella handles and farm tools have grips fitted to their dimensions. The thumb opposes the fingers. Pouring and drinking use the same glass-grip geometry. Pointing and holding a pebble use separate poses.
- The grip follows the taxi or bus rim as it turns. The rider's index and middle fingers articulate along the lever while the remaining fingers hold the rubber grip. The auto clutch has a separate contact for each finger.
- `tests/npc3_hands.gd` checks finger separation, pose changes, bounds, handedness through both sides, independent clones and release across all 20 presets. `tests/npc3_props.gd` samples the skin against seven grip configurations. `tests/npc3_vehicle_grips.gd` measures control contact and movement on taxi, bus, auto, Bullet and scooter.
- `tests/npc3_village.gd`, `tests/npc3_replay.gd` and `tests/npc3_driving_replay.gd` are matched Godot replays. They use a staged village greeting and isolated views of the real models. The driving replay hides the surrounding cab for a clear view of the controls.
- The grips use authored poses and measured contacts. The checks allow small skin compression and clearance. Untested gestures and arbitrary objects can still clip. Physical iPhone performance remains unverified.

## H4 mundu acceptance checks

Use the beige, plain mundu on preset 11 in the tea-stall stride as the reference case. Compare the same pose, camera and light before and after, at normal gameplay distance and up close.

- **Wrap and tuck.** Keep the waist tuck and overlapping front edge visible even on plain cotton. On bordered variants, carry the border around the fold. Keep untrimmed variants plain.
- **Length and shape.** Check that the unfolded mundu falls to the ankles. In *madakki kuthu*, the folded hem should sit near the knees with the lower edge tucked at the waist. Check the front, side and back for a wide, rigid flare.
- **Movement.** Inspect both legs at heel strike and mid-stride, on turns, on stairs and when stopping. The folds should follow the leading knee and settle again without the entire hem widening or legs poking through.
- **Seating and riding.** Inspect sitting down, seated poses, standing up and a full pedal turn. Check the lap, seat and knees for gaps or clipping. Compare `cast.gd`'s `make_wrap()` with the separate `cycle_wrap()` in `rider.gd` when mounting and dismounting.

Repeat the relevant checks after the H5 gait, H6 sitting and H10 vehicle changes.

## H4 implementation

H3 at `01b5720` is the comparison baseline. The tea-stall view uses the same preset 11 and the same stride replay. The close-ups use the game rigs with matched simulated poses, lighting and cameras.

- The mundu and lungi use one open mesh with a front overlap, a turned free edge and relief at the waist. The folded cut draws the lower edge back into the waist. The full cut follows the shin and ankle. Borderless cotton stays plain. The kara on bordered cloth follows the front panel. Checked lungis have additional woven lines.
- The drape samples both legs at each row and responds to the stance, gait phase and breeze. The high knee, sitting, deep crouch and pedalling poses have separate constraints. The bicycle wrap retains the saved outfit when dismounting. The motorcycle tank panels are unchanged.
- The sari and dupatta have a pinned shoulder and distinct free ends. The blouse and school uniform respond to arm movement. The pleated skirt sways with the stride. Braids, loose hair and school plaits follow head turns and wind with delayed recovery at the tips.
- Run `tests/npc4_wrap.gd`, `tests/npc4_cycle.gd`, `tests/npc4_tailor.gd` and `tests/npc4_hair.gd` against the combined pack. The headless checks cover the input positions, garment topology, cloth and hair anchors, pose independence, release, pedal contact and dismount. Use the matching `_replay.gd` scripts with a renderer to inspect the deformed surfaces.
- The game uses authored mesh deformation and spring motion. A deep bend or very long stride can still stretch the fabric or produce an intersection. Review again after H5 and H6. Desktop compatibility captures and web loader checks do not establish performance on a physical iPhone.

## H5 implementation

H4 at `19b2b8f` is the baseline. The player and pedestrians share the changes in `stride.gd`. Navigation and physics still drive the actor's position.

- On foot, travelled distance, stature, age and gait style influence step length and timing. Arm swing follows the opposite leg. Running, acceleration and cornering affect posture. A stationary preview can still walk in place.
- A foot in stance keeps a world-space contact. The swinging foot releases and reaches ahead. Braking and pivoting bring the feet back under the body one at a time. Other poses and large displacements clear contact history.
- `sole_contact.gd` uses the sole profile of each footwear family and bare feet to correct height and horizontal roll through heel and toe contact. `veranda.gd` adjusts for tread height, riser clearance and the different foot angles of ascent and descent.
- `tests/npc5_gait.gd` measures the final meshes after the leg solve. The same 8,192-frame trial runs on H4 with `--baseline` and on H5. It covers eight presets, four flat-ground speeds at 30 and 60 Hz, stairs, turns and stops. On straight flat travel, the largest displacement between successive planted frames with the same lowest sole vertex went from 54.89 mm to 0.0078 mm. There were 3,664 support samples on H4 and 3,402 on H5. The metric excludes changes of contact point, turns, steps and swing.
- `tests/npc5_sole.gd` checks 3,296 sole angles. `tests/npc5_steps.gd` tests 108,120 poses against the veranda treads. `tests/npc5_turns.gd` samples 11,920 ankle positions through curves, pivots, stops and reversals. `tests/npc5_village_checks.gd` runs wardrobe, outfit recovery and umbrella checks with an isolated save.
- `tests/npc5_village.gd` stages a run and the preset 11 tea-stall walk. `tests/npc5_replay.gd` isolates the game actors on a grid with a replica of the veranda steps. Matched paths, elapsed time and cameras let stride timing and posture differ. The H4 cloth and hand rigs remain in use.

The sole profiles and step solver are fitted to the current meshes and veranda dimensions. New footwear and irregular stairs need their own checks. The replay does not measure device frame rate. Physical iPhone performance remains unverified.

## H6 implementation

Use H5 at `e143e47` as the comparison baseline. The acceptance test is a visible change in the whole action at the same camera distance. A change in a contact measurement by itself is insufficient.

- **Seats and standing up.** The player steps back to the village bench, shifts the hips back and inclines the torso to sit. On rising the torso moves forward before the knees extend. Standing during the approach reverses the motion. The aal thara and tea stall also use the new torso motion. Dining retains its own hand and foot targets.
- **Floor and kneeling.** A guest reaches toward the mat with one hand, opens the knees and folds the legs in sequence. The resting and eating poses use the same crossed leg targets. Placing flowers and serving a leaf use a half-kneel, with the rear toe rolled under and the front foot planted.
- **Work.** Market and mill workers crouch to lift a load. A plantain grower bends to pour. The road worker raises the pick before the downswing. Tool contacts, posture and the gathered wrap follow the action.
- **Climbing.** The sand worker uses alternating rail grips on the lorry ladder. The feet clear the rungs and move separately onto the loading bed. The body reaches forward for balance during the transfer.
- **Swimming.** The jump loads the legs and sweeps the arms, followed by a lead knee, balance and feet-first entry. Fast swimmers switch to an alternating front crawl with side breathing and a flutter kick. At a slower speed they use breaststroke. The launch trajectory and movement collision shape are unchanged.

### H6 footwear fit check

The H5 ground-contact tests did not check the tops of the feet. The chappal straps in preset 16 could disappear beneath the instep. Both chappals and leather sandals now use shaped bands which follow the foot surface. The Y joins at the toe post, the footbed supports the toes and the original rolling sole remains underneath.

- Run `tests/npc6_straps.gd` for visible surface clearance, continuous bands, skin and nail contact, the toe post, buckle stud and footbed support. The test checks both feet, 16 branches, 1,280 outer triangles and 8,000 samples. Inner surfaces may compress into the skin. Retain this check alongside `tests/npc5_sole.gd` and `tests/npc5_gait.gd`.
- Replay `tests/npc5_replay.gd` with `--only sole` and inspect frame 036. Repeat with the orbit in `tests/npc6_replay.gd` using `--only fit`. Check again when new footwear is introduced or when pedal or footwell contact changes.

### H6 verification and limits

- The H6 action suite covers 2,541 poses on seven profiles. The work, ladder and swimming checks cover 5,280 work frames, 4,338 climbing and descent frames, and 5,170 swimming and jump samples. `tests/npc6_seating.gd` runs actual interactions on the three roadside benches, checks the aal thara and exercises the tea stall.
- Matched captures use the same actor, time and camera in H5 and H6. The village replay stages a worker, a bench interaction and a fast river swim. Other shots isolate the game models. The ladder has a cutaway landing. The water-entry close-up holds the actor's root still. Both are slowed for inspection.
- Animation is authored for these actions and props. Footwear stays rigid at the ankle. Custom outfits and untested surfaces can still clip. The web loader and game pack were checked locally. Physical iPhone frame rate and Safari presentation remain unverified.

### H6 correction for the mundu on a floor mat

At frame 031 of the meal replay, the hem turned up with the shins. The vest showed through the lap and the sides extended past both knees. The original joint checks passed because they measured bones and sole contact.

- In a floor pose, use each knee in the upright character frame to shape the two sides of the cloth. Keep the waistband on the body and let the centre drop between the knees. A doubled wrap leaves the crossed lower legs visible. A long wrap falls over them towards the mat.
- Move resting palms with the knees and raise the hands as they come to rest. Apply this to sitting down, waiting on the mat and the resting hand during a meal. Release the floor pose on leaving the mat. Walking, kneeling and ordinary benches retain their own cloth behaviour.
- Run `tests/npc6_floor_clearance.gd` with a rendered 640 × 480 viewport. It checks the visible hem and vest on preset 11 in 21 poses, including the rise. Use `tests/npc6_actions.gd` to check wrist heights, the return to the regular wrap and the original seven-profile joint checks.
- Inspect `tests/npc6_replay.gd` with `--only meal` and `tests/npc6_drape_replay.gd` with `--only fold left long reach`. Compare frame 031 in motion and frame 046 at rest. The close-ups isolate the rig without meal props. The drape is pose-driven. These checks cover the sampled views and do not establish collision clearance for every body and camera angle.

## H7 implementation

### Facial performance

- The rig uses the existing portrait, identity and attachment points. The cheeks lift and the jaw drops with the lower beard. The lips expose the teeth as they part, form rounded and spread vowels, pull down, tense or lift to one side. Eyelids, eye whites and brows change shape together. The first blink, smile and speech channels retain their existing indices.
- Each actor owns an interruptible expression and voice clock. The family controller supplies context to the same clock as the speaking animation. A speaker can pause, listen or take a bite. These speech rhythms are procedural and do not follow a recording. A new gaze target moves the eyes before the neck. A pending blink can wait until a phrase break.
- To cue an expression from an action, call `Nuance.feel(m, mood, seconds, strength)` once when the action begins. The nine names in the table are cue keys. Do not restart them each frame.

| Cue | Example in the game |
|---|---|
| love | Affection when petting or feeding the dog |
| joy | A happy greeting or a successful catch |
| sorrow | A missed catch or a worried reply |
| anger | A disagreement during play |
| resolve | Pulling against a hooked fish |
| fear | Witnessing a road incident |
| disgust | Being hit by tyre spray |
| wonder | The first bite on the line |
| peace | Waiting for a fish to bite |

### Verification and limits

- `tests/npc7_faces.gd` samples the actual lip, lid and brow meshes on six profiles over 9,564 frames. It compares all 36 pairs per profile and checks the brow direction, vowels, blink, gaze lead, interruption, foot contact and actor isolation. The independent pose measurements do not score artistic appeal.
- Run `tests/npc7_events.gd` with `--test` for all nine event routes. Recheck `tests/family_emotion.gd`, sleep, prayer, rain, pedestrians and vehicle occupants when changing face ownership.
- `tests/npc7_replay.gd` stages family reactions with the game rigs. Run `tests/npc7_river.gd` for a staged bite and catch in the village. The nine facial cues are shown on the same character to separate expression from identity. All matched H6 frames come from the corrected floor-mundu build. New hand or prop work is outside H7. The fish grip can still appear offset.
- The web pack and loader were checked locally. Physical iPhone frame rate and Safari presentation remain unverified.

## H8 implementation

### Personal space

- In the open, approaching walkers share a lateral detour before their shoulders meet. A stationary player keeps their position. As they pass, walkers turn through the hips and return to their own routes. The stance foot keeps its previous ground contact while the free foot steps across.
- Only nearby, moving route followers get the wider arc. Narrow paths, obstacles, queues, post-office work marks and fixed interactions retain their collision and waiting rules. The spacing targets can shrink in a confined area.
- The pedestrian job controller checks the road edge, riverbanks, walls and gateposts before bending a route. The regular traffic solver still runs.

### Greeting and listening

- A free resident giving a warm welcome can greet an older visitor with joined palms and a small bow. The visitor must be at least 60 and at least 18 years older. Trust, the current task and the resident's mood affect the response. Trusted visitors get an open-palm welcome. A continuous conversation does not restart the greeting.
- A passer-by can acknowledge the player without stopping. The seven-day recognition window matches street dialogue after a save or reload. A returning acquaintance can wave or give a low hand gesture. The 75-second individual cooldown and the shared pause still apply. Walking away or starting a conversation ends the passing gesture.
- During a street exchange the speaker gestures and the listener leans in and nods. They change roles on the reply. A cup, an umbrella or a work task can take priority over arm movement. Household exchanges use family ties, previous conversations and relative age to set the listener's response. Only a completed exchange earns relationship credit.

### Verification and limits

- Run `tests/npc8_space.gd` for reciprocal paths, a stationary player, slow approaches and contact drift. Run `tests/npc8_street.gd` with `--test` for recognition after restoring memory, separate speaking turns, interrupted encounters and umbrella contact. Run `tests/npc8_family.gd` for joined palms, hand clearance, family responses and repeat suppression.
- `tests/npc8_passing.gd` and `tests/npc8_village.gd` stage the same routes and conversation cues on H7 and H8. The village clock and other actors are held still. These scenes show the response to an encounter. They do not measure how often one occurs in free play.
- The social integration test approaches the current study mat from the centre aisle. The old dinner position selects a kitchen door in both builds. Homework, trust, saved history and the door checks are unchanged.
- The local web loader and pack are checked separately. Physical iPhone frame rate and mobile Safari rendering remain unverified.

## H9 implementation

### Daily routines

- At a produce counter the seller looks down, lifts a mango to show it and returns it. Other keepers point out stock or indicate where a customer should go. Balan indicates a seat and the counter. A brief step back does not restart the welcome. Serving an order takes priority.
- During lessons, one seated pupil can volunteer on the teacher's question. The teacher looks towards the pupil, a classmate turns and the pupil answers. Attendance, lesson phase, roll call and an active classroom visitor can suppress this exchange.
- Household energy now drives physical breaks. A tired sweeper eases off the stroke and wipes her brow while holding the broom. Field and road workers pause at the end of a stroke. A tired adult sitting with empty hands can lean forward and stretch once. The existing needs model still controls work, sleep and energy recovery.
- A pedestrian looking along a road can shade their eyes when facing strong sun. A ray from the head checks for shelter. The gesture is limited to nearby local walkers and yields to rain, conversation, occupied hands and movement.
- In the temple, church and mosque, visitors settle into different arrival motions. Entry timing comes from the visit clock. Departure lowers the hands without replaying the arrival. These are short character gestures for these locations.

### Verification and limits

- Run `tests/npc9_family.gd`, `tests/npc9_school.gd`, `tests/npc9_market.gd` and `tests/npc9_weather.gd` with the H9 pack. They test work contacts, seats, visit timing, a classroom exchange, the mango resting on the hand, service interruptions, shadows and competing activities.
- `tests/npc9_replay.gd` stages six encounters using the game rigs, shops, school desks, house and task controllers. `tests/npc9_prayer_replay.gd` uses actual visits with an isolated backdrop. Both scripts run unchanged on H8 and H9. The H8 and H9 views match in lens, clock and starting conditions.
- These are controlled demonstrations. The triggers depend on time, energy, weather, aim and activity in free play. They do not measure how often the actions occur or how well a full village runs on a phone. Physical iPhone and Safari testing is outstanding.

## H10 implementation

### Transport and physical contact

- The coach stair solver uses a second rail when both hands are available. The head follows the next tread during descent. A local cloth correction lifts the corner of a mundu over a raised knee during the transfer. Carrying a market purchase preserves the previous handover.
- During strong braking, articulated bus and taxi passengers can reach the seat ahead. Jeep occupants use the grab bar and protect their face on a sharp jolt. These reactions apply to the articulated rigs. Driver controls and distant static passengers retain their original behaviour.
- Sustained rain raises a free hand above the head. A nearby wheel splash can cause a protective turn and an arm movement on the exposed side. Pedestrians can raise both palms at a close pass. Working hands, occupied grips, shelter and other activities can suppress reactions.
- The lorry delivery for Meena has a tied paper parcel. Both wrists follow the package during the stride. Other tasks can stow it while the existing delivery flags preserve ownership. Payment and quest progression are unchanged.

### Bullock cart

- The cart still works between 6 am and 6 pm. It unloads at West Bazaar, returns to the grain rack and takes a longer trip with the next load. The road section measures 498.4 m. It crosses the bridge, turns at the east bank, passes the school, visits Kadavu South and rejoins the market road. Three brief pauses mark the turning bays. The old market yard still handles loading, unloading and the missing wages incident.
- The market remains active across the central village and both riverbanks. The map pin follows the working cart. Outside this area the shift can sleep. The route covers Kadavu's central roads and does not visit every district in the wider world. The live cart position is not persisted across a fresh launch.
- Traffic accounts for the cart's forward axis. The cart joins the junction queue and checks its moving footprint. Tyres and hooves sample the road and bridge. Distant teams animate less often while travel continues.

### Verification

- Run the H10 board, cabin, weather and street checks for rails, tread contacts, passenger supports, occupied hands, parcel grip and release. The comparison scripts use the same actors, stimuli and cameras on H9 and H10. The door jamb partly obscures the hands on the steps.
- The cart test runs the village vehicles and controller together at 15 Hz. It tracks obstacles, progress, the stops and return. The market test runs the porter, player and wage events in isolation after verifying traffic registration. Its earlier frozen traffic snapshot would leave a stationary lorry across the new route for the whole test.
- The clearance test samples the oriented cart footprint against static solids at 25 cm intervals. The hoof test samples the wheel and foot contacts at 12.5 cm intervals. The separate cart replay starts at three points on the road with other vehicles hidden for camera visibility.
- These scripted checks cover representative views and vehicle conditions. Device frame rates, every costume during boarding and every possible traffic combination remain unverified.

## H11 implementation

### A lighter crowd

- The renderer switches the head, cap, facial details and hand meshes per camera. The web recovery threshold is 7.5 m, the phone threshold is 8.5 m and the desktop threshold is 14 m. The smaller portrait uses the original jaw and hairline curves, skin and hairstyle. The inexpensive palm follows the animated wrist. Plaits and changeable footwear stay attached to the original rig.
- Outside the detailed portrait range the camera direction, distance and mobile recovery tier set the rate of secondary acting. Handoffs, active conversation and the player's pose remain responsive. The game still owns movement, timing and contact targets on every normal step.
- Quiet stationary school poses are staggered by pupil. A visible phone crowd uses 15 updates per second in the middle distance and 7 further away. A distant pupil behind the camera can hold a pose for a quarter of a second. A move, a new pose or a blend bypasses the throttle. Bus calls and decisions run before the idle waiting budget.
- During dry morning assembly, the line joins palms and bows in a short staggered greeting. Pupils on the move and standing at ease can hold the bag sling. A waiting bus passenger can check a wristwatch, rest a hand near the chin or look along the road. A greeting, occupied hand or approaching bus can interrupt the action. The school timetable and bus routes are unchanged.

### Verification and limits

- The paired street and school replays stage the same clock, positions, people and camera on H10 and H11. They use actual game models and controllers. The school set includes a simple ground plane. The stall replay isolates the queue from the rest of traffic. Watch the bag-side forearm in the first assembly frame and the pupils' hands two seconds later.
- Run the H11 mesh, school and queue checks and the graphical range replay. The range test deliberately magnifies the portrait boundary to check for missing faces. Distant eyes and hands lose small movements and an individual change of detail can still be visible under high magnification.
- The separate profile script loads the full village. At the stall it steps the walkers and the final character pass. At school it runs the school controller and final character pass. Each drawn frame advances those systems by 1/30 s while the rest of the world clock and gameplay physics are held. It times rendering and those updates with the actual wall clock. The comparison video runs at a fixed 24 FPS for inspection.
- These are native Godot Compatibility results using the phone render budget on Mesa software rendering. Browser overhead, normal live simulation and physical iPhone Safari performance still need separate validation.

## H12 implementation

### Changes you can see

- At West Bazaar, stand a few metres back from Balan’s counter during opening hours. He raises a tumbler, pulls tea into the other one, reverses the pour and puts both down. The liquid travels between the cups with a short delay. His work pauses between pulls. Taking a seat interrupts the action and preserves the existing order timing.
- At home, diners eat three bites with their right hand, drink with their left and set the tumbler beside the leaf. Their two rows sit farther apart so the rice stays clear of the mundu. This is a household routine. Event guests keep the previous place setting.
- Run on dry ground with free hands for about four seconds and come to a stop. The player bends to catch their breath, then straightens. Actual running speed and stamina determine the trigger. Walking, interacting or entering a vehicle interrupts the pose. The animation never moves the player or locks the controls. The top row of the mundu now folds inward to cover the opening at the back of the waist.

### Evidence and limits

The H11 and H12 packs ran through a dry weekday from 5 am to 5 am. The day check advances the clock by one game minute at a time. It evaluates household plans and needs for all 644 residents across 190 homes, including those outside streaming range. It steps the school, shifts, shop shutters and market controllers, then checks eight clock jumps and a campus revisit.

Both releases recorded 928,004 household samples, 12,550 activity changes, 380 family meals, 570 kitchen checks and 80 school gate crossings without schedule errors. The 58,000 pupil visibility checks include the clock jumps and revisit. This samples schedules and attendance. It cannot catch every navigation or cloth fault between samples.

The stall test checks both pours and an interruption at 48 Hz and 15 Hz. The meal check follows four diners through pickup, rim contact, set-down and cleanup. The sprint tests check the planted feet of 20 character presets, then drive the village’s on-foot controller on a clear road. The player covered 18.38 m in four seconds, bent at rest and took a step at the next movement input.

The replays freeze unrelated world activity and sample both builds at the same camera positions and action times. The stall and supper use staged sets with game actors and controllers. The sprint uses the village and its normal follow camera at the closer 3.2 m setting. Its approach is scripted. The separate movement test uses the actual player controller.

Mobile checks cover loading, controls, café service, traffic mirrors, boarding and streamed residents. The local WebKitGTK run reached the rendered village with the compatibility option. Its software WebGL renderer logged framebuffer blit warnings. Physical iPhone Safari performance and every combination of weather, outfit and interruption remain unverified.

The profile script accepts `--with-pour` to add a third view at Balan’s counter to the two H11 crowd views. Each scene advances its own controller for 12 warm-up frames and 60 timed frames. Replays play at 24 FPS for inspection. The independent wall-clock benchmark uses native Godot 4.8, Mesa software rendering and the phone Smooth budget. Its results exclude browser overhead and the rest of live village simulation.

### Measured performance on 27 December 2026

Each value pools 120 timed frames across two runs, ordered H11, H12, H12, H11. The percentage change uses unrounded times.

| View | H11 FPS | H12 FPS | Change |
| --- | ---: | ---: | ---: |
| West Bazaar counter | 7.03 | 5.96 | −15.3% |
| Tea shop street | 2.98 | 2.77 | −7.0% |
| School assembly | 3.21 | 3.28 | +2.2% |

The active counter averaged 8.4 additional draw calls per frame. Each H12 run saw the stream for 20 frames. Both H12 runs at the counter were slower than either baseline run. Street draw counts changed by about one and the school counts matched. With two runs per build, the measurements cannot isolate the cause of the street result or establish an improvement at school.
