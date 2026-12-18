extends SceneTree
class Trial extends "res://game.gd":
 func load_game(_path=SAVE):pass
 func save_game(_path=SAVE):pass
func _init():call_deferred("go")
func go():
 var g=Trial.new()
 root.add_child(g)
 g.set_physics_process(false)
 g.jeep.freeze=true
 g.muted=true
 var args=OS.get_cmdline_user_args()
 var at=Vector3(3.10686,0.,-25.709)
 if args.has("verge"):at=Vector3(-3.,0.,-17.)
 if args.has("far"):at=Vector3(-14.,0.,10.)
 g.actor.position=at
 g.pos=at
 print("Player ", at," road ",g.road(at.z)," path ",g.path_z(at.x))
 var dt=1./16.
 var old={}
 for i in 3360:
  g.game_time=i*dt
  if args.has("night"):g.mins=181. if i<1600 else 590.
  g.raining=false
  g.move_bus(dt,true)
  g.traffic_tick(dt,g.actor.position,false,false)
  g.walk_people(dt)
  g.street_life(dt)
  if i%320==0:
   print("T ",i*dt," served ",g.passed," active ",g.traffic.filter(func(c):return c.body.visible).size())
   for c in [g.traffic_brain.coach]+g.traffic:
    if not c.body.visible:continue
    if c.body.position.length()>65.:continue
    print(" ",c.model,"%s %.1f %.1f wait %.1f gap %.1f vel %.1f "%[c.get("driver","bus"), c.body.position.x,c.body.position.z,c.get("pause",0.),c.get("headway",-1.),c.vel],c.get("reason","")," ",c.get("readout",""))
   old=g.passed.duplicate()
 print("DONE ",g.passed)
 quit()
