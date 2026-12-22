extends SceneTree
const Geometry=preload("res://separation.gd")
var failures=0
func _initialize():run.call_deferred()
func check(ok,msg):
 if ok:return
 if failures<10:printerr("FAIL ",msg)
 failures+=1

func place(g,c,p,speed):
 var b=g.traffic_brain
 b.reset(c)
 c.erase("duty")
 c.d=c.path.get_closest_offset(p)
 c.body.transform=b.pose(c,c.d)
 c.collider.global_transform=c.body.global_transform
 c.vel=speed
 c.body.show()

# Two local riders arrive at the Kadavu South turnaround while a Matador
# and a queue of through traffic approach a pedestrian from the other side.
func exercise(g,hz):
 var b=g.traffic_brain
 var van=g.traffic[0]
 var moto=b.commuters[0]
 var cycle=b.commuters[1]
 var dt=1./hz
 b.queues.clear()
 g.road_life.rng.seed=291
 for i in g.traffic.size():
  var c=g.traffic[i]
  c.path=van.path
  c.target=8.7
  place(g,c,Vector3(-1.68,.49,67.+9.*i),6.)
 place(g,moto,Vector3(1.7,.49,39.),5.)
 place(g,cycle,Vector3(1.7,.49,32.),3.)
 var group=g.traffic+b.commuters
 var waited=false
 var yielded=false
 var cleared={}
 for frame in 36*hz:
  var t=frame*dt
  var p=Vector3(-1.68-3.7*smoothstep(4.5,6.,t),0.,45.)
  g.actor.position=p
  g.traffic_tick(dt,p,false,true)
  if t<4.5 and van.reason=="player" and van.vel<.1:waited=true
  if t<4.5 and moto.vel<.1 and moto.body.position.z>44.:yielded=true
  for c in group:
   var me=b.by_body[c.body]
   for other in b.neighbours(me,8.):
    check(not Geometry.overlaps(me.p,me.x,me.h,other.p,other.x,other.h),c.model+" overlaps "+other.role)
   check(c.body.global_transform==c.collider.global_transform,"collider detached")
   if c.body.position.z<40. and c.body.basis.z.z<0. and not cleared.has(c.body):cleared[c.body]=t
  if cleared.size()==group.size():break
 check(waited and yielded,"yield to walker and opposing traffic")
 check(cleared.get(van.body,INF)<12.,"van resumes once lane is clear")
 for c in group:
  print(hz," Hz ",c.model," clear ",cleared.get(c.body,-1)," ",c.reason)
  check(cleared.has(c.body),"stuck "+c.model)

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 g.mins=754.
 var b=g.traffic_brain
 # Isolate this manoeuvre from unrelated jobs and timetable changes.
 b.jobs.initialized=true
 g.bus.hide()
 var van=g.traffic.filter(func(c):return c.driver=="Thomas")[0]
 var saloon=g.traffic.filter(func(c):return c.driver=="Antony")[0]
 g.traffic=[van,g.traffic[4],g.traffic[0],g.traffic[3],saloon]
 b.commuters=[b.commuters[2],b.commuters[3]]
 for hz in [30,60]:exercise(g,hz)
 print("Traffic queue failures ",failures)
 quit(int(failures>0))
