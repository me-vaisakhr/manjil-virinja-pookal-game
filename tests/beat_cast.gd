extends SceneTree

class Trial extends "res://cast.gd":
 func surface_height(_x,_z):return 0.

var failures=0
func _initialize():run.call_deferred()

func check(ok,label):
 if ok:return
 failures+=1
 if failures<10:printerr("FAIL ",label)

func run():
 var g=Trial.new()
 root.add_child(g)
 var crew=preload("res://beat_cast.gd").new()
 var saved=g.rng.state
 crew.build(g)
 check(g.cast.size()==2 and g.rng.state==saved,"spawn disturbed village seed")
 check(crew.officer.head.has_node("PeakedCap") and crew.officer.profile.bottom==4,"constable uniform")
 var purse=crew.pouch(g,g)
 check(purse.get_aabb().size.y>.15,"pouch has a visible silhouette")
 var worst_gap=0.
 var peak_speed=0.
 for m in [crew.officer,crew.porter]:
  check(not m.root.visible and m.pedestrian,"spawn hidden pedestrian")
  m.root.show()
  m.root.position=Vector3(18.,0.,-42.)
  m.root.rotation.y=2.16
  var empty=m.hands[0].mesh
  for hz in [30,60]:
   var dt=1./hz
   var last
   var soles=[]
   for i in range(14*hz/10+1):
    var t=i*dt
    crew.play(g,m,dt,0.,"inspect",t)
    g.small_motion(m,dt,false,false,false)
    g.finish_clothes(m)
    if i==0:soles=m.feet.map(func(f):return f.global_position)
    for j in 2:check(m.feet[j].global_position.distance_to(soles[j])<.004,"sliding foot during pickup")
    if absf(t-.78)<dt:
     var gap=crew.hand(m).distance_to(m.root.to_global(Vector3(0.,.08,-.54)))
     worst_gap=maxf(worst_gap,gap)
     check(gap<.012,"missed grip "+str(gap))
    if last!=null:peak_speed=maxf(peak_speed,last.distance_to(crew.hand(m))*hz)
    last=crew.hand(m)
   for i in hz:
    crew.play(g,m,dt,3.4,"carry",i*dt)
    var at=m.root.to_local(crew.hand(m))
    check(at.y>.68 and at.z<-.21 and m.hands[0].mesh!=empty,"pouch grip while running")
   for i in hz:crew.play(g,m,dt,0.,"warn",i*dt)
   var lifted=m.root.to_local(m.hands[0].global_position)
   check(lifted.y>1.30 and lifted.z<-.28 and m.hands[0].mesh==empty,"stop gesture")
   for i in 3*hz:
    crew.play(g,m,dt,0.,"write",i*dt)
    var pencil=m.work_props[1]
    check(m.hands[1].to_global(Vector3.DOWN*.052).distance_to(pencil.to_global(Vector3.UP*.054))<.003,"lost pencil")
    var tip=m.work_props[0].to_local(pencil.to_global(Vector3.DOWN*.018))
    check(absf(tip.x)<.129 and absf(tip.z)<.092 and tip.y>.025 and tip.y<.058,"pencil off page")
   check(m.work_props[0].visible and m.work_props[1].visible,"book and pencil")
   crew.play(g,m,dt,0.,"talk",.55)
   check(m.replying and not m.work_props[0].visible and not m.work_props[1].visible,"stow notes for conversation")
   crew.play(g,m,dt,0.,"",0.)
   check(not m.replying and not m.holding_cup and m.hands[0].mesh==empty,"return to walking")
 check(peak_speed<4.7,"pickup jerk")
 print("Beat cast at 30 & 60 Hz, hand miss ",worst_gap," m, peak ",peak_speed," m/s, failures ",failures)
 quit(int(failures>0))
