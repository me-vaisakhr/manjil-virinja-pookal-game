extends "res://groves_checks.gd"
const Landing=preload("res://mango_landing.gd")
func run():
 root.add_child(g)
 g.setup()
 orchard.setup(g)
 await physics_frame
 await physics_frame
 var rng=RandomNumberGenerator.new()
 var worst_time=0.
 var worst_drift=0.
 var worst_travel=0.
 var hits={}
 var total=0
 var mismatch=0
 var min_tree=100.
 var max_elevation=0.
 for tree in orchard.orchards:
  for f in tree.crop:
   for impulse in [Vector3(-1.16,0,0),Vector3(1.16,0,0),Vector3(0,0,-1.16),Vector3(0,0,1.16),Vector3(.5,-.5,.4),Vector3.ZERO]:
    var snapshot
    var last_hits
    var seed0=total
    for hz in [30,47,60,120]:
     rng.seed=seed0
     var dt=1./hz
     f.obj.position=f.at
     f.obj.rotation.z=0.
     Landing.drop(f,impulse,rng)
     for step in range(5*hz):
      var done=Landing.update(g,f,dt)
      var p=f.obj.position
      if done:break
     if f.state!="ground" or f.v.length()>.00001: failures+=1
     if hz==30:
      snapshot=f.obj.position
      last_hits=f.hits
     else:
      worst_drift=maxf(worst_drift,f.obj.position.distance_to(snapshot))
      if f.hits!=last_hits:mismatch+=1
     hits[f.hits]=hits.get(f.hits,0)+1
     worst_time=maxf(worst_time,f.age)
     worst_travel=maxf(worst_travel,Vector2(f.obj.position.x-f.at.x,f.obj.position.z-f.at.z).length())
     min_tree=minf(min_tree,Vector2(f.obj.position.x-tree.center.x,f.obj.position.z-tree.center.z).length())
     max_elevation=maxf(max_elevation,absf(f.obj.position.y-.106-g.surface_height(f.obj.position.x,f.obj.position.z)))
     total+=1
 print("runs ",total," fail ",failures," bounces ",hits," max travel ",worst_travel," max time ",worst_time," max drift ",worst_drift," bounce mismatches ",mismatch, " nearest tree ",min_tree," max elevation ",max_elevation)
 g.free()
 quit(1 if failures or mismatch or worst_drift>.005 else 0)
