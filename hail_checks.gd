extends RefCounted
# Isolated fixture. Keep real roads, verge blockers and full vehicle envelopes.
static func run(g):
 var pool=g.traffic
 var b=g.traffic_brain
 var k=b.kerb
 var lane=pool[0].line[0]
 var at=lane.get_closest_offset(Vector3(-190.,0.,g.path_z(-190.)))
 var riders=[pool[0],pool[1],pool[2],pool[3],pool[4],pool[5],pool[6],pool[8]]
 var starts=[]
 var origin=g.pos
 g.hailed=null
 g.in_house=false
 g.board={}
 b.roster(g,g.actor.position,0.)
 var dmin=INF
 var dmax=0.
 var attempts=0
 var t0=Time.get_ticks_usec()
 for c in riders:
  starts.append([c.path,c.d,c.vel,c.body.transform,c.get("duty",{}).duplicate()])
  b.reset(c)
  g.traffic=[c]
  c.path=lane
  c.d=at
  c.body.transform=b.pose(c,at)
  c.vel=5.
  for lead in [12.,18.,23.,29.]:
   var source=c.body.to_global(Vector3(2.45,-.46,lead))
   g.leave_vehicle(source)
   b.observe(g,source,false)
   g.hail_driver()
   if g.hailed==c:
    var walk=k._walk(source,c.bay.door)
    dmin=minf(dmin,walk)
    dmax=maxf(dmax,walk)
    attempts+=1
    g.cancel_hail()
  g.check(not c.has("pickup") and not c.has("bay"),c.model+" upcoming hails cancel cleanly")
 print("HAIL open verge ",attempts," min ",dmin," max ",dmax," time ",Time.get_ticks_usec()-t0," us")
 g.check(attempts==32 and dmax<=k.PREFERRED,"all eight models meet within 12 m on an open verge")
 var incoming=pool[1]
 var passed=pool[0]
 g.traffic=[passed,incoming]
 var source=incoming.body.to_global(Vector3(2.45,-.46,17.))
 g.leave_vehicle(source)
 passed.d=at+19.
 passed.body.transform=b.pose(passed,passed.d)
 b.observe(g,source,false)
 g.hail_driver()
 g.check(g.hailed==incoming and not passed.has("bay"),"An approaching driver wins over a closer vehicle that just passed")
 g.cancel_hail()
 g.traffic=[incoming]
 b.observe(g,source,false)
 var held=b.jobs.bays.size()
 var far={"pos":lane.sample_baked(at+76.),"d":at+76.,"span":13.,"offset":3.4}
 incoming.bay=far
 incoming.duty.state="parking"
 g.hail_driver()
 g.check(not g.hailed and g.notice.contains("20 m") and incoming.bay==far and b.jobs.bays.size()==held,"A distant delivery stop never becomes a pickup")
 incoming.erase("bay")
 incoming.duty.state="travel"
 incoming.vel=15.
 g.hail_driver()
 g.check(not g.hailed and not incoming.has("bay") and b.jobs.bays.size()==held,"No distant pickup or forced stop if braking distance is too long")
 g.traffic=pool
 for i in riders.size():
  var c=riders[i]
  b.reset(c)
  c.path=starts[i][0]
  c.d=starts[i][1]
  c.vel=starts[i][2]
  c.body.transform=starts[i][3]
  c.duty=starts[i][4]
 g.leave_vehicle(origin)
 b.observe(g,origin,false)
