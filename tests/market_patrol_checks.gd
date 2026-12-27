extends SceneTree
class Crew:
 var officer={"root":Node3D.new()}
 var writing=0.
 func play(_g,_m,dt,_v,action,_t):
  if action=="write":writing+=dt
var b=preload("res://market_beat.gd").new()
func _initialize():go.call_deferred()
func go():
 var g={"actor":Node3D.new(),"mode":"foot"}
 root.add_child(g.actor)
 g.actor.position=Vector3(-51.,0.,1.)
 var crew=Crew.new()
 var c=crew.officer.root
 root.add_child(c)
 c.position=b.BEAT[0][0]
 b.people=crew
 var waiting=0.
 var steps=0.
 var seen={}
 var dt=.025
 var lo=100.
 var hi=0.
 for i in 24000:
  var old=c.position
  b._patrol(g,dt)
  lo=minf(lo,c.position.z)
  hi=maxf(hi,c.position.z)
  steps+=old.distance_to(c.position)
  if b.watch>0.:
   waiting+=dt
   seen[b.post]=true
 print("Time waiting ",waiting,"/600 seconds, walking ",steps," m. Writing ",crew.writing," s. x8 stops ",seen," z range ",lo," to ",hi)
 var ok=waiting>330. and steps>125. and seen.size()==8 and lo>=6.2 and hi<7.
 b.owed=8
 b.post=0
 b.watch=42.
 c.position=b.BEAT[0][0]
 g.actor.position=Vector3(-47.6,0.,5.45)
 for i in 200:b._patrol(g,dt)
 print("Range to complainant ",c.position.distance_to(g.actor.position)," m after 5 seconds")
 quit(int(not ok or b.watch>0. or c.position.distance_to(g.actor.position)>=2.))
