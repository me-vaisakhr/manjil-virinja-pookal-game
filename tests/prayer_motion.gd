extends SceneTree
const Looks=preload("res://identity.gd")
var outfit_error=""

func _initialize():
 verify.call_deferred()

func start(g,site,z):
 g.feast.visit(site,z)
 g.update_prompt()
 assert(g.active=="Court")
 g.interact()
 assert(g.feast.scene_time==0.)

func check_outfit(g,expected):
 if not outfit_error.is_empty():return
 var figure=g.feast.player_figure
 if g.hero.profile!=expected:outfit_error="Prayer changed the saved outfit"
 elif figure.profile.footwear!=2:outfit_error="Prayer figure still wearing shoes"
 elif figure.profile.get("court_shirt",false):outfit_error="Prayer applied the NPC shirt"
 elif figure.has_wrap!=g.hero.has_wrap or figure.wrap.visible!=g.hero.has_wrap:
  outfit_error="Prayer showed the wrong garment"
 else:
  for field in ["top","bottom","tuck","folded","shirt","cloth","trim","pattern","border","towel","wrist"]:
   if figure.profile[field]!=expected[field]:
    outfit_error="Prayer changed "+field
    break
 if not outfit_error.is_empty():
  printerr("FAIL ",outfit_error," at site ",g.feast.selected," time ",g.feast.scene_time)
  quit(1)

func check_church_shot(g):
 var f=g.feast
 var here=f.player_figure.root.position
 var eye=f.church.to_local(g.cam.global_position)
 var target=here+Vector3.UP*1.32 if f.scene_time<7. else Vector3(0.,2.96,-6.55)
 for person in [f.prayers.leaders[0],f.prayers.people[0],f.prayers.people[1]]:
  if not person.root.visible:continue
  var at=person.root.position
  assert(here.distance_to(at)>.6,"Player and NPC share a prayer spot")
  var top=at+Vector3.UP*1.68
  var ends=Geometry3D.get_closest_points_between_segments(eye,target,at,top)
  assert(ends[0].distance_to(ends[1])>.29,"Worshipper in front of the lens")
 if f.scene_time>=7.:
  var size=g.cam.get_viewport().get_visible_rect().size
  for p in [Vector3(0.,4.23,-6.63),Vector3(0.,1.69,-6.45),Vector3(-.99,3.74,-6.66),Vector3(.99,3.74,-6.66)]:
   var uv=g.cam.unproject_position(f.church.to_global(p))/size
   assert(uv.x>.02 and uv.x<.98 and uv.y>.06 and uv.y<.94,"Altar cropped by prayer bars")

func check_court(g,i,seed0,key):
 var f=g.feast
 var v=f.prayers
 var site=f.sites[i]
 var temple=i%3==1
 g.mins=330. if temple else 750.
 v.seed0=seed0
 var outfit=g.hero.profile.duplicate(true)
 var hair=g.hero.profile.hair
 start(g,site,8.)
 if not temple and not g.hero.profile.female:
  assert(f.player_figure.head.has_node("PrayerCap") and g.hero.profile.hair==hair)
 var leader=v.leaders[i]
 var first=2 if temple else 5
 var visitor=v.people[first+1]
 var row=visitor.at.z
 assert(visitor.root.visible and visitor.root.position.z>row+1.)
 var motion=0.
 var planted=0.
 var dt=.05
 for frame in 222:
  if f.scene_time<0.:break
  check_outfit(g,outfit)
  var eye=site.to_local(g.cam.global_position)
  var target=f.player_figure.root.position+Vector3.UP*1.35
  for m in [leader,v.people[first],visitor,v.people[first+2]]:
   if not m.root.visible:continue
   var p=m.root.position
   var ends=Geometry3D.get_closest_points_between_segments(eye,target,p,p+Vector3.UP*1.72*m.root.scale.y)
   assert(ends[0].distance_to(ends[1])>.3,"Prayer camera crossed a worshipper")
  var z=visitor.root.position.z
  var pose=leader.lamp.position.x if temple else leader.body.rotation.x
  g._physics_process(dt)
  assert(leader.root.visible and leader.leading)
  motion+=absf(pose-(leader.lamp.position.x if temple else leader.body.rotation.x))
  var at=visitor.root.position
  if z>row+.001:assert(at.z<z,"Visitor stopped on approach")
  if not temple and at.z<4.99:assert(at.y>=.323,"Visitor sank into the mosque floor")
  if absf(at.z-row)<.001:
   planted+=dt
   assert(visitor.stride==0.,"Striding during prayer")
   if planted>1.1:assert(absf(visitor.head.rotation.x)>.05,"Idle after reaching the prayer row")
 assert(motion>.35,"Service animation stalled")
 assert(f.scene_time<0. and g.hero.root.visible and visitor.praying)
 assert(g.hero.profile==outfit and g.hero.wrap.visible==g.hero.has_wrap)
 # Let this same visitor finish praying. Start another shot mid-departure.
 for step in 120:
  g.mins+=dt
  f.pose(f.clock+dt/g.atmosphere.STEP)
  if visitor.root.position.z>row+.02:break
 var before=visitor.root.position.z
 assert(before>row+.02 and not visitor.praying)
 start(g,site,8.)
 for frame in 10:
  g._physics_process(dt)
  assert(visitor.root.position.z>before,"Visitor stopped on departure")
  before=visitor.root.position.z
  assert(absf(visitor.head.rotation.x)<.001 and absf(visitor.hips.rotation.x)<.001)
  assert(visitor.face_anim.shell.visible,"Visitor left with eyes closed")
 g._unhandled_input(key)
 assert(f.scene_time<0. and g.hero.root.visible and not g.frozen)
 f.pose(f.clock)
 assert(is_equal_approx(visitor.root.position.z,before),"Departure rewound on skip")
 print("PASS arrival, service, camera, departure and skip ",i)

func verify():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 var f=g.feast
 var sanctuary=f.church.get_node("Sanctuary").mesh
 assert(sanctuary.get_surface_count()==1)
 for i in [3,6]:assert(f.sites[i].get_node("Sanctuary").mesh==sanctuary)
 print("PASS all three churches share one sanctuary surface")
 var key=InputEventKey.new()
 key.pressed=true
 key.keycode=KEY_ESCAPE
 var dt=1./60.
 # Reproduce a customized adult player in trousers through entry, close-up and exit.
 var look=Looks.preset(0)
 look.bottom=4
 look.cloth=Color("36536c")
 g.apply_appearance(look)
 var trousers=g.hero.profile.duplicate(true)
 assert(trousers.bottom==4 and not g.hero.has_wrap)
 # Start mid-walk, including one round on an accelerated village clock.
 for i in [0,1,2]:
  var site=f.sites[i]
  g.mins=[302.+12.25*896./149./24.,302.+14.25*(28./3.)/40.,285.8][i]
  var rate=0 if i==0 else 2
  g.atmosphere.rate=rate
  var before=g.mins
  start(g,site,8.)
  check_outfit(g,trousers)
  var priest=f.prayers.leaders[i]
  var origin=priest.root.position
  for frame in 30:
   var previous=priest.root.position
   g._physics_process(dt)
   var distance=previous.distance_to(priest.root.position)
   assert(distance>.008 and distance<.03,"Clergy should walk steadily through a prayer")
   if i==0:
    var offset=(priest.root.position-Vector3(-.86,.05,-2.52)).abs()
    var gap=Vector2(maxf(0.,offset.x-.24),maxf(0.,offset.z-.159))
    assert(gap.length()>.28,"Priest crossed through the lectern")
   if i==2:assert(priest.root.position.y>=.323,"Maulavi sank into the floor")
  assert(origin.distance_to(priest.root.position)>(.29 if i==2 else .38))
  assert(absf(g.mins-before-.5*g.atmosphere.STEP)<.00001)
  check_outfit(g,trousers)
  var last=priest.root.position
  g._unhandled_input(key)
  assert(f.scene_time<0. and g.hero.root.visible and not g.frozen)
  assert(g.hero.profile==trousers and not g.hero.wrap.visible)
  f.pose(f.clock)
  assert(priest.root.position.is_equal_approx(last),"Route rewound on skip")
  assert(g.atmosphere.rate==rate)
  var paused_at=g.mins
  g.frozen=true
  g._physics_process(dt)
  assert(g.mins==paused_at and priest.root.position.is_equal_approx(last))
  g.frozen=false
  print("PASS continuous clergy walk and Escape ",i)
 g.atmosphere.rate=0
 # Find an arriving visitor between the entrance and the prayer row.
 g.mins=305.
 start(g,f.church,8.)
 var visitor=f.prayers.people[0]
 for seed0 in 2000:
  f.prayers.seed0=seed0
  f.pose(f.clock)
  if visitor.root.visible and visitor.root.position.z>3. and visitor.root.position.z<5.:break
 var p=visitor.root.position
 assert(visitor.root.visible and p.z>3. and p.z<5.)
 for frame in 30:g._physics_process(dt)
 assert(visitor.root.position.z<p.z-.4,"Visitor stepped in place")
 for frame in 631:
  g._physics_process(dt)
  if f.scene_time>=0.:
   check_outfit(g,trousers)
   check_church_shot(g)
 assert(f.scene_time<0. and g.hero.root.visible)
 print("PASS continuous visitor walk and automatic end")
 # Day-one schedules with a visitor just past the shoe rack at each service.
 g.day=1
 var arrivals={1:708,2:586,4:15,5:41,7:285,8:89}
 for i in arrivals:check_court(g,i,arrivals[i],key)
 # Try a different shirt, a full mundu, a tucked lungi and a sari as well.
 g.mins=330.
 for preset in [7,0,3,2]:
  g.apply_appearance(Looks.preset(preset))
  var before=g.hero.profile.duplicate(true)
  start(g,f.temple,8.)
  check_outfit(g,before)
  g._physics_process(6.)
  check_outfit(g,before)
  g._unhandled_input(key)
  assert(g.hero.profile==before and g.hero.root.visible and g.hero.wrap.visible==g.hero.has_wrap)
 if not outfit_error.is_empty():return
 print("PASS trousers, traditional wraps and accessories throughout prayer")
 g.apply_appearance(trousers)
 for i in [0,1,2]:
  var site=f.sites[i]
  g.mins=[1199.,689.,1274.][i]
  start(g,site,8. if i==1 else 0.)
  g._physics_process(11.)
  await physics_frame
  var gate=site.get_node("Walls/Gate")
  assert(f.scene_time<0. and site.get_meta("opened")==0)
  if i==1:assert(not gate.disabled and not site.get_node("Krishna").visible)
  else:assert(gate.disabled,"Player trapped at closing")
  g.interact()
  assert(f.scene_time<0.)
  f.visit(site,8.)
  await physics_frame
  assert(not gate.disabled)
  print("PASS closing time and exit ",i)
 quit()
