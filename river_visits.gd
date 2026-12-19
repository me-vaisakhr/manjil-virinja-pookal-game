extends RefCounted

# Two regulars have their own routines so villagers assigned to a bus or
# a shop never abandon a job. Each visit starts and finishes on the bank.
const U=Vector3.UP
const Swim=preload("res://swim_pose.gd")
const Identity=preload("res://identity.gd")
var visitors=[]

func setup(g):
 var state=g.rng.state
 for i in 2:
  var profile=Identity.preset(7 if i==0 else 9)
  profile.bottom=0
  profile.folded=true
  profile.footwear=2
  profile.towel=false
  var m=g.person(Vector3.ZERO,Color.WHITE,Color.WHITE,0,false,0.,profile)
  # Keep the fixed story-cast indices and pedestrian job tables unchanged.
  g.cast.pop_back()
  m.root.hide()
  m.root.name="River visitor %d"%i
  visitors.append({"m":m,"bank":1. if i==0 else -1.,"z":18.7 if i==0 else 5.7,"stroke":Swim.new(),"phase":"home","age":0.,"slot":-1,"distance":-1.2,"offset":0.,"beat":0.,"time":0.})
 g.rng.state=state

func _visit(g,r):
 var times=[365,655,1005] if r.bank>0 else [395,643,1020]
 for start in times:
  if g.mins>=start and g.mins<start+15.:return g.day*1440+start
 return -1

func _stage(r,phase):
 r.phase=phase
 r.age=0.

func tick(g,dt):
 for r in visitors:
  var m=r.m
  var visit=_visit(g,r)
  if r.phase=="home":
   if visit<0 or visit==r.slot or g.weather_amount>.52:continue
   r.slot=visit
   _stage(r,"wade")
  r.age+=dt
  r.time+=dt
  var west=r.bank>0
  var z=r.z+r.offset
  var p=Vector3(g.bank_at(z,west)+r.bank*r.distance,0.,z)
  var near=p.distance_squared_to(g.pos)<54.*54.
  var boat=g.canoe.to_local(p)
  var leave=g.weather_amount>.64 or (absf(boat.x)<2. and absf(boat.z)<6.) or visit!=r.slot
  if leave and r.phase!="return":_stage(r,"return")
  var goal=Vector2(3.17,0.)
  match r.phase:
   "wade":
    if r.distance>3.14:_stage(r,"wash")
   "wash":
    if r.age>12.:_stage(r,"swim")
   "swim":
    goal=Vector2(6.32,2.1*r.bank)
    if r.distance>6.29:_stage(r,"cross")
   "cross":
    goal=Vector2(5.8,-2.2*r.bank)
    if r.age>7.:_stage(r,"rinse")
   "rinse":
    if r.age>13.:_stage(r,"return")
   "return":
    goal=Vector2(-1.2,0.)
    if r.distance< -1.17:
     _stage(r,"home")
     m.root.hide()
     continue
  var gap=Vector2(r.distance,r.offset)
  var next=gap.move_toward(goal,dt*(.82 if r.distance>1.5 else 1.1))
  r.distance=next.x
  r.offset=next.y
  m.root.visible=near
  if not near:continue
  z=r.z+r.offset
  p=Vector3(g.bank_at(z,west)+r.bank*r.distance,0.,z)
  var deep=g.river_depth(p.x,p.z)
  p.y=maxf(g.river_bed(p.x,p.z),-.225-1.27*m.profile.height/178.)
  m.root.position=p
  var motion=Vector3(r.bank*(next.x-gap.x),0.,next.y-gap.y)/dt
  var w=smoothstep(.80,1.24,deep)
  var stroke=motion-g.current_at(p)*w
  var yaw=atan2(-stroke.x,-stroke.z) if stroke.length()>.05 else -r.bank*PI*.5
  m.root.rotation.y=lerp_angle(m.root.rotation.y,yaw,1.-exp(-dt*6.))
  g.pose(m,dt,motion.length()*(1.-w))
  if w>.0:r.stroke.pose(g,dt,w,m,stroke.length(),g.wave_height(p,g.water_clock)+.225)
  elif r.phase in ["wash","rinse"]:
   # Scoop from below the surface, lift both cupped hands to the face.
   var a=fposmod(r.age/3.6,1.)
   var lift=smoothstep(.21,.52,a)*(1.-smoothstep(.69,.98,a))
   preload("res://mango_drape.gd").bend(g,m,.69*(1.-lift)+.08)
   for i in 2:
    var side=(i*2.-1.)*.094
    var face=m.head.to_global(Vector3(side,.025,-.167))
    var scoop=m.root.to_global(Vector3(side,0.,-.68))
    scoop.y=-.26
    g.reach_hand(m,i,scoop.lerp(face,lift))
  r.beat-=dt
  if deep>.07 and r.beat<=0.:
   var point=p-m.root.global_basis.z*.51
   g.water_mat.set_shader_parameter("visitor_a" if west else "visitor_b",Vector3(point.x,point.z,g.water_clock))
   r.beat=1.15 if w>.4 or motion.length()>.1 else 3.6
