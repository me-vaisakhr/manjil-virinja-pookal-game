# Use identical clock and camera poses to compare exported builds.
# Run with --main-pack and --script "$PWD/tests/phase_views.gd" -- /absolute/output --stream-terrain [--stats] [--phone] [--contacts | --steps | --water [--current] | --buildings | --foliage | --terrain | --relief [--dolly] | --wind]
extends SceneTree
# Phase 9. Include above and below the surface and different solar elevations.
const WATER=[
 ["gold",1083.,Vector3(34.,1.35,23.8),Vector3(16.,.34,16.1)],
 ["low",380.,Vector3(18.8,1.45,29.2),Vector3(36.,.54,21.2)],
 ["meander",725.,Vector3(30.,1.15,64.),Vector3(20.,.39,79.)],
 ["gravel",725.,Vector3(30.,-.92,16.),Vector3(30.,-1.89,17.)],
 ["garden",725.,Vector3(30.,-.85,6.25),Vector3(27.,-1.49,8.25)],
 ["fish",725.,Vector3(27.,-.89,25.8),Vector3(26.,-1.36,27.8)],
 ["pool",725.,Vector3(23.,1.9,19.),Vector3(25.,-1.3,20.)],
 ["landing",725.,Vector3(21.,1.87,14.9),Vector3(25.,.17,10.)],
 ["canoe",725.,Vector3(22.1,1.4,15.71),Vector3(24.,-.02,11.1)],
 ["boat",725.,Vector3(26.8,1.63,15.3),Vector3(22.,.11,11.6)],
 ["bridge",725.,Vector3(24.5,2.24,4.2),Vector3(29.75,.46,-10.5)],
 ["underpass",725.,Vector3(28.05,.75,-5.2),Vector3(24.,.15,-16.5)],
 ["river",725.,Vector3(23.61,2.24,48.2),Vector3(27.,.86,66.4)],
 ["palms",725.,Vector3(32.8,1.54,47.7),Vector3(20.,1.12,61.)],
 ["grove",725.,Vector3(28.,1.52,56.),Vector3(18.,.81,73.)],
 ["crossing",725.,Vector3(28.7,4.4,-6.8),Vector3(26.,-.31,5.)],
 ["lookout",725.,Vector3(33.2,5.2,17.8),Vector3(22.,.1,12.)],
 ["shore",725.,Vector3(19.66,1.45,28.5),Vector3(21.,-.22,32.4)],
 ["bend",725.,Vector3(18.45,2.1,26.),Vector3(27.,.25,38.5)],
 ["shallows",725.,Vector3(20.08,1.45,30.),Vector3(22.85,-.24,31.)],
 ["sand",725.,Vector3(21.,1.56,5.),Vector3(23.4,-.5,3.7)],
 ["shoal",725.,Vector3(23.,3.25,20.),Vector3(25.,-1.,18.)],
 ["stones",725.,Vector3(26.3,-.67,12.56),Vector3(25.8,-1.1,9.)],
 ["dive",725.,Vector3(27.1,-1.16,16.),Vector3(25.43,-1.39,12.)],
 ["fronds",725.,Vector3(28.6,-1.08,8.43),Vector3(26.,-1.32,6.)],
 ["surface",725.,Vector3(27.5,-1.83,15.),Vector3(26.,.04,12.)],
 ["shallows-rain",959.,Vector3(20.08,1.45,30.),Vector3(22.85,-.24,31.)],
 ["rain",959.,Vector3(22.1,1.4,15.71),Vector3(24.,-.02,11.1)],
 ["monsoon",959.,Vector3(23.61,2.24,48.2),Vector3(27.,.86,66.4)],
 ["morning",404.,Vector3(21.,1.58,15.3),Vector3(38.,.78,10.2)],
 ["dawn",375.,Vector3(18.7,1.7,28.),Vector3(36.,.3,28.)],
 ["sunset",1092.,Vector3(39.,1.52,14.),Vector3(21.,.75,12.1)],
 ["amber",1100.,Vector3(35.,2.,25.5),Vector3(15.,.29,22.)],
 ["dusk",1112.,Vector3(34.,1.57,52.4),Vector3(19.,1.13,53.25)],
 ["moon",1439.,Vector3(22.1,1.4,15.71),Vector3(24.,-.02,11.1)]]

const VIEWS=[
 ["street",725.,Vector3(1,3,12),Vector3(-5,4,-4)],
 ["sunrise",371.,Vector3(16,4.5,9),Vector3(48,6,-5)],
 ["sunset",1112.,Vector3(18.3,3.6,25.7),Vector3(-3,5,14)],
 ["evening",1120.,Vector3(2,2,11),Vector3(-7,3.5,7)],
 ["night",1439.,Vector3(1,2,8),Vector3(-8,3,7)],
 ["rain",959.,Vector3(10,3,-8),Vector3(30,4,-11)]]

# Phase 7. House approaches, joinery, shopfronts, school and tile courses.
const BUILDINGS=[
 # Phase 8. The same surfaces seen from normal walking height, in close-up
 # and after exposure to the afternoon rain.
 ["iron",725.,Vector3(-20.,1.13,-13.93),Vector3(-21,.69,-16.02)],
 ["latch",725.,Vector3(-21.69,.99,-15.2),Vector3(-21.1,.67,-16.03)],
 ["bolts",725.,Vector3(-20.51,1.21,-15.21),Vector3(-21.07,1.12,-16.07)],
 ["picket",725.,Vector3(-21.71,1.29,-14.68),Vector3(-20.93,1.06,-16.06)],
 ["gates",725.,Vector3(-19.77,1.48,-13.52),Vector3(-21.31,1.23,-16.19)],
 ["pier",725.,Vector3(-20.25,1.06,-14.67),Vector3(-19.17,1.15,-16.1)],
 ["plinth",725.,Vector3(-3.46,1.19,20.7),Vector3(-4.81,.72,19.77)],
 ["compound",725.,Vector3(-3.71,1.26,18.01),Vector3(-4.8,.93,20.73)],
 ["oxide",725.,Vector3(-76.38,4.73,11.77),Vector3(-77.,3.22,9.)],
 ["repair",725.,Vector3(-75.02,4.5,11.03),Vector3(-77.05,3.21,9.2)],
 ["metal",725.,Vector3(-78.76,4.68,7.14),Vector3(-76.81,3.06,9.47)],
 ["ridge",725.,Vector3(-7.72,5.01,20.29),Vector3(-8.97,4.02,19.97)],
 ["joinery",725.,Vector3(-7.97,1.61,24.01),Vector3(-9.4,1.76,24.48)],
 ["teak",725.,Vector3(-7.96,1.56,23.38),Vector3(-9.26,1.64,24.27)],
 ["postbase",725.,Vector3(-6.72,.88,22.65),Vector3(-8.,.68,21.28)],
 ["drying",985.,Vector3(-13.64,1.33,-17.6),Vector3(-12.43,1.35,-20.)],
 ["roofing",725.,Vector3(-74.4,5.6,5.9),Vector3(-77.1,3.06,9.1)],
 ["workshop",725.,Vector3(-76.3,4.21,6.8),Vector3(-77.,3.08,8.23)],
 ["tin",725.,Vector3(-74.36,4.8,6.57),Vector3(-76.81,3.11,9.8)],
 ["sill",725.,Vector3(-7.01,1.29,24.37),Vector3(-9.45,1.37,25.33)],
 ["foot",725.,Vector3(-6.04,.95,21.86),Vector3(-9.4,.82,23.58)],
 ["jamb",725.,Vector3(-8.32,1.35,22.59),Vector3(-9.3,1.41,22.58)],
 ["bay",725.,Vector3(-13.64,1.33,-17.6),Vector3(-12.43,1.35,-20.)],
 ["skirt",725.,Vector3(-13.81,.95,-18.14),Vector3(-12.73,.89,-20.)],
 ["steps",725.,Vector3(-4.7,.66,21.1),Vector3(-7.3,.51,23.68)],
 ["capping",725.,Vector3(-6.46,5.56,21.28),Vector3(-8.46,3.89,21.32)],
 ["eave",725.,Vector3(-5.29,4.2,20.38),Vector3(-7.64,3.53,22.75)],
 ["soaked",959.,Vector3(-13.64,1.33,-17.6),Vector3(-12.43,1.35,-20.)],
 ["shower",959.,Vector3(-6,5.65,18.8),Vector3(-8.75,3.85,22.97)],
 ["home",725.,Vector3(-.5,2.04,21.5),Vector3(-10,2.16,23)],
 ["village",725.,Vector3(.8,2.4,15.9),Vector3(-10,2.08,22)],
 ["gable",725.,Vector3(-2.8,4.9,18.2),Vector3(-10,2.8,23.6)],
 ["tiles",725.,Vector3(-6,5.65,18.8),Vector3(-8.75,3.85,22.97)],
 ["corner",725.,Vector3(-5.6,1.7,19.16),Vector3(-8.07,1.89,22.72)],
 ["entry",725.,Vector3(-5.2,1.58,22.68),Vector3(-9.4,1.55,23.)],
 ["shutter",725.,Vector3(-7.32,1.65,23.62),Vector3(-9.4,1.64,25.45)],
 ["handle",725.,Vector3(-7.61,1.64,22.42),Vector3(-9.44,1.53,23.12)],
 ["timber",725.,Vector3(-6.33,1.73,26.49),Vector3(-8.85,2.,24.12)],
 ["lime",725.,Vector3(-5.37,1.77,-14.08),Vector3(-11.,2.32,-21.6)],
 ["ochre",725.,Vector3(-17.,2.14,-12.1),Vector3(-21.,2.02,-20.9)],
 ["window",725.,Vector3(-13.8,1.65,-17.25),Vector3(-12.56,1.8,-20.)],
 ["return",725.,Vector3(-3.25,1.56,-26.37),Vector3(-8.45,1.8,-22.)],
 ["rear",725.,Vector3(-6.6,2.6,-31.7),Vector3(-11.,2.1,-22.)],
 ["house",725.,Vector3(3.6,1.95,31.),Vector3(13.,2.1,39.)],
 ["sun",725.,Vector3(10.1,1.94,-31.9),Vector3(12.,2.26,-42.)],
 ["shop",725.,Vector3(2.,2.24,1.97),Vector3(-8.,2.12,5.)],
 ["chaya",725.,Vector3(-1.6,1.62,9.1),Vector3(-7.,1.9,4.3)],
 ["post",725.,Vector3(40.,2.71,-17.86),Vector3(46.,2.,-27.)],
 ["barber",725.,Vector3(-63.,2.02,3.7),Vector3(-68.,1.97,8.32)],
 ["teashop",725.,Vector3(-1.7,2.1,1.36),Vector3(-7.,1.95,5.2)],
 ["letter",725.,Vector3(43.,2.38,-18.9),Vector3(45.73,2.12,-26.)],
 ["slope",725.,Vector3(-5.,5.54,24.53),Vector3(-9.2,4.1,21.7)],
 ["yard",725.,Vector3(-2.58,1.63,24.18),Vector3(-10.,2.28,22.8)],
 ["frames",725.,Vector3(-6.,1.46,21.79),Vector3(-9.,1.8,23.49)],
 ["plaster",725.,Vector3(-6.6,1.79,-17.5),Vector3(-10.87,1.63,-20.5)],
 ["masonry",725.,Vector3(-1.88,1.37,19.49),Vector3(-6.27,1.12,23.47)],
 ["market",725.,Vector3(-40.,3.43,1.),Vector3(-48.,2.,9.5)],
 ["school",725.,Vector3(-17.,2.76,-37.14),Vector3(-30.,2.73,-48.65)],
 ["store",725.,Vector3(3.,1.8,-12.2),Vector3(8.,2.32,-21.5)],
 ["rainy",959.,Vector3(-2.8,4.9,18.2),Vector3(-10,2.8,23.6)],
 ["dusk",1120.,Vector3(-3.,1.78,20.41),Vector3(-10.,1.8,23.)],
 ["church",725.,Vector3(-14.3,10.3,14.44),Vector3(0.,4.96,-.6),0],
 ["temple",725.,Vector3(6.7,5.6,12.36),Vector3(0.,3.31,1.5),1],
 ["mosque",725.,Vector3(-11.6,7.77,13.66),Vector3(0.,4.14,-.4),2],
 ["sanctum",725.,Vector3(-2.,3.51,11.42),Vector3(0.,3.,1.5),1],
 ["station",725.,Vector3(-83.41,2.14,-9.7),Vector3(-86.14,2.11,-.95)],
 ["outpost",725.,Vector3(-91.52,3.84,-10.36),Vector3(-86.,2.38,-1.31)],
 ["duty",725.,Vector3(-89.77,1.43,-5.31),Vector3(-87.6,1.59,-1.84)],
 ["barracks",725.,Vector3(-80.59,5.15,-8.63),Vector3(-85.54,2.3,-1.2)],
 ["minaret",725.,Vector3(5.,5.,16.2),Vector3(0.,4.,0.),2]]

# Phase 6. Compare at the same eye height and at a shallow angle to the surface.
const RELIEF=[
 ["cut",725.,Vector3(-.38,.185,18.72),Vector3(-.68,-.04,19.38)],
 ["joint",725.,Vector3(.94,.218,18.16),Vector3(1.06,-.04,18.78)],
 ["seam",725.,Vector3(-.85,.26,17.49),Vector3(-.98,-.046,18.28)],
 ["rut",725.,Vector3(7.32,.215,11.63),Vector3(8.09,-.039,11.54)],
 ["fracture",725.,Vector3(.56,.225,18.14),Vector3(.88,-.052,18.98)],
 ["clay",725.,Vector3(4.34,.27,16.83),Vector3(4.42,-.09,17.89)],
 ["path",725.,Vector3(6.93,.38,11.87),Vector3(8.5,-.086,11.6)],
 ["ground",725.,Vector3(8.86,.184,11.87),Vector3(8.27,-.078,11.69)],
 ["crack",725.,Vector3(.32,.305,17.86),Vector3(.83,-.03,18.86)],
 ["tar",725.,Vector3(.18,.16,18.65),Vector3(.66,-.045,18.89)],
 ["chip",725.,Vector3(3.66,.225,16.79),Vector3(4.28,-.06,17.65)],
 ["paddy",725.,Vector3(12.55,.38,14.78),Vector3(12.49,.05,15.59)],
 ["ferry",725.,Vector3(19.92,.32,22.34),Vector3(20.35,.0,21.3)],
 ["boulder",725.,Vector3(8.22,.115,11.49),Vector3(8.56,.019,11.44)],
 ["bitumen",725.,Vector3(.62,.128,18.43),Vector3(.74,-.018,18.81)],
 ["track",725.,Vector3(7.34,1.39,11.66),Vector3(9.56,.025,11.94)],
 ["shoulder",725.,Vector3(3.37,1.16,16.4),Vector3(4.8,.34,19.)],
 ["asphalt",725.,Vector3(.2,1.21,17),Vector3(1,.12,20.8)],
 ["span",725.,Vector3(14,3.95,-9.1),Vector3(19,2.56,-8.6)],
 ["pools",959.,Vector3(2.48,.92,13),Vector3(.2,.16,6)]]

const TERRAIN=[
 ["verge",725.,Vector3(3.37,1.16,16.4),Vector3(4.8,.34,19.)],
 ["lane",725.,Vector3(-4.33,1.27,16.7),Vector3(-5.2,.46,20.45)],
 ["road",725.,Vector3(0.2,1.21,17),Vector3(1,.12,20.8)],
 ["yard",725.,Vector3(-5.56,1.18,16.34),Vector3(-5.46,.38,11.4)],
 ["fields",725.,Vector3(12.45,1.6,14),Vector3(12.45,.12,19)],
 ["shore",725.,Vector3(18.3,1.67,25.7),Vector3(21,.12,21.)],
 ["market",725.,Vector3(2.48,1.44,13),Vector3(.2,.36,6)],
 ["edge",725.,Vector3(2.11,1.12,25.32),Vector3(3.85,.19,20.3)],
 ["footway",725.,Vector3(6.5,1.47,12.1),Vector3(12,.14,12.)],
 ["junction",725.,Vector3(-2.43,1.65,-4.3),Vector3(.1,.6,-10.2)],
 ["bank",725.,Vector3(19.8,1.08,24.8),Vector3(18.6,.12,29.5)],
 ["palm",725.,Vector3(15,1.55,21),Vector3(18.,.31,26.)],
 ["bridge",725.,Vector3(14,3.95,-9.1),Vector3(19,2.56,-8.6)],
 ["sand",725.,Vector3(19.7,1.35,29.6),Vector3(20.,-.06,34.)],
 ["jetty",725.,Vector3(19.2,1.25,22.9),Vector3(21.9,0,19.3)],
 ["slope",725.,Vector3(19.7,1.44,36.5),Vector3(19.38,.06,32.4)],
 ["tarmac",725.,Vector3(-1.15,1.12,15),Vector3(.58,-.22,10.7)],
 ["trail",725.,Vector3(9.,1.,11.87),Vector3(5.32,.3,12.26)],
 ["mud",725.,Vector3(5.95,1.04,16.5),Vector3(3.0,.17,21.)],
 ["rural",725.,Vector3(2.09,1.59,39.6),Vector3(1.,.4,33.)],
 ["bend",725.,Vector3(-2.48,1.1,17.4),Vector3(-3.85,.06,14.2)],
 ["bund",725.,Vector3(11.83,1.57,12.32),Vector3(6.6,.25,17.6)],
 ["river",725.,Vector3(18.3,1.42,25.7),Vector3(20.,.32,30.)],
 ["rain-road",959.,Vector3(2.48,1.44,13),Vector3(.2,.36,6)]]

const FOLIAGE=[
 ["rice",725.,Vector3(8.14,1.03,12.94),Vector3(8.64,.67,15.08)],
 ["fields",725.,Vector3(12.53,1.47,19),Vector3(6.9,.6,14.4)],
 ["bank",725.,Vector3(18.3,2.6,25.7),Vector3(-3,4,14)],
 ["banana",725.,Vector3(-4.0,1.47,16.7),Vector3(-8.7,2.1,13.7)],
 ["porch",725.,Vector3(-6.17,1.4,18.3),Vector3(-10.,2.42,13.81)],
 ["crown",725.,Vector3(12.5,8.3,21.6),Vector3(17.,9.9,24.)],
 ["leaves",725.,Vector3(2.29,3.6,-6.05),Vector3(8.,5.8,-5.)],
 ["shade",725.,Vector3(8.8,2.04,3.67),Vector3(8.,4.,-5.)],
 ["trunk",725.,Vector3(10.3,2.8,-12.6),Vector3(8.,4.,-5.)],
 ["mango-north",725.,Vector3(19.78,2.4,23.83),Vector3(16.,3.72,29.6)],
 ["palm-top",725.,Vector3(8.9,10.42,20.87),Vector3(13.9,11.76,29.)],
 ["green",725.,Vector3(-5.1,1.76,15.78),Vector3(-7.67,2.56,13.7)],
 ["field-edge",725.,Vector3(12.87,1.16,20.66),Vector3(6.26,1.02,15.4)],
 ["palm-leaves",725.,Vector3(9.,10.,21.),Vector3(14.,9.4,29.)],
 ["paddy",725.,Vector3(12.17,1.29,18.03),Vector3(6.,1.2,13.)],
 ["verge",725.,Vector3(3.37,1.16,16.4),Vector3(4.8,.59,19.)],
 ["footpath",725.,Vector3(-4.33,1.27,16.7),Vector3(-5.2,.66,20.45)],
 ["river",725.,Vector3(28.,1.52,56.),Vector3(18.,3.9,73.)],
 ["village",725.,Vector3(1,3,12),Vector3(-5,4,-4)]]

const CONTACTS=[
 ["auto",725.,Vector3(.62,1.16,9.4),Vector3(-2.45,.76,6.3)],
 ["road",725.,Vector3(-.58,1.26,9.76),Vector3(-2.4,.84,6.32)],
 ["veranda",725.,Vector3(-4.48,1.56,22.35),Vector3(-8.65,1.21,23.38)],
 ["porch",725.,Vector3(-4.36,1.4,24.96),Vector3(-8.45,1.14,22.48)],
 ["kerb",725.,Vector3(-3.24,1.3,9.34),Vector3(-2.89,.75,6.38)],
 ["corner",725.,Vector3(-2.65,1.24,9.48),Vector3(-2.64,.83,6.35)],
 ["tea",725.,Vector3(-1.9,1.45,3.4),Vector3(-6.1,1.26,5.1)],
 ["bikes",725.,Vector3(-4.34,1.08,12.12),Vector3(-6.6,.62,11.48)],
 ["bus",725.,Vector3(-5.08,1.12,-7.6),Vector3(.57,1.08,-2.51)],
 ["overcast",959.,Vector3(.62,1.16,9.4),Vector3(-2.45,.76,6.3)],
 ["street",725.,Vector3(1,3,12),Vector3(-5,4,-4)]]

# Vehicle paint is deliberately random in play. Reapply the game's own
# palette from a fixed seed here so paint differences cannot mimic lighting.
func match_fleet(g):
 var life=g.road_life
 life.rng.seed=2412
 for c in g.traffic:
  if c.body.position.distance_to(g.actor.position)<120.:life.paint(g,c.art,c.model)
 life.paint(g,g.bus_art,"bus")
 life.paint(g,g.canoe.get_node("Canoe"),"canoe")
 life.paint(g,g.jeep_art,"jeep")
 life.paint(g,g.bicycle.get_node("Bike"),"bike")
 for machine in g.riding.machines:life.paint(g,machine.art,machine.kind)
 for c in g.traffic_brain.commuters:life.paint(g,c.art,c.model,c.model=="taxi")

func _initialize():run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 if args.is_empty() or not args[0].is_absolute_path() or DisplayServer.get_name()=="headless":
  printerr("Pass a screenshot directory and use a graphical display")
  quit(1)
  return
 var folder=args[0]
 DirAccess.make_dir_recursive_absolute(folder)
 var phone=args.has("--phone")
 var meter=args.has("--stats")
 root.msaa_3d=Viewport.MSAA_DISABLED
 RenderingServer.directional_shadow_atlas_set_size(1024,true)
 var g=load("res://village.tscn").instantiate()
 var lod=g.distance_lod
 lod.web=true
 if lod.has_method("sample"):
  lod.phone=phone
  if phone:lod.preferences={"mode":"smooth","scale":65,"distance":80,"shadows":false,"adaptive":true}
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 match_fleet(g)
 g.hud.hide()
 g.day=1
 var contacts=args.has("--contacts") or args.has("--steps")
 g.hero.root.visible=contacts
 if contacts:
  g.actor.position=Vector3(-3.44,g.surface_height(-3.44,6.97)+.008,6.97)
  g.pos=g.actor.position
  g.hero.root.position=g.pos
  g.hero.root.rotation.y=-1.79
  g.pose(g.hero,.016,0.,0)
 lod.web_budget(g,false)
 if args.has("--wind"):
  await wind(g,folder,args)
  return
 if args.has("--steps"):
  await walk(g,folder)
  return
 var shots=CONTACTS if contacts else VIEWS
 var relief=args.has("--relief")
 var buildings=args.has("--buildings")
 var water=args.has("--water")
 if water or args.has("--foliage") or args.has("--terrain") or relief or buildings:
  shots=RELIEF if relief else (TERRAIN if args.has("--terrain") else FOLIAGE)
  if buildings:shots=BUILDINGS
  if water:shots=WATER
  for arg in args:
   if arg.begins_with("--show="):
    var names=arg.trim_prefix("--show=").split(",")
    shots=shots.filter(func(view):return view[0] in names)
 for s in shots:
  g.mins=s[1]
  g.update_sky()
  if water:
   g.water_clock=13.25
   g.river_run=g.water_clock*(.43+.32*g.weather_amount)
   g.water_mat.set_shader_parameter("clock_s",g.water_clock)
   g.water_mat.set_shader_parameter("river_run",g.river_run)
   g.canoe.position.y=g.wave_height(g.canoe.position,g.water_clock)+.154
   g.river_life.waterline(g,s[2].y<-.225)
   g.rain.emitting=g.weather_amount>.05
   g.rain.seed=1519
   g.rain.use_fixed_seed=true
   g.rain.position=s[2]+Vector3.UP*10
   g.rain.restart()
  g.river_life.update(g)
  g.water_mat.set_shader_parameter("rain",g.weather_amount)
  if args.has("--terrain") or relief:
   # Physics is paused. Set the weather uniforms it would normally drive.
   g.ground_shader.set_shader_parameter("storm",g.weather_amount)
   g.ground_shader.set_shader_parameter("standing_water",.85 if s[0] in ["rain-road","pools"] else 0.)
   g.ground_shader.set_shader_parameter("clock_s",60.)
  if buildings and g.get("architecture"):
   g.architecture.set_shader_parameter("storm",g.weather_amount)
   if g.architecture.get_shader_parameter("damp")!=null:
    # A stopped clock cannot fill the reservoir. Replay 12 seconds of
    # heavy rain then 45 seconds of drying for the after-shower shot.
    g.monsoon.fill=0.
    if s[0]=="drying":
     g.monsoon.collect(1.,12.)
     g.monsoon.collect(0.,45.)
    g.architecture.set_shader_parameter("damp",g.monsoon.fill)
  var frame=g.feast.sites[s[4]].global_transform if buildings and s.size()>4 else Transform3D.IDENTITY
  g.cam.position=frame*s[2]
  g.cam.look_at(frame*s[3])
  if buildings and s[0] in ["station","outpost","duty","barracks"]:
   g.leave_vehicle(Vector3(-86.,.05,-6.1))
   if g.stream_terrain:
    for i in 6:await g.survey.stream(g)
  if buildings and s.size()>4:
   # The worship courts stream by player position and activate by camera.
   g.leave_vehicle(frame*Vector3(0.,.06,12.))
   if g.stream_terrain:
    for i in 6:await g.survey.stream(g)
   g.feast.pose(g.feast.clock)
  lod.select_meshes(g)
  if g.get("contact_light"):g.contact_light.update(g)
  g.rain.position=g.cam.position+Vector3.UP*10
  for i in 3:await RenderingServer.frame_post_draw
  if meter and s[0]=="street":
   var until=Time.get_ticks_msec()+2400
   while Time.get_ticks_msec()<until:await RenderingServer.frame_post_draw
   for i in 2:await RenderingServer.frame_post_draw
  var image=root.get_texture().get_image()
  var path=folder.path_join(s[0]+".png")
  if image.save_png(path)!=OK:
   quit(1)
   return
  print("Saved ",path," ",image.get_size()," cloud ",g.atmosphere.cloud," prims ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
  if water and args.has("--current"):
   # Isolate water, reflected light and floating plants. Keep all other
   # animation stopped, with identical water times in both revisions.
   for j in 60:
    g.water_clock=13.25+j/20.
    g.water_mat.set_shader_parameter("clock_s",g.water_clock)
    g.water_mat.set_shader_parameter("river_run",g.water_clock*(.43+.32*g.weather_amount))
    g.river_life.update(g)
    g.canoe.position.y=g.wave_height(g.canoe.position,g.water_clock)+.154
    await RenderingServer.frame_post_draw
    if root.get_texture().get_image().save_png(folder.path_join("%s-%03d.png"%[s[0],j]))!=OK:
     quit(1)
     return
  if relief and args.has("--dolly"):
   # Move only the camera. The terrain coordinates stay fixed.
   var axis=g.cam.global_basis.x
   for j in 48:
    var t=float(j)/47.
    g.cam.position=s[2]+axis*(t-.5)*.46
    g.cam.look_at(s[3])
    await RenderingServer.frame_post_draw
    if root.get_texture().get_image().save_png(folder.path_join("%s-%03d.png"%[s[0],j]))!=OK:
     quit(1)
     return
  if meter:
   if not args.has("--all"):break
   for child in g.get_children():
    var script=child.get_script()
    if script and script.resource_path=="res://frame_meter.gd":child.queue_free()
   meter=false
   await process_frame
   for i in 2:await RenderingServer.frame_post_draw
   if root.get_texture().get_image().save_png(folder.path_join("street-clean.png"))!=OK:
    quit(1)
    return
 if args.has("--sequence") and not meter:
  # A short accelerated sunset. Advance the sky and water on a fixed
  # timeline so frame cost cannot change the shots across revisions.
  g.rain.amount_ratio=0.
  g.rain.restart()
  for i in 96:
   var u=float(i)/95.
   g.mins=1103.+36.*u
   g.atmosphere.wind_offset=.04*u
   g.update_sky()
   g.water_clock=6.*u
   g.water_mat.set_shader_parameter("clock_s",g.water_clock)
   g.water_mat.set_shader_parameter("rain",g.weather_amount)
   g.river_life.update(g)
   g.cam.position=Vector3(18.3+1.13*u,3.6+.68*u,25.7-.25*u)
   g.cam.look_at(Vector3(-3,5,14))
   if i==0:
    lod.select_meshes(g)
    for k in 4:await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   var frame=root.get_texture().get_image()
   if frame.save_jpg(folder.path_join("frame%03d.jpg"%i),.96)!=OK:
    quit(1)
    return
 quit()

# Fixed path through the real gait solver. Keep traffic stationary so the
# same instant of sole contact can be compared across builds.
func walk(g,folder):
 const DT=1./24.
 g.mins=725.
 g.update_sky()
 g.hero.root.rotation.y=PI
 g.hero.phase=.25
 g.hero.stride=0.
 g.hero.grounded=[null,null]
 var z=4.86
 for i in 96:
  var speed=1.32*smoothstep(4.,13.,i)*(1.-smoothstep(73.,84.,i))
  z+=speed*DT
  var p=Vector3(-3.44,g.surface_height(-3.44,z)+.008,z)
  g.actor.position=p
  g.pos=p
  g.hero.root.position=p
  g.pose(g.hero,DT,speed,0)
  g.cam.position=Vector3(-2.68,1.12,9.08+(z-4.86)*.59)
  g.cam.look_at(p+Vector3(.73,.77,0.))
  g.distance_lod.select_meshes(g)
  if g.get("contact_light"):g.contact_light.update(g)
  if i==0:
   for j in 3:await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  if root.get_texture().get_image().save_jpg(folder.path_join("frame%03d.jpg"%i),.97)!=OK:
   quit(1)
   return
 print("Saved 96 fixed gait frames at 24 fps")
 quit()

# Fix camera, actors, shadows and lighting so only the vegetation moves.
# Feed the same weather ramp into both builds. The two original uniform
# updates are repeated here for comparison with the unmodified Phase 3 pack.
func wind(g,folder,args):
 var fps=15
 var frames=75
 var names=PackedStringArray(["palm","rice","yard"])
 for arg in args:
  if arg.begins_with("--frames="):frames=int(arg.trim_prefix("--frames="))
  if arg.begins_with("--show="):names=arg.trim_prefix("--show=").split(",")
 var air=load("res://breeze.gd")
 var cameras={"palm":"palm-top","rice":"paddy","yard":"green","tree":"trunk"}
 g.mins=725.
 g.update_sky()
 g.river_life.update(g)
 g.rain.emitting=false
 for name0 in names:
  var shot=FOLIAGE.filter(func(s):return s[0]==cameras[name0])[0]
  g.cam.position=shot[2]
  g.cam.look_at(shot[3])
  g.distance_lod.select_meshes(g)
  if g.get("contact_light"):g.contact_light.update(g)
  for frame in frames:
   var seconds=float(frame)/fps
   var time=seconds+7.3
   var amount=smoothstep(.12,1.67,seconds)*(1.-smoothstep(3.36,4.96,seconds))
   if g.has_method("update_plant_wind"):
    g.update_plant_wind(time,amount)
   else:
    var old=air.sample(time,g.pos,amount)
    var grass=air.sample(time,Vector3.ZERO,amount)
    g.arbor_shader.set_shader_parameter("breeze",Vector2(old.x,old.z))
    g.grass_shader.set_shader_parameter("breeze",Vector2(grass.x,grass.z))
    for m in [g.grass_shader,g.arbor_shader]:m.set_shader_parameter("clock_s",time)
   if frame==0:
    for i in 3:await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   var path=folder.path_join("%s-%03d.png"%[name0,frame])
   if root.get_texture().get_image().save_png(path)!=OK:
    quit(1)
    return
   if frame%15==0:print(name0," frame ",frame," rain input ",amount," prims ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
 quit()
