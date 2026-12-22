extends SceneTree
const Round=preload("res://post_round.gd")
const DT=1./30.
var failures=0
var checks=0

func _initialize():run.call_deferred()
func check(ok,msg):
 checks+=1
 if not ok:
  if failures<10:printerr("FAIL ",msg)
  failures+=1

func run():
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.test=true
 g.set_physics_process(false)
 await physics_frame
 var r=g.post.rounds if g.get("post") else Round.new()
 r.setup(g)
 check(r.addresses.size()==5 and r.legs.size()==6,"five stops plus return")
 var shape=PhysicsShapeQueryParameters3D.new()
 shape.collision_mask=5
 shape.shape=CapsuleShape3D.new()
 shape.shape.radius=.30
 shape.shape.height=1.63
 shape.exclude=[g.floor_forms.get_rid(),g.actor.get_rid()]
 var state=g.get_world_3d().direct_space_state
 var ids=[]
 for leg in r.legs:
  check(leg.speed>.94 and leg.speed<1.67,"walking pace")
  for p in leg.points:
   shape.transform.origin=p+Vector3.UP*.96
   check(state.intersect_shape(shape,1).is_empty(),"obstacle at "+str(p))
  if not leg.stop:continue
  var a=leg.stop
  check(not ids.has(a.id),"repeat address")
  ids.append(a.id)
  check(r.eta(a.id,1,599.9)==2040+a.offset,"on morning round")
  check(r.eta(a.id,1,600.)==2370+a.offset,"at cut-off")
  check(r.eta(a.id,1,800.)==2370+a.offset,"afternoon round")
  check(r.eta(a.id,1,931.)==3480+a.offset,"overnight")
  check(r.start_at(a.id,r.eta(a.id,1,999.))==3480,"find round")
 print("Post round ",r.addresses.map(func(a):return [a.who,a.offset])," returns after ",r.end)
 check(r.legs.back().points[-1].distance_to(r.office)<.01,"end at office")
 var shadow=g.cast.size()
 var state0=g.rng.state
 var worst=0.
 var held=0
 for leg in r.legs:
  if not leg.stop:break
  g.leave_vehicle(leg.stop.point+Vector3(1.,0.,0.))
  for i in range(-160,52):
   var t=leg.stop.offset+i*DT*r.STEP
   r._sample(g,t,DT,i==-160)
   check(is_instance_valid(r.m.root) and r.m.root.visible,"near carrier")
   var paper=r.carrier.envelopes
   if i==-1:
    var target=leg.stop.point+Basis(Vector3.UP,leg.stop.yaw)*r.carrier.SLOT
    check(paper.visible and paper.global_position.distance_to(target)<.066,"slot "+leg.stop.who)
   if paper.visible:
    held+=1
    var grip=paper.to_global(Vector3(.068,.008,.051))
    worst=maxf(worst,r.m.hands[1].to_global(Vector3.DOWN*.052).distance_to(grip))
   if i==0:
    check(not paper.visible and r.position.distance_to(leg.stop.point)<.02 and not r.walking,"deposit")
 check(held>390 and worst<.01,"hand contact "+str(worst))
 print("Envelopes ",held," grip error ",worst)
 check(g.cast.size()==shadow,"no duplicate cast")
 check(g.rng.state==state0,"preserve village random stream")
 if g.get("post"):
  g.post.ledger.restore({})
  var target=r.addresses.front()
  var before=g.cash
  var due=r.eta(target.id,2,581.)
  var mail=g.post.ledger.send(target,"Meet at the jetty.",2*1440+581.,due)
  check(mail and not mail.received,"queued")
  g.day=2
  g.mins=581.
  r.tick(g,DT)
  check(not r.out and not r.m.root.visible,"before round")
  g.mins=603.
  r.tick(g,DT)
  check(r.out and r.walking,"morning round")
  var p=r.position
  g.leave_vehicle(target.point+Vector3.RIGHT*1.4)
  g.mins=due-2880-.04
  r.tick(g,DT)
  check(not mail.received and r.carrier.envelopes.visible,"on the envelope's last few centimetres")
  g.mins=due-2880
  r.tick(g,DT)
  check(mail.received and not r.carrier.envelopes.visible,"message arrives on slot contact")
  g.mins=933.
  r.tick(g,DT)
  check(r.position.is_equal_approx(p),"matching routes")
  g.mins=1033.
  r.tick(g,DT)
  check(not r.out and not r.m.root.visible,"after return")
  var later=g.post.ledger.send(target,"Tomorrow.",2*1440+1033.,r.eta(target.id,2,1033.))
  g.day+=1
  g.mins=621.
  r.tick(g,DT)
  check(later.received and g.cash==before,"overnight catch-up without duplicate charge")
  g.leave_vehicle(Vector3(-100.,0.,0.))
  r.tick(g,DT)
  check(r.out and not r.m.root.visible,"culled when player is across village")
 else:check(false,"no integrated post office")
 print("Postman ",checks," checks, ",failures," failures")
 quit(int(failures>0))
