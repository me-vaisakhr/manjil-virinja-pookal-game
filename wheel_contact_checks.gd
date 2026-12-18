extends RefCounted

const Contact=preload("res://wheel_contact.gd")
const Motor=preload("res://road_dynamics.gd")
const DT=1./60.

# Isolate the crossing while exercising real chassis, axle pivots, wheel
# radii and the two inclined approaches of the generated terrain.
static func run(g):
 var restore={}
 for c in g.traffic:restore[c.body]=c.body.visible
 for c in g.cast:restore[c.root]=c.root.visible
 for m in g.riding.machines:restore[m.art]=m.art.visible
 for obj in [g.bicycle,g.jeep,g.bus]:restore[obj]=obj.visible
 for obj in restore:obj.visible=false
 var dog=g.yard_dog.position
 var fowl=g.fowl
 g.yard_dog.position=Vector3(-20.,0.,21.)
 g.fowl=[]
 preload("res://region_checks.gd").run(g)
 for key in Motor.AXLES:
  _machine(g,key)
 g.fowl=fowl
 g.yard_dog.position=dog
 for obj in restore:obj.visible=restore[obj]

static func _machine(g,key):
 var coach=key in ["bus","privatebus"]
 var c=Contact.new()
 var d=Motor.new()
 d.setup(key)
 var parent=Node3D.new()
 g.add_child(parent)
 var model=g.Fleet.mount(parent,key)
 if coach:
  model.rotation.y=PI
  model.position.z=-.815
 var turn=Basis(Vector3.UP,-PI*.5 if coach else PI*.5)
 # Drive in the correct left lane, including the shadow of the piers.
 var start=Transform3D(turn,Vector3(6.,0.,-12.13))
 parent.transform=start
 c.setup(g,key,parent,model)
 g.check(absf(c.wheelbase-d.wheelbase)<.001 and c.hubs.size()==(3 if d.air_cooled else (6 if d.mass>4000. else 4)),key+" actual axle spacing and tyre count")
 var err=0.
 var peak=0.
 var incl=0.
 var on_deck=false
 var first=c.hubs[0].node
 var rest=first.transform
 for i in 1100:
  d.update(DT,1.,0.,false,false,c.grade,c.grip)
  c.advance(DT,d)
  if c.blocked!="":break
  if parent.position.x>26. and parent.position.x<32.:on_deck=true
  peak=maxf(peak,parent.position.y-c.ride)
  incl=maxf(incl,absf(c.grade))
  for w in c.hubs:
   var p=w.node.global_position
   var residual=absf(p.y-w.radius/cos(c.grade)-c.height(p.x,p.z))
   err=maxf(err,residual)
  if parent.position.x>=43.:break
 g.check(on_deck and peak>2.47 and incl>.27 and parent.position.x>=43. and c.blocked=="",key+" climbs and descends the bridge under engine power")
 g.check(err<.023 and first.basis!=rest.basis,key+" suspension keeps the rolling tyres on the crossing")
 c.clear()
 g.check(first.transform.is_equal_approx(rest),key+" wheel animation releases to traffic without residual offsets")
 parent.transform=start
 c.setup(g,key,parent,model)
 d.setup(key)
 d.steer=.38
 c.advance(DT,d)
 var front=[]
 for w in c.hubs:
  if w.pivot.z>0.:front.append(w.node)
 if front.size()==2:
  front.sort_custom(func(a,b):return a.position.x>b.position.x)
  g.check(front[0].basis.z.x>front[1].basis.z.x and front[1].basis.z.x>.1,key+" inner tyre steers farther")
 else:
  g.check(c.fork and c.fork.basis.z.x>.1 and absf(c.fork.basis.z.x-front[0].basis.z.x)<.001,key+" front wheel follows the fork")
 var nose=c.offset+c.half_size.y
 var post=start.origin.x+nose+.91
 c._add(post,start.origin.z,.08,.08,"Test post")
 d.speed=20.
 d.steer=0.
 c.advance(.2,d)
 g.check(c.blocked=="Test post" and d.speed==0. and parent.position.x+nose<post,key+" corner sweep stops before a narrow post")
 var stop=parent.position.x
 d.speed=-2.
 c.advance(.2,d)
 g.check(c.blocked=="" and parent.position.x<stop-.35,key+" reverses after contact")
 if key=="taxi":
  _hazards(g,c,parent)
 c.clear()
 parent.free()

static func _hazards(g,c,body):
 g.check(c.obstruction(Vector3(15.,0.,17.),0.)=="Flooded field","driving avoids flooded fields")
 g.check(c.obstruction(Vector3(30.,0.,2.),0.)=="River bank","driving avoids open water")
 g.check(c.obstruction(Vector3(28.,0.,-14.1),PI*.5)=="Bridge rail","bridge rail stops sideways travel")
 g.check(c.obstruction(Vector3(-9.,0.,5.),0.)!="","driving respects building footprints")
 g.check(c.obstruction(Vector3(-34.,0.,g.path_z(-34.)),PI*.5)=="","old western barrier is open")
 g.check(c.obstruction(Vector3(58.,0.,g.path_z(58.)),PI*.5)=="","old eastern barrier is open")
 g.check(c.obstruction(Vector3(g.REGION_X+1.,0.,5.),PI*.5)=="District edge","terrain ends safely beyond the district")
 for span in g.SPANS:
  g.check(c.obstruction(Vector3(28.75,g.DECK,span),PI*.5)=="" and absf(c.height(28.75,span)-g.DECK)<.01,"clear elevated crossing at "+str(span))
 var sep=preload("res://separation.gd")
 var axis=Vector2.RIGHT
 var side=Vector2.UP
 var origin=Vector2.ZERO
 var ahead=Vector2(1.,2.4)
 var size=Vector2(.91,1.83)
 g.check(sep.overlaps(origin,axis,size,ahead,side,size),"angled bumper and flank overlap detected")
 g.check(not sep.overlaps(origin,axis,size,Vector2(0.,2.84),side,size),"parallel clearance across a junction")
 g.check(not sep.blocks(origin,axis,size,ahead,side,size,Vector2(0.,.18),axis),"backing away from encroaching traffic")
 g.check(sep.blocks(origin,axis,size,ahead,side,size,Vector2(0.,-.18),axis),"cannot force through the other vehicle")
 var person=g.walker[0].m.root
 var saved=person.position
 person.visible=true
 person.position=Vector3(2.,0.,-11.)
 g.check(c.obstruction(person.position,0.)=="Pedestrian","pedestrian in the driver's path")
 person.position=saved
 person.visible=false
 g.yard_dog.position=Vector3(2.,0.,-11.)
 g.check(c.obstruction(g.yard_dog.position,0.)=="Dog","animal in the driver's path")
 g.yard_dog.position=Vector3(-20.,0.,21.)
 var other=g.traffic[0]
 var parked=other.body.transform
 other.body.visible=true
 other.body.transform=Transform3D(Basis(Vector3.UP,.47),Vector3(2.,0.,-11.))
 g.check(c.obstruction(other.body.position,0.)==other.label,"traffic occupied at an oblique angle")
 other.body.transform=parked
 other.body.visible=false
 body.position=Vector3(-18.,0.,9.)
 c._ground(body.position,0.)
 g.check(c.grip<.7,"reduced grip on grass")

