extends SceneTree
const Landing=preload("res://mango_landing.gd")
var weather_amount=0.
var pos=Vector3.ZERO
var slope=0.
func sound(_hz,_duration,_fall,_volume):pass
func surface_height(x,z):return (x+z)*slope
func _initialize():
 var rng=RandomNumberGenerator.new()
 var f={"obj":Node3D.new()}
 var fail=0
 var bounces={}
 var worst_gap=100.
 var worst_drift=0.
 var worst_time=0.
 var worst_roll=0.
 var worst_travel=0.
 var checked=0
 var count=0
 for d in [0., .42,.8,1.]:
  weather_amount=d
  for slope_test in [-.18,0.,.18]:
   slope=slope_test
   for h in [.15,.55,2.6,3.2,5.]:
    for impulse in [Vector3.ZERO,Landing.impulse(Vector3(3.,.7,0.),Vector3(-1.,-.1,0.).normalized()),Landing.impulse(Vector3(9.,5.,0.),Vector3(-1.,-.4,0.).normalized())]:
     for i in 6:
      rng.seed=i
      var snapshot:Vector3
      var last_hits=0
      for hz in [30,60,120,47]:
       rng.seed=i
       var dt=1./hz
       f.obj.position=Vector3(0,h,0)
       f.obj.rotation=Vector3(0,.71,0)
       Landing.drop(f,impulse,rng)
       for step in range(5*hz):
        var done=Landing.update(self,f,dt)
        var p=f.obj.position
        var gap=p.y-surface_height(p.x,p.z)-Landing._support(f.angle)
        worst_gap=minf(worst_gap,gap)
        if gap < -.00001:fail+=1
        if done:break
       if f.state!="ground" or f.v.length()>.00001: fail+=1
       if hz==30:
        snapshot=f.obj.position
        last_hits=f.hits
        if d==0. and slope==0. and h==2.6 and i<3: print("impulse ",impulse," spin seed ",i," hops ",f.hits," age ",f.age," drift ",f.obj.position)
       else:
        worst_drift=maxf(worst_drift,f.obj.position.distance_to(snapshot))
        if f.hits!=last_hits:count+=1
       worst_roll=maxf(worst_roll,absf(f.angle-f.start_angle))
       bounces[f.hits]=bounces.get(f.hits,0)+1
       worst_time=maxf(worst_time,f.age)
       worst_travel=maxf(worst_travel,Vector2(f.obj.position.x,f.obj.position.z).length())
       checked+=1
 print("runs ",checked," fail ",fail," bounces ",bounces," min gap ",worst_gap," max travel ",worst_travel," max angle ",worst_roll," max time ",worst_time," max drift ",worst_drift," bounce mismatches ",count)
 f.obj.free()
 quit(1 if fail or count or worst_drift>.005 or bounces.size()<2 else 0)
