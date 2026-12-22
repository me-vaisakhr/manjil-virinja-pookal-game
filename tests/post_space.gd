extends SceneTree
# Probe the visible rigs after the common spacing pass, not the schedule
# coordinates which keep marching even while a walker is making a detour.
const DT=1./24.
var g
var post
var r
var presence
var body=PhysicsShapeQueryParameters3D.new()
var previous={}
var errors={}
var seen={}
var peak=0.
var checks=0

func _initialize():run.call_deferred()

func check(ok,label,detail=""):
 checks+=1
 if ok:return
 if not errors.has(label):
  printerr("FAIL ",label," ",detail)
  errors[label]=0
 errors[label]+=1

func resolve():
 presence.resolve(g,DT)
 r.after_space()
 post.visitors.after_space()

static func gap(a,b):
 return Vector2(a.x,a.z).distance_to(Vector2(b.x,b.z))

func inspect(who,node):
 var p=node.global_position
 check(node in presence.people,who+" missing from registry")
 var d=gap(p,g.actor.position)
 check(d>=.60,who+" overlaps player",[g.mins,d,p,g.actor.position])
 if d>.605 and d<.7:
  var towards=p-g.actor.position
  towards.y=0.
  var run=towards.normalized()*4.7
  var step=presence.walk(g,run,DT)*DT
  check(gap(g.actor.position+step,p)>.604,who+" lets player run through")
 if previous.has(node):
  var travel=previous[node].distance_to(p)
  peak=maxf(peak,travel)
  check(travel<DT*5.1,who+" teleported",[g.mins,previous[node],p])
 previous[node]=p
 for m in g.cast:
  if m==g.hero or m.root==node or not m.root.visible or m.get("ride_active",false):continue
  var q=m.root.global_position
  if absf(p.y-q.y)>1.39:continue
  check(gap(p,q)>=.54,who+" overlaps original cast",[g.mins,p,q,m.root.name])
 for other in presence.rows:
  if other.root==node:continue
  var q=other.root.global_position
  if absf(p.y-q.y)>1.39:continue
  check(gap(p,q)>=.54,who+" overlaps resident",[g.mins,p,q,other.root.name])
 body.transform.origin=p+Vector3.UP*.93
 var hits=g.get_world_3d().direct_space_state.intersect_shape(body,1)
 check(hits.is_empty(),who+" enters scenery",[g.mins,p,hits[0].collider.name if hits else ""])

func round_trip():
 # The carrier walks this stretch in both directions. Keep Jose and
 # the player on the pavement, three metres apart, for the whole round.
 var jose=post.visitors.jose.m.root
 var old=jose.transform
 var visible=jose.visible
 jose.show()
 jose.position=Vector3(43.35,g.surface_height(43.35,8.),8.)
 g.leave_vehicle(Vector3(43.35,g.surface_height(43.35,5.),5.))
 var actor_hits=0
 var jose_hits=0
 var cleared=false
 var finish=r.end/(DT*r.STEP)
 for i in ceili(finish):
  g.mins=600.+i*DT*r.STEP
  r.tick(g,DT)
  resolve()
  if not r.m or not r.m.root.visible:
   check(false,"missing postman",g.mins)
   continue
  inspect("carrier",r.m.root)
  if gap(r.position,g.actor.position)<.22:actor_hits+=1
  if gap(r.position,jose.position)<.22:jose_hits+=1
  if actor_hits and jose_hits and gap(r.position,g.actor.position)>5.:cleared=true
  if not r.walking:
   seen[r.status]=true
   check(gap(r.position,r.m.root.global_position)<.02,"did not return to letter box",r.status)
 check(gap(r.m.root.global_position,r.office)<.11 and seen.size()==5,"five deliveries and return")
 check(actor_hits>=10 and jose_hits>=10 and cleared,"both contacts tested")
 print("Carrier steps ",ceili(finish)," player/NPC obstructed frames ",actor_hits,"/",jose_hits," peak step ",peak)
 jose.transform=old
 jose.visible=visible

func visitors(block_counter):
 previous.clear()
 var visits=post.visitors
 var served={}
 var stamps={}
 g.leave_vehicle(Vector3(43.98,1.57,-26.92) if block_counter else Vector3(46.,1.57,-26.55))
 for i in 55*24:
  g.mins=560.+i*DT*r.STEP
  g.shops.tick(g)
  post.tick(g,DT)
  g.households.tick(g,DT)
  resolve()
  for a in g.households.visible:
   if not a.has("post_station") or a.task!="Working":continue
   inspect("counter" if block_counter else "clerk",a.m.root)
   if not a.has("post_run") or a.walking:continue
   served[a.id]=true
   if a.post_run.elapsed>3.37 and a.post_run.elapsed<3.53:
    var p=a.m.postal_letter.global_position
    check(a.m.postal_letter.visible and p.distance_to(Vector3(44.16,2.525,-28.07))<.015,"stationary stamp",p)
    stamps[a.id]=true
 check(served.size()==3,"all three clerks completed service",served)
 check(stamps.size()==3,"all three clerks stamped",stamps)
 print("Counter blocked ",block_counter," served ",served.size())

func gate():
 previous.clear()
 var stop=r.addresses[0]
 g.leave_vehicle(stop.point)
 var last=Vector3.INF
 for i in range(-120,96):
  g.mins=600.+stop.offset+i*DT*r.STEP
  r.tick(g,DT)
  resolve()
  inspect("gate",r.m.root)
  var envelope=r.carrier.envelopes
  if envelope.visible:
   var p=envelope.global_position
   if last.is_finite():check(p.distance_to(last)<.18,"abrupt envelope movement",[last,p])
   last=p
  if i==-1:
   var box=stop.point+Basis(Vector3.UP,stop.yaw)*(r.carrier.SLOT+Vector3.FORWARD*.045)
   check(envelope.visible and last.distance_to(box)<.025,"missed letter slot",[last,box])
  if i==0:check(not envelope.visible,"deposit deadline")

func run():
 g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 g.day=1
 g.mins=540.
 g.shops.tick(g)
 g.routines.tick(g)
 post=g.post
 post.tick(g,DT)
 presence=g.presence
 r=post.rounds
 body.collision_mask=1
 body.shape=CapsuleShape3D.new()
 body.shape.radius=.21
 body.shape.height=1.42
 body.exclude=[g.floor_forms.get_rid(),g.actor.get_rid()]
 round_trip()
 gate()
 visitors(false)
 visitors(true)
 print("Post traffic ",checks," checks. Failures ",errors)
 quit(int(not errors.is_empty()))
