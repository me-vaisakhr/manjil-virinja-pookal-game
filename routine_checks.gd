extends RefCounted

static func run(g):
 var saved=[g.mins,g.actor.position,g.pos,g.mode,g.hailed,g.passengers.selected,g.board,g.in_house,g.flags,g.active]
 g.mins=181.
 g.mode="foot"
 g.in_house=false
 g.hailed=null
 g.passengers.selected=-1
 g.board={}
 g.flags={"bundle":true}
 g.pos=g.markers.Market
 g.actor.position=g.pos
 g.routines.tick(g)
 g.shops.tick(g)
 var off=true
 for i in range(1,7):
  if g.cast[i].root.visible:off=false
 for w in g.routines.regulars:
  if w.m.root.visible or w in g.walker:off=false
 g.check(off,"3:01 AM closes the counters, fields and local walkers including both children")
 var clear=true
 for r in g.passengers.riders+g.passengers.calls:
  if r!=g.passengers.chosen and r!=g.passengers.porter and (r.m.root.visible or (r.kind!="bus" and g.passengers.available(r))):clear=false
 g.check(clear,"the jeep, canoe and bus have no sleeping NPCs waiting at 3 AM")
 g.update_goal()
 var goal=g.goal_pos==g.markers.Home
 var stop=true
 for key in g.routines.COUNTERS:
  g.active=key
  stop=stop and g.routines.block(g) and g.active=="Closed" and "opens" in g.prompt
 g.check(goal and stop,"overnight errands point home and transactions wait for opening")
 g.mins=395.
 g.routines.tick(g)
 g.shops.tick(g)
 g.check(g.cast[1].root.visible and not g.cast[5].root.visible and not g.cast[6].root.visible,"Rajan opens before Meena and the post office")
 g.mins=940.
 g.routines.tick(g)
 g.shops.tick(g)
 var ready=true
 for w in g.routines.regulars:ready=ready and g.walker.count(w)==1 and w.m.root.visible
 g.check(ready and g.cast[5].root.visible and g.cast[6].root.visible,"daytime paths and shop staff return once after dawn")
 g.mins=saved[0]
 g.actor.position=saved[1]
 g.pos=saved[2]
 g.mode=saved[3]
 g.hailed=saved[4]
 g.passengers.selected=saved[5]
 g.board=saved[6]
 g.in_house=saved[7]
 g.flags=saved[8]
 g.active=saved[9]
 g.routines.tick(g)
 g.shops.tick(g)
