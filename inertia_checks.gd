extends RefCounted
const Sim=preload("res://inertia.gd")
const Fleet=preload("res://fleet.gd")

# Exercise real hinges and seat pivots on an independent copy. This keeps
# the in-game traffic schedule, steering, characters and saves untouched.
static func run(g):
 var art=Fleet.mount(g,"saloon")
 var ride=Sim.new()
 var back=art.get_node("Rider")
 var head=art.get_node("RiderHead")
 var chest=art.get_node("RiderChest")
 var driver=art.get_node("Driver")
 var hands=driver.transform
 var seat=back.transform
 var spot=head.position
 var neck=head.position-chest.position
 var dt=1./60.
 var lag=0.
 head.rotation.y=.487
 for i in 61:
  var t=i*dt
  art.position.z=2.*t*t
  ride.update_vehicle(art,dt)
  if i==12:lag=absf(ride.sample(art).neck.x)/maxf(.001,absf(ride.sample(art).lean.x))
 var s=ride.sample(art)
 g.check(s.lean.x<-.036 and head.position.z<spot.z-.012,"passenger leans into the backrest on acceleration")
 g.check(lag<.25 and s.neck.x<-.014,"neck response follows the torso with a damped delay")
 for i in range(1,61):
  var t=i*dt
  art.position.z=2.+4.*t-2.*t*t
  ride.update_vehicle(art,dt)
 g.check(s.lean.x>.096 and head.position.z>spot.z+.035,"braking moves the passenger forward")
 g.check(back.transform.is_equal_approx(seat) and driver.transform.is_equal_approx(hands),"baked seat and wheel contact anchors remain fixed")
 g.check(absf(head.rotation.y-.487)<.001 and head.position.distance_to(chest.position+chest.basis*neck)<.0001,"inertial lean preserves independent rider gaze and attached neck")
 var m=g.hero
 var saved=[m.body.transform,m.legs[0].transform,m.legs[1].transform,m.head.get_child(0).transform]
 var cup=m.hips.global_position
 var sole=m.feet[0].global_position
 var collar=m.head.global_position
 ride.apply_live(art,m,.85)
 g.check(m.hips.global_position.distance_to(cup)<.0001 and m.feet[0].global_position.distance_to(sole)<.0001 and m.head.global_position.distance_to(collar)>.027,"live rider pivots above hips with feet planted")
 ride.begin_frame()
 m.body.transform=saved[0]
 m.legs[0].transform=saved[1]
 m.legs[1].transform=saved[2]
 m.head.get_child(0).transform=saved[3]
 for i in 108:ride.update_vehicle(art,dt)
 g.check(s.lean.length()<.0001 and s.neck.length()<.0001 and head.position.distance_to(spot)<.0001,"riders settle to neutral after a stop")
 var positive=0.
 for i in range(1,25):
  art.position.y=.043*sin(PI*i/24.)
  ride.update_vehicle(art,dt)
  positive=maxf(positive,absf(s.lean.x))
 g.check(positive>.003 and positive<.06,"vertical road bump produces a bounded nod")
 var results=[]
 for hz in [30,60,120]:
  art.global_transform=Transform3D.IDENTITY
  for i in range(hz+1):
   var a=.5*i/hz
   art.global_transform=Transform3D(Basis(Vector3.UP,a),Vector3(12.*(1.-cos(a)),0.,12.*sin(a)))
   ride.update_vehicle(art,1./hz)
  results.append(s.lean.y)
 var j0=m.legs[0].position
 ride.apply_live(art,m,.9)
 ride.begin_frame()
 g.check(j0.distance_to(m.legs[0].position)<.0001 and m.head.get_child(0).transform.is_equal_approx(saved[3]),"next pose restores local leg and neck anchors after roll")
 m.body.transform=saved[0]
 m.legs[0].transform=saved[1]
 m.legs[1].transform=saved[2]
 g.check(results[1]>.077 and head.position.x<spot.x-.024,"constant-speed bend transfers weight to the outside")
 g.check(absf(results.max()-results.min())<.004,"turn response agrees at 30, 60 and 120 Hz")
 art.position.x+=74.
 ride.update_vehicle(art,dt)
 g.check(s.lean.is_zero_approx() and s.neck.is_zero_approx() and head.position.distance_to(spot)<.0001,"route wrap resets body motion without a false impulse")
 art.queue_free()
