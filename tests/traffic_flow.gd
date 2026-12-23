extends SceneTree
# Run with --script res://tests/traffic_flow.gd and an isolated HOME.
# Load the playable village first. The --test startup skips local riders.
# The accelerated 15 Hz run reproduces the taxi/coach standstill. Append
# -- --web-rate to repeat the same route at the web build's 30 Hz.
const Geometry=preload("res://separation.gd")
const SECONDS=240
const MAX_WAIT=40

func _initialize():run.call_deferred()

func describe(c):
 return "%s at %s, %s, gap %.2f m, yielding %s, rollback %.2f m" % [
  c.get("driver",c.model),c.body.position,c.reason,c.headway,c.give_way!=null,c.rollback]

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.test=true
 g.mins=615.
 g.road_life.rng.seed=291
 g.actor.position=Vector3(-9.,.49,-61.)
 var b=g.traffic_brain
 b.reuse_in_test=true
 var hz=30 if "--web-rate" in OS.get_cmdline_user_args() else 15
 var dt=1./hz
 b.roster(g,g.actor.position,dt)
 var fleet=g.traffic+b.commuters+[b.coach]
 var progress={}
 var worst=0
 var calls=0
 var jobs=0
 if b.commuters.size()!=6 or g.traffic.size()<57:
  printerr("FAIL missing local or regional traffic")
  quit(1)
  return
 for c in fleet:progress[c.body]={"d":c.d,"path":c.path,"tick":0}
 for tick in SECONDS*hz:
  var previous=g.stop_idx
  g.move_bus(dt,true)
  g.traffic_tick(dt,g.actor.position,false,false)
  if g.stop_idx!=previous:calls+=1
  for c in fleet:
   var me=b.by_body.get(c.body)
   if not me:
    printerr("FAIL driver missing from traffic index ",describe(c))
    quit(1)
    return
   for other in b.neighbours(me,10.):
    if other.person or other.controlled or me.body.get_instance_id()>=other.body.get_instance_id():continue
    if Geometry.overlaps(me.p,me.x,me.h,other.p,other.x,other.h):
     printerr("FAIL overlap at ",tick*dt," s ",describe(c)," with ",other.role," at ",other.p)
     quit(1)
     return
   # Measure forward progress, so inching back and forth never resets a
   # queue. Scheduled passenger stops and loading in a bay are legitimate.
   var held=(c.has("duty") and c.duty.state=="handling") or (c.get("coach",false) and g.bus_wait>0.)
   var mark=progress[c.body]
   var half=c.path.get_baked_length()*.5
   if held or mark.path!=c.path or wrapf(c.d-mark.d,-half,half)>=1.:
    mark.d=c.d
    mark.path=c.path
    mark.tick=tick
    continue
   var elapsed=tick-mark.tick
   worst=maxi(worst,elapsed)
   if elapsed>=MAX_WAIT*hz:
    printerr("FAIL stalled at ",tick*dt," s ",describe(c))
    for driver in fleet:
     if c.sees==driver.body:printerr("Waiting for ",describe(driver))
    quit(1)
    return
 for c in g.traffic:jobs+=c.get("duty",{}).get("done",0)
 print("Traffic flow ",SECONDS," s at ",hz," Hz, ",fleet.size()," drivers, ",calls," bus calls, ",jobs," jobs, crossings ",g.passed,", longest time without a metre of progress ",snappedf(worst*dt,.01)," s")
 if calls<2 or jobs==0 or g.passed.min()==0:
  printerr("FAIL mixed traffic did not serve every direction")
  quit(1)
  return
 quit()
