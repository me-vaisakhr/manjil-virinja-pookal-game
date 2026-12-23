extends SceneTree
# North of Kadavu school, a cyclist is partway through a U-turn between
# a through lorry and a second lorry merging out of a delivery bay.
const Geometry=preload("res://separation.gd")
var failures=0
var worst=0.

func _initialize():run.call_deferred()
func check(ok,msg):
 if ok:return
 if failures<8:printerr("FAIL ",msg)
 failures+=1

func place(b,c,d,bay=null):
 b.reset(c)
 c.erase("duty")
 if bay:c.bay=bay
 c.d=d
 c.vel=0.
 c.body.transform=b.pose(c,d)
 c.collider.global_transform=c.body.global_transform
 c.body.show()

func on_lane(b,c,z,bay=null):
 var x=1.66 if c.path.get_meta("kadavu",false) and c.lane==2 else -1.66
 place(b,c,c.path.get_closest_offset(Vector3(x,.49,z)),bay)

func exercise(g,z,y,angle,hz,full):
 var b=g.traffic_brain
 var truck=g.traffic[0]
 var goods=g.traffic[1]
 var moto=b.commuters[0]
 var cycle=b.commuters[1]
 var group=g.traffic+b.commuters
 b.queues.clear()
 b.scan_slot=0
 # Recreate the former merge even after the delivery stops are relocated.
 var old_bay={"span":19.5,"offset":3.45,"d":goods.path.get_closest_offset(Vector3(1.66,.49,-59.))}
 on_lane(b,truck,z)
 on_lane(b,goods,y,old_bay)
 for i in range(2,7):on_lane(b,group[i],-41.+(i-2)*6.)
 for i in range(7,9):on_lane(b,group[i],-63.-(i-7)*5.)
 place(b,moto,moto.path.get_closest_offset(Vector3(-2.7,.49,-46.5)))
 place(b,cycle,cycle.turns[0].d+angle)
 b.observe(g,g.actor.position,false)
 for c in [cycle,truck,goods]:
  var me=b.by_body[c.body]
  if b.conflict(me,c.body.transform,b.neighbours(me,10.),.023):return false
 var through={}
 var dt=1./hz
 var participants=group if full else [cycle,truck,goods]
 var previous={}
 for c in participants:previous[c.body]=c.body.position
 for frame in (45 if full else 20)*hz:
  g.traffic_tick(dt,g.actor.position,false,false)
  for c in participants:
   var me=b.by_body[c.body]
   check(c.body.global_transform==c.collider.global_transform,"detached collider")
   check(c.body.position.distance_to(previous[c.body])<dt*16.+.03,"jump in "+c.model)
   previous[c.body]=c.body.position
   for other in b.neighbours(me,9.):
    check(not Geometry.overlaps(me.p,me.x,me.h,other.p,other.x,other.h),c.model+" hit "+other.role)
   var north=c.lane==3 and not c.has("turns")
   if (north and c.body.position.z< -55.) or (not north and c.body.position.z> -43. and c.body.basis.z.z>0.):
    through[c.body]=true
  if through.size()==participants.size():
   if full:print(hz," Hz cleared all ",through.size()," in ",snappedf(frame*dt,.01)," s")
   else:worst=maxf(worst,frame*dt)
   return true
 for c in participants:
  if not through.has(c.body):check(false,"stuck %s (%s) at %s, start %.2f %.2f %.2f"%[c.model,c.reason,c.body.position,z,y,angle])
 return true

func check_verge(g,cycle,turn):
 var b=g.traffic_brain
 g.traffic=[]
 b.commuters=[cycle]
 place(b,cycle,turn.d-5.)
 var scooter=g.riding.machines.filter(func(m):return m.kind=="scooter")[0]
 scooter.art.show()
 scooter.art.position=Vector3(turn.centre.x+4.9,.49,turn.centre.y-1.5)
 scooter.state="park"
 scooter.speed=0.
 b.observe(g,g.actor.position,false)
 var me=b.by_body[cycle.body]
 check(b.neighbours(me,14.).has(b.by_body[scooter.art]),"parked scooter missing from collision checks")
 check(is_inf(b.yield_distance(g,cycle,me,turn.forward,INF)),"scooter on verge held turn")
 scooter.art.position.x=turn.centre.x+1.7
 scooter.state="ride"
 scooter.speed=3.
 b.observe(g,scooter.art.position,false)
 check(not b.neighbours(me,14.).has(b.player_hull),"mounted player counted twice")
 check(b.by_body[scooter.art].speed==3.,"scooter motion missing")
 check(is_finite(b.yield_distance(g,cycle,me,turn.forward,INF)),"cyclist ignored occupied exit")

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.test=true
 g.mins=615.
 g.bus.hide()
 g.actor.position=Vector3(-4.,.49,-57.)
 var b=g.traffic_brain
 b.roster(g,g.actor.position,1./30.)
 var truck=g.traffic[2]
 var goods=g.traffic[6]
 var george=g.traffic.filter(func(c):return c.driver=="George")[0]
 b.commuters=[b.commuters[2],b.commuters[3]]
 var turn=b.commuters[1].turns[0]
 for c in [truck,goods]:
  var local=c.duty.stops.filter(func(s):return s.title=="Kadavu")
  check(not local.is_empty(),"missing Kadavu delivery")
  for bay in local:check(Geometry.flat(bay.pos).distance_to(turn.centre)>bay.span+6.7,"delivery merge in turning circle")
 g.traffic=[truck,goods,george,g.traffic[1],g.traffic[5],g.traffic[4],g.traffic[3],g.traffic[7],g.traffic[0]]
 for i in range(2,9):
  var lead=george if i<7 else truck
  g.traffic[i].path=lead.path
  g.traffic[i].lane=lead.lane
 for hz in [30,60]:
  check(exercise(g,-55.65,-54.6,4.25,hz,true),"invalid starting positions")
 if "--sweep" in OS.get_cmdline_user_args():
  var count=0
  var passed=0
  for z in [-56.1,-55.8,-55.65]:
   for y in [-54.6,-53.2,-51.5,-50.,-49.]:
    for angle in [3.75,4.25,4.65,5.05]:
     var before=failures
     if exercise(g,z,y,angle,30,false):
      count+=1
      if failures==before:passed+=1
  print(passed,"/",count," valid layouts cleared, slowest pair of lorries and cyclist ",snappedf(worst,.01)," s")
  check(count==55,"unexpected number of valid layouts")
 check_verge(g,b.commuters[1],turn)
 print("School turnaround failures ",failures)
 quit(int(failures>0))
