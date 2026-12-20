extends SceneTree
# Exercise the real wall grid and posed heads at the tea shop's garden window.
func _initialize():go.call_deferred()
func go():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 g.mode="foot"
 g.mins=615.
 var shop=g.cafe_layout
 g.pos=shop.center+shop.rot*Vector3(3.,0.,0.)
 for r in g.fauna.herd:
  if not r.bovine:continue
  var home=r.root.transform
  for dt in [.05,.27]:
   approach(g,shop,r,dt)
  r.root.transform=home
 quit(1 if g.failures else 0)

func approach(g,shop,r,dt):
 var f=g.fauna
 var shell=shop.shell
 var p=shell.to_global(Vector3(-6.9,0.,-.77))
 p.y=g.surface_height(p.x,p.z)
 r.root.position=p
 r.target=shell.to_global(Vector3(-3.,0.,-.77))
 r.root.rotation.y=atan2(-shop.rot.x.x,-shop.rot.x.z)
 r.timer=11.
 r.speed=0.
 var reach=-INF
 for i in ceili(7./dt):
  f.update(g,r,dt)
  f.pose(g,r,dt)
  reach=maxf(reach,nose(shell,r))
  if r.target==r.root.position:break
 # Turning and dropping the head are independent of forward movement.
 for i in 24:
  r.root.rotation.y=atan2(-shop.rot.x.x,-shop.rot.x.z)+TAU*i/24.
  for graze in [0.,.45,1.]:
   r.graze=graze
   r.look=0.
   f.pose(g,r,dt)
   reach=maxf(reach,nose(shell,r))
 var label=r.title+" at "+str(dt)+"s"
 var contact=r.root.position
 g.check(p.distance_to(contact)>.42 and reach< -4.21,label+" walks up to the window without clipping (outer wall -4.21, nose "+str(reach)+")")
 r.target=p
 r.timer=9.
 for i in ceili(5./dt):f.update(g,r,dt)
 g.check(contact.distance_to(r.root.position)>.36,label+" can turn and leave the wall")

func nose(shell,r):
 return shell.to_local(r.head.to_global(Vector3(0.,-.084,-.394))).x
