extends SceneTree
const Hosts=preload("res://celebrants.gd")
class Village extends "res://cast.gd":
 func surface_height(_x,_z):return 0.

var errors=0
var worst=0.
func _initialize():run.call_deferred()
func check(ok,msg):
 if not ok:
  errors+=1
  if errors<10:printerr("FAIL ",msg)

func run():
 var g=Village.new()
 root.add_child(g)
 var stand=Node3D.new()
 g.add_child(stand)
 stand.position=Vector3(-37.,1.21,14.04)
 stand.rotation.y=1.642
 for kind in ["wedding","fair"]:
  var before=g.rng.state
  var host=Hosts.new()
  host.build(g,stand,kind)
  check(host.actors.size()==2 and g.cast.is_empty() and before==g.rng.state,"cast ownership and seed")
  var planted=[]
  for m in host.actors:
   check(m.root.get_parent()==stand and not m.profile.child and m.root.basis.z.z<0.,"adult faces guests")
   for foot in m.feet:planted.append(foot.global_position)
  var bowed=false
  var together=false
  var apart=false
  for stage in ["prepare","gather","main","meal","leave"]:
   var frames=540 if stage=="main" else 36
   for frame in frames:
    var seconds=frame/60.
    host.tick(g,1./60.,stage,float(frame)/frames,seconds)
    for j in 2:
     var m=host.actors[j]
     for i in 2:
      check(m.feet[i].global_position.distance_to(planted[j*2+i])<.001,"feet anchored")
      if kind=="fair":
       var palm=m.hands[i].to_global(Vector3.DOWN*.052)
       var centre=m.tools[i].global_position
       worst=maxf(worst,palm.distance_to(centre))
       check(worst<.001,"instrument grip "+str(worst))
     if stage!="main":continue
     if kind=="wedding":
      var gap=m.hands[0].global_position.distance_to(m.hands[1].global_position)
      if gap<.064 and gap>.046:
       together=true
       if m.body.rotation.x<-.16:bowed=true
      if gap>.31:apart=true
     elif j==0:
      for i in 2:
       var strike=m.body.to_local(m.tools[i].to_global(Vector3.FORWARD*Hosts.LENGTH))
       var lift=strike.y-Hosts.SKIN.y-Hosts.TIP
       check(lift>-.001,"stick through drum")
       if (frame+15*(1-i))%30==0:check(absf(lift)<.001 and strike.distance_to(Hosts.SKIN)<.13,"stick hit on beat")
       if (frame+15*i)%30==0:check(lift>.17,"stick rebound")
     else:
      var a=m.tools[0].to_global(Vector3.RIGHT*Hosts.HANDLE)
      var b=m.tools[1].to_global(Vector3.LEFT*Hosts.HANDLE)
      var gap=m.body.to_local(b).x-m.body.to_local(a).x
      check(gap>-.001,"cymbal crossing")
      if frame%30==0:check(absf(gap)<.001,"cymbals meet")
      if frame%30==15:check(gap>.2,"cymbals separate")
  if kind=="wedding":
   check(together and apart and bowed,"joined palms and bow")
   host.greet()
   for i in 55:host.tick(g,1./30.,"meal",.32,i/30.+5.1)
   for m in host.actors:
    check(m.body.rotation.x<-.16 and m.hands[0].global_position.distance_to(m.hands[1].global_position)<.064,"both acknowledge player")
   for i in 100:host.tick(g,1./30.,"meal",.36,i/30.+7.)
   check(host.welcome<0.,"greeting completes")
  for m in host.actors:m.root.free()
 print("Celebrants: maximum grip error ",worst," m, failures ",errors)
 quit(int(errors>0))
