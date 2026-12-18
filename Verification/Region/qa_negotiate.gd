extends "qa_npc.gd"

func funnel(i,sign0):
 var c=g.traffic[i]
 var path=Curve3D.new()
 var start=Vector3(4000.,1.,4000.)
 for k in range(-320,321):
  var x=k*.25
  var z=sign0*2.23*smoothstep(4.,11.,absf(x))
  path.add_point(start+Vector3(sign0*x,0.,z))
 c.path=path
 c.d=path.get_closest_offset(start+Vector3(-sign0*4.,0.,0.))
 c.vel=0.
 c.loop=false
 c.hold=0.
 c.body.transform=g.traffic_brain.pose(c,c.d)
 old_pos[ids[i+1][0]]=c.body.position
 g.traffic_brain.reset(c)
 return c

func go():
 dt=1./60.
 setup()
 var taxi=funnel(10,1.)
 var lorry=funnel(2,-1.)
 observe()
 for n in 60*21:
  if n%60==0:print("Opposed %.1fs "%clock,taxi.body.position," ",dumper(taxi)," | ",lorry.body.position," ",dumper(lorry))
  clock+=dt
  g.game_time=clock
  g.move_bus(dt,true)
  g.traffic_tick(dt,g.actor.position,false,false)
  g.walk_people(dt)
  observe()
 print("Decisions ",g.traffic_brain.decisions)
 check(g.traffic_brain.decisions.reversals==1,"one driver reversed to permit the other to pass")
 check(taxi.body.position.x>4005. and lorry.body.position.x<3995.,"both cleared the single lane bottleneck")
 check(collision_log.is_empty(),"no overlap of bodies")
 check(jumps==0,"no vehicle jumps")
 print("Opposed minimum clearance ",closest)
 g.free()
 quit(1 if failures else 0)
