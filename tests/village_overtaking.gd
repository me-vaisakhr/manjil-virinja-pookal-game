extends SceneTree
# Observe normal service in a fresh afternoon village. No changes to traffic
# positions, speed targets, route ownership, delivery jobs or dispatch times.
const Hull=preload("res://separation.gd")
var failures=0
func _initialize():run.call_deferred()
func check(ok,reason):
 if ok:return
 if failures<8:printerr("FAIL ",reason)
 failures+=1

func run():
 root.disable_3d=true
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.set_process(false)
 await process_frame
 g.arrival.cancel(g)
 g.mins=940.
 g.road_life.rng.seed=291
 g.actor.position=g.START
 var b=g.traffic_brain
 b.reuse_in_test=true
 var hz=30 if "--web-rate" in OS.get_cmdline_user_args() else 15
 var dt=1./hz
 b.roster(g,g.actor.position,dt)
 var market=g.market_beat
 market.tick(g,dt)
 var fleet=g.traffic+b.commuters+[b.coach]
 var pending={}
 var count={}
 var total=0
 var nearest=INF
 for tick in 205*hz:
  g.move_bus(dt,true)
  g.traffic_tick(dt,g.actor.position,false,false)
  g.game_time+=dt
  market.tick(g,dt)
  for c in fleet:
   if not c.body.visible:continue
   var me=b.by_body.get(c.body)
   if not me:continue
   if c.plan.has("moving"):
    var lead=b.by_body.get(c.plan.moving)
    if not pending.has(c.body):
     if tick>=180*hz:continue
     check(lead and lead.speed>.01,"passing a moving road user")
     if not lead:continue
     pending[c.body]={"lead":lead,"start":tick,"pos":me.p,"gap":INF,"out":0.}
    var record=pending[c.body]
    record.out=maxf(record.out,-b.shift(c,c.d))
    record.gap=minf(record.gap,-Hull.depth(me.p,me.x,me.h,record.lead.p,record.lead.x,record.lead.h))
    for other in b.neighbours(me,10.):
     check(not Hull.overlaps(me.p,me.x,me.h,other.p,other.x,other.h),c.model+" overlaps "+other.role)
   elif pending.has(c.body):
    var record=pending[c.body]
    var lead=record.lead
    var margin=(me.p-lead.p).dot(Vector2(-me.x.y,me.x.x))-me.h.y-lead.h.y
    var error=Hull.flat(c.body.position-b.point(c,c.d)).length()
    print("%.2fs  %s passed %s at %s  offset %.2f  clearance %.2f  merged %.2f ahead"%[record.start*dt,c.model,lead.role,record.pos,record.out,record.gap,margin])
    check(record.out>1.25 and record.gap>.12 and margin>1. and error<.1,"clear return to original lane")
    nearest=minf(nearest,record.gap)
    pending.erase(c.body)
    if tick<180*hz:
     total+=1
     count[lead.role]=count.get(lead.role,0)+1
  if tick>=180*hz and pending.is_empty():break
 print("Village 180s at ",hz," Hz, ",fleet.size()," drivers. Completed ",total,"  ",count,"  closest clearance ",nearest)
 check(pending.is_empty(),"no unfinished passes after 25 seconds of extra time")
 check(total>=3 and count.has("bike") and count.has("scooter") and count.has("cart"),"village needs passes around cycles, scooters and the grain cart")
 quit(int(failures>0))
