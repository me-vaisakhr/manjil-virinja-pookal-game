extends SceneTree
const Geo=preload("res://separation.gd")
var failed=false
func _initialize():run.call_deferred()

func check(ok,reason):
 if not ok:
  failed=true
  printerr("FAIL ",reason)

func survey(g,truck):
 var c=truck.car
 var brain=g.traffic_brain
 var ext=Geo.ENVELOPE[c.model]
 var h=Vector2(ext.x,(ext.y+ext.z)*.5)
 var offset=(ext.z-ext.y)*.5
 var probe=preload("res://wheel_contact.gd").new()
 probe.g=g
 probe._map()
 for leg in c.duty.stops:
  var path=leg.path
  var lane=0.
  var depth=-INF
  var nearest=null
  var last=Vector2.ZERO
  var curvature=0.
  var water=INF
  var highest_fall=0.
  for i in range(ceili(leg.d*10.)):
   var t=brain.pose({"path":path,"plan":{},"loop":false},i*.1)
   t=truck.ground(g,t)
   var x=brain.axis(t)
   var z=Vector2(-x.y,x.x)
   var p=Geo.flat(t.origin)+z*offset
   if i:curvature=maxf(curvature,absf(x.angle_to(last))/.1)
   highest_fall=maxf(highest_fall,absf(t.basis.x.y))
   last=x
   if g.road_distance(p.x,p.y)<2.:lane+=.1
   for a in [-h.x,h.x]:
    for b in [-h.y,h.y]:
     var q=p+a*x+b*z
     water=minf(water,g.bank_at(q.y,true)-q.x)
   var cell=Vector2i(floori(p.x/8.),floori(p.y/8.))
   for box in probe.districts.get(cell,[]):
    if box[3] and box[3].disabled:continue
    var penetration=Geo.depth(p,x,h,box[0],Vector2.RIGHT,box[1])
    if penetration<=depth:continue
    depth=penetration
    nearest=[p,box[0],box[2]]
  print("LEG ",leg.id," length ",leg.d," road ",lane," water ",water," clearance ",-depth," closest ",nearest," max curvature ",curvature," max crossfall ",highest_fall)
  # Measure the on-road share of the distance between yards. On the
  # return the river-side turn and longer merge take more of that span.
  var span=absf(truck.SITE.y-truck.RIVER.y)
  var minimum=span*(.75 if leg.id=="site" else .46)
  check(depth<-.03 and water>.5 and lane>minimum,"swept hull on "+leg.id)

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 var truck=g.sand.truck
 var c=truck.car
 var brain=g.traffic_brain
 truck.restore(g,{})
 survey(g,truck)
 check(c in g.traffic and c.body.visible and c.collider.collision_layer==4,"physical traffic body")
 check(not brain.kerb.available(c) and not g.loan.begin(c.model,c,false),"reserved job")
 check(g.loan.choose(c.model)!=c and not g.near_door(c,c.body.to_global(Vector3(2.,0.,1.2))),"takeover guard")
 var away=Vector3(600.,0.,600.)
 # A restored player can be right next to a partially loaded bed. The
 # ordinary first-frame despawn rule must not move the lorry to mid-road.
 var here=c.body.transform
 g.test=false
 g.mins=120.
 truck.active=false
 truck.set_load(g,2)
 var partial=JSON.parse_string(JSON.stringify(truck.save_data()))
 truck.restore(g,partial)
 brain.started=false
 brain.roster(g,c.body.to_global(Vector3(1.55,0.,-1.7)),1.)
 check(not truck.active and not truck.depart() and c.body.visible and c.body.transform==here and c.course==2,"night load at planks")
 check(brain.kerb.offer(g,c,c.body.position).is_empty(),"no passenger booking")
 truck.active=true
 g.test=true
 var dt=.1
 g.mins=700.
 for trip in 12:
  var outbound=trip%2==0
  var target="site" if outbound else "river"
  check(truck.stop==("river" if outbound else "site"),"start position")
  var start=c.body.position
  check(g.road_distance(start.x,start.z)>5.,"parked off-road")
  for level in 6:
   truck.set_load(g,level if outbound else 5-level)
   for tick in 15:g.traffic_tick(dt,away,false,false)
   check(c.body.position==start and c.vel==0.,"held at stop")
   check(c.kg==820.*(level if outbound else 5-level),"weight")
   if c.course or not outbound:check(c.art.get_node("Body/Freight").visible==(c.course>0),"freight visibility")
  check(truck.depart() and not truck.depart(),"only one departure")
  if trip==0:
   var person=c.body.to_global(Vector3(0.,0.,4.5))
   for tick in 22:g.traffic_tick(dt,person,false,false)
   check(c.vel==0. and c.d<.4 and c.reason=="player","driver waits for worker to move")
  var saved=false
  var elapsed=0.
  var waits=0.
  while truck.stop=="road" and elapsed<70.:
   var prev=c.body.position
   if g.bus_wait>0.:g.bus_wait-=dt
   else:brain.move_coach(g,dt,true)
   g.traffic_tick(dt,away,false,trip%3==1)
   elapsed+=dt
   if c.vel<.1:waits+=dt
   check(c.body.position.distance_to(prev)<1.01 and c.collider.global_transform==c.body.global_transform,"continuous collider")
   var me=brain.by_body[c.body]
   for other in brain.neighbours(me,9.):
    check(not Geo.overlaps(me.p,me.x,me.h,other.p,other.x,other.h),"overlap "+other.role)
   if not saved and c.d>35.:
    var pos=c.body.position
    var data=JSON.parse_string(JSON.stringify(truck.save_data()))
    truck.active=false
    for tick in 5:g.traffic_tick(dt,away,false,false)
    check(c.body.position==pos and c.vel==0.,"suspend in place")
    truck.restore(g,{})
    truck.restore(g,data)
    saved=true
    check(truck.stop=="road" and c.body.position.distance_to(pos)<.01 and c.course==(5 if outbound else 0),"resume trip")
  print("PASSAGE ",trip," ",truck.stop," at ",c.body.position," elapsed ",elapsed," wait ",waits," reason ",c.reason," next ",c.duty.bay.id," d ",c.d)
  check(saved and truck.stop==target and c.vel==0. and c.body.position.distance_to(c.duty.bay.pos)<.001,"arrive at "+target)
  if failed:break
 print("FAILURES" if failed else "PASS")
 quit(1 if failed else 0)
