extends SceneTree

func _initialize():
 verify.call_deferred()

func start(g,site,z):
 g.feast.visit(site,z)
 g.update_prompt()
 assert(g.active=="Court")
 g.interact()
 assert(g.feast.scene_time==0.)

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
 # Start mid-walk, including one round on an accelerated village clock.
 for i in [0,1]:
  var site=f.sites[i]
  g.mins=302.+(12.25*896./149./24. if i==0 else 14.25*(28./3.)/40.)
  g.atmosphere.rate=i*2
  var before=g.mins
  start(g,site,8.)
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
  assert(origin.distance_to(priest.root.position)>.38)
  assert(absf(g.mins-before-.5*g.atmosphere.STEP)<.00001)
  var last=priest.root.position
  g._unhandled_input(key)
  assert(f.scene_time<0. and g.hero.root.visible and not g.frozen)
  f.pose(f.clock)
  assert(priest.root.position.is_equal_approx(last),"Route rewound on skip")
  assert(g.atmosphere.rate==i*2)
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
  if f.scene_time>=0.:check_church_shot(g)
 assert(f.scene_time<0. and g.hero.root.visible)
 print("PASS continuous visitor walk and automatic end")
 for i in [0,2]:
  var site=f.sites[i]
  g.mins=[1199.,0.,1274.][i]
  start(g,site,0.)
  g._physics_process(11.)
  await physics_frame
  var gate=site.get_node("Walls/Gate")
  assert(f.scene_time<0. and site.get_meta("opened")==0)
  assert(gate.disabled,"Player trapped at closing")
  g.interact()
  assert(f.scene_time<0.)
  f.visit(site,8.)
  await physics_frame
  assert(not gate.disabled)
  print("PASS closing time and exit ",i)
 quit()
