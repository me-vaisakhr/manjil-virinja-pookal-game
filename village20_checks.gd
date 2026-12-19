extends RefCounted
static func run(g):
 var day_time=g.mins
 var rain=g.raining
 var oldpos=g.actor.position
 var yaw=g.yaw
 var pitch=g.pitch
 g.mins=480.
 g.raining=false
 g.check(g.distance_lod.count==g.traffic.size() and g.distance_lod.count>=9,"each ambient vehicle has a reduced distant silhouette")
 g.check(g.paddy.rows.size()==59 and g.floodbeds.size()==15,"cultivation strips and irrigated beds")
 g.check(g.groves.orchards.size()>=5 and g.groves.orchards[0].center.x>10.,"mango sites and east orchard clear of starting jeep")
 g.check(g.fauna.herd.size()==6 and g.fauna.herd[4].stage=="kitten" and g.fauna.herd[5].stage=="puppy","home animals, puppy and kitten present")
 g.leave_vehicle(Vector3(8.,.036,-1.82))
 g.update_prompt()
 g.check(g.active=="Aal","approach open south seat at the aal thara")
 g.interact()
 var worker=g.staff_jobs.workers[4]
 var prior=worker.duplicate()
 var reader=g.cast[4]
 var original=reader.root.transform
 var attention=reader.get("attention",0.)
 reader.attention=0.
 reader.root.position=g.villagers_home[3]+Vector3.BACK*g.staff_jobs.TASKS[4][0][2]
 reader.root.rotation.y=g.staff_jobs.TASKS[4][0][3]
 worker.step=0
 worker.elapsed=2.
 for i in 56:
  g.staff_jobs.move_worker(g,4,.016,false)
  g.staff_jobs.tick(g,.016)
  g.pose(g.hero,.016,0.,2)
  g.commons.tick(g,.016)
 g.check(g.mode=="sit" and g.commons.seated and absf(g.actor.position.y-.58)<.01,"sit at platform height")
 for person in [reader,g.hero]:
  var gap=INF
  for leg in person.knees+person.feet:
   var sep=leg.global_position-g.commons.HUB
   gap=minf(gap,Vector2(sep.x,sep.z).length()-2.35)
  g.check(gap>.085 and person.lap_mix>.99,"Both shins clear the stone rim by %.3f m, %s" % [gap,"Gopi" if person.root==reader.root else "player"])
 worker.merge(prior,true)
 reader.root.transform=original
 reader.attention=attention
 g.commons.reader=0.
 g.check(g.commons.talk(g) and g.dialogue.contains("Gopi"),"conversation with Gopi at the banyan")
 if g.dialogue!="":g.choose(0)
 g.interact()
 for i in 55:
  g.pose(g.hero,.016,0.,2)
  g.commons.tick(g,.016)
 g.check(g.mode=="foot" and not g.commons.seated and g.actor.position.distance_to(Vector3(8.,.036,-1.82))<.01,"return to original walking point")
 var i0=g.egret_flock[1]
 var p=i0.body.position
 g.wildlife.tick(g,.1,p,0.)
 g.check(i0.flight>0. and i0.wings[0].visible and i0.body.position.y>p.y,"pond heron opens white wings and climbs")
 for i in 80:g.wildlife.tick(g,.1,Vector3(0.,0.,0.),i*.1)
 g.check(i0.flight==0. and i0.nest.distance_to(p)>8. and not i0.wings[0].visible,"pond heron lands in another bed and folds its wings")
 var h=g.wildlife.hunters[1]
 h.clock=3.
 h.phase="rest"
 h.body.position=h.home
 g.wildlife.tick(g,.015,h.home,8.5)
 g.check(h.phase=="dart" and h.to!=h.home,"approaching a perched dragonfly prompts escape")
 g.mins=1220.
 g.wildlife.tick(g,.1,Vector3(8.,0.,10.),10.)
 g.check(not g.wildlife.kites[0].body.visible and g.wildlife.lights.any(func(a):return a[0].visible),"fireflies take over from the daytime fliers")
 g.mins=day_time
 g.raining=rain
 g.leave_vehicle(oldpos)
 g.yaw=yaw
 g.pitch=pitch
 g.update_prompt()
