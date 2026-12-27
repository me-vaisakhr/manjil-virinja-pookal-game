extends RefCounted
# The route controls the pause. A long wait in sunlight can contain a
# single search down the road without delaying a departure or conversation.
const Pose=preload("res://social_pose.gd")

static func request(g,w,t,left):
 var m=w.m
 if not g or t<.27 or t>3.62 or left<=0. or not g.sun:return
 if g.raining or g.sun.light_energy<.98 or not m.root.is_visible_in_tree():return
 if m.root.global_position.distance_squared_to(g.actor.global_position)>22.*22.:return
 var key=g.sun.global_basis.z.normalized()
 if key.y<.21 or key.y>.986 or -m.root.global_basis.z.normalized().dot(key)<.16:return
 if not Pose.available(m):return
 # Test the actual line to the sun at the head instead of treating the
 # whole street as exposed. Recheck at low frequency along a fixed stop.
 var segment=floori(t*3.)
 var start=m.head.global_position+Vector3.UP*.18
 var test=w.get("sun_test")
 if not test or segment!=test.segment or t<test.at or test.start.distance_squared_to(start)>.09:
  var trace=PhysicsRayQueryParameters3D.create(start,start+key*26.,1|2|4)
  var lit=m.root.get_world_3d().direct_space_state.intersect_ray(trace).is_empty()
  test={"at":t,"start":start,"segment":segment,"lit":lit}
  w.sun_test=test
 if not test.lit:return
 var delay=.031*posmod(m.profile.seed,9)
 var t0=t-delay
 var weight=(smoothstep(.27,.94,t0)-smoothstep(2.55,3.35,t0))*smoothstep(.02,.59,left)
 if weight>.0001:m.sun_watch=weight

static func apply(g,m,s,w):
 # Maintain the original look target while bringing the hand across the
 # brow. A small forward lean rotates about the hip, leaving both soles down.
 Pose._lean(m,s,Vector3(-.076*w,0.,0.))
 Pose._tip(s,m.head,Vector3(.055*w,0.,-.073*w))
 var local=m.body.global_transform.affine_inverse()*m.head.global_transform
 var shoulder=m.arms[0].position
 var wrist=local*Vector3(-.104,.205,-.212)
 wrist=shoulder+(wrist-shoulder).limit_length(.51)
 Pose._hand(g,m,s,0,wrist,local.basis*Vector3(.98,.025,-.24),local.basis*Vector3(0.,1.,.27),w,.87)
