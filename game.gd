extends "res://transport.gd"
var check_old_position=false
var road_grime=preload("res://road_grime.gd").new()
var reflection_field=preload("res://reflection_field.gd").new()
var households=preload("res://households.gd").new()
var shuttle=preload("res://river_shuttle.gd").new()
var auto_stand=preload("res://auto_stand.gd").new()
var yard_water=preload("res://domestic_water.gd").new()
var slate_editor
var slates=preload("res://school_slates.gd").new()
var street=preload("res://street_talk.gd").new()
var social=preload("res://village_memory.gd").new()
var school=preload("res://school_day.gd").new()
var feast=preload("res://christmas.gd").new()
const Hud=preload("res://hud.gd")
var local_bus=preload("res://passengers.gd")
var passengers
var inertia=preload("res://inertia.gd").new()
var riding=preload("res://riding.gd").new()
var exhaust=preload("res://exhaust.gd").new()
var cinema=preload("res://cinema.gd").new()
var combustion=preload("res://combustion.gd").new()
var livery=preload("res://livery.gd").new()
var loan=preload("res://loan.gd").new()
var hire_meter=preload("res://hire_meter.gd").new()
const Looks=preload("res://identity.gd")
var wardrobe=null
var saved_looks=[null,null,null]
const SAVE="user://monsoon223.json"
var roadside=preload("res://jeep_support.gd").new()
var gates=preload("res://courtyard_gates.gd").new()
var stock={}
var inspection=preload("res://shop_counter.gd").new()
var bazaar=preload("res://bazaar.gd").new()
var stalls=preload("res://trading.gd").new()
var chatter=preload("res://chatter.gd").new()
var paper=preload("res://newspaper.gd").new()
var catches=preload("res://catches.gd").new()
var fruit=0
var health=preload("res://village_health.gd").new()
var incidents=preload("res://road_incidents.gd").new()
var damage=preload("res://damage.gd").new()
var bodywork=preload("res://bodywork.gd").new()
var fauna=preload("res://fauna.gd").new()
var winded=preload("res://sprint_recovery.gd").new()
var glance=preload("res://watch_glance.gd").new()
var groves=preload("res://groves.gd").new()
var paddy=preload("res://paddy.gd").new()
var commons=preload("res://commons.gd").new()
var distance_lod=preload("res://distance_lod.gd").new()
var cafe=preload("res://cafe.gd").new()
var waiter=preload("res://waiter.gd").new()
var hunger=preload("res://hunger.gd").new()
var journal=preload("res://workday.gd").new()
var river_visits=preload("res://river_visits.gd").new()
var disturbance=preload("res://river_disturbance.gd").new()
var swimming=preload("res://swimming.gd").new()
var staff_jobs=preload("res://staff_jobs.gd").new()
var tea_service=preload("res://tea_service.gd").new()
var chaya=preload("res://chaya.gd").new()
const WALK_PACE=1.55
const RUN_PACE=4.7
var catching_breath=false
var shops=preload("res://shop_hours.gd").new()
var switches=preload("res://switchboard.gd").new()
var routines=preload("res://routines.gd").new()
var playback=preload("res://playback.gd").new()
var umbrellas=preload("res://umbrella.gd").new()
var atmosphere=preload("res://atmosphere.gd").new()
var district_life=preload("res://district_life.gd").new()
var sight=preload("res://sightline.gd").new()
var presence=preload("res://presence.gd").new()
var contact_light=preload("res://ground_contacts.gd").new()
const Air=preload("res://breeze.gd")
var home_view=false
const START=Vector3(-3.94,.05,6.45)
var actor:CharacterBody3D
var hero
var cam:Camera3D
var hud
var post=preload("res://post_office.gd").new()
var weather_reaction=preload("res://rain_reaction.gd").new()
var events=preload("res://village_events.gd").new()
var market_beat=preload("res://market_beat.gd").new()
var sand=preload("res://sand_run.gd").new()
var trails=preload("res://village_trails.gd").new()
var yaw=.62
var pitch=.34
var dist=5.05
var view_dist=5.05
var speed=0.0
var phase=0.0
var mins=940.0:
 set(value):
  mins=value
  village_clock.sync(value)
var day=1
var stamina=100.0
var cash=50
var mode="foot"
var nearby_car=null
var bus_door=0.
var spoke_angle=0.
var bus_invited=false
var speech_wait=0.
var call_gesture=0.
var gaze_return=0.
var travel_view=false
var mirrors=preload("res://rear_mirror.gd").new()
var in_house=false
var swing=false
var interaction=""
var radio_time=0.
var radio_note=0
var bench_location=Vector3.ZERO
var radio_playing=false
var radio_shop=false
var berth=0
var tilt=0.
var greetings=preload("res://greetings.gd").new()
var water_updates=0
var use_view=false
var resting=false
var new_markers={
 "Door":Vector3(-9.33,.34,23),"Radio":Vector3(-13.18,1.,23.35),
 "Bed":Vector3(-12.48,.8,26.08),"Kitchen":Vector3(-12.52,1.,19.97),
 "Oil lamp":Vector3(-8.28,.87,25.49),"Well":well.CENTER+well.STAND,
 "Sluice":Vector3(16.4,.54,12.97),"Paper":Vector3(-4.91,.55,-.2)}
var new_labels={"Bed":"Sleep until dawn","Kitchen":"Cook fish curry","Well":"Draw well water","Paper":"Read the paper","Dog":"Pet the village dog","Bench":"Rest on the bench","Flowers":"Water the hibiscus"}
var dog_love=0.
var last_position=START
var bell_lock=0.0
var heading=0.0
var game_time=0.0
var cycle=0.0
var rain:GPUParticles3D
var raining=false
var stop_idx=0
var route=Platforms.village_route()
var bus_wait=6.0
var bus_speed=0.0
var notice=""
var left=0.0
var active=""
var prompt=""
var dialogue=""
var actions=[]
var frozen=false
var show_map=false
var help=false
var jobs={}
var flags={}
var tea=false
var heat=0.0
var fish=0
var bite=-1.0
var cast_time=0.0
var planted=0
var rodmesh:MeshInstance3D
var test=false
var saved_time=0.0
var muted=false
var audio:AudioStreamPlayer
var ready_to_play=false
var pos=START
var goal_pos=Vector3.ZERO
var objective=""
var task=""
var objective_color=Color("ffcf66")
var markers={
 "Rajan":Vector3(-5.18,0,5),"Leela":Vector3(13,0,11.49),"Mani":Vector3(18.49,0,12.48),"Gopi":Vector3(5.5,0,-4.6),
 "Market":Vector3(8,0,STORE_Z+3.91),"Post office":Vector3(46,0,-22.64),"Home":Vector3(-7.1,0,23),"School":Vector3(-7.1,0,-36),
 "Fishing":Vector3(20.45,0,10.15),"Canoe":Vector3(20.59,0,12.07),"Sit":Vector3(8,0,-2.74)
}
var jobs_done=["Leela","Mani","Gopi"]
var ripple
var lantern:OmniLight3D

signal village_loaded
var startup_progress: Callable
var phone_plots
var intro_pending=false
var arrival=preload("res://village_arrival.gd").new()
var bedtime=preload("res://player_sleep.gd").new()
var stream_terrain=false

var road_life=preload("res://road_life.gd").new()

func traffic_tick(dt,player,rider,wet):
 super.traffic_tick(dt,player,rider,wet)
 road_life.tick(self,dt,wet)

func _ready():
 traffic_brain=preload("res://road_brain.gd").new()
 Engine.max_fps=60
 village_clock.sync(mins)
 test=OS.get_cmdline_user_args().has("--test")
 var staging_web=OS.has_feature("web") and startup_progress.is_valid()
 if staging_web:get_viewport().disable_3d=true
 if startup_progress.is_valid():await startup_progress.call("Laying out the village",.11)
 await build_world(startup_progress)
 gates.setup(self)
 households.setup(self)
 yard_water.setup(self)
 shops.setup(self)
 if startup_progress.is_valid():await startup_progress.call("Planting the gardens",.41)
 gardens()
 switches.setup(self,home_furnishings())
 animals()
 markers["Post office"].y=height_at(46,-22.64)
 markers.School.y=height_at(-7.1,-36)
 markers.Home=Vector3(-8.06,.34,23)
 var original=route.duplicate()
 for i in route.size():
  var v=original[i]
  route[i].x=road(v.z)+v.x
  route[i].y=height_at(route[i].x,v.z)+.034
 if startup_progress.is_valid():await startup_progress.call("Meeting the villagers",.43)
 var staged_cast=staging_web and OS.get_cmdline_user_args().has("--iphone-start")
 hero=await people(startup_progress if staged_cast else Callable())
 if staged_cast:await startup_progress.call("Opening the market",.53)
 bazaar.setup(self)
 if startup_progress.is_valid():await startup_progress.call("Opening the depot",.55)
 vehicles()
 bus.position=route[0]
 tie_to(0)
 create_motor()
 set_jeep_parked(true)
 if startup_progress.is_valid():await startup_progress.call("Starting the bus service",.56)
 build_traffic()
 traffic_brain.service12.signs(self)
 await preload("res://circuits.gd").new().build(self,startup_progress)
 sand.setup(self)
 make_yard()
 paper.setup(self)
 for i in range(1,7):
  var loc=cast[i].root.position
  if i==6:cast[i].root.position.y=surface_height(loc.x,loc.z)+.008
  villagers_home.append(cast[i].root.position)
 for w in walker:umbrellas.prepare(w)
 if not test:
  stop_idx=6
  traffic_brain.coach.d=traffic_brain.service12.stops[6]
  bus.position=route[6]
  bus.rotation.y=PI
 service_contact.fit(self)
 actor=CharacterBody3D.new()
 add_child(actor)
 actor.position=START
 actor.collision_layer=8
 actor.collision_mask=1|2|4|16
 actor.floor_snap_length=.33
 actor.floor_constant_speed=true
 var cap=CollisionShape3D.new()
 cap.shape=CapsuleShape3D.new()
 cap.shape.radius=.32
 cap.shape.height=1.73
 cap.position.y=.868
 actor.add_child(cap)
 cam=Camera3D.new()
 cam.fov=61.0
 cam.near=.055
 cam.far=218.0
 add_child(cam)
 cam.current=true
 sight.build(self)
 lantern=OmniLight3D.new()
 add_child(lantern)
 lantern.light_color=Color("ffd996")
 lantern.omni_range=6
 var canvas=CanvasLayer.new()
 add_child(canvas)
 hud=Hud.new()
 hud.g=self
 canvas.add_child(hud)
 hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 cinema.setup(self)
 if startup_progress.is_valid():await startup_progress.call("Gathering rain clouds",.75)
 setup_rain()
 setup_sound()
 contacts.setup(self)
 riding.setup(self)
 exhaust.setup(self)
 loan.setup(self)
 damage.setup(self)
 combustion.setup(self)
 road_grime.setup(self)
 incidents.setup(self)
 bodywork.setup(self)
 if startup_progress.is_valid():await startup_progress.call("Filling the paddy fields",.78)
 fauna.setup(self)
 fauna.family(self)
 groves.setup(self)
 paddy.setup(self)
 commons.setup(self)
 distance_lod.setup(self)
 livery.setup(self)
 if not test:
  fauna.rng.randomize()
  wildlife.village.rng.randomize()
  village_dog.rng.randomize()
  if FileAccess.file_exists(SAVE):load_game()
  elif FileAccess.file_exists("user://monsoon222.json"):load_game("user://monsoon222.json")
  elif FileAccess.file_exists("user://monsoon221.json"):load_game("user://monsoon221.json")
  elif FileAccess.file_exists("user://monsoon22.json"):load_game("user://monsoon22.json")
  elif FileAccess.file_exists("user://monsoon211.json"):load_game("user://monsoon211.json")
  elif FileAccess.file_exists("user://monsoon21.json"):load_game("user://monsoon21.json")
  elif FileAccess.file_exists("user://monsoon20.json"):load_game("user://monsoon20.json")
  elif FileAccess.file_exists("user://monsoon19.json"):load_game("user://monsoon19.json")
  elif FileAccess.file_exists("user://monsoon18.json"):load_game("user://monsoon18.json")
  elif FileAccess.file_exists("user://monsoon17.json"):load_game("user://monsoon17.json")
  elif FileAccess.file_exists("user://monsoon161.json"):load_game("user://monsoon161.json")
  elif FileAccess.file_exists("user://monsoon16.json"):load_game("user://monsoon16.json")
  elif FileAccess.file_exists("user://monsoon15.json"):load_game("user://monsoon15.json")
  elif FileAccess.file_exists("user://monsoon14.json"):load_game("user://monsoon14.json")
  elif FileAccess.file_exists("user://monsoon13.json"):load_game("user://monsoon13.json")
  elif FileAccess.file_exists("user://monsoon12.json"):load_game("user://monsoon12.json")
  elif FileAccess.file_exists("user://monsoon11.json"):load_game("user://monsoon11.json")
  elif FileAccess.file_exists("user://monsoon10.json"):load_game("user://monsoon10.json")
  elif FileAccess.file_exists("user://monsoon9.json"):load_game("user://monsoon9.json")
  elif FileAccess.file_exists("user://monsoon8.json"):load_game("user://monsoon8.json")
  elif FileAccess.file_exists("user://monsoon7.json"):load_game("user://monsoon7.json")
  elif FileAccess.file_exists("user://monsoon6.json"):load_game("user://monsoon6.json")
  elif FileAccess.file_exists("user://heritage5.json"):load_game("user://heritage5.json")
  elif FileAccess.file_exists("user://junction4.json"):load_game("user://junction4.json")
  elif FileAccess.file_exists("user://river3.json"):load_game("user://river3.json")
  else:load_game("user://monsoon_release.json")
 if not test and flags.get("lamp",false):lit_lamp.visible=true
 if not test and not FileAccess.file_exists(SAVE) and not FileAccess.file_exists("user://monsoon222.json") and not FileAccess.file_exists("user://monsoon221.json") and not FileAccess.file_exists("user://monsoon22.json") and not FileAccess.file_exists("user://monsoon211.json") and not FileAccess.file_exists("user://monsoon21.json") and not FileAccess.file_exists("user://monsoon20.json") and not FileAccess.file_exists("user://monsoon19.json") and not FileAccess.file_exists("user://monsoon18.json") and not FileAccess.file_exists("user://monsoon17.json") and not FileAccess.file_exists("user://monsoon161.json") and not FileAccess.file_exists("user://monsoon16.json") and not FileAccess.file_exists("user://monsoon15.json") and not FileAccess.file_exists("user://monsoon14.json") and not FileAccess.file_exists("user://monsoon13.json") and not FileAccess.file_exists("user://monsoon12.json") and not FileAccess.file_exists("user://monsoon11.json") and not FileAccess.file_exists("user://monsoon10.json") and not FileAccess.file_exists("user://monsoon9.json") and not FileAccess.file_exists("user://monsoon8.json") and not FileAccess.file_exists("user://monsoon7.json") and not FileAccess.file_exists("user://monsoon6.json") and not FileAccess.file_exists("user://heritage5.json") and not FileAccess.file_exists("user://junction4.json") and not FileAccess.file_exists("user://river3.json") and not FileAccess.file_exists("user://monsoon_release.json"):actor.position=START
 if startup_progress.is_valid():await startup_progress.call("Opening the tea shop",.82)
 passengers=local_bus.new(self)
 routines.setup(self)
 chaya.setup(self)
 staff_jobs.setup(self)
 tea_service.setup(self)
 waiter.setup(self)
 hunger.setup(self)
 cafe.setup(self)
 await district_life.build(self,startup_progress)
 river_visits.setup(self)
 shops.tick(self)
 bazaar.tick(self)
 routines.tick(self)
 if not test:traffic_brain.roster(self,actor.position,0.)
 roadside.apply_save(self)
 # Keep collision tests repeatable across multiple launches.
 update_life(.01)
 pos=actor.position
 update_sky()
 update_goal()
 update_prompt()
 update_camera(1.0)
 atmosphere.lamps.prepare(self)
 umbrellas.prepare_workers(self)
 if startup_progress.is_valid():await startup_progress.call("Lighting the streets",.97)
 # Select the actual camera's fleet before the first playable draw. Finish
 # the particle warm-up while the loader still owns the screen and input.
 if not test:distance_lod.select_meshes(self)
 if phone_plots:phone_plots.stream(cam.global_position,cam.far,true)
 await finish_terrain(staging_web)
 if staging_web:await startup_progress.call("Preparing the sky and rain",.981)
 await _prime_weather()
 playback.setup(self)
 if staging_web:await startup_progress.call("Opening the village",.985)
 feast.setup(self)
 health.setup(self)
 school.setup(self)
 slates.setup(self)
 households.start(self)
 post.rounds.setup(self)
 shuttle.setup(self)
 auto_stand.setup(self)
 wildlife.village.wire_roosts(self)
 if staging_web:await school.resume_nearby(self)
 if staging_web:await startup_progress.call("Getting traffic ready",.988)
 if not test:road_life.setup(self)
 intro_pending=not test and startup_progress.is_valid() and get_meta(&"route_motion",true)
 contact_light.setup(self)
 ready_to_play=true
 preload("res://frame_meter.gd").install(self)
 village_loaded.emit()
 if test:run_checks()
 elif roadside.legacy:roadside.offer(self)
 elif trails.book.has("tiffin"):message("Tiffin run   ·   "+trails.destination())
 elif trails.book.get("paid_day",-1)!=day:message("Rajan needs a tiffin runner   ·   3   Trails   ·   Earn up to Rs 18",6.2)

# The mobile export streams the outer districts and gradually expands
# the initial draw distance. The native survey is already complete.
func finish_terrain(staging_web):
 if staging_web:get_viewport().disable_3d=false

func msg_time():
 var m=village_clock.display_minute(mins)
 return "%d:%02d %s" % [((int(m/60)+11)%12)+1,m%60,"PM" if m>=720 else "AM"]

var glass_rain=preload("res://glass_rain.gd").new()
var rain_cover=preload("res://rain_cover.gd").new()
func setup_rain():
 rain=GPUParticles3D.new()
 rain.amount=3100
 rain.amount_ratio=0.
 rain.lifetime=1.1
 rain.visibility_aabb=AABB(Vector3(-14,-23,-14),Vector3(28,28,28))
 var drop=QuadMesh.new()
 drop.size=Vector2(.009,.24)
 drop.material=rain_cover.material
 rain.draw_pass_1=drop
 var m=ParticleProcessMaterial.new()
 m.direction=Vector3(-.22,-1,.042)
 m.spread=2.
 m.initial_velocity_min=10.
 m.initial_velocity_max=14.
 m.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
 m.emission_box_extents=Vector3(12,1,12)
 m.gravity=Vector3(-.48,-9,0)
 m.particle_flag_align_y=true
 rain.process_material=m
 rain.emitting=false
 rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(rain)

# GL Compatibility loads shaders on first visible use. Exercise the actual
# particle processor above the camera, out of sight for a few boot frames. Tiny, edge-on
# samples inside the camera frustum also visit the transparency pipelines.
func _prime_weather():
 if DisplayServer.get_name()=="headless":return
 rain.position=actor.position+UP*10
 rain_cover.collect(self)
 if not raining:
  # Warm the real instanced draw as well as the material. With no live
  # instances a compatibility driver can skip this path until the first drop.
  rain.amount_ratio=.035
  rain.emitting=true
 var samples=Node3D.new()
 cam.add_child(samples)
 for mat in [atmosphere.lamps.lens_material[0],atmosphere.lamps.halo[0],glass_rain.material,rain_cover.material]:
  var mesh=MeshInstance3D.new()
  var disc=QuadMesh.new()
  disc.size=Vector2(.00001,.00001)
  mesh.mesh=disc
  mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  mesh.material_override=mat
  samples.add_child(mesh)
  mesh.position=Vector3(.12,0.,-.22)
 # Avoid a transient spotlight across the entire village at boot. A
 # daytime shower only needs the unshaded lamp and lens variants.
 rain_cover.prime(self)
 monsoon.prime(self)
 disturbance.spray.prime(self)
 for i in 4:await RenderingServer.frame_post_draw
 monsoon.finish_prime(self)
 disturbance.spray.batch.visible_instance_count=disturbance.spray.count
 samples.queue_free()
 # The density controls the shower. Restarting the particle processor
 # on each wet transition can block the render thread.
 if not raining:
  rain.amount_ratio=0.
  rain.restart()

func setup_sound():
 if test or DisplayServer.get_name()=="headless":return
 audio=AudioStreamPlayer.new()
 add_child(audio)

func sound(f=660.0,t=.22,fall=.74,gain=.24):
 if not audio or muted:return
 var wav=AudioStreamWAV.new()
 wav.mix_rate=22050
 wav.format=AudioStreamWAV.FORMAT_16_BITS
 var data=PackedByteArray()
 var n=int(22050*t)
 data.resize(n*2)
 var a=0.0
 for i in n:
  var k=float(i)/n
  a+=TAU*f*lerpf(1,fall,k)/22050
  var v=(sin(a)+.23*sin(a*2.02))*minf(k*18,1)*pow(1-k,1.65)
  data.encode_s16(2*i,int(v*gain*28000))
 wav.data=data
 audio.stream=wav
 audio.play()

func update_sky():
 atmosphere.update(self)


# Match secondary animation work to the rendered frame. Driving, collision,
# and player input still run at the full physics tick rate.
var crowd_elapsed=0.
var last_visual_frame=-1
var visual_elapsed=0.
# Old saves predate the campus walls, house partitions and water supplies.
# Wait until the static shapes are in the physics world. A valid position
# stays untouched, even if it lies inside the outline of a building.
func clear_old_position(p):
 if well.blocks(p):return new_markers.Well+UP*.04
 var campus=p.x>=-51. and p.x<=-5. and p.z>=-80. and p.z<=-29.
 if not campus and households.near.is_empty():return p
 var probe=PhysicsShapeQueryParameters3D.new()
 probe.shape=actor.get_child(0).shape
 probe.collision_mask=1
 probe.exclude=[actor.get_rid()]
 var space=get_world_3d().direct_space_state
 probe.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.9)
 if space.intersect_shape(probe,1).is_empty():return p
 var options=[]
 for h in households.near:
  var q=h.frame.affine_inverse()*p
  if absf(q.x)<4.8 and absf(q.z)<3.8:
   options.append(h.frame*Vector3(0.,.41,-.34))
   options.append(h.frame*Vector3(0.,.41,2.76))
 if campus:options.append(school.COURT)
 var landing=clear_new_plot(p)
 if landing!=p:options.append(landing)
 for point in options:
  probe.transform=Transform3D(Basis.IDENTITY,point+Vector3.UP*.9)
  if space.intersect_shape(probe,1).is_empty():return point
 return p

# Several physics steps can run before a single frame on mobile. Apply
# the temporary rain pose after the final step, once the camera has settled.
var rain_pose_elapsed=0.
func _process(_dt):
 if ready_to_play:
  if phone_plots:phone_plots.stream(cam.global_position,cam.far)
  atmosphere.air.present(self)
  combustion.present(self)
  damage.effects.present(self)
  if cinema.active:
   if distance_lod.has_method("select_meshes"):distance_lod.select_meshes(self)
   return
 if rain_pose_elapsed>0.:
  weather_reaction.tick(self,rain_pose_elapsed)
  rain_pose_elapsed=0.
  contact_light.update(self)
 elif ready_to_play and (viewer!=null or bedtime.active or feast.scene_time>=0.):
  contact_light.clear()

# Keep the key that started a movement paired with its physical release.
# A key repeat after switching windows must not start a new walk.
var movement_keys={}
var first_control_pending=true
func _report_first_control():
 first_control_pending=false
 var loader=JavaScriptBridge.get_interface("KadavuLoading")
 if not loader or not loader.hasOwnProperty("firstAction"):return
 loader.firstAction()
 # This is a submitted frame. Only a visual test can confirm the result.
 await RenderingServer.frame_post_draw
 if loader.hasOwnProperty("actionDrawn"):loader.actionDrawn()

func _input(e):
 if first_control_pending and ready_to_play and OS.has_feature("web") and not startup_progress.is_valid():
  if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_E,KEY_X,KEY_M,KEY_SPACE,KEY_V,KEY_I,KEY_ENTER]:
   _report_first_control()
 if not e is InputEventKey or e.echo:return
 var source=e.physical_keycode if e.physical_keycode!=0 else e.keycode
 if not e.pressed:
  movement_keys.erase(source)
 elif e.keycode==KEY_META:
  movement_keys.clear()
 elif not e.meta_pressed and e.keycode in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_SHIFT]:
  movement_keys[source]=e.keycode

func _moving(key):
 return Input.is_key_pressed(key) and movement_keys.find_key(key)!=null

func _movement():
 return Vector2(float(_moving(KEY_D))-float(_moving(KEY_A)),float(_moving(KEY_W))-float(_moving(KEY_S)))

func _physics_process(dt):
 if not ready_to_play or slate_editor:return
 if inspection.shop!="":
  inspection.tick(self,dt)
  hud.queue_redraw()
  return
 if cinema.active:
  cinema.tick(self,dt)
  hud.queue_redraw()
  return
 if bedtime.active:
  bedtime.tick(self,dt)
  hud.queue_redraw()
  return
 if arrival.active:arrival.restore(self)
 if check_old_position:
  check_old_position=false
  actor.position=clear_old_position(actor.position)
  pos=actor.position
 if intro_pending and not startup_progress.is_valid() and get_tree().current_scene==self:
  intro_pending=false
  arrival.begin(self)
  arrival.restore(self)
 if incidents.custody_time>=0.:
  incidents.cinematic(self,dt)
  hud.queue_redraw()
  return
 if feast.scene_time>=0.:
  # Clergy and visitors follow the village clock, while their feet and
  # the camera use seconds. Keep them in sync at normal speed even if
  # the player was fast-forwarding before the shot.
  mins+=dt*atmosphere.STEP
  feast.tick(dt)
  feast.cinematic(dt)
  hud.queue_redraw()
  return
 var frame=Engine.get_process_frames()
 var draw_step=not stream_terrain or last_visual_frame!=frame
 if stream_terrain and draw_step:survey.stream(self)
 playback.tick(self,dt)
 loan.voice.tick(self,loan,dt)
 if playback.opened:
  if not jeep.freeze:jeep.freeze=true
  hud.queue_redraw()
  return
 if wardrobe!=null:
  jeep.freeze=true
  return
 if not hud.has_method("play_redraw_due") or hud.play_redraw_due():hud.queue_redraw()
 if dialogue!="" and not frozen and viewer==null and not show_map and not help:
  # The rest of the village pauses for a choice. Keep the speaker alive.
  for m in cast:
   if m.root.visible and m.root.position.distance_to(hero.root.position)<4.:
    small_motion(m,dt,true,m.root.get_instance_id()==speaking_id and speak_time>0.,false)
    umbrellas.apply(self,m,dt)
  speak_time=maxf(0.,speak_time-dt)
 if viewer!=null or frozen or show_map or help or dialogue!="" or cafe.menu.active:
  if not jeep.freeze:jeep.freeze=true
  return
 incidents.people.clear_pose()
 weather_reaction.clear_pose()
 last_visual_frame=frame
 # Coalesce at most two 60 Hz crowd steps during frame catch-up.
 # Player movement, camera and vehicle controls still run each tick.
 crowd_elapsed+=dt
 var crowd_step=draw_step or crowd_elapsed>=1./30.
 var crowd_dt=crowd_elapsed
 if crowd_step:crowd_elapsed=0.
 var visual_dt=dt+visual_elapsed
 visual_elapsed=0. if draw_step else visual_dt
 update_jeep_hold(dt)
 if not arrival.active:left=maxf(0,left-dt)
 game_time+=dt
 talk_clock=maxf(0.,talk_clock-dt)
 cycle+=dt
 # Give a 90-second match time to finish before the afternoon shower.
 atmosphere.advance(self,dt*.25 if school.playing else dt)
 atmosphere.storm_tick(self,dt)
 paddy.tick(self,dt)
 if draw_step:plantains.tick(self,visual_dt)
 groves.tick(self,dt)
 shops.tick(self)
 bazaar.tick(self)
 routines.tick(self)
 if cycle>(.04 if atmosphere.rate==2 else .14):
  cycle=0
  update_sky()
 if game_time-saved_time>15:
  saved_time=game_time
  save_game()
 if tea:
  heat=maxf(0,heat-dt*(1.15 if raining else 1))
  if heat<=0:
   tea=false
   message("The last tea has gone cold. Return to Rajan for a refill.",5)
 var turn=float(Input.is_key_pressed(KEY_LEFT))-float(Input.is_key_pressed(KEY_RIGHT))
 if mode=="boat" and turn!=0:camera_free=4.
 if turn!=0:gaze_return=3.5
 yaw+=turn*dt*2.05
 pitch=clampf(pitch+(float(Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_UP)))*dt,-1.22,1.2)
 var move=_movement()
 if mode=="foot":move=Vector2.ZERO if school.playing or startup_progress.is_valid() or cafe.locked() or chaya.active or groves.busy() or not paddy.action.is_empty() or not fauna.handling.is_empty() else move.limit_length()
 if arrival.active and (not move.is_zero_approx() or turn!=0.):arrival.cancel(self)
 loan.idle(dt)
 bodywork.tick(self,dt)
 if crowd_step and not loan.coach:move_bus(crowd_dt)
 if crowd_step:
  traffic_tick(crowd_dt,actor.position,mode in ["bus","jeep","boat","ride","drive","cart"],raining)
  auto_stand.tick(self,crowd_dt)
 if draw_step:engine_visuals(visual_dt)
 street_life(dt)
 if mode!="jeep":
  motor.update(dt,0.,0.,true,raining)
  if not jeep.axis_lock_linear_x:set_jeep_parked(true)
 if jeep.position.y< -3. or jeep.global_basis.y.dot(UP)<.36:
  if not roadside.recover(self):reset_car()
 gates.tick(self,dt)
 yard_water.tick(self,dt)
 if crowd_step:
  district_life.tick(self,crowd_dt)
  walk_people(crowd_dt)
 update_life(dt)
 if mode!="foot" or not board.is_empty():oars_and_pedals.pushing=0.
 if sand.busy() or (mode=="foot" and incidents.people.active(actor)):
  speed=0.
  actor.velocity=Vector3.ZERO
 elif well.busy:well.step(self,dt)
 elif cafe.locked():speed=0.
 elif oars_and_pedals.pushing:oars_and_pedals.push(self,dt,move)
 elif mode=="foot" and board.is_empty():on_foot(dt,move,_moving(KEY_SHIFT))
 elif mode=="ferry":speed=0.
 elif mode=="boat" and (passengers.locked("boat") or not board.is_empty()):
  speed=0.
  pull=0.
  actor.position=canoe.to_global(UP*.33)
 elif mode=="bike" or mode=="boat":drive(dt,move)
 elif mode=="drive":loan.step(dt,move,Input.is_key_pressed(KEY_SPACE))
 elif mode=="moto":riding.tick(self,dt,move,Input.is_key_pressed(KEY_SPACE))
 elif mode=="jeep":
  var locked=passengers.locked("jeep") or not board.is_empty() or absf(jeep_art.get_node("FrontR").rotation.y)>.01 or absf(jeep_art.get_node("FrontL").rotation.y)>.01
  motor_tick(dt,Vector2.ZERO if locked else move,locked or Input.is_key_pressed(KEY_SPACE),raining)
  incidents.jeep_contacts(self)
  presence.stop_jeep(self,dt)
  if locked:
   jeep.engine_force=0.
   jeep.brake=60.
  actor.position=jeep.to_global(Vector3(-.331,-.015,.081))
  speed=car_velocity
  hero.root.rotation.y=jeep.rotation.y+PI
  if gaze_return<=0.:yaw=lerp_angle(yaw,jeep.rotation.y+PI,minf(1.,dt*3.8))
 elif mode in ["bus","ride"]:
  var car_frame=seat_frame()
  actor.position=car_frame.origin
  if gaze_return<=0.:yaw=lerp_angle(yaw,car_frame.basis.get_euler().y,minf(1.,dt*3.3))
  speed=bus_speed if mode=="bus" else ride.vel
 elif mode in ["fish","hen"]:fishing(dt)
 elif mode=="sit":stamina=minf(100,stamina+dt*4)
 if mode in ["drive","jeep","moto"] or atmosphere.lamps.player_unit:atmosphere.lamps.player(self)
 hire_meter.tick(self,dt)
 wading.tick(self,dt)
 if mode!="foot" or not board.is_empty():
  swimming.clear()
  winded.reset()
 if crowd_step:inertia.update(self,crowd_dt)
 sync_home()
 pos=actor.position
 hero.root.position=pos
 fauna.tick(self,dt)
 trails.tick(self,dt)
 hero.root.visible=true
 hero.root.scale=Vector3.ONE*(hero.profile.height/178. if mode in ["foot","fish","hen","sit"] and board.is_empty() else 1.)
 for i in 2:
  hero.fore[i].scale=Vector3.ONE
  hero.arms[i].scale=Vector3.ONE
 if mode!="ferry":pose(hero,dt,0. if swimming.blend>.58 else speed,1 if mode=="bike" else (2 if mode in ["boat","sit","jeep","bus","ride","moto"] else 0))
 if cafe.locked():cafe.pose(self,dt)
 if mode=="foot" and board.is_empty() and swimming.air<=0. and hero.get("heels",false) and swimming.blend<.42:
  var wet_step=swimming.wet or monsoon.paddy(self,pos) or (monsoon.pool(pos.x,pos.z)>.05 and road_distance(pos.x,pos.z)<3.57)
  contacts.emit(self,"wet" if wet_step else "shoe",hero.root.global_position,-5.)
 cycle_stand.update(self,dt)
 if mode=="bike":
  pedal_pose()
 else:
  hero.root.rotation.z=0.
  hero.root.rotation.x=0.
 if mode=="jeep":
  hero.root.global_transform=seat_frame()
  hero.arms[0].rotation.x=1.38+car_steer*.34
  hero.arms[1].rotation.x=1.38-car_steer*.34
  hero.body.rotation.y=-.12*car_steer
  hero.body.position=UP*.101-hero.body.basis*(UP*.79)
 if mode in ["bus","ride"]:hero.root.global_transform=seat_frame()
 if board.is_empty():
  if mode=="bus":Stairs.place(self,hero,bus_art,Vector3(2.22,0,bus_entry(bus_art)),BUS_SEAT,.896,1.,false,dt)
  if mode=="jeep":
   StepIn.seated(self,hero,jeep_art,JEEP_SEAT,.844,"jeep",-1.)
   inertia.apply_live(jeep_art,hero,.53)
  if mode=="ride":
   StepIn.seated(self,hero,ride.art,ride.seat,RIDE_SCALE[ride.kind],ride.kind,1.)
   inertia.apply_live(ride.art,hero,.81)
   rest_lap(hero)
 if mode=="cart":market_beat.lift.pose(self,market_beat.haul)
 if catches.busy():catches.pose(self)
 if mode=="boat" and board.is_empty():
  paddle_pose()
  blade_contact(dt)
 if oars_and_pedals.pushing:
  var side=oars_and_pedals.pushing
  reach_hand(hero,1 if side<0 else 0,fork.to_global(Vector3(side*.324,.287,.132)))
 if mode=="bike":
  for k in 2:reach_hand(hero,k,fork.to_global(Vector3((-.324 if k==0 else .324),.287,.132)))
 if mode=="jeep":
  for i in 2:
   var wheel0=jeep_art.get_node("Steering")
   reach_hand(hero,i,wheel0.to_global(R*(.18 if i==0 else -.18)))
 if not board.is_empty():boarding_pose(dt)
 if switches.homes.motion:
  if mode!="foot" or not board.is_empty() or swimming.wet or swimming.air>0.:switches.homes.cancel(self)
  else:switches.homes.animate(self,dt)
 elif hand_anim>0 and mode=="foot" and board.is_empty():
  var a=sin(PI*clampf(hand_anim,0,1))
  hero.body.rotation.x=-.19*a
  hero.body.position.y-=.081*a
  for i in 2:
   hero.legs[i].rotation.x+=.411*a
   hero.knees[i].rotation.x-=.77*a
  var reach=sample_clip("reach",1.-clampf(hand_anim,0,1))
  hero.arms[1].rotation.x=lerpf(hero.arms[1].rotation.x,reach[6],a)
  hero.fore[1].rotation.x=lerpf(hero.fore[1].rotation.x,reach[7],a)
  hand_anim=maxf(0,hand_anim-dt)
 if call_gesture>0.:
  call_gesture=maxf(0.,call_gesture-dt)
  if mode=="foot" and board.is_empty():
   var wave=smoothstep(0.,.23,minf(call_gesture,1.08-call_gesture))
   hero.arms[1].rotation=hero.arms[1].rotation.lerp(Vector3(.39,0,1.89),wave)
   hero.fore[1].rotation=Vector3(.34,0,1.04+sin(call_gesture*17.)*.24)*wave
 if not cafe.locked() and board.is_empty() and carry and tea and mode=="foot":hero.arms[1].rotation.x=.18
 carry.visible=not cafe.locked() and tea and mode=="foot" and board.is_empty() and swimming.blend<.12
 passengers.tick(dt)
 if mode=="ferry":shuttle.tick(self,dt)
 elif draw_step:shuttle.tick(self,visual_dt)
 if mode=="moto":riding.place(self,dt)
 if mode=="drive":
  hero.root.visible=false
  loan.driver.tick(dt,loan.dyn,travel_view and loan.detail==0)
 loan.crew_tick(dt)
 monsoon.tick(self,dt)
 combustion.tick(self,dt)
 damage.tick(self,dt,false)
 road_grime.tick(self,dt)
 stalls.tick(self,dt)
 chatter.tick(self,dt)
 if draw_step:finish_people(visual_dt)
 elif hero.has("market_parcel") or flags.has("bundle"):preload("res://market_parcel.gd").delivery(self)
 if draw_step:fauna.animate(self,visual_dt)
 if draw_step:village_dog.animate(self,visual_dt)
 if draw_step:groves.animate(self,visual_dt)
 if draw_step:paddy.animate(self,visual_dt)
 staff_jobs.tick(self,dt)
 commons.tick(self,dt)
 distance_lod.tick(self,dt)
 hunger.tick(self,dt)
 tea_service.tick(self,dt)
 var serving_dt=dt*(2.4 if cafe.speed_up and not chaya.busy else 1.)
 waiter.tick(self,serving_dt)
 cafe.tick(self,serving_dt)
 swimming.animate(self,dt)
 river_visits.tick(self,dt)
 if well.busy:well.animate(self,dt)
 if draw_step:glance.tick(self,visual_dt)
 monsoon.react(self,dt)
 rain.position=actor.position+UP*10
 if raining:rain_cover.residual=rain.lifetime
 if rain_cover.residual>0.:
  rain_cover.residual-=dt
  if draw_step:rain_cover.collect(self)
 rain_cover.tick(self,dt)
 lantern.position=actor.position+UP*2.1
 update_goal()
 update_prompt()
 # Move the school cast once per displayed frame. Both ball simulations
 # subdivide long frames internally and actions are queued until consumed.
 if draw_step or test:
  school.tick(self,dt if test else visual_dt)
  slates.tick(self)
  sand.tick(self,dt if test else visual_dt)
  market_beat.tick(self,dt if test else visual_dt)
  events.tick(self,dt if test else visual_dt)
  post.tick(self,dt if test else visual_dt)
  households.tick(self,dt if test else visual_dt)
 update_camera(dt)
 feast.tick(dt)
 if draw_step or test:
  presence.resolve(self,dt if test else visual_dt)
  post.rounds.after_space()
  post.visitors.after_space()
 incidents.tick(self,dt)
 health.tick(self,dt)
 river_life.view(self,dt,Input.is_key_pressed(KEY_CTRL))
 if not board.is_empty():vehicle_camera(dt)
 chaya.camera(self,dt)
 cafe.camera(self,dt)
 if well.busy:well.camera(self,dt)
 if school.playing:
  hero.root.hide()
  school.camera(self)
 paper.tick(self,dt)
 journal.tick(self,dt)
 rain_pose_elapsed+=dt
 if draw_step:glass_rain.tick(self,visual_dt)
 if draw_step:mirrors.tick(self,visual_dt)
 if arrival.active:arrival.tick(self,dt)

func on_foot(dt,move,running):
 if swimming.air>0.:
  swimming.fly(self,dt)
  return
 var f=Vector3(-sin(yaw),0,-cos(yaw))
 var input=f*move.y+Vector3(-f.z,0,f.x)*move.x
 if switches.homes.motion:input=switches.homes.approach(self,dt,input)
 if stamina<=3.:catching_breath=true
 if stamina>=17. or not running:catching_breath=false
 var recovery=incidents.recovery.player(self)
 var fast=running and (swimming.wet or recovery.sprint) and stamina>3 and not catching_breath and move.length()>.1
 var p=actor.position
 var in_paddy=monsoon.paddy(self,p)
 var size_factor=clampf(hero.profile.height/178.,.65,1.)
 var pace=(RUN_PACE if fast else WALK_PACE)*size_factor*(lerpf(.85,.58,farm_level/.096) if in_paddy else 1.0)
 if not swimming.wet:pace*=recovery.pace
 pace=swimming.pace(self,pace,fast)
 if not swimming.wet and not input.is_zero_approx():
  pace=lerpf(minf(pace,.91*size_factor),pace,verandas.pace(p,input))
 stamina=clampf(stamina+dt*(-5.0 if fast else (1.95 if move.is_zero_approx() else .67)),0,100)
 if in_house:pace=minf(pace,2.0)
 var flat=actor.velocity
 flat.y=0.
 var stream=current_at(p)*swimming.blend if swimming.wet else Vector3.ZERO
 # Releasing the stick or all directions plants the feet. Do not cancel
 # a river current, a jump or the short approach to a light switch.
 var planted=not swimming.wet and input.is_zero_approx() and actor.is_on_floor()
 var v=Vector3.ZERO if planted else flat.move_toward(input*pace+stream,dt*24)
 v.y=-.64 if actor.is_on_floor() else minf(0.,actor.velocity.y)-dt*18
 actor.velocity=presence.walk(self,v,dt)
 var old=actor.position
 swimming.before_move(self,dt)
 actor.move_and_slide()
 shuttle.separate(self)
 swimming.after_move(self,old)
 avoid_bus(old)
 if actor.position.y< -2.5:rescue()
 if not swimming.wet and move.is_zero_approx() and v.length_squared()<.65:actor.velocity=Vector3.ZERO
 speed=Vector2(actor.position.x-old.x,actor.position.z-old.z).length()/maxf(dt,.001)
 winded.travel(dt,fast,speed/size_factor,stamina)
 var travel=actor.position-old
 if swimming.wet:
  travel-=stream*dt
  swimming.through_water=Vector2(travel.x,travel.z).length()/dt
 # A short step away from the post is a backstep. Keep facing the handle.
 if switches.homes.motion:return
 if travel.x*travel.x+travel.z*travel.z>.000001:
  hero.root.rotation.y=rotate_toward(hero.root.rotation.y,atan2(-travel.x,-travel.z),dt*11.8)
 elif input.length_squared()>.02:
  hero.root.rotation.y=rotate_toward(hero.root.rotation.y,atan2(-input.x,-input.z),dt*8.)

func avoid_bus(old):
 var p=bus.to_local(actor.position)
 var last=bus.to_local(old)
 if absf(p.x)<1.55 and absf(p.z)<3.76 and (absf(last.x)>=1.55 or absf(last.z)>=3.76 or (absf(p.x)<=absf(last.x) and absf(p.z)<=absf(last.z))):
  actor.position=old
  speed=0

var oars_and_pedals=preload("res://active_travel.gd").new()
func drive(dt,move):
 oars_and_pedals.travel(self,dt,move,Input.is_key_pressed(KEY_SPACE))

# A two-link leg meets the actual pedal spindle in the bicycle frame.
const SOLE_ON_PEDAL=Vector3(0,-.075,-.128)
func pedal_pose():
 hero.root.global_transform=bicycle.global_transform*Transform3D(Basis.IDENTITY,Vector3(0,0,.168))
 hero.body.rotation=Vector3(-.462-.24*absf(sin(fork.rotation.y)),fork.rotation.y*.6,0.)
 var walk_back=oars_and_pedals.walking
 hero.body.position=UP*1.006-hero.body.basis*(UP*.79)+Vector3(0.,-.276,-.174)*walk_back
 for k in 2:
  var angle=crank+PI*k
  pedals[k].rotation.x=angle
  var slope=-.24+.435*cos(angle)
  platforms[k].rotation.x=slope-angle
  var ankle=platforms[k].to_global(-SOLE_ON_PEDAL)
  if walk_back>.0001:ankle=ankle.lerp(oars_and_pedals.foot(self,k),walk_back)
  var thigh=hero.legs[k]
  var v=ankle-thigh.global_position
  var f=v.normalized()
  var pole=bicycle.global_basis*Vector3((k*2-1)*.175,0,-1)
  var bend=(pole-f*f.dot(pole)).normalized()
  var joint=thigh.global_position+v*.5+bend*sqrt(maxf(0.,.355*.355-v.length_squared()*.25))
  thigh.global_basis=Basis(Quaternion(Vector3.DOWN,(joint-thigh.global_position).normalized()))
  var shin=hero.knees[k]
  shin.global_basis=Basis(Quaternion(Vector3.DOWN,(ankle-shin.global_position).normalized()))
  hero.feet[k].global_basis=platforms[k].global_basis.slerp(Basis(UP,heading),walk_back)

 preload("res://rider.gd").cycle_wrap(hero,true)

var service_contact=preload("res://bus_contact.gd").new()
var bus_steer=0.
var bus_rotations={}
func steer_bus(dt,travel,turn):
 # Roll each wheel along its arc. Reduce the inner wheel's turning radius.
 # Derive steer from signed rear-axle travel. Preserve the steering lock
 # if the driver stops mid-turn, including during a reversing manoeuvre.
 var wheelbase=5.263 if service_model=="bus" else 5.553
 if absf(travel)>.0001:
  var curvature=clampf(turn/travel,-.137,.137)
  bus_steer=move_toward(bus_steer,atan(wheelbase*curvature),dt*1.52)
 var curve=tan(bus_steer)/wheelbase
 for hub in bus_hubs:
  var front=hub.position.z>0.
  var scale_arc=1.-hub.position.x*curve
  var swivel=atan2(tan(bus_steer),scale_arc) if front else 0.
  var roll=fposmod(bus_rotations.get(hub,0.)+travel*scale_arc/(.481*cos(swivel)),TAU)
  bus_rotations[hub]=roll
  hub.basis=Basis(UP,swivel)*Basis(R,roll)
 bus_art.get_node("Steering").basis=Basis(Vector3(0,-.57,.82).normalized(),bus_steer*2.36)

func move_bus(dt,mixed=false):
 if bus.has_meta("clearing"):return
 var opening=bus_wait>.67 and absf(bus_speed)<.001
 bus_door=move_toward(bus_door,1. if opening else 0.,dt*(1.4 if opening else 1.95))
 bus_panel(bus_art,bus_door)
 bus_art.get_node("ConductorHead").rotation.y=lerp_angle(bus_art.get_node("ConductorHead").rotation.y,1.36 if opening else -.37,dt*4.)
 bus_art.get_node("DriverHead").rotation.y=.13*sin(cars_clock*1.38)+(.51 if opening else 0.)
 if not opening:bus_invited=false
 if bus_wait>0. or bus_door>.001:service_contact.fit(self)
 if bus_wait>0:
  bus_wait=maxf(0,bus_wait-dt)
  bus_speed=0
  return
 if bus_door>.001:return
 traffic_brain.move_coach(self,dt,not test or mixed)
 service_contact.fit(self)

func update_camera(dt):
 if loan.controls_camera():return
 if mode=="drive":
  loan.camera(dt)
  return
 if mode=="moto":
  riding.camera(self,dt)
  return
 if mode=="jeep" and board.is_empty() and travel_view:
  loan.jeep_camera()
  return
 if travel_view and board.is_empty() and mode in ["jeep","bus","ride"]:
  hero.root.visible=false
  var chair=seat_frame()
  cam.position=chair*Vector3(0,.864,.048 if mode=="jeep" else -.032)
  cam.look_at(cam.position+Vector3(-sin(yaw)*cos(pitch),-sin(pitch),-cos(yaw)*cos(pitch)))
  return
 var pivot=actor.position+UP*(1.43*hero.profile.height/178. if mode=="foot" else (.547 if mode in ["bus","ride"] else (.67 if mode in ["boat","ferry"] else 1.43)))
 if swimming.wet:pivot.y=lerpf(pivot.y,.27+swimming.entry_lift(),swimming.blend)
 var f=Vector3(-sin(yaw)*cos(pitch),-sin(pitch),-cos(yaw)*cos(pitch))
 var wanted=dist+(5.0 if mode=="bus" else 3.4 if mode in ["jeep","ride","cart"] else (2.4 if mode=="bike" else (-.88 if mode in ["boat","ferry"] else 0.)))
 if commons.seated and mode=="sit":pivot=hero.hips.global_position+UP*.46
 if not board.is_empty():pivot=hero.hips.global_position+UP*.32
 # Slide out over the throwing shoulder so the player and target separate.
 # Keep the usual camera collision sweep and respect first-person view.
 if mode=="foot" and not use_view and groves.shoulder_view>0.:
  var blend=smoothstep(0.,1.,groves.shoulder_view)*(1.-smoothstep(.23,.42,-pitch))
  var right=Vector3(cos(yaw),0,-sin(yaw))
  # Keep the player left of the guide. Sweep to the pivot as well as
  # down the camera boom so a wall cannot get between player and lens.
  var slide=.68*blend
  var clearance=sight.reach(self,pivot,right,slide,1|2|4|32)
  pivot+=right*clearance
  f=f.rotated(UP,.70*minf(blend,clearance/.68))
  wanted=lerpf(wanted,minf(wanted,4.15),blend)
 sight.follow(self,pivot,f,wanted,dt)
 if village_dog.petting:village_dog.camera(self)
 if swimming.blend>.05 and view_dist<.64:
  var eye=hero.head.get_node("Portrait").to_global(Vector3(0.,.15,-.142))
  cam.position=cam.position.lerp(eye,swimming.blend*(1.-smoothstep(.01,.64,view_dist)))
 if swimming.wet and cam.position.y<-.023:
  cam.position.y=-.023
  if view_dist>.61:cam.look_at(pivot)

func update_goal():
 if mode=="cart":market_beat.lift.goal(self);return
 if mode=="ferry":
  shuttle.goal(self)
  return
 if trails.goal(self) or sand.goal(self):return
 if mode in ["fish","hen"]:
  goal_pos=pos
  task="KARIMEEN" if mode=="fish" else "THE HEN YARD"
  objective="Watch the line" if mode=="fish" else "Follow the hen"
  return
 if mode=="drive":
  task=loan.label.to_upper()
  objective="X   Door at a stop" if loan.coach else "E   Park and step out"
  goal_pos=pos
  if loan.coach:
   var idx=loan.nearest_stop()
   if idx>=0:
    objective="X   Close doors" if loan.door_request else "X   Open doors"
   else:
    var best=INF
    var ahead=-1
    for i in route.size():
     var gap=route[i]-bus.position
     if gap.dot(bus_art.global_basis.z)>0. and bus_art.global_basis.z.dot(traffic_brain.service12.forward(i))>.34 and gap.length()<best:
      best=gap.length()
      goal_pos=route[i]
      ahead=i
    if ahead>=0:objective=traffic_brain.service12.name_of(ahead)+"   ·   %d m"%ceili(best)
  return
 if not hailed and passengers and passengers.guide():return
 if mode=="ride":
  task=ride.driver.to_upper()+"    /    "+ride.label.to_upper()
  var trip=traffic_brain.jobs.describe(ride)
  objective=("Step out at the verge" if traffic_brain.kerb.parked(ride) else "Finding a safe verge") if ride_exit else trip.get("place","Q   Talk     V   Cabin")
  goal_pos=trip.destination
  if hire_meter.destination and not ride_exit:
   var stop=hire_meter.destination
   goal_pos=stop.pos
   objective="%s   ·   %d m   ·   ₹%d"%[stop.title,ceili(fposmod(stop.d-ride.d,ride.path.get_baked_length())),hire_meter.fare]
  return
 if mode=="bus":
  var service=traffic_brain.service12
  task="BUS TO "+service.board(self).to_upper()+"   ·   Q Stops   B Bell"
  objective=("Requested   ·   " if passengers.bell else "Next   ·   ")+service.label(self)
  if bus_wait>.67:objective=service.name_of(stop_idx)+"  ·  E Get off"
  goal_pos=route[service.next_stop(self)]
  return
 if hailed and mode=="foot":
  task="LIFT    /    "+hailed.label.to_upper()
  goal_pos=hailed.body.to_global(Vector3(1.62,.31,hailed.seat.z))
  objective="Meet "+hailed.driver+" at the door"
  if not traffic_brain.kerb.parked(hailed) and hailed.has("bay"):
   goal_pos=hailed.bay.get("door",hailed.bay.pos)
   objective=hailed.driver+" is pulling over"
   if halted_for_player():objective="Step off the road to let traffic pass"
   elif hailed.get("pause",0.)>1.5:objective=hailed.driver+" is waiting for a gap"
  return
 if routines.night_goal(self):return
 if flags.has("bundle") and not flags.has("delivered"):
  task="CHACKO’S DELIVERY"
  goal_pos=markers.Market
  objective="Take the parcel to Meena" if shops.is_open("STORES",mins) else "Meena opens at "+shops.opens("STORES")
  return
 var space_name=room_for(pos)
 if space_name!="":
  task=space_name
  var selected={"CHAYA":"Tea table","SCHOOL":"Blackboard","POST OFFICE":"Mail","STORES":"Fruit"}[space_name]
  goal_pos=interiors[selected]
  objective=("Choose a free bench" if space_name=="CHAYA" else "Explore inside · "+selected) if shops.is_open(space_name,mins) else "Closed   ·   Leave by the door"
 elif in_house:
  task="AT HOME"
  objective="Cook fish curry" if fish>0 else "Radio, bed or front door"
  goal_pos=new_markers.Kitchen if fish>0 else new_markers.Door
 elif mode=="boat":
  goal_pos=dock_point(destination_port,true)
  task="RIVER    /    G   NEXT LANDING"
  objective=PORTS[destination_port][2]+"  ·  "+str(roundi(pos.distance_to(goal_pos)))+" m"
 elif tea:
  var best=10000.0
  task="TEA RUN   %d / 3"%jobs.size()
  objective="Tea round resumes in the morning"
  goal_pos=markers.Home
  for target in jobs_done:
   if jobs.has(target) or not cast[2+jobs_done.find(target)].root.visible:continue
   var d=pos.distance_to(markers[target])
   if d<best:
    best=d
    goal_pos=markers[target]
    task="TEA RUN   %d / 3"%jobs.size()
    objective="Take hot tea to "+target
 elif jobs.size()<3:
  task="TEA RUN   %d / 3"%jobs.size()
  objective="Meet Rajan at the chayakada" if jobs.size()==0 else "Get a fresh flask from Rajan"
  goal_pos=markers.Rajan
 elif planted<3:
  task="WORK IN THE FIELD"
  if farm_level>.078:
   goal_pos=new_markers.Sluice
   objective="Drain the flooded paddy"
   return
  goal_pos=Vector3(6.5+planted*2.2,0,9.6)
  objective="Plant rice near Leela   %d / 3"%planted
 elif not flags.get("post",false):
  task="ACROSS THE BRIDGE"
  objective="Collect the school letter" if shops.is_open("POST OFFICE",mins) else "Post office opens at "+shops.opens("POST OFFICE")
  goal_pos=markers["Post office"]
 elif not flags.get("letter",false):
  task="BY HAND"
  objective="Bring the letter to the school office" if shops.is_open("SCHOOL",mins) else "School office opens at "+shops.opens("SCHOOL")
  goal_pos=markers.School
 elif fish==0 and not flags.get("supper",false):
  task="BEFORE SUPPER"
  objective="Catch a fish by the jetty"
  goal_pos=markers.Fishing
 elif not flags.get("supper",false):
  task="FISH CURRY"
  objective="Cook your catch at home"
  goal_pos=markers.Home
 else:
  task="DAY COMPLETE"
  objective="Explore or sleep at home"
  goal_pos=markers.Home

func update_prompt():
 if mode=="cart":market_beat.prompt(self);return
 if switches.homes.motion:
  prompt=""
  active=""
  return
 if sand.busy():
  prompt="Stop work" if sand.action=="load" else "Cancel"
  active="Sand"
  return
 if oars_and_pedals.pushing:
  active="Push bicycle"
  prompt="Park bicycle   ·   W/S Walk   ·   A/D Turn   ·   X Release"
  return
 if incidents.prompt(self):return
 if health.prompt(self):return
 if shuttle.prompt(self):return
 if well.busy or village_dog.petting or catches.busy() or swimming.wet or swimming.air>0.:
  active=""
  prompt=""
  return
 var advice=wading.prompt(self)
 if advice!="":
  active="Closed"
  prompt=advice
  return
 village_prompt()
 routines.block(self)
 feast.prompt()
 school.prompt(self)
 slates.prompt(self)
 if trails.nearby(self) and active not in ["Court","Fauna","Courtyard","Switchboard"]:
  active="Tiffin"
  prompt="Pick up both tins" if trails.book.tiffin.stop==0 else "Hand over a tiffin"
  return
 if mode!="foot" or not board.is_empty():return
 var leap=swimming.jump_target(self)
 if swimming.on_bridge(self,pos) and (active=="" or active=="Closed"):
  if leap!=null:prompt="SPACE    Jump into the river"
  elif absf(pos.z-closest_span(pos.z))>2.:
   if tea:prompt="Finish the tea delivery before jumping"
   elif absf(pos.x-CHANNEL_X)>7.8:prompt="Walk along the railing toward midstream to jump"
   else:prompt="Wait for a clear landing"
  elif absf(pos.x-CHANNEL_X)<7.8:prompt="Move to either railing to jump into the river"
 elif leap!=null:
  if prompt!="" and active!="":prompt+="    ·    Space  Jump in"
  else:prompt="SPACE    Jump into the river"

func village_prompt():
 active=""
 prompt=""
 if not board.is_empty():return
 if passengers.locked(mode):
  prompt="Wait   ·   "+passengers.chosen.who+(" is getting in" if passengers.chosen.state=="enter" else " is getting out")
  return
 if post.prompt(self):return
 if events.prompt(self):return
 if market_beat.prompt(self):return
 if sand.prompt(self) or yard_water.prompt(self) or gates.prompt(self) or switches.prompt(self) or households.prompt(self):return
 if mode=="foot" and not cafe.locked() and not groves.holding and not groves.busy() and paddy.action.is_empty() and fauna.prompt(self,true):return
 if cafe.prompt(self):return
 if stalls.prompt(self):return
 if mode=="drive":return
 if mode=="foot" and groves.following_shot():return
 if mode=="foot" and groves.holding and groves.prompt(self):return
 if bodywork.prompt(self):
  if active=="Jeep":
   if passengers.school_active() and passengers.at_school(passengers.chosen):prompt="Drive   ·   Q   Drop off Balan"
   elif damage.loss("jeep")>=1.:prompt="Drive   ·   U   Repair jeep"
   elif not passengers.candidate():prompt+="    U   Repair"
  return
 if loan.service_near():
  active="Inspect vehicle"
  prompt=loan.foot_prompt()
  return
 if loan.near():
  active="Loan"
  prompt=loan.foot_prompt()
  return
 if riding.prompt(self):return
 if mode=="foot" and not hailed:
  var guest=passengers.candidate()
  if guest and pos.distance_to(guest.m.root.position)<1.39 and pos.distance_to(guest.art.global_position)>2.64:
   active="Offer"
   prompt="Talk to "+guest.who+"   ·   Offer a lift"
   return
 if mode=="ride":
  prompt=("Get out" if ride.vel<.012 and traffic_brain.kerb.parked(ride) else "Wait for the driver") if ride_exit else "Ask to stop    V  Cabin    Z  Controls    Q  Talk"
  return
 if mode=="foot" and hailed and near_door(hailed,pos):
  nearby_car=hailed
  active="Driver"
  prompt="Talk to "+hailed.driver+"  ·  "+hailed.label
  return
 if mode=="jeep":
  var r=passengers.chosen
  prompt="Park and step out" if jeep.linear_velocity.length()<.72 else "SPACE    Brake"
  if r and r.kind=="jeep":
   if passengers.at_school(r):prompt="Q   Drop off Balan" if jeep.linear_velocity.length()<.17 else "SPACE   Stop for Balan"
   elif jeep.linear_velocity.length()<.72:prompt="Park   ·   Q   Balan   ·   G   Trip"
  elif passengers.candidate():prompt="Park   ·   Q   Offer a lift"
  if jeep.linear_velocity.length()<.45 and not (r and r.kind=="jeep" and passengers.at_school(r)):
   if damage.loss("jeep")>=1.:prompt="Park   ·   U   Repair jeep"
   elif not motor.running and motor.crank_time<=0.:prompt="Park   ·   I   Start engine"
   if passengers.school_active() and not prompt.ends_with("Trip"):prompt+="   ·   G   Trip"
  return
 if mode=="foot" and pos.distance_to(jeep.position)<3.03:
  if passengers.locked("jeep"):
   prompt="Wait   ·   Passenger at the door"
   return
  active="Jeep"
  if passengers.school_active() and passengers.at_school(passengers.chosen):
   prompt="Drive   ·   Q   Drop off Balan"
   return
  if damage.loss("jeep")>=1.:
   prompt=("Close bonnet" if bonnet else "Drive")+"   ·   U   Repair jeep"
   return
  if passengers.candidate():
   prompt="Drive   ·   Q   Offer a lift"
   return
  prompt="Close bonnet   ·   U   Service" if bonnet else "Drive   ·   X   Door    O   Bonnet    U   Repair"
  return
 if mode=="bike":prompt="Park bicycle" if absf(speed)<1.4 else "SPACE    Brake";return
 if mode=="boat":
  var k=berth_at(canoe.position)
  if passengers.candidate():prompt="Moor   ·   Q   Offer a crossing";return
  prompt=("Moor at "+PORTS[k][2] if absf(speed)<=.95 else "SPACE    Slow to moor") if k>=0 else "W S    Paddle     A D    Steer     G    Destination"
  return
 if mode=="sit":prompt="Stand up     Q   Talk to Gopi" if commons.seated and commons.company(self) else "Stand up";return
 if mode=="bus":
  if bus_wait>.67 and bus_door<.95:prompt="Wait for the door to open";return
  if passengers.boarding(passengers.porter):prompt="Wait   ·   Passenger on the steps"
  else:prompt="Get off" if bus_wait>.67 else "Riding   ·   V   Cabin   Q   Talk   B   Bell"
  return
 var nearest=2.18
 for key in markers:
  var d=pos.distance_to(markers[key])
  if d<nearest:
   nearest=d
   active=key
 if planted<3:
  var d=pos.distance_to(Vector3(6.5+planted*2.2,0,9.6))
  if d<1.55:active="Plant"
 if pos.distance_to(bicycle.position)<1.69 and pos.distance_to(bicycle.position)<nearest:active="Bicycle"
 var bp=bus_art.to_local(pos)
 if bus_wait>.67 and bp.x>1.21 and bp.x<3.1 and absf(bp.z-bus_entry(bus_art))<1.0:
  if bus_door<.95:prompt="Wait for the door to open";return
  if passengers.boarding(passengers.porter):prompt="Wait   ·   Passenger on the steps";return
  active="Bus"
  prompt="Talk to the conductor  ·  ₹1"
  return
 # Leave the post itself usable. Next to the queue, speak to the
 # passenger first and keep the timetable available in their dialogue.
 if not active:
  if auto_stand.prompt(self):return
  var line=traffic_brain.service12
  var at_post=line.prompt(self)
  if at_post and pos.distance_squared_to(line.posts[line.wait_for])<.26:return
  if households.greeting(self):return
  if street.prompt(self):return
  if at_post:return
 if not active:
  for car in traffic:
   if near_door(car,pos):
    active="Driver"
    nearby_car=car
    prompt="Talk to "+car.driver+"  ·  "+car.label
    return
 if active in ["","Sit"] and commons.prompt(self):return
 if active=="Sit":active=""
 if active=="" and fauna.prompt(self):return
 if local_prompt(nearest):return
 if active=="" and paddy.prompt(self):return
 if active=="" and groves.prompt(self):return
 if catches.prompt(self):return
 if active=="Bicycle" and traffic_brain.rescue.busy():prompt=traffic_brain.rescue.notice();return
 if active!="":prompt={"Rajan":"Talk to Rajan","Fishing":"Cast a line","Bicycle":"Ride bicycle   ·   X Walk beside it","Bus":"Board bus · ₹1","Plant":"Plant a row","Canoe":"Paddle canoe","Sit":"Rest under the banyan","Market":"Visit the grocer","Home":"Go inside"}.get(active,"Visit "+active)
 if active=="Canoe":
  if passengers.locked("boat"):active="";prompt="Wait   ·   Passenger on the planks";return
  if passengers.candidate():prompt="Paddle   ·   Q   Offer a crossing"
 if active=="Market" and flags.has("bundle") and not flags.has("delivered"):prompt="Give Meena the parcel"
 if not active and mode=="foot" and hailed:prompt="Q    Cancel pickup"
 elif not active and not hailed and best_car()!=null:prompt="Q    Hail a passing driver"
 if active=="Post office" and flags.get("post",false):prompt="Post office   ·   Counter inside"
 if active in jobs_done:prompt=("Pour tea for " if tea and not jobs.has(active) else "Talk to ")+active

func message(t,duration=3.7):
 notice=t
 left=duration

var speak_time=0.
var speaking_id=0
func menu(text,buttons):
 speak_time=clampf(text.length()*.045,1.,5.)
 speaking_id=0
 var radius=2.65
 if mode=="foot":
  for m in cast:
   if m==hero or not m.root.visible:continue
   var d=m.root.position.distance_to(hero.root.position)
   if d<radius:
    speaking_id=m.root.get_instance_id()
    radius=d
 dialogue=text
 actions=buttons
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func choose(i):
 if i<0 or i>=actions.size():return
 if inspection.shop!="":inspection.close(self)
 if actions[i].size()>2 and actions[i][2] is Dictionary and actions[i][2].has("inspect"):
  inspection.open(self,actions[i][2].inspect)
  return
 var action=actions[i][1]
 dialogue=""
 actions=[]
 action.call()
 update_goal()
 update_prompt()
 save_game()

func finished(msg):
 message(msg,4.3)
 sound(695,.34,1.46)
 save_game()

func interact():
 if incidents.people.active(actor):return
 if mode=="cart":market_beat.use(self);return
 if active=="Hospital":health.use(self);return
 if active=="Road incident":
  incidents.use(self)
  if dialogue!="" and incidents.cases.option=="desk" and incidents.station.phase=="station":
   # Frame the clerk in the open part of the screen while the village
   # is paused. Normal follow and player visibility resume on exit.
   var desk=incidents.station.desk
   var side=hud.desk_side_panel()
   var offset=-.60*1.52*tan(deg_to_rad(cam.fov)*.5)*hud.size.aspect() if side else 0.
   hero.root.hide()
   cam.position=desk+Vector3(0.,1.55,-1.52)
   cam.look_at(desk+Vector3(offset,1.32 if side else 1.15,0.))
   cam.reset_physics_interpolation()
  return
 if bedtime.active:bedtime.finish(self);return
 if arrival.active:arrival.cancel(self);return
 if switches.homes.motion:return
 if feast.scene_time>=0.:feast.end_prayer();return
 if mode=="ferry" or active=="Ferry":shuttle.use(self);return
 if active=="Pillar box":post.box(self);return
 if active=="Postman":post.talk(self);return
 if active=="Village event":events.use(self);return
 if active=="Market beat":market_beat.use(self);return
 if active=="Tiffin":trails.handoff(self);return
 if active=="Sand":
  if sand.busy():sand.cancel(self)
  else:sand.use(self)
  return
 if active=="Court":feast.begin_prayer();return
 if active=="Household":households.use(self);return
 if active=="Neighbour":street.use(self);return
 if active=="YardWater":yard_water.use(self);return
 if active=="Chalk":slates.open(self,slates.index);return
 if active=="Campus":school.use(self);return
 if active=="Village visit":feast.menu();return
 if oars_and_pedals.pushing:
  oars_and_pedals.pushing=0.
  update_prompt()
  return
 if well.busy or village_dog.petting:return
 if catches.busy():catches.press(self,KEY_E);return
 if swimming.wet or chaya.active or not board.is_empty():return
 if passengers.locked(mode):return
 if mode=="drive":loan.park();return
 if active=="Fauna":
  update_prompt()
  if active=="Fauna":fauna.interact(self)
  return
 if active=="Courtyard":gates.use(self);return
 if active=="Switchboard":switches.use(self);return
 if active=="Bodywork":bodywork.interact(self);return
 if loan.near():loan.begin(loan.key,loan.car,false);return
 if riding.interact(self):return
 if mode=="bus" and passengers.boarding(passengers.porter):
  message("Keep the steps clear. Jose is holding the bus.")
  return
 if mode=="ride":
  if not ride_exit:
   hire_meter.stop_requested()
   ride_exit=true
   message(ride.driver+"   ·   I’ll stop at the next clear verge.")
  elif ride.vel<.012 and traffic_brain.kerb.parked(ride):leave_lift()
  else:message("Wait for the vehicle to stop.")
  return
 if mode=="jeep":
  park_jeep()
  return
 if mode=="bike":
  if absf(speed)>1.4:message("Brake with Space before stepping off.");return
  mode="foot"
  speed=0
  bicycle.rotation.z=0
  actor.velocity=Vector3.ZERO
  var right=Vector3(cos(heading),0,-sin(heading))*.82
  for out in [right,-right]:
   var ground_y=height_at(actor.position.x+out.x,actor.position.z+out.z)
   if absf(ground_y-actor.position.y)<.45 and not actor.test_move(actor.global_transform,out):
    actor.move_and_collide(out)
    break
  finished("Bicycle parked   ·   Stand down")
  return
 if mode=="boat":
  var port=berth_at(canoe.position)
  if port<0:message("Bring the canoe alongside a wooden landing. G selects a destination.");return
  if absf(speed)>.95:message("Hold Space to slow down before tying up.");return
  tie_to(port)
  var shore=markers.Canoe+UP*.014
  start_board(canoe,Vector3(0,.33,0),1.,true,"boat",shore,signf(shore.x-canoe.position.x))
  leave_vehicle(shore)
  yaw=PI*.5 if PORTS[port][1] else -PI*.5
  finished("Tied up at "+PORTS[port][2]+". Press E here to board again.")
  return
 if mode=="bus":
  if bus_wait<=.67 or bus_door<.92:message("Wait until the bus door opens.");return
  var land=safe_landing(bus_art,bus_entry(bus_art),2.36)
  if land==null:message("The steps are blocked. Try again in a moment.");return
  bus_wait=maxf(bus_wait,3.3)
  start_board(bus_art,BUS_SEAT,.896,true,"bus",land,1.)
  leave_vehicle(land)
  finished("You step down from the bus.")
  return
 if mode=="sit":
  if commons.seated:commons.stand(self);return
  leave_vehicle(bench_location if resting else Vector3(8,.05,-1.92))
  resting=false
  return
 update_prompt()
 if catches.interact(self):return
 if active=="Bazaar":
  var shop_id=bazaar.nearby(pos)
  stalls.open(self,shop_id)
  if shop_id in stalls.PAGES and bazaar.is_open(shop_id,mins):inspection.browse(self,shop_id)
  return
 if active=="Closed":return
 if active=="Grove":groves.interact(self);return
 if active=="Paddy":paddy.interact(self);return
 if active=="Fauna":fauna.interact(self);return
 if active=="Aal":commons.interact(self);return
 if active=="Auto stand":auto_stand.notebook(self);return
 if active=="Platform":
  traffic_brain.service12.inspect(self)
  return
 if cafe.interact(self):return
 if active=="Offer":
  passengers.speak()
  return
 if active=="Driver":
  talk_driver(nearby_car)
  return
 if active=="Market" and flags.has("bundle") and not flags.has("delivered"):
  flags.delivered=true
  if hero.has("market_parcel"):hero.market_parcel.hide()
  cash+=3
  trails.stamp(self,"Village life",3,"Parcel delivered")
  finished("Meena   ·   "+flags.get("parcel_driver","Chacko")+"’s parcel! Here’s ₹3 for bringing it over.")
  return
 if local_action():return
 match active:
  "Jeep":
   if bonnet:bonnet=false;return
   if absf(jeep_art.get_node("FrontL").rotation.y)>.05:
    message("Close the passenger door with X on that side first.")
    return
   start_board(jeep_art,JEEP_SEAT,.844,false,"jeep",pos,-1.)
   mode="jeep"
   motor.gear=1
   yaw=jeep.rotation.y+PI
   hand_anim=0.
   message("V   Cabin     W S   Drive     Space   Brake     I   Ignition     T   Auto/manual     J K   Shift     L   Lights",6)
  "Rajan":
   var choices=[]
   if jobs.size()<3:choices.append(["Fill the tea flask",take_tea])
   choices.append(["Order food or drinks",cafe.open_menu.bind(self)])
   choices.append(["Watch Rajan pull tea",cafe.watch.bind(self)])
   menu("Rajan chettan\n“Three people are waiting for tea. Leela is by the paddy, Mani at the landing, Gopi under the banyan.”" if jobs.size()<3 else "Rajan chettan\n“Everyone got their tea! Sit down for a minute.”",choices)
  "Leela","Mani","Gopi":
   if tea and not jobs.has(active):
    hand_anim=1.
    jobs[active]=true
    cash+=2
    var name_now=active
    if jobs.size()==3:tea=false
    finished(name_now+" smiles.  +₹2    ·    "+("All three teas delivered!" if jobs.size()==3 else "%d of 3 delivered"%jobs.size()))
   else:
    message({"Leela":"“Plant the three rows just west of me. ₹2 for each.”","Mani":"“Take my rod to either bank. Strike when the float goes under.”","Gopi":"“Pick up the school letter across the bridge while you’re out.”"}[active],5)
  "Market":
   stalls.meena(self)
  "Post office":
   if flags.get("post",false):message("Step inside to write a letter or check the register.")
   else:
    flags["post"]=true
    finished("A letter for the school. Cross the bridge and head north.")
  "School":
   if flags.get("post",false) and not flags.get("letter",false):
    flags["letter"]=true
    social.remember(social.id_for_school(school.FIRST),"helped",day,mins)
    cash+=4
    finished("Letter delivered to the headmaster.  +₹4")
   else:school.timetable(self)
  "Home":message("Walk up the steps to the front door.")
  "Plant":
   if farm_level>.078:
    message("The field is flooded. Open the wooden sluice by the middle path.")
    return
   hand_anim=1.
   paddy.transplant(self,planted)
   sprout[planted].visible=true
   planted+=1
   cash+=2
   stamina=maxf(0,stamina-9)
   finished("Seedlings planted.  +₹2    ·    %d of 3 rows"%planted)
  "Bicycle":
   if traffic_brain.rescue.busy():message(traffic_brain.rescue.notice());return
   if bus.to_local(bicycle.position).abs().x<1.6 and absf(bus.to_local(bicycle.position).z)<4:
    message("Let the bus pass before mounting.")
    return
   mode="bike"
   heading=bicycle.rotation.y
   oars_and_pedals.mount_cycle(self)
   actor.position=bicycle.position
   speed=0
   finished("W  Pedal     S  Slow / walk back     A D  Steer     Space  Brake     E  Park")
  "Bus":
   if bus.get_meta("clearing",false):message("Please let the crew clear the road.");return
   menu("Jose chettan   ·   Conductor\n“Route twelve to "+traffic_brain.service12.board(self)+". One rupee, any stop.”",[["Buy a ticket and board   ·   ₹1",pay_bus],["Ask about the stops",passenger_chat],["Drive this bus",loan.at_door.bind(null)]])
  "Canoe":
   start_board(canoe,Vector3(0,.33,0),1.,false,"boat",pos,signf(markers.Canoe.x-canoe.position.x))
   mode="boat"
   speed=0
   actor.position=canoe.position+UP*.33
   destination_port=2 if passengers.chosen and passengers.chosen.kind=="boat" else (moored+1)%PORTS.size()
   heading=0
   yaw=.43
   pitch=.247
   pos=actor.position
   message("G   Choose a landing     Space   Slow down     E   Moor at any landing")
  "Fishing":start_fishing()
  _:message("Move closer to a person, shop or vehicle. Press M for the map.",2)

func leave_vehicle(p):
 hire_meter.clear()
 swimming.clear()
 travel_view=false
 if ride:
  ride.hold=maxf(ride.hold,2.45)
  ride.called=true
 ride=null
 ride_exit=false
 if not board.is_empty() and not board.out:board={}
 hero.root.scale=Vector3.ONE*(hero.profile.height/178.)
 hero.body.rotation.y=0.
 mode="foot"
 actor.position=p
 actor.velocity=Vector3.ZERO
 speed=0
 pos=p

func start_fishing():
 catches.cast(self)

func stop_fishing():
 catches.stop(self)

func fishing(dt):
 catches.tick(self,dt)

func take_tea():
 tea=true
 heat=190
 finished("The flask is full. Follow the gold diamond. Deliver in any order.")

func snack():
 if cash<1:message("You need ₹1.");return
 cash-=1
 stamina=minf(100,stamina+42)
 finished("A snack from Meena. Energy restored.")

func cook():
 if fish<=0:message("Catch a fish by the river first.");return
 fish-=1
 stamina=100
 flags["supper"]=true
 finished("Karimeen curry on the veranda. You feel rested.")

func sell():
 if fish<=0:message("Try fishing at the river landing.");return
 fish-=1
 cash+=4
 finished("One karimeen sold.  +₹4")

func next_day(at_bed=false):
 switches.homes.cancel(self)
 loan.release(true)
 riding.reset(self)
 reset_doors()
 board={}
 hailed=null
 if mode=="jeep":reset_car()
 if mode in ["fish","hen"]:stop_fishing()
 if mins>=395.:day+=1
 mins=395
 stamina=100
 fish=0
 tea=false
 planted=0
 for row in sprout:row.visible=false
 jobs.clear()
 var provisions={"rice":flags.get("rice",false),"banana":flags.get("banana",false)}
 switches.homes.keep_settings(flags,provisions)
 flags.clear()
 flags.merge(provisions)
 groves.reset()
 passengers.reset()
 radio_playing=false
 swing=false
 in_house=false
 farm_level=.03
 oars_and_pedals.restore_bicycle(self)
 tie_to(0)
 canoe.rotation=Vector3.ZERO
 if at_bed:
  leave_vehicle(bedtime.STAND)
  in_house=true
  pitch=.15
 else:leave_vehicle(Vector3(-6.4,.05,23))
 yaw=-1.29
 shops.tick(self)
 bazaar.tick(self)
 routines.tick(self)
 update_sky()
 finished("Morning, day %d. A new round of tea awaits."%day)


func bus_entry(art):
 return preload("res://coach_door.gd").entry(art)
func bus_panel(art,amount):
 preload("res://coach_door.gd").pose(art,amount)

# Keep the service and riders, but preserve the new body's own axles and door.
var service_model="bus"
func select_service(key):
 if loan.coach or key not in ["bus","privatebus"] or mode=="bus" or not board.is_empty():return
 if key==service_model:return
 if passengers and passengers.boarding(passengers.porter):
  message("Let the passenger finish on the steps.")
  return
 var replacement=Fleet.mount(bus,key)
 replacement.transform=bus_art.transform
 var next_roll={}
 var next_hubs=[]
 for child in replacement.get_children():
  var old=bus_art.get_node_or_null(NodePath(child.name))
  if not old:continue
  if child.name.begins_with("Wheel"):
   child.basis=old.basis
   next_hubs.append(child)
   next_roll[child]=bus_rotations.get(old,0.)
  elif child.name in ["Steering","DriverHead","ConductorHead"]:
   child.transform=old.transform
 inertia.states.erase(bus_art)
 bus_art.visible=false
 bus_art.queue_free()
 bus_art=replacement
 bus_panel(bus_art,bus_door)
 bus_hubs=next_hubs
 bus_rotations=next_roll
 if passengers:
  passengers.change_coach(replacement)
 service_model=key
 service_contact.fit(self)
 livery.apply_one(bus_art,key)

var viewer=null
func sync_home():
 var at_home=mode in ["foot","sit"] and inside(actor.position)
 if not at_home and room_for(actor.position)=="":home_view=false
 if hero.get("home_active",false)!=(at_home and hero.profile.home_bare):
  apply_appearance(hero.profile)
  if at_home:
   home_view=true
   use_view=false

func apply_appearance(profile,keep_previous=false):
 var old=hero
 var p=Looks.decode(profile)
 var state=rng.state
 var look=Looks.for_place(p,mode in ["foot","sit"] and inside(actor.position))
 var m=person(old.root.position,p.shirt,p.cloth,1,p.female,old.root.rotation.y,look)
 # Keep the actual shirt and accessories on the saved profile while at home.
 m.home_active=look.top==8
 m.profile=p
 for key in ["phase","pace","stride","grounded","wind_world","breeze"]:
  if old.has(key) and old.profile.height==p.height:m[key]=old[key]
 rng.state=state
 cast.pop_back()
 cast[0]=m
 hero=m
 m.avatar=true
 m.root.visible=old.root.visible
 carry.reparent(m.fore[1],false)
 inertia.live_heads.erase(old.head)
 for limb in old.legs:inertia.live_legs.erase(limb)
 old.root.hide()
 if not keep_previous:old.root.queue_free()
 pose(m,.016,m.get("pace",0.))
 finish_clothes(m)

func open_studio():
 if wardrobe!=null or mode!="foot" or not board.is_empty() or dialogue!="" or viewer!=null or help or show_map:return
 wardrobe=preload("res://wardrobe.gd").new()
 hud.add_child(wardrobe)
 wardrobe.start(self)
 hud.queue_redraw()

func _unhandled_input(e):
 if incidents.custody_time>=0.:return
 if not ready_to_play or slate_editor:return
 if inspection.active:
  inspection.handle(self,e)
  return
 if cinema.active:
  cinema.handle(self,e)
  return
 if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F10:
  if not cinema.begin(self):message("Director needs a dry, unobstructed walking view.",2.)
  return
 if arrival.active or bedtime.active:
  var key=e is InputEventKey and e.pressed and not e.echo
  var tap=(e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed
  var skip=tap or (key and e.keycode in [KEY_ESCAPE,KEY_E,KEY_SPACE,KEY_ENTER])
  if bedtime.active:
   if skip:bedtime.finish(self)
   return
  if key or tap:arrival.cancel(self)
  if skip:return
 if sand.busy():
  if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE,KEY_E]:sand.cancel(self)
  return
 if school.playing:
  school.key(self,e)
  return
 if feast.scene_time>=0.:
  if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE,KEY_E,KEY_SPACE]:
   feast.end_prayer()
  return
 if ready_to_play and cafe.menu.active:
  cafe.menu.handle(self,e)
  return
 if ready_to_play and playback.handle(self,e):return
 if chaya.active and not frozen:
  if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE,KEY_E,KEY_ENTER,KEY_SPACE]:
   chaya.cancel(self)
   update_camera(1.)
  return
 if ready_to_play and cafe.handle(self,e):return
 if village_dog.petting and e is InputEventKey and e.pressed and e.keycode in [KEY_Q,KEY_E,KEY_Y,KEY_K,KEY_4,KEY_B,KEY_Z]:return
 if well.busy and e is InputEventKey and e.keycode not in [KEY_ESCAPE,KEY_P,KEY_H,KEY_M,KEY_R,KEY_F,KEY_N]:return
 if ready_to_play and groves.contest.active and not (help or frozen or show_map) and dialogue=="" and e is InputEventKey and e.pressed and not e.echo:
  if e.keycode not in [KEY_ESCAPE,KEY_E,KEY_Q,KEY_TAB,KEY_N,KEY_F3,KEY_H,KEY_F,KEY_P,KEY_SPACE]:return
 if ready_to_play and wardrobe==null and viewer==null and dialogue=="" and not (frozen or help or show_map or well.busy) and catches.handle(self,e):return
 if wardrobe!=null:
  wardrobe.handle(e)
  return
 if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_K and dialogue=="" and not (frozen or help or show_map) and mode=="foot" and not swimming.wet:
  open_studio()
  return
 if show_map and hud.map_input(e):return
 var pressed=e is InputEventKey and e.pressed and not e.echo
 if viewer!=null:
  if livery.active:
   livery.handle(e)
   return
  if not viewer.list_open:
   var click=e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and not viewer.cabin
   if (pressed and e.keycode==KEY_P) or (click and hud.paint_button().has_point(e.position)):
    if viewer.cabin:
     viewer.cabin=false
     viewer.adjust()
    livery.open(viewer)
    return
   if (pressed and e.keycode==KEY_E) or (click and hud.drive_button().has_point(e.position)):
    if loan.can_pick():loan.from_studio(viewer.item[0])
    return
  if pressed and (e.keycode==KEY_Y or (e.keycode==KEY_ESCAPE and not viewer.list_open)):
   viewer.close()
   viewer=null
  else:viewer.control(e)
  hud.queue_redraw()
  return
 if pressed and e.keycode==KEY_Y and mode not in ["ferry","cart"] and dialogue=="" and board.is_empty() and not swimming.wet and wading.depth<=0.:
  viewer=preload("res://vehicle_view.gd").new()
  add_child(viewer)
  if loan.active:
   for i in viewer.RECORDS.size():
    if viewer.RECORDS[i][0]==loan.key:viewer.display(i);break
  hud.queue_redraw()
  return
 if e is InputEventKey and e.pressed and not e.echo:
  var key=e.keycode
  if mode=="foot" and dialogue=="" and not (frozen or help or show_map) and groves.control(self,key):return
  if key==KEY_ESCAPE:
   if dialogue!="" and roadside.legacy:choose(1)
   elif dialogue!="":dialogue=""
   elif show_map:show_map=false
   elif help:help=false
   elif mode in ["fish","hen"]:stop_fishing()
   elif Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
   else:
    frozen=not frozen
    save_game()
   return
  if dialogue!="":
   if key in [KEY_1,KEY_E,KEY_ENTER]:choose(0)
   if key==KEY_2:choose(1)
   if key==KEY_3:choose(2)
   if key==KEY_4:choose(3)
   if key==KEY_5:choose(4)
   return
  if key==KEY_F4:feast.toggle_hud();return
  if key==KEY_F3:distance_lod.show_stats=not distance_lod.show_stats;return
  if key==KEY_H:help=not help;show_map=false;return
  if key==KEY_M:show_map=not show_map;help=false;return
  if key==KEY_P:frozen=not frozen;save_game();return
  if key==KEY_F:
   var w=get_window()
   w.mode=Window.MODE_WINDOWED if w.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
  if frozen or help or show_map:return
  if mode=="cart" and key not in [KEY_E,KEY_N,KEY_C,KEY_BRACKETRIGHT]:return
  if mode=="ferry" and key not in [KEY_E,KEY_R,KEY_N,KEY_BRACKETRIGHT]:return
  if key==KEY_F9:post.register(self,0);return
  if key==KEY_F8:events.open(self);return
  if key==KEY_F7:school.visit(self,school.Hours.at(day,mins)=="Games");return
  if key==KEY_F6:feast.menu();return
  if not board.is_empty() and key!=KEY_R:return
  if oars_and_pedals.pushing:
   if key in [KEY_E,KEY_X]:interact()
   if key not in [KEY_V,KEY_C,KEY_R]:return
  if swimming.air>0. and key!=KEY_R:return
  if mode=="foot" and incidents.people.active(actor):return
  if key==KEY_SPACE and swimming.jump(self):return
  if key==KEY_U and mode=="bike" and absf(speed)<.15 and damage.repair(self,"bike"):save_game();return
  if key==KEY_X and mode=="foot" and active=="Bicycle" and not traffic_brain.rescue.busy():
   oars_and_pedals.take_grip(self)
   update_prompt()
   return
  if key==KEY_8 and mirrors.toggle(self):return
  if key==KEY_X and active=="Switchboard":switches.use(self,true);return
  if key==KEY_X and mode=="foot" and active=="Kitchen":
   households.kitchen.use(self,households.houses[0])
   return
  if key in [KEY_7,KEY_KP_7] and mode in ["foot","moto","drive","jeep"]:glance.toggle(self);return
  if key==KEY_3 and mode=="foot" and not swimming.wet and not village_dog.petting and not fauna.handling and not well.busy and not groves.busy() and not cafe.locked():
   trails.open(self)
   return
  if key==KEY_5:
   journal.toggle(self)
   return
  if swimming.wet and key not in [KEY_V,KEY_C,KEY_R,KEY_BRACKETRIGHT]:return
  if mode=="foot" and key in [KEY_I,KEY_J] and not well.busy:
   if village_dog.petting or not fauna.handling.is_empty() or groves.busy() or not paddy.action.is_empty():return
   if key==KEY_J:paper.read(self)
   else:stalls.bag(self)
   return
  if wading.request(self,key):return
  if key==KEY_U and roadside.service(self):return
  if key in [KEY_COMMA,KEY_PERIOD,KEY_SLASH] and atmosphere.lamps.indicate(self,key):return
  if key==KEY_L and atmosphere.lamps.toggle(self,e.shift_pressed):return
  if key==KEY_BRACKETRIGHT:atmosphere.cycle_rate(self);return
  if key==KEY_4 and mode=="foot":umbrellas.toggle(self);return
  if key==KEY_V and loan.detail!=0:loan.detail=0;return
  if key==KEY_Z and mode=="moto" and riding.active and riding.active.state=="ride":
   loan.toggle_controls()
   return
  if key==KEY_Z and mode in ["drive","jeep","ride","bus"] and board.is_empty():loan.toggle_controls();return
  if bodywork.control(self,key):return
  if key==KEY_Q and active=="Dog" and mode=="foot" and care_for_dog(false):return
  if key==KEY_Q and commons.talk(self):return
  if mode=="drive":
   if key in [KEY_9,KEY_KP_9] and hire_meter.toggle(self):return
   loan.control(key)
   return
  if riding.control(self,key):return
  if loan.service_key(key):return
  if key in [KEY_X,KEY_O] and passengers.locked("jeep"):return
  if key==KEY_O and board.is_empty() and mode=="foot" and pos.distance_to(jeep.position)<3.1:
   bonnet=not bonnet
   if bonnet:message("L   Test lights     U   Repair, refill and charge     O   Close")
  if key==KEY_Z and mode=="foot":
   if Looks.can_tuck(hero.profile):
    apply_appearance(Looks.switch_fold(hero.profile.duplicate(true)))
    message("Madakki kuthu   ·   Folded to the knee" if hero.profile.folded else "Unfolded   ·   Full length")
    save_game()
   else:message("Wear a mundu or lungi to fold the hem.")
   return
  if key==KEY_U and mode=="foot" and inside(actor.position):
   if not hero.profile.child and not hero.profile.female:
    var outfit=hero.profile.duplicate(true)
    outfit.home_bare=not outfit.home_bare
    home_view=true
    use_view=false
    apply_appearance(outfit)
    message("Shirt off at home   ·   Automatically dressed outside" if outfit.home_bare else "Shirt on at home")
    save_game()
   return
  if key==KEY_L and (mode=="jeep" or (bonnet and pos.distance_to(jeep.position)<3.1)):motor.lamps=not motor.lamps
  if mode=="jeep":
   if key==KEY_I:
    if damage.loss("jeep")>=1.:
     message("Jeep disabled   ·   Stop and press U to repair.")
     return
    if engine_on or motor.crank_time>0.:
     motor.stop()
     engine_on=false
     motor_sound.stop()
    else:
     motor.start()
   if key==KEY_T:
    motor.automatic=not motor.automatic
    message("Automatic    W forward / S reverse" if motor.automatic else "Manual    J down / K up    W throttle / S brake    Automatic clutch")
   if not motor.automatic and key in [KEY_J,KEY_K]:
    if not motor.change(motor.gear+(1 if key==KEY_K else -1),car_velocity):message("Gear unavailable at this speed.",1.)
  if key==KEY_E:interact()
  if key==KEY_G and (mode=="foot" or (mode=="jeep" and passengers.school_active())) and board.is_empty():passengers.route_key()
  if key==KEY_G and mode=="boat":
   if passengers.chosen and passengers.chosen.kind=="boat":message("Post road is marked for Devaki.")
   else:destination_port=(destination_port+1)%PORTS.size()
  if key==KEY_V:
   if mode in ["bus","ride","jeep"]:
    travel_view=not travel_view
    if travel_view:
     yaw=seat_frame().basis.get_euler().y
     pitch=.085
     gaze_return=0.
   elif mode=="foot" and (inside(actor.position) or room_for(actor.position)!=""):
    home_view=not home_view
    use_view=false
    pitch=.15
   else:use_view=not use_view
  if key==KEY_X and mode=="foot" and board.is_empty() and pos.distance_to(jeep.position)<3.1:
   var side=1 if jeep.to_local(pos).x>0. else -1
   toggle_jeep_door(side)
  if key==KEY_Q and board.is_empty():
   if mode=="foot" and hailed:
    cancel_hail()
    return
   if passengers.speak():return
   if mode=="foot":hail_driver()
   elif mode in ["ride","bus"]:passenger_chat()
  if key==KEY_R:rescue()
  if key==KEY_B:
   if mode in ["jeep","moto"]:
    loan.voice.honk(self,"jeep" if mode=="jeep" else riding.active.kind)
    return
   if mode=="bus":
    passengers.ring()
    update_goal()
    return
   bell_lock=2.
   sound(1048,.84,1.003,.19)
   dog_love=2.
   if mode=="bike":message("Ring ring! Pedestrians are making way.")
  if key==KEY_C:travel_view=false;use_view=false;dist=3.2 if dist>6 else (8.4 if dist>4 else 5.05)
 if e is InputEventMouseButton and e.pressed:
  if dialogue!="":
   var v=hud.get_local_mouse_position()
   for i in actions.size():
    if hud.action_area(i).has_point(v):choose(i);return
   if roadside.legacy:return
   dialogue=""
   return
  if help or show_map or frozen:
   help=false
   frozen=false
   show_map=false
   return
  if e.button_index==MOUSE_BUTTON_LEFT and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED and hud.atlas.radar_centre.is_finite():
   var point=hud.get_global_transform_with_canvas().affine_inverse()*e.position
   if point.distance_to(hud.atlas.radar_centre)<=hud.atlas.radar_radius+9. or hud.atlas.radar_label.has_point(point):
    show_map=true
    hud.queue_redraw()
    return
  if e.button_index==MOUSE_BUTTON_WHEEL_UP:dist=maxf(2.25,dist-.5)
  if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:dist=minf(10.0,dist+.5)
  if e.button_index==MOUSE_BUTTON_RIGHT:
   Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_VISIBLE
 if e is InputEventMouseMotion and (Input.mouse_mode==Input.MOUSE_MODE_CAPTURED or e.button_mask&MOUSE_BUTTON_MASK_LEFT) and dialogue=="" and not (frozen or show_map or help):
  if mode=="boat":camera_free=4.0
  gaze_return=3.5
  yaw-=e.relative.x*.0042
  pitch=clampf(pitch+e.relative.y*.004,-1.22,1.18)

func save_game(path=SAVE):
 if (test and path==SAVE) or not ready_to_play:return
 var saved=actor.position if mode in ["foot","bike","fish","hen"] else START
 if mode=="cart":saved=market_beat.lift.pickup
 if mode=="ferry":saved=shuttle.safe_landing()
 if cafe.locked():saved=cafe.exit_pos
 if sand.busy():saved=sand.start
 if swimming.wet or swimming.air>0.:saved=swimming.last_dry if swimming.last_dry!=Vector3.ZERO else START
 var out={"rainwater":monsoon.fill,"road_film":monsoon.film,"roof_water":monsoon.roof_flow,"route12":service_model,"motor":motor.snapshot(),"port":moored,"swing":swing,"level":farm_level,"cash":cash,"x":saved.x,"z":saved.z,"bike_x":bicycle.position.x,"bike_z":bicycle.position.z,"heading":bicycle.rotation.y,"day":day,"mins":mins,"stamina":stamina,"tea":tea,"heat":heat,"jobs":jobs,"flags":flags,"fish":fish,"planted":planted,"yaw":yaw,"mute":muted}
 out["field_notes"]=trails.book
 out["family_day"]=fauna.born
 out["game_volume"]=playback.gain
 out["appearance"]=Looks.encode(hero.profile)
 out["portraits"]=[]
 for profile in saved_looks:out.portraits.append(Looks.encode(profile))
 out["motos"]=riding.snapshot()
 out["livery"]=livery.snapshot()
 out["fleet_engines"]=loan.snapshot()
 out["boots"]=bodywork.snapshot()
 out["damage"]=damage.snapshot()
 out["road_grime"]=road_grime.snapshot()
 out["incidents"]=incidents.snapshot()
 out["health"]=health.snapshot()
 out["paddy"]=paddy.snapshot()
 out["fruit"]=fruit
 out["gates"]=gates.snapshot()
 out["houses"]=households.snapshot()
 out["kitchens"]=households.kitchen.snapshot()
 out["social"]=social.snapshot()
 out["budgets"]=households.budget.snapshot()
 out["commutes"]=households.commutes.snapshot()
 out["market_trips"]=households.travel.snapshot()
 out["post"]=post.ledger.snapshot()
 out["village_events"]=events.snapshot()
 out["market_beat"]=market_beat.snapshot()
 out["sand"]=sand.snapshot()
 out["shutters"]=home_windows.snapshot()
 out["slates"]=slates.snapshot()
 out["stock"]=stock
 out["parked_jeep"]=roadside.snapshot(self)
 out["school_trip"]=passengers.snapshot_school()
 if roadside.legacy:out["offer_school_recovery"]=true
 out["orchard"]=groves.snapshot(self)
 var f=FileAccess.open(path+".tmp",FileAccess.WRITE)
 if not f:return
 f.store_string(JSON.stringify(out))
 f.close()
 DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))

func load_game(path=SAVE):
 if not FileAccess.file_exists(path):return
 var d=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not d is Dictionary or not d.has_all(["x","z","bike_x","bike_z","jobs","flags","cash","mins"]):return
 switches.homes.cancel(self)
 if d.get("appearance") is Dictionary:
  var profile=Looks.decode(d.appearance)
  if path=="user://monsoon14.json":
   var legacy=Looks.preset(0)
   legacy.cloth=Color("f8e5b2")
   legacy.bottom=0
   legacy.towel=true
   if profile==Looks.derive(legacy):profile=Looks.preset(0)
  if profile!=hero.profile:apply_appearance(profile)
 var library=d.get("portraits")
 for i in 3:
  saved_looks[i]=Looks.decode(library[i]) if library is Array and library.size()>i and library[i] is Dictionary else null
 actor.position=Vector3(d.x,surface_height(d.x,d.z)+.07,d.z)
 # An older save can lie on a strip of bank that is now underwater.
 # Keep bridge and jetty saves on their decks and shift only submerged feet.
 if actor.position.y<-.155 and river_depth(d.x,d.z)>.01:
  var left=bank_at(d.z,true)
  var right=bank_at(d.z,false)
  var x=left-.72 if d.x<(left+right)*.5 else right+.72
  actor.position=Vector3(x,surface_height(x,d.z)+.07,d.z)
 if path!=SAVE:actor.position=clear_new_plot(relocate_legacy(actor.position))
 if path=="user://monsoon12.json" and Vector2(d.x,d.z).distance_to(Vector2(-1.2,10.9))<.3:actor.position=START
 riding.restore(self,d.get("motos",[]))
 motor.restore(d.get("motor",[]))
 tie_to(clampi(int(d.get("port",0)),0,PORTS.size()-1))
 swing=d.get("swing",false)
 if _in_threshold(actor.position):swing=true
 door_pivot.rotation.y=PI*.5 if swing else 0.
 door_block.set_deferred("disabled",swing)
 farm_level=d.get("level",.03)
 oars_and_pedals.restore_bicycle(self,d.bike_x,d.bike_z,d.get("heading",0))
 cash=maxi(0,int(d.cash))
 # Only previous editions get the starting float, never a normal v21 reload.
 if path.begins_with("user://") and path!=SAVE and not d.has("stock"):cash=maxi(cash,50)
 stock=stalls.restore(d.get("stock",{}))
 day=int(d.get("day",1))
 trails.book=d.get("field_notes",{})
 fauna.grow(self,clampi(int(d.get("family_day",day)),1,day))
 select_service(d.get("route12","bus"))
 livery.restore(d.get("livery",{}))
 loan.restore(d.get("fleet_engines",{}))
 mins=float(d.mins)
 stamina=float(d.get("stamina",100))
 tea=d.get("tea",false)
 heat=float(d.get("heat",0))
 jobs=d.jobs
 flags=d.flags
 monsoon.restore(d)
 switches.sync(self)
 fish=int(d.get("fish",0))
 planted=clampi(int(d.get("planted",0)),0,3)
 for i in 3:sprout[i].visible=i<planted
 fruit=clampi(int(d.get("fruit",0)),0,99)
 groves.restore(d.get("orchard",{}))
 bodywork.restore(d.get("boots",{}))
 damage.restore(d.get("damage",{}))
 road_grime.restore(d.get("road_grime",{}),self)
 incidents.restore(d.get("incidents",{}))
 health.restore(d.get("health",{}))
 paddy.restore(d.get("paddy",{}))
 yaw=d.get("yaw",.62)
 muted=d.get("mute",false)
 var old_volume=d.get("game_volume",80)
 if old_volume is float or old_volume is int:playback.gain=clampi(int(old_volume),5,100)
 playback.sync(self)
 if actor.position.distance_to(bus.position)<4:actor.position.x=road(actor.position.z)+3.35
 actor.position=bazaar.relocate(actor.position)
 gates.restore(self,d.get("gates",{}))
 households.restore(self,d.get("houses",{}))
 households.kitchen.restore(self,d.get("kitchens",{}))
 social.restore(d.get("social",{}))
 households.budget.restore(d.get("budgets",{}))
 households.travel.restore(self,d.get("market_trips",{}))
 households.commutes.restore(self,d.get("commutes",{}))
 sand.restore(self,d.get("sand",{}))
 post.restore(d.get("post",{}))
 events.restore(d.get("village_events",{}),day)
 market_beat.restore(d.get("market_beat",{}))
 home_windows.restore(d.get("shutters",[]))
 slates.restore(d.get("slates",{}))
 check_old_position=not d.has("houses")
 roadside.read_save(self,d,path)

func _notification(what):
 if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
  movement_keys.clear()
 if what==NOTIFICATION_WM_CLOSE_REQUEST:save_game()
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT and ready_to_play and not test:
  save_game()
  playback.focus(self,false)
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 if what==NOTIFICATION_APPLICATION_FOCUS_IN and ready_to_play and not test:
  playback.focus(self,true)


var failures=0
func check(ok,label):
 if not ok:
  failures+=1
  print("FAIL ",label)
 else:print("PASS ",label)

func try_here(p):
 leave_vehicle(p+UP*.04)
 update_prompt()
 interact()

func run_checks():
 set_physics_process(false)
 await get_tree().physics_frame
 await get_tree().physics_frame
 check(cash==50,"new game starts with 50 rupees")
 # The original tea run fixture begins with four rupees.
 cash=4
 preload("res://switchboard_checks.gd").run(self)
 preload("res://journey_checks.gd").run(self)
 preload("res://village20_checks.gd").run(self)
 preload("res://catches_checks.gd").run(self)
 preload("res://river_checks.gd").run(self)
 preload("res://hire_meter_checks.gd").run(self)
 preload("res://bazaar_checks.gd").run(self)
 check(cast.size()==22 and passengers.calls.size()==4 and walker.size()==9 and walls.get_child_count()>160,"characters and collision shapes")
 yaw=0.0
 leave_vehicle(Vector3(4,.05,6))
 for i in 98:on_foot(1.0/60,Vector2(0,1),false)
 check(actor.position.z<4.1,"walk forward")
 leave_vehicle(Vector3(-3,.06,5))
 for i in 190:on_foot(1.0/60,Vector2(-1,0),false)
 check(actor.position.x > -5.7 and actor.position.x < -4.5,"counter collision")
 pos=actor.position
 interact()
 choose(0)
 check(tea,"order tea from street")
 for key in jobs_done:try_here(markers[key])
 check(cash==10 and jobs.size()==3 and not tea,"complete one tea round")
 try_here(markers.Gopi)
 check(cash==10,"repeat handoff blocked")
 for i in 3:try_here(Vector3(6.5+i*2.2,0,9.6))
 check(planted==3 and cash==16 and sprout[2].visible,"rice planting")
 leave_vehicle(Vector3(19,0,6))
 preload("res://traversal17_checks.gd").run(self)
 # Freeze unrelated traffic outside the crossing for the pedestrian geometry test.
 for car in traffic:car.collider.position.y=-15.
 await get_tree().physics_frame
 leave_vehicle(Vector3(19,height_at(19,-11)+.08,-11))
 bus.position=route[0]
 for i in 340:on_foot(.01667,Vector2(1,0),true)
 print("bridge ",actor.position," ",actor.get_last_slide_collision())
 if actor.get_last_slide_collision():print("blocking ",actor.get_last_slide_collision().get_collider().get_class()," ",actor.get_last_slide_collision().get_collider().position," ",actor.get_last_slide_collision().get_normal())
 check(actor.position.x>38,"cross the bridge")
 for car in traffic:car.collider.global_transform=car.body.global_transform
 try_here(markers["Post office"])
 try_here(markers.School)
 check(flags.has("letter") and cash==20,"school letter")
 try_here(markers.Fishing)
 check(mode=="fish","start fishing")
 fishing(6)
 interact()
 check(catches.stage=="land" and catches.prize.visible and fish==0,"borrowed rod visibly lands the fish first")
 fishing(catches.LAND_TIME+.1)
 check(fish==1 and mode=="foot","timed catch")
 try_here(new_markers.Kitchen)
 check(flags.has("supper") and fish==0,"cook supper")
 try_here(markers.Canoe)
 settle_boarding()
 check(mode=="boat","board canoe")
 for i in 108:drive(.01667,Vector2(0,1))
 print("paddle ",actor.position," ",speed)
 check(actor.position.z<9,"paddle forward")
 for i in 600:drive(.01667,Vector2(0,1))
 check(actor.position.z< -16.,"paddle under bridge and beyond the former stop")
 tie_to(0)
 pos=canoe.position+UP*.33
 interact()
 settle_boarding()
 check(mode=="foot","moor at jetty")
 var parked=bicycle.transform
 leave_vehicle(bicycle.position+Vector3(.62,.04,0))
 oars_and_pedals.take_grip(self)
 for i in 12:oars_and_pedals.push(self,1./60.,Vector2(0,1))
 check(mode=="foot" and oars_and_pedals.pushing and bicycle.position.distance_to(parked.origin)>.19 and absf(bicycle.to_local(actor.position).x)>.55,"walk alongside rolling bicycle")
 cycle_stand.update(self,.25)
 check(cycle_stand.down==0.,"fold rear stand while walking the roadster")
 if oars_and_pedals.pushing:interact()
 check(not oars_and_pedals.pushing,"release bicycle on foot")
 cycle_stand.update(self,.34)
 check(cycle_stand.down==1.,"lower twin stand on release")
 bicycle.transform=parked
 try_here(bicycle.position)
 check(mode=="bike","mount bicycle")
 cycle_stand.update(self,.25)
 check(cycle_stand.down==0.,"raise stand when riding")
 var reach_error=0.
 var max_slip=0.
 var old_crank=crank
 for j in 72:
  crank=TAU*j/72.
  pose(hero,.01667,3.,1)
  fork.rotation.y=.58*sin(crank)
  pedal_pose()
  for k in 2:
   var grip=fork.to_global(Vector3((-.324 if k==0 else .324),.287,.132))
   reach_hand(hero,k,grip)
   reach_error=maxf(reach_error,hero.fore[k].to_global(Vector3.DOWN*.282).distance_to(grip))
   max_slip=maxf(max_slip,hero.feet[k].to_global(SOLE_ON_PEDAL).distance_to(platforms[k].global_position))
 fork.rotation.y=0.
 print("pedal slip in metres ",max_slip," grip error ",reach_error)
 check(reach_error<.006,"cyclist holds both grips while steering")
 check(max_slip<.002,"both soles follow rotating pedals through 360 degrees")
 crank=old_crank
 for i in 60:drive(.01667,Vector2(0,1))
 print("pedal ",actor.position," ",speed)
 check(actor.position.z<7.9 and speed>3.0,"pedal")
 interact()
 check(mode=="bike","prevent dismount at speed")
 speed=0
 interact()
 check(mode=="foot","park and dismount")
 cycle_stand.update(self,.34)
 check(cycle_stand.down==1. and cycle_stand.rotation.x==0.,"stand supports parked bicycle")
 for j in 47:move_bus(1./60.)
 try_here(bus_art.to_global(Vector3(-1.85,0,bus_entry(bus_art))))
 check(mode=="foot" and dialogue=="","boarding unavailable away from the bus door")
 try_here(bus_art.to_global(Vector3(1.85,0,bus_entry(bus_art))))
 check(dialogue.contains("Conductor") and cash==20,"talk to the conductor before paying")
 choose(0)
 for i in 510:
  move_bus(1./60.)
  if not board.is_empty():boarding_pose(1./60.)
 check(board.is_empty() and bus_door>.99,"climb the bus steps before the door closes")
 check(mode=="bus" and cash==19,"board at stop")
 var closed_in_motion=true
 for i in 780:
  move_bus(1.0/60)
  if bus_speed>.1 and bus_door>.01:closed_in_motion=false
 check(closed_in_motion,"bus door closes before departure")
 check(stop_idx==1 and bus_wait>0,"reach next stop")
 interact()
 for i in 503:
  if not board.is_empty():boarding_pose(1./60.)
 var curb=bus_art.to_local(actor.position)
 print("step down ",curb)
 check(mode=="foot" and absf(curb.z-bus_entry(bus_art))<.87 and curb.x>1.7 and board.is_empty(),"step down on the kerb side of the bus")
 var path="user://test-kadavu.json"
 save_game(path)
 cash=0
 jobs={}
 load_game(path)
 check(cash==19 and jobs.size()==3 and flags.has("supper"),"save and restore")
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 next_day()
 check(cash==19 and jobs.is_empty() and planted==0 and day==2,"daily reset")
 mins=1021.
 update_sky()
 check(raining and rain.emitting,"shower")
 try_here(markers.Rajan)
 choose(0)
 heat=.1
 _physics_process(.2)
 check(not tea,"tea expires")
 await check_village()
 test_places()
 await test_jeep()
 river_checks()
 transport_checks()
 viewer_checks()
 passengers.tests()
 preload("res://motion_checks.gd").run(self)
 preload("res://inertia_checks.gd").run(self)
 preload("res://door_checks.gd").run(self)
 await preload("res://riding_checks.gd").run(self)
 preload("res://moto_controls_checks.gd").run(self)
 preload("res://road_dynamics_checks.gd").run(self)
 preload("res://livery_checks.gd").run(self)
 preload("res://enamel_checks.gd").run(self)
 preload("res://active_travel_checks.gd").run(self)
 preload("res://wheel_contact_checks.gd").run(self)
 preload("res://cab_driver_checks.gd").run(self)
 preload("res://garage_checks.gd").run(self)
 preload("res://wardrobe_checks.gd").run(self)
 preload("res://shoreline_checks.gd").run(self)
 preload("res://wading_checks.gd").run(self)
 preload("res://village15_checks.gd").run(self)
 preload("res://layout_checks.gd").run(self)
 preload("res://sky_checks.gd").run(self)
 preload("res://umbrella_checks.gd").run(self)
 preload("res://instrumentation_checks.gd").run(self)
 preload("res://sound_checks.gd").run(self)
 preload("res://camera_checks.gd").run(self)
 preload("res://district_checks.gd").run(self)
 preload("res://greetings_checks.gd").run(self)
 preload("res://rain_checks.gd").run(self)
 preload("res://shop_checks.gd").run(self)
 preload("res://routine_checks.gd").run(self)
 preload("res://traffic161_checks.gd").run(self)
 preload("res://chaya_checks.gd").run(self)
 preload("res://tea_menu_checks.gd").new().run(self)
 preload("res://shop_layout_checks.gd").run(self)
 preload("res://cafe_checks.gd").new().run(self)
 preload("res://trading_checks.gd").run(self)
 preload("res://village_update_checks.gd").run(self)
 print("KADAVU TEST FAILURES ",failures)
 get_tree().quit(failures)


func inside(p):
 return p.x< -9.49 and p.x> -14.14 and absf(p.z-23.)<4.1

func _in_threshold(p):
 return absf(p.x+9.49)<.46 and absf(p.z-23.)<.94

func local_prompt(nearest):
 var current=room_for(pos)
 if current!="":
  active=""
  prompt=""
  var closest=1.82
  for name_now in interiors:
   var diff=interiors[name_now]-pos
   diff.y=0.
   if diff.length()<closest:
    closest=diff.length()
    active=name_now
  if active!="":prompt={"Fruit":"Examine a banana · ₹1","Groceries":"Examine rice · ₹2","Blackboard":"Use the blackboard","Desk":"Read the headmaster’s note","Mail":"Talk to the postmaster","Postbox":"Post the school reply" if flags.get("reply",false) and not flags.has("mailed") else "Send a letter"}.get(active,"Use")
  return true
 var here=inside(pos)
 var best=99.0
 var key=""
 # The villagers may pause by the sluice. Prefer the nearer interaction
 # instead of letting a passing drink recipient mask the gate.
 if active in ["Mani","Leela"] and not here:
  if pos.distance_to(markers[active])<=pos.distance_to(new_markers.Sluice):return false
 elif active in ["Boat","Bus","Plant","Rajan","Gopi","Canoe","Fishing","Bicycle"] and not here:return false
 for k in new_markers:
  if k=="Well" and not well.reachable(pos):continue
  if k in ["Kitchen","Bed","Radio"]:
   if not here:continue
   if k=="Kitchen" and pos.z>=21.46:continue
   if k=="Bed" and pos.z<=24.54:continue
   if k=="Radio" and absf(pos.z-23.)>=1.54:continue
  if here and k not in ["Kitchen","Bed","Radio","Door"]:continue
  var limit=1.85 if k in ["Kitchen","Bed","Radio","Well","Door"] else 1.4
  if k=="Door" and absf(pos.z-23.)>1.32:continue
  var v=new_markers[k]-pos
  v.y=0
  var d=v.length()
  if k=="Door" and swing and here:
   var handle=door_pivot.to_global(Vector3.FORWARD*1.23)-pos
   d=minf(d,Vector2(handle.x,handle.z).length())
  if d<limit and d<best:
   best=d
   key=k
 if not here:
  if flags.get("banana",false):
   for hen in fowl:
    if hen.body.visible and hen.body.position.distance_to(pos)<2.25:
     active="Hens"
     prompt="Feed the hens"
     return true
  var d=pos.distance_to(yard_dog.position)
  if d<best and (active=="" or d<nearest) and not tea and village_dog.available(self):
   key="Dog"
   best=d
  for id in Platforms.BENCHES.size():
   var p=Platforms.bench(self,id)
   if pos.distance_to(p)<minf(best,1.58) and active=="":
    key="Bench"
    bench_location=p
  if key=="" and active=="Home" and absf(pos.z-23.)<=1.32:
   if swing:
    active=""
    prompt=""
    return true
   key="Door"
  if key=="" and flags.get("water",false) and pos.distance_to(Vector3(-8.1,.34,19.25))<1.52:key="Flowers"
 var shutter=home_windows.nearest(pos)
 if shutter>=0 and (key=="" or (key=="Oil lamp" and best>.60)):
  active="Shutters"
  prompt=("Close" if home_windows.is_open(shutter) else "Open")+" window shutters"
  return true
 if key=="":
  if here:active="";prompt="";return true
  return false
 active=key
 prompt=new_labels.get(key,"Use "+key)
 if key=="Door":prompt="Close front door" if swing else "Open front door"
 if key=="Sluice":prompt=("Close drain" if flags.get("drain",false) else "Open drain")+"  ·  %d cm"%roundi(farm_level*100)
 if key=="Radio":prompt="Switch radio off" if radio_playing else "Tune the radio"
 if key=="Oil lamp":prompt="Put out the nilavilakku" if flags.get("lamp",false) else "Light the nilavilakku"
 if key in ["Paper","Kitchen","Oil lamp"]:prompt=paper.hint(self,key,prompt)
 if key=="Kitchen":
  if households.kitchen.by_kettle(self):prompt="Use kitchen utensils"
  elif stalls.can_cook(self):prompt="Cook vendakka sambar   ·   X Utensils"
  elif fish>0:prompt="Cook fish curry   ·   X Utensils"
  elif flags.get("rice",false):prompt="Cook kanji   ·   X Utensils"
  else:prompt="Use kitchen utensils"
  prompt=paper.hint(self,key,prompt)
 if key=="Dog":prompt="Pet or feed the dog    ·    Q   Pet"
 return true

func local_action():
 match active:
  "Blackboard":
   if flags.has("math"):slates.open(self,slates.OFFICE)
   else:menu("School office\nThe teacher left a problem. How much is 7 × 8?",[["54",wrong_sum],["56",right_sum],["Write or rub the blackboard",slates.open.bind(self,slates.OFFICE)]])
  "Desk":
   if flags.has("post") and not flags.has("letter"):
    flags["letter"]=true
    social.remember(social.id_for_school(school.FIRST),"helped",day,mins)
    cash+=4
    finished("The headmaster received your letter. +₹4")
   else:
    flags["reply"]=true
    finished("The headmaster leaves a reply. Post it in the red box across the river.")
  "Mail":post.counter(self)
  "Postbox":post.reply(self)
  "Fruit":stalls.local_goods(self,"banana")
  "Groceries":stalls.local_goods(self,"rice")
  "Hens":
   flags["banana"]=false
   feeding_point=pos
   feeding_time=14.
   finished("You scatter banana pieces. Step back and let them feed.")

  "Shutters":
   home_windows.toggle(self,home_windows.nearest(pos))
   hand_anim=1.
   update_prompt()
  "Door":
   if swing and _in_threshold(actor.position):
    message("Step clear of the doorway to close it.")
    return true
   swing=not swing
   door_block.set_deferred("disabled",swing)
   hand_anim=1.
   update_prompt()
   sound(154,.33,.62)
   message("Walk through the doorway. Look around with the mouse or arrow keys." if swing else "The door is shut.")
  "Kitchen":
   if households.kitchen.by_kettle(self):
    households.kitchen.use(self,households.houses[0])
    return true
   if stalls.can_cook(self) or fish>0 or flags.get("rice",false):households.kitchen.cooked(self)
   if stalls.can_cook(self):stalls.curry(self)
   elif fish==0 and flags.get("rice",false):
    flags["rice"]=false
    stamina=100
    stir_time=5.
    finished("The kanji is ready. Full energy.")
   elif fish>0:
    cook()
    stir_time=5.
   else:households.kitchen.use(self,households.houses[0])
  "Radio":
   radio_playing=not radio_playing or radio_shop
   radio_shop=false
   radio_time=0.
   message("A song comes through the static." if radio_playing else "Radio off.")
  "Bed":
   menu("At home\nSleep until dawn? The unfinished errands and fresh catch will reset.",[["Sleep until morning",bedtime.begin.bind(self)],["Stay awake",stay]])
  "Oil lamp":
   flags["lamp"]=not flags.get("lamp",false)
   sound(330,.32,2.)
  "Well":
   well.start(self)
   return true
  "Flowers":
   flags["water"]=false
   flags["blooms"]=true
   trails.stamp(self,"Village life",2,"Hibiscus")
   finished("The hibiscus is watered. Fresh flowers brighten the veranda.")
  "Paper":paper.bench(self)
  "Bench":sit_down(bench_location)
  "Sluice":
   flags["drain"]=not flags.get("drain",false)
   if not flags.drain and farm_level<.037 and not flags.get("sluice_pay",false):
    flags["sluice_pay"]=true
    cash+=2
    finished("The paddy is drained. Leela pays ₹2 for your help.")
   else:message("Water is draining. Close the gate below 4 cm for ₹2." if flags.drain else "Gate closed. Rain will refill the paddy.")
  "Dog":
   var choices=[["Pet the dog",care_for_dog.bind(false)]]
   var hint="Bring a fish from the jetty to feed him."
   if fish>0:
    choices.append(["Feed a fish   ·   1",care_for_dog.bind(true)])
    hint="Share a fish and he’ll follow you."
   choices.append(["Leave",stay])
   menu(hint,choices)
  _:return false
 if active!="Dog":hand_anim=1.
 save_game()
 return true

func care_for_dog(feed)->bool:
 if not village_dog.available(self) or (feed and fish<1):return false
 village_dog.begin(self,feed)
 preload("res://nuance.gd").feel(hero,"love",village_dog.DURATION,.92)
 dog_love=6.
 if feed:
  fish-=1
  flags["fed"]=true
  trails.stamp(self,"Village life",1,"Fed the dog")
  finished("The dog ate your fish. He’ll walk with you around the village.")
 return true

func room_for(p):
 for room in rooms:
  var q=room.rot.inverse()*(p-room.center)
  if absf(q.x)<4.09 and q.z<1.52 and q.z> -3.03:return room.kind
 return ""
func wrong_sum():message("Seven eights are fifty-six. Try again.")
func right_sum():
 flags["math"]=true
 cash+=1
 finished("Correct. The teacher pays ₹1 for your help.")
func stay():pass

func sit_tea():sit_down(Vector3(-4.91,0,.14))

func sit_down(p):
 resting=true
 mode="sit"
 speed=0
 bench_location=p+R*.81+UP*.14
 commons.sit_bench(self,p)
 hero.root.rotation.y=-PI/2
 yaw=-1.15
 message("The road is quiet for a moment. Press E to stand.")

func reset_doors():
 open_side=0
 for leaf in ["FrontL","FrontR"]:jeep_art.get_node(leaf).rotation.y=0.
 for vehicle in traffic:
  if vehicle.door:vehicle.door.rotation.y=0.
  vehicle.open=0.

func rescue():
 oars_and_pedals.pushing=0.
 if well.busy:well.cancel(self)
 if roadside.recover(self):return
 loan.release(true)
 riding.reset(self)
 reset_doors()
 if passengers.chosen and passengers.chosen.kind=="boat":tie_to(0)
 passengers.reset()
 board={}
 hailed=null
 if mode=="jeep":reset_car()
 if mode in ["fish","hen"]:stop_fishing()
 if mode=="boat":
  tie_to(0)
  canoe.rotation=Vector3.ZERO
 if mode=="bike":
  oars_and_pedals.restore_bicycle(self)
 leave_vehicle(Vector3(-4.12,.12,5.18))
 yaw=1.37
 pitch=.28
 use_view=false
 in_house=false
 message("Back outside Rajan’s shop. Your errands are safe.")

# The orchard simulation still samples wind at the thrower's position.
# All rooted plants use the same world field, independent of the camera.
func update_plant_wind(seconds:float,rain:float):
 var wind=Air.sample(seconds,Vector3.ZERO,rain)
 var drift=PlantWind.travel(seconds)
 for m in [arbor_shader,grass_shader]:
  m.set_shader_parameter("breeze",Vector2(wind.x,wind.z))
  m.set_shader_parameter("travel",drift)
  m.set_shader_parameter("clock_s",seconds)

func update_life(dt):
 var p=actor.position
 sync_home()
 var alone=inside(p) or room_for(p)!=""
 if alone!=in_house:
  in_house=alone
  if alone:
   if inside(p):
    var attire="     U   Change shirt" if not hero.profile.female and not hero.profile.child else ""
    message("At home     V   Camera"+attire+"     E   Use furniture",4)
   elif room_for(p)=="CHAYA":message("Sit on either side of a free table   ·   Snacks by the window")
   else:message("Inside "+room_for(p).capitalize()+"  ·  Walk up to the furniture and press E.")

 home_windows.tick(dt)
 door_pivot.rotation.y=move_toward(door_pivot.rotation.y,PI*.5 if swing else 0.,dt*3.65)
 if door_block.disabled!=swing:door_block.set_deferred("disabled",swing)
 stir_time=maxf(0,stir_time-dt)
 var flicker=.1*sin(game_time*12.7)+.065*cos(game_time*21.4)+.04*sin(game_time*34.)
 hearth.light_energy=(.49 if stir_time>0 else .32)*(1.+flicker)
 stove_flame.scale.y=(1.08 if stir_time>0 else .92)+flicker*.35
 lamp_flame.visible=flags.get("lamp",false)
 if lamp_flame.visible:lamp_flame.scale.y=1.+.12*sin(game_time*13.)+.056*sin(game_time*21.)
 lit_lamp.light_energy=1.8+.23*sin(game_time*13.) if lamp_flame.visible else 0.
 if radio_shop and not shops.is_open("CHAYA",mins):
  radio_shop=false
  radio_playing=false
 if radio_playing:
  radio_time-=dt
  if radio_time<=0:
   var song=[392,440,493,587,659,587,493,392,369,440,392,330,294,369,392,392]
   sound(song[radio_note],.51,1.002,clampf(.16-.014*p.distance_to(cafe.radio_position(self) if radio_shop else new_markers.Radio),0.,.14))
   radio_note=(radio_note+1)%song.size()
   radio_time=.32 if radio_note%4 else .61
 for node in new_roots:node.visible=flags.get("blooms",false)
 var drain=flags.get("drain",false)
 sluice.position.y=move_toward(sluice.position.y,.53 if drain else .074,dt*.47)
 farm_level=clampf(farm_level+dt*((.0017 if raining else .00011)-(.005 if drain else 0.)),.013,.096)
 dog_love=maxf(0,dog_love-dt)
 player_vehicle_speed=speed
 life_tick(dt,p,mode=="foot",dog_love>0,flags.get("fed",false))
 fishing_wave+=dt
 water_clock+=dt
 river_speed=move_toward(river_speed,.43+.32*weather_amount,dt*.041)
 river_run+=river_speed*dt
 water_mat.set_shader_parameter("river_run",river_run)
 boat_blade.visible=true
 if mode!="boat":
  oars_and_pedals.moored(self,dt)
  boat_blade.transform=stowed_paddle()
  blade_wet=false
 update_plant_wind(game_time,weather_amount)
 preload("res://vehicle_finish.gd").update(self)
 reflection_field.update(self)
 architecture.set_shader_parameter("storm",weather_amount)
 architecture.set_shader_parameter("damp",monsoon.fill)
 architecture.set_shader_parameter("roof_flow",monsoon.roof_flow)
 architecture.set_shader_parameter("rain_time",water_clock)
 if plaster is StandardMaterial3D:
  plaster.roughness=.84-weather_amount*.28
 else:plaster.set_shader_parameter("storm",weather_amount)
 for m in [ground_shader,water_mat]:
  m.set_shader_parameter("clock_s",water_clock)
  if m!=water_mat:m.set_shader_parameter("storm",weather_amount)
 river_life.update(self)
 disturbance.tick(self,dt)
 water_mat.set_shader_parameter("rain",weather_amount)
 water_mat.set_shader_parameter("wake",smoothstep(.25,3.15,absf(disturbance.player.force)))
 water_mat.set_shader_parameter("ferry_power",smoothstep(.25,3.15,absf(disturbance.ferry.force)))
 for bed in floodbeds:bed.position.y=farm_level
 if not floodbeds.is_empty():
  var mat=floodbeds[0].material_override
  mat.set_shader_parameter("clock_s",water_clock)
  mat.set_shader_parameter("rain",weather_amount)
 # Patrons turn to talk, raise a glass and return to their work.
 for i in range(1,7):
  var m=cast[i]
  if not m.root.visible:continue
  var step=dt
  if m.root.position.distance_squared_to(p)>1600.:
   m.work_dt=m.get("work_dt",0.)+dt
   if m.work_dt<.083:continue
   step=m.work_dt
  m.work_dt=0.
  greetings.patron(self,m,step,i in [1,5,6])
  var near=m.attention>.01 or m.root.position.distance_to(p)<1.25
  if i==1:
   m.arms[1].rotation.x=.33
   m.fore[1].rotation.x=.84
   m.arms[0].rotation.x=.46
   m.fore[0].rotation.x=.83
  else:staff_jobs.move_worker(self,i,step,near)
 bell_lock=maxf(0.,bell_lock-dt)
 for w in walker:
  var dx=w.m.root.position.x
  var dz=w.m.root.position.z
  if bell_lock>0 and mode=="bike" and w.m.root.position.distance_to(p)<6 and abs(dx-road(dz))<3.3:
   w.m.root.position.x=move_toward(dx,road(dz)+3.42*signf(dx-road(dz)),dt*2.1)
   w.delay=.72
  umbrellas.tick_walker(self,w,dt)
  greetings.pass_by(self,w,dt)


func check_village():
 yaw=0.
 pitch=.25
 leave_vehicle(Vector3(-5.76,.18,23.))
 await get_tree().physics_frame
 for i in 167:on_foot(1./60,Vector2(-1,0),false)
 pos=actor.position
 print("veranda ",pos)
 check(pos.x> -9.55 and pos.x< -8.35 and pos.y>.30 and pos.y<.43,"walk up the front steps without sinking or bypassing door")
 interact()
 update_life(.55)
 await get_tree().physics_frame
 await get_tree().physics_frame
 check(swing and door_block.disabled and door_pivot.rotation.y>1.48,"open the hinged door")
 for i in 93:on_foot(1./60,Vector2(-1,0),false)
 print("interior ",actor.position)
 update_life(.01)
 update_camera(.1)
 check(in_house and actor.position.y>.3 and not hero.root.visible,"walk inside with an unobstructed camera")
 for i in 330:
  on_foot(1./60,Vector2(1,0),false)
  update_life(1./60)
 print("yard ",actor.position)
 check(actor.position.x> -7.2 and actor.position.y<.14,"walk back down the steps")
 try_here(Vector3(-8.28,.35,23.))
 update_life(.6)
 await get_tree().physics_frame
 check(not swing and not door_block.disabled,"shut the door from the veranda")
 try_here(Vector3(-12.28,.35,23.28))
 check(radio_playing,"switch on radio")
 try_here(Vector3(-12.28,.35,23.28))
 check(not radio_playing,"switch off radio")
 try_here(Vector3(-8.29,.35,25.45))
 update_life(.1)
 check(lamp_flame.visible and lit_lamp.light_energy>1,"light lamp")
 try_here(new_markers.Well)
 for i in 560:
  if not well.busy:break
  well.step(self,1./60.)
 check(flags.get("water",false),"draw a pot of water")
 try_here(Vector3(-7.63,.35,19.65))
 update_life(.1)
 check(new_roots[0].visible,"water flowering plant")
 # A wandering dog closer than the paper offers petting on the same
 # key. Stage it at home until the dedicated feeding test below.
 yard_dog.position=dog_home
 canine.position=dog_home
 try_here(Vector3(-4.12,.04,-.35))
 choose(0)
 check(mode=="sit" and resting,"read paper and sit")
 interact()
 check(mode=="foot","leave tea shop bench")
 farm_level=.086
 try_here(Vector3(16.4,0,12.45))
 var start=farm_level
 update_life(18.)
 check(flags.get("drain",false) and farm_level<start and sluice.position.y>.4,"opening sluice drains actual field")
 try_here(Vector3(16.4,0,12.45))
 check(flags.get("sluice_pay",false),"reward for closing sluice below target")
 var wet=farm_level
 update_life(7.)
 check(farm_level>wet,"rain refills paddy")
 var bird=egret_flock[0]
 var y0=bird.body.position.y
 bird.flight=0
 actor.position=bird.nest
 update_life(.19)
 check(bird.body.position.y>y0+.1,"birds lift off from paddy")
 fish=1
 yard_dog.position=Vector3(-4.2,0,2.57)
 canine.position=yard_dog.position
 try_here(Vector3(-3.43,0,2.65))
 check(fish==1 and actions.size()==3,"dog waits for feeding choice")
 choose(1)
 check(flags.get("fed",false) and fish==0,"dog accepts a fish")
 var before=yard_dog.position
 dog_love=0.
 actor.position=Vector3(1,0,4.5)
 for i in 34:update_life(.016)
 check(yard_dog.position.x>before.x,"dog follows the player")
 try_here(markers.Canoe)
 settle_boarding()
 drive(.55,Vector2(0,1))
 update_life(.16)
 check(mode=="boat" and boat_blade.visible and water_mat.get_shader_parameter("wake")>.25,"canoe produces a wake")
 rescue()
 check(mode=="foot" and actor.position.distance_to(markers.Rajan)<1.6,"reset to safe ground")
 var ticks=water_clock
 update_life(.23)
 check(water_clock>ticks and water_mat.get_shader_parameter("clock_s")==water_clock,"wave time advances")
 check(absf(height_at(46,-23))>.6 and absf(road(21)-road(-4))>.7,"terrain height and winding road")
 var px=route[1]
 check(absf(px.x-road(px.z)+1.46)<.05,"stop follows bend")


 # Run the entire district timetable, including both terminal districts.
 leave_vehicle(Vector3(10.,.06,10.))
 var stops={}
 var gap=0.
 var max_swivel=0.
 var turns=[0.,0.]
 var slide=0.
 var fastest=0.
 for i in 22500:
  var old_back=bus_art.to_global(Vector3(0.,0.,-3.13))
  var old_heading=bus.rotation.y
  move_bus(.05)
  if absf(bus.position.z)>65.:
   var roll=bus_art.to_global(Vector3(0.,0.,-3.13))-old_back
   var angle=wrapf(bus.rotation.y-old_heading,-PI,PI)
   var side=Basis(UP,old_heading+angle*.5).x
   turns[int(bus.position.z>0)]+=absf(angle)
   slide=maxf(slide,absf(roll.dot(side))/3.)
   fastest=maxf(fastest,absf(angle)/.05)
  max_swivel=maxf(max_swivel,absf(bus_art.get_node("Wheel1L").basis.x.z))
  if bus_wait>0:stops[stop_idx]=true
  if stops.size()==route.size() and stop_idx==1:break
  if absf(bus.position.x)<10. and bus.position.z> -37 and bus.position.z<31:
   gap=maxf(gap,absf(bus.position.x-road(bus.position.z)))
 print("Turnouts yaw totals ",turns," peak yaw (rad/s) ",fastest," lateral rear slip (m/frame) ",slide)
 check(turns.min()>2.45 and slide<.006 and fastest<.81,"both regional approaches keep the rear axle rolling without a pivot")
 check(max_swivel>.52 and absf(bus_art.get_node("Wheel0L").basis.x.z)<.001,"bus steers its front wheels through the village bends")
 check(stops.size()==Platforms.ORDER.size() and stops.has_all(Platforms.ORDER) and gap<2.58 and traffic_brain.coach.path.get_baked_length()>5000.,"Full regional service visits all %d directional platforms"%Platforms.ORDER.size())
 var old_yaw=yaw
 yaw=PI/2
 leave_vehicle(Vector3(-6.4,.17,23))
 for i in 132:
  on_foot(.01667,Vector2(0,1),false)
  update_camera(.01667)
 check(cam.position.is_finite() and cam.position.y<4.98 and actor.position.y>.29,"approach the closed door in third person")
 yaw=old_yaw
 var blue=Vector3(16.4,.08,12.5)
 farm_level=.093
 jobs={"Leela":true,"Mani":true,"Gopi":true}
 tea=false
 planted=0
 try_here(Vector3(6.5,.05,9.6))
 update_goal()
 check(planted==0 and goal_pos==new_markers.Sluice,"flooded fields send player to the drain")
 try_here(blue)
 update_life(20)
 try_here(Vector3(6.5,.05,9.6))
 check(planted==1,"field work resumes after water drops")
 mins=1021.
 update_sky()
 var walk_count=0
 for w in walker:
  var original=w.m.root.position
  w.delay=0.
  walk_people(.2)
  if original.distance_to(w.m.root.position)>.01:walk_count+=1
 check(walk_count>=7,"pedestrians advance along their routes")
 update_life(.31)
 check(walker[0].shade.visible,"umbrellas open in the rain")
 var old_level=farm_level
 var path2="user://monsoon-regression.json"
 save_game(path2)
 flags.clear()
 farm_level=0.
 load_game(path2)
 check(absf(farm_level-old_level)<.0001 and flags.get("drain",false),"gate and water level survive reload")
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path2))


func reset_car():
 if passengers:passengers.reset_vehicle("jeep")
 motor.stop()
 for leaf in ["FrontL","FrontR"]:jeep_art.get_node(leaf).rotation.y=0.
 open_side=0
 motor.gear=1
 motor.shift=0.
 bonnet=false
 engine_on=false
 motor_sound.stop()
 jeep.linear_velocity=Vector3.ZERO
 jeep.angular_velocity=Vector3.ZERO
 jeep.global_transform=Transform3D(Basis(UP,PI*.5),truck_start)
 set_jeep_parked(true)
 if mode=="jeep":leave_vehicle(truck_start+Z*2.)

func park_jeep():
 if jeep.linear_velocity.length()>.72:
  message("Brake to a stop before stepping out.")
  return
 var landing=null
 for z0 in [-.28,-.48,.014,-.71,.26]:
  var v=jeep.to_global(Vector3(-1.82,0,z0))
  var ray=PhysicsRayQueryParameters3D.create(v+UP*.6,v-UP*2.9,1)
  var hit=get_world_3d().direct_space_state.intersect_ray(ray)
  if not hit or hit.normal.y<.75 or absf(hit.position.y-jeep.position.y)>.92:continue
  var space=PhysicsShapeQueryParameters3D.new()
  space.shape=actor.get_child(0).shape
  space.transform=Transform3D(Basis.IDENTITY,hit.position+UP*.928)
  space.collision_mask=1|2|4
  space.exclude=[actor.get_rid()]
  var path0=jeep.to_global(Vector3(-.94,0,z0))
  path0.y=hit.position.y+.81
  var clear=PhysicsRayQueryParameters3D.create(path0,hit.position+UP*.81,1|2|4,[jeep.get_rid(),actor.get_rid()])
  if not get_world_3d().direct_space_state.intersect_ray(clear).is_empty():continue
  var occupied=false
  for w in walker:
   if w.m.root.visible and w.m.root.position.distance_to(hit.position)<.65:occupied=true
  for pet in fauna.herd:
   if fauna.nearest(pet,hit.position).distance_to(hit.position)<.65:occupied=true
  if occupied:continue
  if get_world_3d().direct_space_state.intersect_shape(space,1).is_empty():
   landing=hit.position+UP*.048
   break
 if landing==null:message("No safe space beside the jeep. Move it slightly.");return
 engine_on=false
 motor.stop()
 motor_sound.stop()
 set_jeep_parked(true)
 start_board(jeep_art,JEEP_SEAT,.844,true,"jeep",landing,-1.)
 leave_vehicle(landing)
 message("Engine off. The jeep is parked.")

func test_jeep():
 leave_vehicle(Vector3(-5,.11,5))
 reset_car()
 # Test stopping distance on a level road. Launching straight from the
 # banyan parking spot now takes the jeep down the sloping riverbank.
 jeep.global_transform=Transform3D(Basis(UP,PI*.5),Vector3(-96.,surface_height(-96.,path_z(-96.))+.74,path_z(-96.)))
 for i in 75:await get_tree().physics_frame
 var contact=0
 for t in tires:
  if t.is_in_contact():contact+=1
 print("car at rest ",jeep.position," wheels=",contact)
 check(contact>=3,"suspension settles on road")
 var start=jeep.position
 motor.start()
 for i in 122:
  motor_tick(1./60.,Vector2(0.,1.),false,false)
  await get_tree().physics_frame
 print("engine ",jeep.position," speed ",car_velocity)
 check(jeep.position.x-start.x>1.0,"engine torque drives vehicle forward")
 var fast=jeep.linear_velocity.length()
 for i in 76:
  motor_tick(1./60.,Vector2(0.,0.),true,false)
  await get_tree().physics_frame
 check(jeep.linear_velocity.length()<fast*.5 and jeep.linear_velocity.length()<.85,"brake force stops vehicle")
 mode="jeep"
 hero.root.global_transform=seat_frame()
 pose(hero,.01667,0.,2)
 var above=jeep_art.to_local(hero.body.to_global(UP*1.798)).y
 check(above<1.245 and absf(jeep_art.to_local(hero.hips.global_position).y-JEEP_SEAT.y-.101*.844)<.002,"driver sits on the jeep cushion below the canvas supports")
 park_jeep()
 check(mode=="foot" and not engine_on,"park and find a safe exit")
 for i in 425:
  engine_visuals(1./60.)
  if not board.is_empty():boarding_pose(1./60.)
 check(board.is_empty() and open_side==0,"finish leaving jeep and close the door")


func test_places():
 in_house=false
 for room in rooms:
  var u=2.81 if room.kind in ["CHAYA","STORES"] else 0.
  var entrance=room.center+room.rot*Vector3(u,.08,4.73)
  # The stores now face the slope of the longer bridge approach.
  entrance.y=maxf(entrance.y,surface_height(entrance.x,entrance.z)+.08)
  leave_vehicle(entrance)
  yaw=atan2(room.rot.z.x,room.rot.z.z)
  for i in 176:on_foot(1./60.,Vector2(0,1),false)
  print("entry ",room.kind," ",room.rot.inverse()*(actor.position-room.center))
  if room_for(actor.position)!=room.kind:
   for person0 in cast:
    if person0.root.position.distance_to(actor.position)<1.:print("Near entry: ",person0.root.name," ",person0.root.position)
   for n in actor.get_slide_collision_count():
    var hit=actor.get_slide_collision(n)
    print("Entry contact ",hit.get_collider().name," ",hit.get_position())
  check(room_for(actor.position)==room.kind,"walk through "+room.kind+" doorway")
 try_here(interiors.Blackboard)
 if dialogue!="":choose(1)
 check(flags.get("math",false),"blackboard interaction")
 mins=974.
 update_sky()
 var before=weather_amount
 mins=994.33
 update_sky()
 var middle=weather_amount
 mins=1021.
 update_sky()
 check(before<.01 and weather_amount>.4 and absf(middle/weather_amount-.5)<.01,"gradual shower onset")
 fish=1
 village_dog.finish()
 leave_vehicle(yard_dog.position+R*.65)
 active="Dog"
 local_action()
 choose(1)
 check(flags.get("fed",false) and fish==0,"dog accepts fish")
 flags["banana"]=true
 leave_vehicle(fowl[0].body.position+R*.56)
 active="Hens"
 local_action()
 check(not flags.banana and feeding_time>0,"scatter feed for the chickens")
 for i in 45:life_tick(1./60.,Vector3(-12,0,0),true,false,false)
 check(canine.is_on_floor() and paws[0].is_on_floor(),"dog and chicken grounded after moving")
 var leading=traffic[0]
 var danger=leading.path.sample_baked(leading.d+3.7)
 for i in 10:traffic_tick(.05,danger,false,false)
 check(leading.vel<.2 and stopped_for_people>0,"taxi yields to pedestrian")
 var old_count=crossings
 leave_vehicle(Vector3(-15,0,10))
 var mixed_stops={}
 for i in 2320:
  move_bus(.0625,true)
  if bus_wait>0:mixed_stops[stop_idx]=true
  traffic_tick(.0625,Vector3(-15,0,10),false,false)
  walk_people(.0625)
  life_tick(.0625,actor.position,false,false,false)
 print("mixed stops ",mixed_stops)
 check(mixed_stops.size()>=2 and mixed_stops.keys().any(func(i):return i in [3,4,8,9,10,11,12,13,14,15,16,17]),"bus reaches regional stops in moving traffic")
 print("crossings ",passed," yields ",yielding)
 for car in traffic:print("flow ",car.lane," ",car.body.position," ",car.vel)
 print("bus ",bus.position)
 check(traffic.all(func(c):return c.has("duty") and not c.duty.stops.is_empty()),"Each driver has a job with a usable roadside stop")
 check(traffic.any(func(c):return c.kind=="lorry" and c.has("duty") and c.duty.done>0),"A lorry finishes cargo handling in the moving village")
 # A district journey can take longer than this entire 145 s test.
 # Count flow in all four directions, independent of repeat laps.
 check(passed.min()>0 and crossings>old_count+2 and yielding>0,"junction priority admits traffic from all four directions")


# Plank centres, hull clearance and approach markers share the same reference.
var moored=0
var destination_port=1
var stroke_phase=0.
var pull=0.
var camera_free=0.
var dock_yaw=0.
var near_end=false
func dock_point(idx,afloat):
 var port=PORTS[idx]
 var side=port[1]
 var z=port[0]
 return Vector3(bank_at(z,side)+(1. if side else -1.)*(2.53 if afloat else .54),-.08 if afloat else .12,z)

func berth_at(p):
 for i in PORTS.size():
  var dist=p-dock_point(i,true)
  dist.y=0.
  if dist.length()<2.35:return i
 return -1

func tie_to(idx):
 oars_and_pedals.tie()
 moored=idx
 markers.Canoe=dock_point(idx,false)
 canoe.position=dock_point(idx,true)
 canoe.rotation=Vector3.ZERO
 pull=0.
 boat_yaw=0.
 speed=0.

func can_float(p,course,ignore_shuttle=false):
 if not ignore_shuttle and not shuttle.clear_for_player(p,course):return false
 var dir=Vector3(-sin(course),0,-cos(course))
 for t in [-1.,-.74,-.45,0.,.45,.74,1.]:
  var pt=p+dir*(3.*t)
  var w=.11+.646*(1.-t*t)
  if absf(pt.z)>CHANNEL_LIMIT-w:return false
  if pt.x<bank_at(pt.z,true)+w or pt.x>bank_at(pt.z,false)-w:return false
  if river_depth(pt.x,pt.z)<.03+.26*w:return false
  if absf(pt.z-closest_span(pt.z))<3.85+w and absf(pt.x-CHANNEL_X)>PIER_OFFSET-.44-w:return false
  for dock in PORTS:
   if absf(dock[0]-pt.z)>1.3+w:continue
   if (pt.x-bank_at(dock[0],dock[1]))*(1. if dock[1] else -1.)<1.63+w:return false
 return true

var blade_wet=false
var previous_blade=-1.
func stowed_paddle():
 # The paddle rests across the two thwarts on the starboard side.
 return Transform3D(Basis(R,PI*.5)*Basis(UP,PI*.5),Vector3(.334,.39,.308))

func blade_contact(dt):
 # Use the intersection of the blade with the moving surface.
 var tip=boat_blade.to_global(Vector3.DOWN*1.91)
 var level=wave_height(tip,water_clock)
 var submerged=tip.y<level
 var load=absf(pull)>.065
 if load and submerged!=blade_wet and water_clock-previous_blade>.19:
  var point=tip
  var dir=-boat_blade.global_basis.y
  if absf(dir.y)>.05:point+=dir*((level-tip.y)/dir.y)
  var vector=-canoe.basis.z*(speed-signf(pull)*2.6)+current_at(point)
  disturbance.disturb(self,point,vector,(.16 if submerged else .1)+.136*absf(pull))
  contacts.emit(self,"pull" if submerged else "splash",point,-8. if submerged else -13.)
  previous_blade=water_clock
 blade_wet=submerged

func paddle_step(dt,move,braking):
 oars_and_pedals.paddle(self,dt,move,braking)

func paddle_pose():
 row_pose(hero,canoe,boat_blade,stroke_phase,pull,oars_and_pedals.draw)

func row_pose(model,hull,blade,phase,drive,draw):
 model.root.global_transform=hull.global_transform*Transform3D(Basis.IDENTITY,UP*.33)
 var u=fposmod(phase,TAU)/TAU
 var rowing=smoothstep(.01,.45,absf(drive))
 var extend=cos(phase)
 # Reach with the right shoulder, unwind through the power stroke, then
 # lift the lower hand and roll the T-grip to slice the blade back forward.
 var set_blade=smoothstep(.013,.157,u)*(1.-smoothstep(.478,.644,u))
 var bury=rowing*set_blade
 var feather=smoothstep(.451,.653,u)*(1.-smoothstep(.878,.996,u))
 var wind=cos(phase-.38)
 model.body.rotation=Vector3(-.102-.098*wind*rowing,.052+.355*wind*rowing,-.075-.094*bury)
 model.body.position=UP*.101-model.body.basis*(UP*.79)
 for i in 2:
  plant(model,i,hull.to_global(Vector3((2*i-1)*.11,.018,-.405)),-hull.global_basis.z)
 if model==hero and board.is_empty():inertia.apply_live(hull,model,.31)
 # The original paddle is 1.91 m from grip centre to tip. Solve the
 # crossing at the rail first so neither hand has to stretch to clear it.
 var top=Vector3(.097+.147*bury,1.026+.069*wind*rowing-.033*feather*rowing,-.291-.062*rowing-.049*extend*rowing)
 var tip_z=lerpf(-.19,-.43-.71*extend,rowing)
 var dz=(tip_z-top.z)/1.91
 var slope=(.772-top.x)/(top.y-.32)+(.91+.21*feather)*(1.-bury)
 slope+=.165*absf(draw)*bury*(1.+draw*cos(phase))
 var shaft=Vector3(slope,-1.,0.).normalized()*sqrt(1.-dz*dz)+Vector3.BACK*dz
 var across=Vector3.BACK.cross(shaft).normalized()
 var roll=lerpf(1.11,1.49*feather,rowing)
 blade.position=top
 blade.basis=Basis(across,-shaft,across.cross(-shaft))*Basis(UP,roll)
 reach_hand(model,0,hull.to_global(top),true)
 reach_hand(model,1,hull.to_global(top+shaft*.49))

func river_checks():
 var grip_error=0.
 var seat_error=0.
 var freeboard=2.
 var wet_blade=false
 var clear_blade=false
 tie_to(0)
 try_here(markers.Canoe)
 settle_boarding()
 pull=1.
 for j in 96:
  stroke_phase=TAU*j/96.
  canoe.rotation=Vector3(.016*cos(stroke_phase),.51,.07*sin(stroke_phase))
  pose(hero,.016,2.4,2)
  paddle_pose()
  var hip=canoe.to_local(hero.hips.global_position)
  seat_error=maxf(seat_error,hip.distance_to(Vector3(0,.431,0)))
  for k in 2:
   var grip=boat_blade.to_global(Vector3.DOWN*.49*k)
   grip_error=maxf(grip_error,grip.distance_to(hero.fore[k].to_global(Vector3.DOWN*.282)))
  var axis=-boat_blade.basis.y
  var at=boat_blade.position+axis*((.32-boat_blade.position.y)/axis.y)
  freeboard=minf(freeboard,at.x-.63*(1.-at.z*at.z/9.)-.054-.022)
  var tip=boat_blade.to_global(Vector3.DOWN*1.91)
  if tip.y<-.25:wet_blade=true
  if tip.y>-.18:clear_blade=true
 print("motion measurements ",[seat_error,grip_error,freeboard])
 check(seat_error<.001,"seated pelvis stays attached during pitch, roll and stroke")
 check(grip_error<.012,"both hands remain on the shaft throughout a stroke")
 check(freeboard>.01 and wet_blade and clear_blade,"paddle clears the gunwale and dips and lifts")
 for i in PORTS.size():
  tie_to(i)
  mode="boat"
  pos=canoe.position+UP*.33
  actor.position=pos
  speed=1.8
  interact()
  check(mode=="boat","no high-speed dismount at "+PORTS[i][2])
  speed=0.
  interact()
  settle_boarding()
  var shore=actor.position
  var face=1. if PORTS[i][1] else -1.
  yaw=PI*.5*face
  for j in 6:on_foot(1./60.,Vector2.ZERO,false)
  check(mode=="foot" and absf(actor.position.y-.12)<.01 and actor.is_on_floor(),"feet on deck at "+PORTS[i][2])
  for j in 129:on_foot(1./60.,Vector2(0,1),false)
  print("landing ",i," ",actor.position," from ",shore)
  check((shore.x-actor.position.x)*face>2.44 and actor.position.y>-.075,"walk ashore at "+PORTS[i][2])
  for j in 136:on_foot(1./60.,Vector2(0,-1),false)
  pos=actor.position
  interact()
  settle_boarding()
  check(mode=="boat" and can_float(canoe.position,0.),"reboard at "+PORTS[i][2])
 var clear=true
 for i in range(-1892,1893):
  var z=i*.5
  var h=atan2(reach_offset(z+1.)-reach_offset(z-1.),2.)
  if not can_float(Vector3(28.75+reach_offset(z),-.08,z),h):clear=false
 check(clear,"continuous navigable channel for 1892 metres")
 tie_to(0)
 mode="boat"
 heading=0.
 canoe.position=Vector3(28.75+reach_offset(4.-CHANNEL_LIMIT),-.08,4.-CHANNEL_LIMIT)
 speed=4.
 for j in 150:paddle_step(.016,Vector2(0,1),false)
 check(canoe.position.z> -CHANNEL_LIMIT+2.9 and absf(speed)<.6,"slow before buoy line")
 print("stop ",canoe.position," ",speed)
 var turn_at=canoe.position.z
 for j in 90:paddle_step(.016,Vector2(0,-1),false)
 print("back ",canoe.position," ",speed)
 check(speed< -1. and canoe.position.z>turn_at+.5,"can reverse from river boundary")
 tie_to(0)
 leave_vehicle(START)
 var m=preload("res://powertrain.gd").new()
 m.charge=.05
 m.start()
 check(not m.running and m.crank_time==0. and m.status=="Battery low","flat battery blocks ignition")
 m.service()
 m.start()
 var initial=m.charge
 m.update(.2,0.,0.,false,false)
 check(not m.running and m.rpm>0.,"starter precedes ignition")
 m.update(.38,0.,0.,false,false)
 m.update(.23,2.,1.,false,false)
 check(m.running and m.charge>initial and m.fuel<12.,"alternator charge and fuel consumption")
 var cut=false
 for j in 45:
  var torque=m.update(1./60.,7.5,1.,false,false)
  if m.gear==2 and m.shift>0. and torque==0.:cut=true
 print("gearing ",m.gear," ",m.shift," ",m.rpm," ",m.running," ",m.clutch)
 check(m.gear==2 and cut,"automatic shift interrupts drive")
 m.automatic=false
 m.update(.4,6.,1.,false,false)
 check(not m.change(-1,6.) and m.change(0,6.) and m.update(.39,5.,1.,false,false)==0.,"reverse interlock and neutral")
 m.change(-1,0.)
 var reverse=m.update(.45,0.,1.,false,false)
 check(reverse<0.,"reverse applies negative torque")
 m.temp=94.
 m.update(.42,0.,0.,false,false)
 check(m.fan and m.temp<94.,"radiator fan cools engine")
 m.antifreeze=0.
 m.temp=117.95
 m.update(.4,0.,0.,false,false)
 check(not m.running and m.status=="Overheated","loss of coolant triggers shutdown")
 m.temp=50.
 m.fuel=0.
 m.start()
 check(m.status=="Empty tank" and not m.running,"empty tank blocks restart")
 bonnet=true
 engine_visuals(.6)
 check(lid.rotation.x< -1. and fan_hub.is_inside_tree(),"open bonnet exposes parts")
 bonnet=false
 engine_visuals(.6)


# Passenger service. Seat points are specified from the same origins as the vehicle art.
const JEEP_SEAT=Vector3(-.331,.282,.052)
const BUS_SEAT=Vector3(.761,1.324,-.309)
const RIDE_SCALE={"auto":.765,"lorry":.936,"taxi":.761,"saloon":.736,"matador":.89}
const RIDE_LINES={"matador":"Sit beside me up front, or take the bench behind us.","auto":"I’ll take you up the road. Mind the step.",
 "taxi":"Going my way? Hop in the back.",
 "lorry":"There’s room up front. Can you take a parcel to Meena’s store?",
 "saloon":"We’re on the way home. The front seat is free if you’d like a lift."}

func seat_frame():
 var art=jeep_art if mode=="jeep" else (bus_art if mode=="bus" else ride.art)
 var seat=JEEP_SEAT if mode=="jeep" else (BUS_SEAT if mode=="bus" else ride.seat)
 var factor=.844 if mode=="jeep" else (.896 if mode=="bus" else RIDE_SCALE[ride.kind])
 return art.global_transform*Transform3D(Basis(UP,PI).scaled(Vector3.ONE*factor),seat)

func best_car(skip=[]):
 if in_house or room_for(pos)!="":return null
 var best=null
 var shortest=INF
 var kerb=traffic_brain.kerb
 for c in traffic:
  if c.get("clearing",false) or not c.body.visible or c.get("borrowed",false):continue
  if not c.get("loop",false) and c.path.get_baked_length()-c.d<13.:continue
  var offset=c.body.position-pos
  if absf(offset.y)>3.4 or offset.length_squared()>kerb.CALL_RANGE*kerb.CALL_RANGE:continue
  if c.body in skip or not kerb.available(c):continue
  var passed=offset.dot(c.body.global_basis.z)>.5 and not kerb.parked(c)
  if passed and offset.length_squared()>100.:continue
  var score=offset.length()+(kerb.CALL_RANGE if passed else 0.)
  if score<shortest:
   shortest=score
   best=c
 return best

func near_door(c,p):
 if c.has("stand_fare"):return false
 if c.get("resting",false) or c.get("finishing",false):return false
 if not traffic_brain.kerb.parked(c) and (c.has("pickup") or c!=hailed):return false
 if c.get("clearing",false) or not c.body.visible or c.get("borrowed",false) or c.vel>.012 or (not c.get("loop",false) and c.path.get_baked_length()-c.d<8.):return false
 var q=c.body.to_local(p)
 var distance=absf(q.z-c.seat.z)
 if c.kind=="matador":distance=minf(absf(q.z-Hinge.VAN_FRONT.z),absf(q.z-Hinge.VAN_BENCH.z))
 return q.x>.91 and q.x<3.12 and distance<1.39 and absf(q.y)<1.38

func halted_for_player():
 if traffic_brain.coach.get("sees")==actor and traffic_brain.coach.get("pause",0.)>.75:return true
 for car in traffic:
  if car.body.visible and car.get("sees")==actor and car.get("pause",0.)>.75:return true
 return false

func cancel_hail():
 var c=hailed
 if not c or mode!="foot" or not board.is_empty():return
 c.called=false
 c.hold=0.
 # Only release a future bay. Once the approach has begun, finish the
 # curve and merge normally, without snapping back into the lane.
 if c.get("pickup","")=="pulling" and c.has("bay"):
  var length=c.path.get_baked_length()
  if wrapf(c.bay.d-c.d,-length*.5,length*.5)>=c.bay.span+.75:
   traffic_brain.jobs._release(c)
   c.erase("pickup")
 hailed=null
 call_gesture=0.
 message("Pickup cancelled.")

func hail_driver():
 var kerb=traffic_brain.kerb
 var c=best_car()
 if c==null:
  message("Stand on a clear verge and press Q before a driver passes.")
  return
 var skipped=[]
 var selected=null
 var best={}
 var score=INF
 while c:
  skipped.append(c.body)
  var choice=kerb.offer(self,c,pos)
  if not choice.is_empty():
   var passed=(c.body.position-pos).dot(c.body.global_basis.z)>.5 and not kerb.parked(c)
   var rank=choice.walk+(kerb.WALK_LIMIT if passed else 0.)
   if rank<score:
    score=rank
    selected=c
    best=choice
  c=best_car(skipped)
 if not selected:
  message("No safe pickup within 20 m. Try a clear verge beyond the junction or bridge.",4.7)
  return
 c=selected
 kerb.book(self,c,best)
 if c!=hailed and hailed:
  hailed.called=false
  hailed.hold=0.
 hailed=c
 c.hold=32.
 c.called=true
 call_gesture=1.08
 sound(329,.28,.921,.11)
 message(c.driver+"   ·   Meet me at the marker, %d m away."%ceili(best.walk),4.)

func street_life(dt):
 gaze_return=maxf(0.,gaze_return-dt)
 speech_wait=maxf(0.,speech_wait-dt)
 if mode!="foot" or in_house or not board.is_empty():return
 if hailed and (hailed.hold<=0. or hailed.body.position.distance_to(pos)>129.):
  hailed.called=false
  hailed.hold=0.
  hailed=null
 if mins<330. or mins>=1200.:return
 if speech_wait>0. or left>.06 or room_for(pos)!="" or hailed:return
 var p=bus_art.to_local(pos)
 if bus_wait>2.15 and p.x>1.2 and p.length()<8. and not bus_invited:
  bus_invited=true
  speech_wait=11.
  message("Jose   ·   "+traffic_brain.service12.board(self)+" bus! Come to the steps.",3.4)
  return
 for c in traffic:
  if c.get("clearing",false) or not c.body.visible or c.get("borrowed",false) or c.vel>.24 or c.body.position.distance_to(pos)>6.9 or c.path.get_baked_length()-c.d<13. or c.get("spoke",-90.)+43.>game_time:continue
  if c.kind=="lorry" and flags.has("bundle"):continue
  if not traffic_brain.kerb.available(c):continue
  var q=c.body.to_local(pos)
  if q.z< -3. or q.y< -1.5:continue
  c.spoke=game_time
  speech_wait=45.
  message(c.driver+"   ·   "+{"matador":"Room in the van!","auto":"Auto? I’ve got room.","taxi":"Need a taxi?","saloon":"Can we give you a lift?","lorry":"Passing Meena’s store? I’ve got a parcel."}[c.kind]+"    Q   Hail",4.6)
  return

func talk_driver(c):
 if not near_door(c,pos):return
 if hailed and hailed!=c:hailed.hold=0.
 hailed=c
 c.hold=14.
 c.called=true
 var options=[["Choose destination   ·   From ₹1",ride_stops.bind(false)]]
 if c.kind=="matador":
  options=[["Front seat   ·   From ₹1",ride_stops.bind(true)],["Passenger bench   ·   From ₹1",ride_stops.bind(false)]]
 var text="Where are you headed?"
 if c.kind=="lorry" and not flags.has("bundle"):
  options.append(["Take the parcel for Meena   ·   Earn ₹3",accept_parcel])
 else:
  if c.kind=="lorry":text="Which stop on my route?"
  options.append(["Ask about the road",passenger_chat])
 options.append(["Take the wheel",loan.at_door.bind(c)])
 menu(c.driver+"   ·   "+c.label+"\n“"+text+"”",options)

func accept_parcel():
 if not hailed or hailed.kind!="lorry" or flags.has("bundle"):return
 flags.bundle=true
 flags.parcel_driver=hailed.driver
 hailed.hold=2.
 hailed=null
 finished(flags.parcel_driver+"   ·   Take this parcel to Meena at the shop. She’ll pay you ₹3.")

func passenger_chat():
 talk_clock=2.2
 if mode=="bus" or (mode=="foot" and active=="Bus"):
  message(traffic_brain.service12.details(self),5.)
  return
 var c=ride if mode=="ride" else hailed
 if not c:return
 if c.has("duty"):
  var duty=traffic_brain.jobs.describe(c)
  message(c.driver+"   ·   "+duty.now+"   ·   Next, "+duty.next,5.3)
  c.head.rotation.y=.71
  return
 var route_text=["East over the bridge","West past the paddy","South along the village road","North toward the school"][c.lane] if c.lane<4 else c.get("region","District road")
 var details={"matador":"I collect the press bundles at dawn.","auto":"I pick up fares by Rajan’s.","taxi":"Watch for the turn by the bridge.","lorry":"I’ve been hauling rice since dawn.","saloon":"We stop here for tea most days."}
 message(c.driver+"   ·   "+route_text+". "+details[c.kind],5.3)
 c.head.rotation.y=.71

func ride_stops(front):
 if not hailed or not near_door(hailed,pos):return
 if cash<1:
  message("You need ₹1 to board.")
  return
 var options=[]
 for stop in traffic_brain.kerb.destinations(self,hailed):
  var label="%s   ·   %d m   ·   ~₹%d"%[stop.title,ceili(stop.gap),ceili(stop.gap/1000.)]
  options.append([label,take_lift.bind(front,stop)])
 var hint=hire_meter.PRICE if options else "No safe stops ahead right now."
 options.append(["Cancel",cancel_hail])
 menu(hailed.driver+"   ·   Where to?\n"+hint,options)

func take_lift(front=false,stop={}):
 if stop.is_empty():return
 if mode!="foot" or not hailed or not near_door(hailed,pos):return
 var c=hailed
 if cash<c.fare:
  message("You need ₹1 to board.")
  return
 if c.kind=="matador":
  c.seat=Hinge.VAN_FRONT if front else Hinge.VAN_BENCH
  c.door=c.art.get_node("CabL" if front else "FrontL")
 cash-=c.fare
 hire_meter.board(c.body)
 hire_meter.destination=stop
 ride=c
 ride_exit=false
 ride.hold=1.87
 ride.called=true
 hailed=null
 start_board(ride.art,ride.seat,RIDE_SCALE[ride.kind],false,ride.kind,pos,1.)
 mode="ride"
 speed=0.
 yaw=ride.body.rotation.y+PI
 finished(c.driver+"   ·   Next stop, "+stop.title+".     E   Request stop     V   Cabin")

func pay_bus():
 if passengers.boarding(passengers.porter):message("Wait for the steps to clear.");return
 var q=bus_art.to_local(pos)
 if mode!="foot" or bus_wait<=.67 or bus_door<.95 or q.x<1.2 or q.x>3.12 or absf(q.z-bus_entry(bus_art))>1.0:return
 if cash<1:message("The fare is ₹1.");return
 cash-=1
 hire_meter.board(bus,true)
 bus_wait=maxf(bus_wait,3.6)
 start_board(bus_art,BUS_SEAT,.896,false,"bus",pos,1.)
 mode="bus"
 speed=0
 yaw=bus.rotation.y
 finished("Ticket punched. V   Seat view     Q   Conductor     E   Get off at a stop")

func safe_landing(art,z,offset,passenger=false):
 if art!=bus_art and not ride:return null
 var world=get_world_3d().direct_space_state
 for signum in [0.,-.41,.41,-.83,.83]:
  for dx in [0.,.29,-.16]:
   # Same-frame guard. The physics broad phase may still hold last tick's vehicle transform.
   var obstacle=bus_body if art==bus_art else ride.collider
   var size0=obstacle.get_child(0).shape.size
   if absf(offset+dx)<size0.x*.5+.34 and absf(z+signum)<size0.z*.5+.34:continue
   var v=art.to_global(Vector3(offset+dx,0,z+signum))
   var hit=world.intersect_ray(PhysicsRayQueryParameters3D.create(v+UP*.884,v-UP*1.82,1))
   # Distant web terrain has no collision mesh. Use the surveyed height
   # and slope at a scheduled NPC stop, keeping the same clearance tests.
   if not hit and passenger and stream_terrain and v.distance_squared_to(actor.position)>64.*64. and bus.position.distance_squared_to(route[stop_idx])<9.:
    var slope_x=surface_height(v.x-.3,v.z)-surface_height(v.x+.3,v.z)
    var slope_z=surface_height(v.x,v.z-.3)-surface_height(v.x,v.z+.3)
    hit={"position":Vector3(v.x,surface_height(v.x,v.z),v.z),"normal":Vector3(slope_x,.6,slope_z).normalized()}
   if not hit or hit.normal.y<.79 or absf(hit.position.y-v.y)>.947:continue
   if passenger and mode=="foot" and hit.position.distance_to(pos)<.66:continue
   var space=PhysicsShapeQueryParameters3D.new()
   space.shape=actor.get_child(0).shape
   space.transform=Transform3D(Basis.IDENTITY,hit.position+UP*.935)
   space.collision_mask=1|2|4
   if not world.intersect_shape(space,1).is_empty():continue
   var blocked=false
   for walker_now in walker:
    if walker_now.m.root.position.distance_to(hit.position)<.66:blocked=true
   if not blocked:return hit.position+UP*.049
 return null

func leave_lift():
 var land=safe_landing(ride.art,ride.seat.z,1.835 if ride.kind!="lorry" else 2.043)
 if land==null:
  if ride.path.get_baked_length()-ride.d>10.:
   ride_exit=false
   message("No safe footing here. We’ll move on a little. Press E to ask again.")
  else:message("The way out is blocked. Try again, or use R to return to the shop.")
  return
 if hire_meter.destination.get("arrived",false):trails.stamp(self,"Village life",4,"Passenger trip")
 var who=ride.driver
 start_board(ride.art,ride.seat,RIDE_SCALE[ride.kind],true,ride.kind,land,1.)
 leave_vehicle(land)
 finished(who+"   ·   See you at the junction!")

const Hinge=preload("res://hinge.gd")
const StepIn=preload("res://stepin.gd")
const Stairs=preload("res://bus_steps.gd")
const Crossing=preload("res://crossing.gd")

func toggle_jeep_door(side):
 if passengers.locked("jeep") or not board.is_empty() or jeep.linear_velocity.length()>.18:return
 var leaf=jeep_art.get_node("FrontL" if side>0 else "FrontR")
 if jeep_art.get_node("FrontR" if side>0 else "FrontL").rotation.y!=0.:
  message("Close the door on the other side first.")
  return
 var closing=absf(leaf.rotation.y)>.1
 start_board(jeep_art,JEEP_SEAT,.844,false,"jeep",pos,side,true,closing)
 message("Closing the door." if closing else "Opening the door. Press X again to close it.")

func start_board(art,seat,factor,out,kind,ground,side,manual=false,closing=false):
 var origin=art.to_local(ground)
 var transit={"bus":7.9 if bus_entry(bus_art)<0. else 5.65,"jeep":2.38,"matador":2.41,"lorry":2.93,"saloon":2.19,"taxi":2.32,"auto":2.04,"boat":3.82}[kind]
 var end_z={"jeep":-.28,"taxi":-.68,"saloon":.12,"matador":.12,"auto":-.63,"lorry":1.04,"bus":bus_entry(bus_art),"boat":0.}[kind]
 var curb=Vector3(side*(2.05 if kind=="lorry" else (2.22 if kind=="bus" else 1.80)),origin.y,end_z)
 var h=null
 if Hinge.FIT.has(kind):
  h=Hinge.plan(art,kind,side,origin.y,seat,factor,transit,manual)
  h.progress=1. if out else 0.
  curb=h.curb if closing else h.start
  transit=h.duration
 elif kind=="auto":curb=Vector3(1.45,origin.y,-.34)
 var path=[origin]
 var distances=[0.]
 # A parked vehicle's far side is only reached by walking around its end.
 if kind!="boat" and not out and origin.x*side<0.:
  var clearance={"matador":2.91,"lorry":4.10,"bus":5.78,"taxi":2.71,"jeep":2.43,"auto":1.93}.get(kind,2.52)
  var z=clearance*(signf(origin.z) if absf(origin.z)>.01 else -1.)
  var w=maxf(absf(curb.x),absf(origin.x))
  path.append(Vector3(-side*w,origin.y,z))
  path.append(Vector3(curb.x,origin.y,z))
 if kind=="boat" or (kind=="bus" and (out or curb.distance_to(origin)<.22)) or curb.distance_to(origin)<.001:
  curb=origin
 else:path.append(curb)
 for i in range(1,path.size()):
  distances.append(distances[-1]+path[i].distance_to(path[i-1]))
 var walk_time=distances[-1]/1.76
 var delay=0.
 var total=transit+walk_time+delay
 board={"art":art,"seat":seat,"factor":factor,"out":out,"kind":kind,"elapsed":0.,"duration":total,"side":side,"path":path,"curb":curb,"dist":distances,"walk":walk_time,"delay":delay,"transit":transit,"initial":hero.root.rotation.y}
 board.h=h
 board.manual=manual
 board.closing=closing
 if kind=="bus":bus_wait=maxf(bus_wait,total+2.55)
 elif kind not in ["boat","jeep"] and ride:ride.hold=total+.20
 hand_anim=0.
 travel_view=false
 gaze_return=0.
 hailed=null

func boarding_pose(dt):
 var a=board
 a.elapsed+=dt
 var time=minf(a.duration,a.elapsed)
 var art=a.art
 var kind=a.kind
 var walking=time<a.walk if not a.out else time>a.transit
 if walking and a.walk>.0001:
  var d=a.dist[-1]*((a.duration-time if a.out else time)/a.walk)
  var k=0
  while k<a.path.size()-2 and a.dist[k+1]<d:k+=1
  var f=(d-a.dist[k])/maxf(.0001,a.dist[k+1]-a.dist[k])
  var step=a.path[k+1]-a.path[k]
  var at=art.to_global(a.path[k]+step*f)
  var next=art.global_basis*step*(-1. if a.out else 1.)
  var turn=atan2(-next.x,-next.z)
  if k+2<a.path.size():
   var after=art.global_basis*(a.path[k+2]-a.path[k+1])
   turn=lerp_angle(turn,atan2(-after.x,-after.z),smoothstep(maxf(0.,a.dist[k+1]-.42),a.dist[k+1],d))
  else:
   var inside=-art.global_basis.x*a.side
   turn=lerp_angle(turn,atan2(-inside.x,-inside.z),smoothstep(maxf(0.,a.dist[-1]-.28),a.dist[-1],d))
  if a.out:
   var home=-art.global_basis.x*a.side
   turn=lerp_angle(atan2(-home.x,-home.z),atan2(-next.x,-next.z),smoothstep(0.,minf(a.walk,.32),time-a.transit))
  else:turn=lerp_angle(a.initial,turn,smoothstep(0.,minf(a.walk,.21),time))
  # Ease into the fixed handhold and step spacing over the final stride.
  # On exit, recover the player's height along the same path in reverse.
  var away=time-a.transit if a.out else a.walk-time
  var stature=lerpf(1.,hero.profile.height/178.,smoothstep(0.,minf(.57,a.walk),away))
  hero.root.global_transform=Transform3D(Basis(UP,turn).scaled(Vector3.ONE*stature),at)
  pose(hero,dt,1.73)
  if time>=a.duration:board={}
  return
 var t=clampf((time-(0. if a.out else a.walk))/a.transit,0.,1.)
 if a.out:t=1.-t
 if kind=="bus":t=Stairs.progress(art,a.seat,t)
 if not a.h:contacts.contacts(self,kind,a.get("previous",t),t,hero)
 a.previous=t
 if kind=="bus":
  Stairs.place(self,hero,art,a.curb,a.seat,a.factor,t,a.out,dt)
 elif kind=="boat":
  boat_balance(t,a.side,false,dt)
  Crossing.placed(self,hero,art,a.curb,a.seat,a.factor,t,a.out,dt)
  boat_blade.visible=true
  boat_blade.transform=stowed_paddle()
  if t>.809:
   # Bring the hands off the rim onto the waiting shaft.
   var mix0=smoothstep(.815,1.,t)
   var prev=hero.body.transform
   var joints=[]
   for part in hero.arms+hero.fore:joints.append(part.basis)
   var hip_origin=hero.hips.global_position
   paddle_pose()
   var picked=boat_blade.transform
   var raised=smoothstep(.846,.995,t)
   var grip=stowed_paddle()
   var angle=grip.basis.get_rotation_quaternion().slerp(picked.basis.get_rotation_quaternion(),raised)
   var dir=Basis(angle)
   var shaft=grip.origin.lerp(picked.origin,raised)
   shaft.y+=.18*sin(PI*raised)
   boat_blade.transform=Transform3D(dir,shaft)
   hero.body.transform=prev.interpolate_with(hero.body.transform,mix0)
   var pelvis=hip_origin.lerp(canoe.to_global(UP*.431),mix0)
   hero.body.position=hero.root.to_local(pelvis)-hero.body.basis*(UP*.79)
   for j in 2:plant(hero,j,canoe.to_global(Vector3((2*j-1)*.11,.018,-.405)),-canoe.global_basis.z)
   var links=hero.arms+hero.fore
   for j in 4:links[j].basis=joints[j].orthonormalized().slerp(links[j].basis.orthonormalized(),mix0)
   for j in 2:
    var on=smoothstep(.81,.859,t) if j==1 else smoothstep(.914,.986,t)
    grasp(hero,j,boat_blade.to_global(Vector3.DOWN*.49*j),on)
  if not a.out:actor.position=art.to_global(UP*.33)
 else:
  if a.h:Hinge.play(self,hero,a.h,time-(0. if a.out else a.walk),a.out or a.closing,dt)
  else:StepIn.place(self,hero,art,a.curb,a.seat,a.factor,t,a.out,dt,kind,a.side)
 if time>=a.duration:
  board={}
  if a.manual:
   var stop=art.to_global(a.h.start if a.closing else a.h.curb)
   leave_vehicle(stop)
   return
  if a.out:
   hero.root.scale=Vector3.ONE*(hero.profile.height/178.)
   if kind=="boat":
    tie_to(moored)
    passengers.dock(moored)
  elif kind=="jeep":
   motor.start()

func boat_balance(t,side,guest,dt):
 oars_and_pedals.boarding(self,t,side,guest,dt)

func settle_boarding():
 # The fixed-step tests wait through the same transfer as real play.
 for _i in 720:
  if board.is_empty():return
  boarding_pose(1./60.)
 check(false,"boarding completed within twelve seconds")

func vehicle_camera(dt):
 var a=board
 if a.is_empty():return false
 var art=a.art
 var side=a.side
 var focus=hero.hips.global_position+UP*.265
 var d=a.elapsed
 var remain=a.duration-d
 var seen=smoothstep(0.,.46,d)*smoothstep(0.,.61,remain)
 var p=art.to_local(focus)
 var step=Vector3(side,0,0)
 if d<a.walk and absf(p.z)>1.75:
  step=Vector3(p.x,0,p.z).normalized()
 elif d<a.walk and p.x*side<0.:step=-step
 var sign_z=-1. if a.kind!="boat" else 1.
 var range0=3.05 if a.kind!="bus" else 3.63
 var offset=(step+Vector3(0,.254,sign_z*.48)).normalized()*range0
 var framing=focus.lerp(art.to_global(a.curb)+UP*.96,.31)
 var at=framing+art.global_basis*offset
 var trace=PhysicsRayQueryParameters3D.create(framing,at,1,[actor.get_rid()])
 var block=get_world_3d().direct_space_state.intersect_ray(trace)
 if block and framing.distance_to(block.position)>.84:at=block.position.lerp(framing,.09)
 var target=Transform3D(Basis.looking_at(framing-at,UP),at)
 cam.global_transform=cam.global_transform.interpolate_with(target,seen)
 var line=cam.position-framing
 if line.length()>.1:
  var safe=sight.reach(self,framing,line.normalized(),line.length(),1|32)
  if safe<line.length():cam.position=framing+line.normalized()*maxf(.05,safe)
 hero.root.visible=true
 return true

func attend(m,point,dt,weight=1.):
 if not m.has("head"):return
 var aim=m.body.global_basis.inverse()*(point-m.head.global_position)
 if aim.length()<.03:return
 var head=m.head
 # Supply a bounded residual eye target after the neck turns. Explicit
 # work/pose controllers that never call attend retain their own gaze.
 if weight>.05:
  # Give the eyes a short lead on acquisition and major direction
  # changes. Continuous movement of the same speaker keeps tracking.
  var ray=point-head.global_position
  var last=m.get("gaze_target",head.global_position)-head.global_position
  if m.has("face_anim") and last.normalized().dot(ray.normalized())<.95:
   m.gaze_delay=.088
  m.gaze_target=point
  m.gaze_weight=weight
  m.gaze_ttl=.18
  m.gaze_delay=maxf(0.,m.get("gaze_delay",0.)-dt)
  if m.gaze_delay>0.:return
 else:
  m.erase("gaze_target")
  m.erase("gaze_delay")
 var y=clampf(atan2(-aim.x,-aim.z),-.98,.98)
 var pitch0=clampf(atan2(aim.y,Vector2(aim.x,aim.z).length()),-.51,.37)
 var f=1.-exp(-7.6*dt)
 head.rotation.y=lerp_angle(head.rotation.y,y*weight,f)
 head.rotation.x=lerp_angle(head.rotation.x,pitch0*weight,f)

# Advance once per visual pass. Sampling the physics clock here can starve
# whole groups at 15/30 FPS, or when a replay advances several poses at once.
var _people_phase=0
func finish_people(dt):
 _people_phase=(_people_phase+1)%4
 var web=OS.has_feature("web")
 var hero_position=hero.root.global_position
 for m in cast:
  var player=is_same(m,hero)
  if not player:
   if not m.root.is_visible_in_tree():continue
   if (m.root.get_instance_id()+_people_phase)%4!=0:
    if m.root.position.distance_squared_to(pos)>2500.:continue
    if web and not m.get("ride_active",false) and m.root.global_position.distance_squared_to(pos)>100. and not cam.is_position_in_frustum(m.root.global_position+UP):continue
  # The inspector's gaze and balance are keyed to the bend. A visual
  # pass doesn't run on every physics step, so layering a second head
  # target or idle sway here makes the pose alternate during catch-up.
  var inspecting=m.get("field_inspection",false)
  if not inspecting and m.has("head") and not m.get("ride_active",false) and (not player or (board.is_empty() and mode!="ferry")):
   var v=pos-m.root.position
   if player:
    var target=Vector3.ZERO
    var r=passengers.chosen if passengers.chosen else passengers.candidate()
    if switches.homes.motion:target=switches.homes.motion.pivot
    elif r and mode in ["jeep","foot","boat"] and (r.speech>0. or passengers.boarding(r) or r.state=="wait"):target=r.m.head.global_position
    elif mode=="ride" and talk_clock>0.:target=ride.head.global_position
    elif mode=="foot" and nearby_car and active=="Driver":target=nearby_car.head.global_position
    var talking=target!=Vector3.ZERO and absf(speed)<.6
    attend(m,target if talking else m.head.global_position-m.root.global_basis.z,dt,1. if talking else 0.)
   elif m.has("chat_point"):attend(m,m.chat_point,dt,.84)
   elif v.length()<5.6 and v.length()>.1 and m.lap_mix<.3:
    var near=(1.-smoothstep(2.7,5.6,v.length()))*smoothstep(-.4,.3,-v.normalized().dot(m.root.global_basis.z))
    attend(m,hero.head.global_position,dt,near*m.get("attention",1.))
   elif m.lap_mix<.3:attend(m,m.head.global_position-m.root.global_basis.z,dt,0.)
  if not m.root.visible:continue
  var distance=m.root.global_position.distance_to(hero_position)
  var detail_dt=preload("res://crowd_lod.gd").detail_step(self,m,dt) if distance<42. or player else 0.
  if detail_dt>0.:
   var engaged=distance<2.85 and not player and m.get("attention",1.)>.25
   var talking0=m.get("replying",false)
   var free_idle=not groves.busy() and groves.recovery<=0. and not well.busy and not village_dog.petting and paddy.action.is_empty() and not cafe.locked() and mode=="foot" and not tea and hand_anim<=0. and call_gesture<=0. and board.is_empty() if player else (m.get("pedestrian",false) and not raining and distance>1.6)
   if player:engaged=active=="Driver" or talk_clock>0.
   elif m.get("passenger",false):
    for r in passengers.riders+passengers.calls:
     if r.m.root==m.root:
      talking0=r.speech>0.
      free_idle=r.greet<=0. and r.state=="wait"
      break
   if m.has("chat_point"):
    free_idle=false
    engaged=true
    talking0=m.get("chat_speaking",false)
   # A gait sample resets the stance every tick. Never layer a slower
   # one-frame idle gesture on top of it between distance samples.
   if inspecting or m.get("holding_cup",false) or m.get("detail_far",false):free_idle=false
   var point=m.root.global_position
   var exposure=1.
   if inside(point) or room_for(point)!="":exposure=0.
   elif m.get("enclosed",false) or (player and mode in ["bus","ride","jeep"]):exposure=.14
   elif m.get("ride_active",false):exposure=.33
   var relative=Vector3.ZERO
   if player and mode in ["foot","bike","moto","boat"]:relative=-m.root.global_basis.orthonormalized().z*speed
   Air.update(m,water_clock,weather_amount,exposure,detail_dt,relative)
   var bend=winded.amount(self,m,free_idle and not engaged) if player else 0.
   small_motion(m,detail_dt,engaged,talking0,free_idle and bend<=0.)
   if player and free_idle and bend<=0.:health.pose(self,m)
   if bend>0.:winded.brace(self,m,bend)
  umbrellas.apply(self,m,dt)
  finish_clothes(m)
 if hero.has("market_parcel") or flags.has("bundle"):preload("res://market_parcel.gd").delivery(self)


func transport_checks():
 in_house=false
 cash=7
 use_view=false
 speech_wait=0.
 dialogue=""
 left=0.
 board={}
 hailed=null
 travel_view=false
 bus.position=route[0]
 bus_wait=3.7
 leave_vehicle(bus_art.to_global(Vector3(2.3,.09,bus_entry(bus_art))))
 street_life(.1)
 check(bus_invited and notice.contains("Jose"),"conductor calls to a nearby pedestrian")
 var bus_scenery=bus.global_transform
 bus.position=Vector3(700,0,-700)
 # Exercise each vehicle on a clear stretch and then the full village above.
 var pool=traffic.duplicate()
 for c in pool:c.collider.position.y=-12.
 for k in [0,1,2,3,4,5,6,8]:
  var c=pool[k]
  traffic=[c]
  var original_path=c.path
  var original_lane=c.lane
  var original_d=c.d
  traffic_brain.reset(c)
  c.finishing=false
  c.path=pool[0].line[0]
  c.lane=0
  c.d=c.path.get_closest_offset(Vector3(-190.,0.,path_z(-190.)))
  c.body.transform=traffic_brain.pose(c,c.d)
  c.body.position=c.path.sample_baked(c.d)
  c.vel=4.5
  c.hold=0.
  c.open=0.
  c.called=false
  c.spoke=-90.
  var h=c.model
  var dt=1./60.
  var walker_spot=c.body.to_global(Vector3(2.73,-.45,-2.))
  leave_vehicle(walker_spot)
  hail_driver()
  check(hailed==c and c.art.has_node("DriverHead"),h+" answers a hail")
  traffic_tick(dt,pos,false,false)
  check(c.vel>3. and c.open==0.,h+" brakes before opening")
  for i in 980:
   traffic_tick(dt,pos,false,false)
   if traffic_brain.kerb.parked(c) and c.vel==0.:break
  check(traffic_brain.kerb.parked(c) and road_distance(c.body.position.x,c.body.position.z)>4.,h+" pulls out of the traffic lane")
  var kerb=c.body.to_global(Vector3(1.896,-.453,c.seat.z))
  leave_vehicle(kerb)
  for i in 27:traffic_tick(dt,pos,false,false)
  check(c.vel<.001 and (not c.door or is_zero_approx(c.door.rotation.y)),h+" stays shut until a rider takes the handle")
  check(c.head.rotation.y>.35,h+" driver looks at the waiting player")
  var money=cash
  interact()
  check(dialogue.contains(c.driver) and actions.size()==(4 if c.kind=="matador" else 3) and actions[-1][0]=="Take the wheel",h+" offers conversation and driving")
  if c.fare:
   cash=0
   choose(0)
   check(mode=="foot" and cash==0,h+" declines unaffordable ride")
   cash=money
   interact()
  choose(0)
  check(actions.size()>1 and money==cash,h+" destination before payment")
  choose(0)
  if mode!="ride":
   check(false,"board "+h)
   return
  take_lift()
  check(cash==money-c.fare and ride==c,h+" charges once")
  var start=c.d
  var blocked=false
  for i in 560:
   traffic_tick(dt,pos,true,false)
   if not board.is_empty():boarding_pose(dt)
   if c.vel>.1 and (c.open>.01 or not board.is_empty()):blocked=true
   if c.d>start+.65 and c.vel>.65 and board.is_empty():break
  check(not blocked and c.d>start+.517 and board.is_empty(),h+" moves only after boarding")
  var frame=seat_frame()
  hero.root.global_transform=frame
  pose(hero,dt,0.,2)
  var hip=c.art.to_local(hero.hips.global_position)
  var y_top=c.art.to_local(hero.body.to_global(UP*1.798)).y
  print("seat ",h," ",hip," top ",y_top)
  check(hip.distance_to(c.seat+UP*.101*RIDE_SCALE[c.kind])<.002 and y_top<{"taxi":1.1,"matador":1.52,"saloon":1.064,"lorry":1.869,"auto":1.185}[c.kind],h+" seated with roof clearance")
  travel_view=true
  update_camera(dt)
  check(not hero.root.visible and cam.position.distance_to(frame.origin)<.923,h+" inside passenger view")
  passenger_chat()
  check(notice.contains(c.driver),h+" conversation while travelling")
  if k==0:
   for i in 6000:
    traffic_tick(dt,pos,true,false)
    if ride_exit:break
   check(ride_exit and hire_meter.destination.get("arrived",false),h+" pulls over automatically at the agreed stop")
  else:
   interact()
   interact()
  check(ride_exit and mode=="ride",h+" cannot step out in motion")
  for i in 1470:
   traffic_tick(dt,pos,true,false)
   if traffic_brain.kerb.parked(c) and c.vel==0.:break
  check(traffic_brain.kerb.parked(c) and road_distance(c.body.position.x,c.body.position.z)>4.,h+" pulls off before the exit")
  check(c.vel==0. and (not c.door or c.open<.001),h+" waits for exit input with the door latched")
  check(safe_landing(c.art,c.seat.z,0.)==null,h+" rejects an exit inside the collider")
  interact()
  for i in 460:
   if board.is_empty():break
   traffic_tick(dt,pos,false,false)
   if not board.is_empty():boarding_pose(dt)
  check(board.is_empty() and c.vel<.01 and mode=="foot" and ride==null and not travel_view and c.art.to_local(pos).x>1.26,h+" exit on safe ground")
  c.collider.position.y=-12.
  if k==2:
   c.vel=0.
   c.hold=5.
   c.called=false
   speech_wait=0.
   left=0.
   leave_vehicle(c.body.to_global(Vector3(1.94,-.461,c.seat.z)))
   street_life(.1)
   check(notice.contains("parcel"),"lorry driver initiates delivery request")
   interact()
   choose(1)
   check(flags.has("bundle"),"accept Chacko’s parcel")
   var expected=money-c.fare+3
   if trails.count_of("Village life")==4 and not trails.book.has("Village life3"):expected+=5
   try_here(markers.Market)
   check(flags.has("delivered") and cash==expected,"deliver parcel to Meena")
   try_here(markers.Market)
   check(cash==expected,"parcel and completed notebook page cannot pay twice")
   dialogue=""
   actions=[]
  traffic_brain.reset(c)
  c.path=original_path
  c.lane=original_lane
  c.d=original_d
  c.body.transform=traffic_brain.pose(c,c.d)
 traffic=pool
 bus.global_transform=bus_scenery
 leave_vehicle(START)
 check(jeep_art.has_node("FrontL") and jeep_art.has_node("FrontR") and tires[0].get_child_count()>0,"jeep wheel meshes use suspension pivots")
 leave_vehicle(jeep_art.to_global(Vector3(-1.25,-.46,-.4)))
 toggle_jeep_door(-1.)
 settle_boarding()
 for j in 810:engine_visuals(1./60.)
 check(jeep_art.get_node("FrontR").rotation.y>1. and jeep_art.get_node("FrontL").rotation.y==0.,"driver door stays open indefinitely when parked")
 toggle_jeep_door(-1.)
 settle_boarding()
 check(is_zero_approx(jeep_art.get_node("FrontR").rotation.y),"repeat X closes driver door by hand")
 leave_vehicle(START)


func viewer_checks():
 check(fork.is_ancestor_of(wheels[1]) and not fork.is_ancestor_of(wheels[0]),"bicycle steers its front axle independently")
 for k in ["paint","wood","matte","fabric","tyre","vinyl","alloy"]:
  var finish=Fleet.finish(k)
  check(finish.albedo_texture!=null and finish.roughness_texture!=null and finish.normal_texture!=null,k+" surface maps")

 var event=InputEventKey.new()
 event.keycode=KEY_Y
 event.pressed=true
 dialogue=""
 board={}
 var before=jeep_art.get_node("Bonnet").rotation.x
 var old=game_time
 _unhandled_input(event)
 check(viewer!=null and viewer.cam.current,"inspection camera active")
 _physics_process(.05)
 check(old==game_time,"game clock pauses during inspection")
 for i in viewer.RECORDS.size():
  event.keycode=KEY_1+i if i<9 else (KEY_0 if i==9 else KEY_RIGHT)
  _unhandled_input(event)
  check(viewer.index==i and viewer.model.get_child_count()>0,viewer.item[0]+" viewer model")
  if i==5:
   var spacing=viewer.model.get_node("Wheel0L").position.z-viewer.model.get_node("Wheel1L").position.z
   check(absf(spacing-2.032)<.0001 and absf(absf(tires[2].position.z-tires[0].position.z)-spacing)<.0001,"80-inch jeep wheelbase matches suspension")
  event.keycode=KEY_V
  _unhandled_input(event)
  if i<6 or i>=10:
   var pos=viewer.cam.position
   var old_dir=viewer.cam.basis.z
   var drag=InputEventMouseMotion.new()
   drag.relative=Vector2(80.,30.)
   drag.button_mask=MOUSE_BUTTON_MASK_LEFT
   _unhandled_input(drag)
   check(viewer.cabin and pos.is_equal_approx(viewer.cam.position) and old_dir.distance_to(viewer.cam.basis.z)>.1 and viewer.cam.fov>60.,viewer.item[0]+" cabin look")
  else:check(not viewer.cabin,viewer.item[0]+" exterior only")
  event.keycode=KEY_C
  _unhandled_input(event)
  check(viewer.angle_index==1 and not viewer.cabin and viewer.cam.fov<40.,viewer.item[0]+" inspection profile")
  var side_axis=viewer.cam.basis.z
  for _j in 2:_unhandled_input(event)
  check(viewer.angle_index==3 and side_axis.dot(viewer.cam.basis.z)<-.999,viewer.item[0]+" opposite side")
  for _j in 2:_unhandled_input(event)
  check(viewer.cam.projection==Camera3D.PROJECTION_ORTHOGONAL and viewer.cam.basis.z.dot(UP)>.999,viewer.item[0]+" overhead")
  _unhandled_input(event)
  check(viewer.cam.projection==Camera3D.PROJECTION_PERSPECTIVE,viewer.item[0]+" orbit restored")
  if i in [0,1]:
   var axles=viewer.model.get_node("Wheel1L").position.z-viewer.model.get_node("Wheel0L").position.z
   check(absf(axles-(2.464 if i==0 else 2.340))<.0001,viewer.item[0]+" FIA wheelbase")
  event.keycode=KEY_X
  _unhandled_input(event)
  event.keycode=KEY_O
  _unhandled_input(event)
  viewer._process(.95)
  if i==12:check(viewer.model.get_node("FrontL").rotation.y< -1.,"Matador passenger door opens on the left")
  if i in [0,1,3,5,11,13]:check(viewer.model.get_node("FrontR").rotation.y>1.,viewer.item[0]+" display door")
  if i==4:
   var door=viewer.model.get_node("BusDoor")
   check(door.position.z< -3.7 and door.basis.z.z< -.99,"KSRTC rear door hinges clear of steps")
  if i==14:check(viewer.model.get_node("BusDoor").basis.z.z< -.99,"private coach gate hinges clear of steps")
  if i==5:check(viewer.model.get_node("Bonnet").rotation.x< -1. and is_equal_approx(before,jeep_art.get_node("Bonnet").rotation.x),"display bonnet independent of jeep")
 check(viewer.RECORDS.size()==15,"all fifteen vehicle records available")
 var used={}
 for entry in viewer.RECORDS:used[entry[0]]=true
 check(used.size()==15,"fifteen distinct vehicle keys")
 event.keycode=KEY_TAB
 _unhandled_input(event)
 check(viewer.list_open,"Tab opens fleet catalogue")
 event.keycode=KEY_UP
 _unhandled_input(event)
 event.keycode=KEY_ENTER
 _unhandled_input(event)
 check(not viewer.list_open and viewer.item[0]=="goods","catalogue direct selection")
 viewer.display(14)
 var prior=bus_door
 _unhandled_input(event)
 check(service_model=="privatebus" and bus_hubs.size()==6 and bus_art.has_node("ConductorHead"),"private bus assigned to the local service")
 check(is_equal_approx(bus_art.get_node("BusDoor").basis.z.z,cos(PI*smoothstep(0.,1.,prior))) and passengers.calls[0].art==bus_art,"bus transfer preserves door state and rider frame")
 steer_bus(.01,.003,.00001)
 var prev_mode=mode
 mode="bus"
 select_service("bus")
 check(service_model=="privatebus","no body swap mid-ride")
 mode=prev_mode
 viewer.display(4)
 _unhandled_input(event)
 check(service_model=="bus" and bus_hubs.size()==6,"restore ordinary service")
 event.keycode=KEY_ESCAPE
 _unhandled_input(event)
 check(viewer==null and cam.current,"viewer returns control to game")
