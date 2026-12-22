extends RefCounted
# Counter visitors use the master already in cast[6]. The clerks keep
# their household identities, shifts, meals and individually measured trips.
const STEP=preload("res://family_day.gd").STEP
const Nuance=preload("res://nuance.gd")
const Craft=preload("res://craft.gd")
const COUNTER=Vector2(43.98,-26.92)
const STATIONS=[Vector2(42.67,-26.95),Vector2(47.40,-28.88),Vector2(49.29,-26.64)]
const TURN=18.
const SERVICE=7.
const ENTRY=Vector2(46.,-26.35)
const UP=Vector3.UP
var serving={}
var occupied=false
var incoming={}
var jose
var paper
var handoff
var stamped:Vector3
var sliding=0.
var skipped=-1
var day=-1

static func route(index):
 var path=[Vector2(43.35,-14.15),Vector2(43.35,-21.),Vector2(46.,-21.8),
  Vector2(46.,-22.66),Vector2(46.,-23.6),ENTRY]
 if index==1:path.append(Vector2(47.4,-26.55))
 path.append(STATIONS[index])
 return [path,"Kadavu post office","Post clerk",Vector2.RIGHT if index==2 else Vector2.UP]

func tick(g,_dt):
 handoff=null
 if day!=g.day:
  day=g.day
  skipped=-1
  incoming={}
 serving=incoming
 incoming={}
 occupied=false
 if serving and (not serving.m or not is_instance_valid(serving.m.root) or not g.shops.is_open("POST OFFICE",g.mins)):
  serving={}
 if not jose:
  for walker in g.routines.regulars:
   if walker.who=="Jose":
    jose=walker
    break
 if not jose:return
 var w=jose
 var p=w.m.root.position
 if absf(p.x-g.post_steps.x)<=1.03 and p.z>=g.post_steps.z and p.z<=g.post_steps.z+g.verandas.EXTENT:
  w.m.root.position.y=g.surface_height(p.x,p.z)+.018
 if w.m.has("postal_letter"):w.m.postal_letter.hide()
 if not w.get("post_ticket",false):return
 if not w.m.root.visible or not g.shops.is_open("POST OFFICE",g.mins) or w.get("abode",false):
  w.erase("post_ticket")
  return
 if not w.working or w.plan[w.index].act!="post":return
 serving={"who":w.who,"world":w.m.root.position,"m":w.m,"elapsed":w.elapsed,
  "duration":SERVICE,"task":"Posting a reply","action":"post"}
 _present(g,w.m,w.elapsed)

func _paper(m):
 if m.has("postal_letter"):return m.postal_letter
 if not paper:
  var b=Craft.new()
  b.box(Vector3.ZERO,Vector3(.203,.009,.125),Color("eddbb0"))
  b.box(Vector3(-.067,.006,-.035),Vector3(.031,.003,.036),Color("a75034"))
  for j in 3:b.box(Vector3(.021,.006,j*.013),Vector3(.09,.003,.004),Color("383345"))
  m.postal_letter=b.flush(m.root)
  paper=m.postal_letter.mesh
 else:
  m.postal_letter=MeshInstance3D.new()
  m.root.add_child(m.postal_letter)
  m.postal_letter.mesh=paper
 return m.postal_letter

func _present(g,m,t):
 var letter=_paper(m)
 var weight=smoothstep(.0,.58,t)-smoothstep(6.2,7.,t)
 var p=m.root.to_global(Vector3(.038,.97,-.329))
 # The postal stamp reaches the far side of the counter. Let go of
 # the envelope as it slides across and collect it after the impression.
 var surface=m.root.position.y+.955
 var to=Vector3(COUNTER.x,surface,-27.53)
 var slide=smoothstep(2.03,2.7,t)-smoothstep(4.7,5.25,t)
 var release=smoothstep(2.06,2.42,t)-smoothstep(4.93,5.25,t)
 var pick=smoothstep(.72,2.,t)-smoothstep(5.25,6.29,t)
 letter.visible=weight>.18
 letter.global_position=p.lerp(to,pick).lerp(Vector3(44.16,surface,-28.07),slide)
 if slide>0.:
  handoff=letter
  stamped=letter.global_position
  sliding=slide
 letter.rotation.x=lerpf(.25,0.,pick)
 for i in 2:
  var edge=letter.to_global(Vector3((2*i-1)*.084,.015,.042))
  g.grasp(m,i,edge,weight*(1.-release))
 m.head.rotation.x=weight*(-.089+.065*sin(t*8.) if t<2.4 or t>5.35 else -.05)
 m.head.rotation.y=-.21*weight

# The stamp stays on the counter when the clerk has to stand further
# along it. Only the released letter slides away from the adjusted rig.
func after_space():
 if is_instance_valid(handoff) and handoff.visible:
  handoff.global_position=handoff.global_position.lerp(stamped,sliding)

# The register and incoming bundles each have a turn. The counter is
# reserved from departure until return, including a slot for a walk-in.
func locate(g,a,task):
 if a.m and a.m.has("postal_letter") and (task!="Working" or not a.has("post_run")):a.m.postal_letter.hide()
 a.erase("post_run")
 if task!="Working":return
 var turn=(g.mins-540.)/STEP
 var cycle=floori(turn/TURN)
 if cycle%3!=a.post_station:return
 var elapsed=turn-cycle*TURN
 var first=540.+cycle*TURN*STEP
 if first<a.times[a.period] or first+TURN*STEP>a.times[a.period+1]:return
 if jose and jose.get("post_ticket",false):skipped=cycle
 if skipped==cycle:return
 var seat=a.trip.points[-1]
 var point=Vector3(COUNTER.x,seat.y,COUNTER.y)
 var via=Vector3(seat.x,seat.y,-26.55) if a.post_station==1 else seat
 var length=seat.distance_to(via)+via.distance_to(point)
 var duration=length/1.23
 var t=elapsed-duration
 if t>SERVICE+duration:return
 occupied=true
 var moving=t<0. or t>SERVICE
 var distance=length-maxf(maxf(-t,t-SERVICE),0.)*1.23
 var inbound=distance<seat.distance_to(via)
 var start=seat if inbound else via
 var end=via if inbound else point
 var direction=(end-start).normalized()
 a.world=start.move_toward(end,distance-(0. if inbound else seat.distance_to(via)))
 a.yaw=atan2(-direction.x,-direction.z)+(PI if t>SERVICE else 0.) if moving else -.21
 a.post_run={"elapsed":t,"walking":moving}
 if not moving:
  incoming={"world":a.world,"who":a.who,"m":a.m,"elapsed":t,"duration":SERVICE,
   "task":"Checking the register" if a.post_station!=1 else "Collecting the sorted letters",
   "action":"register" if a.post_station!=1 else "collect"}

func pose(g,a,dt):
 var m=a.m
 g.households.work.hide_tools(a)
 var run=a.post_run
 if not run.walking:_present(g,m,run.elapsed)
 elif m.has("postal_letter"):m.postal_letter.hide()
 var speaking=not run.walking and (run.elapsed<2.4 or run.elapsed>5.35)
 Nuance.tick(g,m,dt,speaking,speaking,false)
