extends RefCounted
const SOLE_ON_PEDAL=Vector3(0,-.075,-.128)
const Fleet=preload("res://fleet.gd")
const Paint=preload("res://enamel.gd")
const Liveries=preload("res://livery.gd")
const Rider=preload("res://rider.gd")
const UP=Vector3.UP
var rng=RandomNumberGenerator.new()
var queue=[]
var next_paint=0
var active=false

func paint(g,art,k,private_car=false):
 if not private_car and (g.livery.saved.has(k) or not Liveries.PAIR.has(k)):return
 var s=Liveries.scheme("saloon" if private_car else k,{"seed":rng.randi()})
 s.erase("wear")
 for key in ["body","roof","trim"]:
  if s.get(key) is Color:
   var col=s[key]
   var spread=.018 if k in ["taxi","auto","pinkauto","bus"] else .072
   s[key]=Color.from_hsv(fposmod(col.h+rng.randf_range(-spread,spread),1.),clampf(col.s*rng.randf_range(.8,1.15),0.,1.),clampf(col.v*rng.randf_range(.84,1.08),0.,1.))
 if private_car:s.roof=s.body
 Paint.apply(art,k,s)

# Only remove the roof box, lettering and two brackets on private copies.
func unmark(art):
 for zone in ["paint","matte","alloy"]:
  var part=art.get_meta("paint_parts")["Body/"+zone]
  var mesh=part.mesh
  var arrays=mesh.surface_get_arrays(0)
  var vertices=arrays[Mesh.ARRAY_VERTEX]
  var ix=arrays[Mesh.ARRAY_INDEX]
  var keep=PackedInt32Array()
  for i in range(0,ix.size(),3):
   var sign_piece=false
   for j in 3:
    var v=vertices[ix[i+j]]
    if v.y>(1.14 if zone=="alloy" else 1.145) and absf(v.x)<.22 and v.z>.175 and v.z<.36:
     sign_piece=true
     break
   if not sign_piece:
    for j in 3:keep.append(ix[i+j])
  arrays[Mesh.ARRAY_INDEX]=keep
  var clean=ArrayMesh.new()
  clean.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  clean.surface_set_material(0,mesh.surface_get_material(0))
  part.mesh=clean

func setup(g):
 rng.randomize()
 var b=g.traffic_brain
 b.observe(g,g.actor.position,false)
 for c in g.traffic:
  if c.body.position.distance_to(g.actor.position)<120.:paint(g,c.art,c.model)
  else:queue.append(c)
 paint(g,g.bus_art,"bus")
 paint(g,g.canoe.get_node("Canoe"),"canoe")
 paint(g,g.jeep_art,"jeep")
 paint(g,g.bicycle.get_node("Bike"),"bike")
 for machine in g.riding.machines:paint(g,machine.art,machine.kind)
 for spec in [["bike",0,43.,4.2,1],["scooter",1,46.,7.6,3],["bullet",2,51.,8.4,6],["bike",3,25.,3.65,7],["taxi",0,58.,7.2,0],["taxi",1,74.,6.4,0]]:
  spawn(g,spec)
 active=true

func spawn(g,s):
 var k=s[0]
 var car=k=="taxi"
 var b=g.traffic_brain
 var c={"model":k,"kind":k,"lane":s[1],"d":s[2],"target":s[3],"path":g.paths[s[1]],"vel":0.,"loop":true,"half":Vector2(.85,2.16) if car else Vector2(.386,1.09),"spin":0.,"crank":0.,"angle":0.}
 # Private Ambassadors start on the same street but continue round the
 # district with the through services. They need a wider turning circle.
 if car:
  var start=c.path.sample_baked(c.d)
  c.path=g.traffic[c.lane].path
  c.d=c.path.get_closest_offset(start)
 c.turns=c.path.get_meta("turns",[])
 b.reset(c)
 var t=b.pose(c,c.d)
 for i in 70:
  var p=Vector2(t.origin.x,t.origin.z)
  if b.neighbours_point(p,6.).is_empty() and p.distance_to(Vector2(0,-11))>8.:break
  if i==69:return
  c.d=fposmod(c.d+7.,c.path.get_baked_length())
  t=b.pose(c,c.d)
 c.body=Node3D.new()
 g.add_child(c.body)
 c.body.transform=t
 c.elapsed=0.
 c.art=Fleet.mount(c.body,k)
 paint(g,c.art,k,car)
 c.collider=g.make_barrier(c.body,c.half.x*2.,1.55,c.half.y*2.)
 b.commuters.append(c)
 b.add(c.body,c.half,0.,0.,false,false,k)
 if car:
  unmark(c.art)
  # Garage edits for commercial taxis must never restore the roof sign.
  c.art.remove_meta("fleet_key")
  c.wheels=[]
  for node in c.art.get_children():
   if node.name.begins_with("Wheel"):c.wheels.append(node)
  return
 c.art.position.y=-.49
 var profile=preload("res://identity.gd").preset(s[4])
 if not profile.female:
  profile.bottom=4
  profile.towel=false
  profile.tuck=false
 c.m=g.person(Vector3.ZERO,Color.WHITE,Color.WHITE,0,false,0.,profile)
 g.cast.erase(c.m)
 c.m.root.reparent(c.body,false)
 c.fork=c.art.get_node("Fork")
 if k=="bike":
  c.art.rotation.y=PI
  c.front=c.art.get_node("Wheel1")
  c.rear=c.art.get_node("Wheel0")
  c.front.reparent(c.fork,true)
  c.pedals=[c.art.get_node("CrankR"),c.art.get_node("CrankL")]
  c.platforms=[c.art.get_node("PedalR"),c.art.get_node("PedalL")]
  for j in 2:c.platforms[j].reparent(c.pedals[j],true)
 else:
  c.front=c.art.get_node("FrontWheel")
  c.rear=c.art.get_node("RearWheel")
  c.hub=c.front.position
 animate(g,c,0.,0.,.016)

# Check the opposing stream before leaving the approach lane. Once a
# rider has committed, normal braking and the swept hull still apply.
func _turn_speed(g,c,me):
 for turn in c.turns:
  var remaining=fposmod(turn.d-c.d,c.path.get_baked_length())
  if remaining>16. or remaining<.4:continue
  for other in g.traffic_brain.neighbours(me,96.):
   if other.person:continue # The ordinary scan tests walkers along the actual arc.
   var relative=other.p-turn.centre
   var lateral=relative.cross(turn.forward)
   if lateral>0. or lateral< -3.6-other.h.x:continue
   var along=relative.dot(turn.forward)
   if along< -5.-other.h.y:continue
   var dir=Vector2(-other.x.y,other.x.x)*(-1. if other.body==g.bus else 1.)
   var closing=maxf(0.,-dir.dot(turn.forward)*other.speed)
   if along<other.h.y+6.+5.6*closing:
    return sqrt(5.*maxf(0.,remaining-2.))
 return INF

func tick(g,dt,wet):
 if not active:return
 if not queue.is_empty() and (not OS.has_feature("web") or Time.get_ticks_msec()>=next_paint):
  var next=queue.pop_back()
  if OS.has_feature("web") and next.body.position.distance_squared_to(g.actor.position)>120.*120.:
   queue.push_front(next)
  else:
   paint(g,next.art,next.model)
   next_paint=Time.get_ticks_msec()+200
 var b=g.traffic_brain
 for c in b.commuters:
  var me=b.by_body.get(c.body)
  if not me:continue
  c.next_scan-=dt
  if c.next_scan<=0.:
   c.near=b.neighbours(me,26.)
   b.scan(g,c,me,Vector2(-me.x.y,me.x.x),16.)
   c.turn_speed=_turn_speed(g,c,me)
   c.next_scan=rng.randf_range(.08,.12)
  var target=minf(c.target*(.84 if wet else 1.),minf(c.turn_speed,c.curve))
  if c.headway<INF:
   var gap=maxf(0.,c.headway-c.reserve)
   target=minf(target,minf(1.72*gap,sqrt(c.hazard*c.hazard+5.65*gap)))
  c.vel=move_toward(c.vel,target,dt*(4. if target<c.vel else (1.12 if c.model=="bike" else 2.25)))
  var old=c.body.basis.z
  # advance() resets speed on contact. A clear first step from rest
  # can be smaller than a millimetre at 60 Hz, so keep its velocity.
  var moved=b.advance(g,c,c.vel*dt)
  c.collider.global_transform=c.body.global_transform
  var bend=old.signed_angle_to(c.body.basis.z,UP)/maxf(.01,moved)
  c.elapsed+=dt
  var dist=c.body.position.distance_squared_to(g.actor.position)
  c.art.visible=dist<150.*150.
  if c.has("m"):c.m.root.visible=c.art.visible
  if dist>50.*50. and c.elapsed<.10:
   c.pending=c.get("pending",0.)+moved
   continue
  animate(g,c,moved+c.get("pending",0.),bend,c.elapsed)
  c.pending=0.
  c.elapsed=0.

func animate(g,c,moved,bend,dt):
 if c.model=="taxi":
  for wheel in c.wheels:wheel.rotation.x+=moved/.338
  return
 var steer=clampf(atan(1.31*bend),-.48,.48)
 c.angle=lerpf(c.angle,steer,minf(1.,dt*9.))
 var lean=clampf(-atan(bend*c.vel*c.vel/9.81),-.34,.34)
 var cycle=c.model=="bike"
 c.art.rotation.z=lerpf(c.art.rotation.z,-lean if cycle else lean,minf(1.,dt*6.))
 if cycle:
  c.spin-=moved/.355
  c.crank-=moved/.355*20./48.
  c.fork.rotation.y=c.angle
  c.front.rotation.x=c.spin
  c.rear.rotation.x=c.spin
  g.pose(c.m,dt,c.vel,1)
  pedal(c)
  for j in 2:g.reach_hand(c.m,j,c.fork.to_global(Vector3(-.324 if j==0 else .324,.287,.132)))
  g.finish_clothes(c.m)
 else:
  c.spin+=moved/c.hub.y
  var turn=Basis(preload("res://riding.gd").SPECS[c.model].axis.normalized(),c.angle)
  c.fork.basis=turn
  c.front.position=c.fork.position+turn*(c.hub-c.fork.position)
  c.rear.rotation.x=c.spin
  c.front.basis=turn*Basis(Vector3.RIGHT,c.spin)
  Rider.place(g,c.m,c.art,c.model,1.,c.vel,c.angle,0.,dt,1.,1.-smoothstep(.1,1.6,c.vel))
func pedal(c):
 var hero=c.m
 var bicycle=c.art
 var fork=c.fork
 var crank=c.crank
 var pedals=c.pedals
 var platforms=c.platforms
 hero.root.global_transform=bicycle.global_transform*Transform3D(Basis.IDENTITY,Vector3(0,0,.168))
 hero.body.rotation=Vector3(-.462-.24*absf(sin(fork.rotation.y)),fork.rotation.y*.6,0.)
 var walk_back=1.-smoothstep(.05,.95,c.vel)
 hero.body.position=UP*1.006-hero.body.basis*(UP*.79)+Vector3(0.,-.276,-.174)*walk_back
 for k in 2:
  var angle=crank+PI*k
  pedals[k].rotation.x=angle
  var slope=-.24+.435*cos(angle)
  platforms[k].rotation.x=slope-angle
  var ankle=platforms[k].to_global(-SOLE_ON_PEDAL)
  if walk_back>.0001:ankle=ankle.lerp(bicycle.to_global(Vector3(-.235 if k==0 else .235,.075,.05)),walk_back)
  var thigh=hero.legs[k]
  var v=ankle-thigh.global_position
  var f=v.normalized()
  var pole=bicycle.global_basis*Vector3((k*2-1)*.175,0,-1)
  var bend=(pole-f*f.dot(pole)).normalized()
  var joint=thigh.global_position+v*.5+bend*sqrt(maxf(0.,.355*.355-v.length_squared()*.25))
  thigh.global_basis=Basis(Quaternion(Vector3.DOWN,(joint-thigh.global_position).normalized()))
  var shin=hero.knees[k]
  shin.global_basis=Basis(Quaternion(Vector3.DOWN,(ankle-shin.global_position).normalized()))
  hero.feet[k].global_basis=platforms[k].global_basis.slerp(bicycle.global_basis,walk_back)
