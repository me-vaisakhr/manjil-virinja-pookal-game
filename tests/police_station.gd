extends SceneTree
# Run headless with -- --test using a disposable HOME. Exercise the village,
# actual patrol rig, physical walls, swept traffic and officer boarding clip.
var failures=0
func _initialize():call_deferred("run")
func check(ok,label):
 if ok:return
 failures+=1
 printerr("FAIL ",label)

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 var unit=g.incidents.station
 var brain=g.traffic_brain
 var eye=unit.entry+Vector3.UP
 var ray=PhysicsRayQueryParameters3D.create(eye+Vector3.FORWARD*3.7,unit.desk+Vector3.UP,1)
 check(g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(),"station entrance")
 check(unit.art!=g.jeep_art and unit.collider.collision_layer==4,"dedicated vehicle")
 check(unit.phase=="station" and unit.officer.position.distance_to(unit.desk)<.2,"duty desk")
 var route=preload("res://atlas_route.gd").new()
 for destination in [unit.entry,g.market_beat.haul.VISIT]:
  route.plot(g,Vector2(0.,-11.),Vector2(destination.x,destination.z))
  check(route.metres>25.,"station / cart directions")
 var dt=1./30.
 var reached={}
 var prior=unit.jeep.position
 g.actor.position=Vector3(-44.,0.,-10.)
 unit.dispatch(g,g.actor.position)
 for frame in 3400:
  g.presence._collect(g)
  brain.observe(g,g.actor.position,false)
  if not brain.by_body.has(unit.jeep):
   check(false,"missing police Jeep in road scan")
   break
  unit.tick(g,dt)
  if unit.jeep.position.distance_to(prior)>.48:
   check(false,"patrol jumped")
   break
  prior=unit.jeep.position
  reached[unit.phase]=true
  if unit.at_scene:
   check(unit.speed==0. and unit.officer.position.distance_to(g.actor.position)<3.,"stopped to take a statement")
   check(g.road_distance(prior.x,prior.z)>4.,"pulled off main lane")
   unit.recall(g)
  if unit.phase=="station":break
 for name0 in ["respond","boarding","driving","exiting","approach","scene","collect","reboard","returning","home_exit","office","station"]:
  check(reached.has(name0),"missing "+name0)
 check(unit.jeep.position.distance_to(unit.BAY)<.06,"parked at station")
 check(unit.officer.position.distance_to(unit.desk)<.10,"returned to duty desk")
 print("Police station and patrol: ",failures," failures.")
 quit(1 if failures else 0)
