extends RefCounted
static func run(g):
 var brain=g.traffic_brain
 var m=g.mins
 var anchor=g.actor.position
 var traffic=g.traffic
 var sheltered=traffic[1]
 var hailed=g.hailed
 g.hailed=sheltered
 g.mins=181.
 brain.roster(g,Vector3(900.,0.,900.),1.)
 var driving=0
 var valid=true
 for c in traffic:
  if c.body.visible:driving+=1
  elif c.collider.collision_layer!=0:valid=false
 g.check(driving>0 and driving<=10 and sheltered.body.visible and valid,"3 AM leaves late services and a reserved hail active with no sleeping colliders")
 g.hailed=hailed
 g.mins=640.
 brain.roster(g,anchor,1.)
 g.check(traffic.all(func(c):return c.body.visible and c.collider.collision_layer==4),"morning drivers rejoin their roads clear of the player")
 g.mins=m
