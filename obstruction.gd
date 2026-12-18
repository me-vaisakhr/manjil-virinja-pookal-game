extends RefCounted
# A single roadside assistance job, claimed by the first driver who has
# come to a safe stop. All locations stay in world metres. Never relocate
# a rider, someone else's powered vehicle or a bicycle in a player's hands.
const Hull=preload("res://separation.gd")
const Cab=preload("res://cab_driver.gd")
const Identity=preload("res://identity.gd")
const Hinge=preload("res://hinge.gd")
const Step=preload("res://stepin.gd")
const Stairs=preload("res://bus_steps.gd")
const U=Vector3.UP
const R=Vector3.RIGHT
const BIKE=Vector2(.37,.99)
const WALK=Vector2(.28,.28)
const NAME={"exit":"Getting out to clear the road","walk":"Walking to the bicycle","grip":"Taking hold of the bicycle","carry":"Moving the bicycle to the verge","park":"Setting the bicycle down","return":"Walking back to the cab","enter":"Getting back in"}
var owner={}
var helper={}
var art
var name0=""
var phase=""
var elapsed=0.
var coach=false
var entry=Vector3.ZERO
var seat=Vector3.ZERO
var duration=0.
var hinge={}
var scale0=1.
var plan={}
var trail=[]
var original=Transform3D()
var expected=Transform3D()
var facing=0.
var paused=0.
var done=0
var grip_error=0.
var cooldown=0.
var stage_speed=0.
var grid={}
var origin_car=Transform3D()

func busy():return not owner.is_empty()
func notice():
 if not busy():return ""
 return name0+"   ·   "+owner.clear_action

func _change(state):
 phase=state
 elapsed=0.
 paused=0.
 stage_speed=0.
 owner.clear_action=NAME[state]

func observe(brain):
 if not busy():return
 if helper.root.visible:brain.add(helper.root,WALK,0.,0.,true,false,name0)

func _point(g,p):
 p.y=g.surface_height(p.x,p.z)+.017
 return p

func _flat(p):return Vector2(p.x,p.z)
func _dir(axis):return Vector3(axis.x,0.,axis.z).normalized()
func _on_land(g,p):
 return g.riding.dry(g,p) and g.room_for(p)==""

func _clear(brain,p,axis,h,skip_bike=true,skip_car=false,static_check=true):
 var a=_flat(p)
 var x=_flat(axis).normalized()
 var radius=h.length()+.032
 if static_check:
  var cell=Vector2i(floori(a.x*.125),floori(a.y*.125))
  for obj in grid.get(cell,[]):
   if obj[3] and obj[3].disabled:continue
   if Hull.overlaps(a,x,h,obj[0],Vector2.RIGHT,obj[1],.03):return false
 for other in brain.neighbours_point(a,radius+6.):
  if skip_car and other.body==owner.body:continue
  if other.role=="bicycle" and skip_bike:continue
  if helper and other.body==helper.root:continue
  if a.distance_squared_to(other.p)>(radius+other.r)*(radius+other.r):continue
  if Hull.overlaps(a,x,h,other.p,x if other.person else other.x,other.h,.022):return false
 return true

func _roadside(g,p,along):
 # Test the rear wheel, handlebars and front wheel, not just the kickstand.
 for k in [-.98,0.,.98]:
  var end=p+along*k
  if g.road_distance(end.x,end.z)<3.99 or g.crossing_at(end.x,end.z) or not _on_land(g,end):return false
  if absf(g.surface_height(end.x,end.z)-p.y)>.235:return false
 return true

func _ground_bike(g,p):
 var side=_dir(original.basis.x)
 var axis=side.cross(U)
 var fore=p-axis*.565
 var rear=p+axis*.565
 var a=g.surface_height(fore.x,fore.z)
 var b=g.surface_height(rear.x,rear.z)
 p.y=(a+b)*.5+.03
 return Transform3D(Basis(side,U,axis)*Basis(R,atan2(a-b,1.13)),p)

func _push_path(g,brain,dest,handle):
 var start=original.origin
 var count=ceili(start.distance_to(dest)/.22)
 var prev=start
 for i in range(0,count+1):
  var point=start.lerp(dest,i/float(count))
  var frame=_ground_bike(g,point)
  var next=frame.origin
  var hand=next+handle
  if absf(next.y-prev.y)>.138 or absf(frame.basis.z.y)>.23:return false
  if not _on_land(g,hand) or not _on_land(g,next-frame.basis.z*.93) or not _on_land(g,next+frame.basis.z*.93):return false
  if absf(g.surface_height(hand.x,hand.z)-next.y)>.19:return false
  if not _clear(brain,next,frame.basis.x,BIKE) or not _clear(brain,hand,R,WALK):return false
  prev=next
 return true

func _leg(g,brain,a,b,near_cycle=false,doorway=false,bike_at=original):
 var steps=maxi(1,ceili(a.distance_to(b)/.19))
 var prev=a
 for i in range(0,steps+1):
  var p=_point(g,a.lerp(b,i/float(steps)))
  if not _on_land(g,p) or absf(prev.y-p.y)>.128:return false
  if not _clear(brain,p,R,WALK,near_cycle,doorway):return false
  if near_cycle:
   var local=bike_at.affine_inverse()*p
   if absf(local.x)<.395 and absf(local.z)<1.08:return false
  prev=p
 return true

func _walk_path(g,brain,handle):
 var loc=art.to_local(entry)
 var me=brain.by_body[owner.body]
 var edge=(me.h.x+.47)*signf(loc.x)
 var side=_point(g,art.to_global(Vector3(edge,loc.y,loc.z)))
 var nose=_point(g,owner.body.position+_dir(art.global_basis.z)*((4.52 if coach else Hull.ENVELOPE[owner.model].z)+.64)+_dir(art.global_basis.x)*edge)
 if not _leg(g,brain,entry,side,false,true) or not _leg(g,brain,side,nose):return []
 var lift=_point(g,original.origin+handle)
 if _leg(g,brain,nose,lift,true):return [entry,side,nose,lift]
 var axis=_dir(original.basis.z)
 for sign0 in [-1.,1.]:
  var corner=_point(g,lift+axis*(1.38*sign0))
  if _leg(g,brain,nose,corner,true) and _leg(g,brain,corner,lift,true):return [entry,side,nose,corner,lift]
 return []

func _way_back(g,brain,frame,handle):
 # A bicycle carried across the verge can finish between its helper and
 # their cab. Do not retrace the carry through either of the parked wheels.
 var start=_point(g,frame.origin+handle)
 var target=_point(g,original.origin+handle)
 if _leg(g,brain,start,target,true,false,frame):return [target]
 for sign0 in [-1.,1.]:
  var rim=_dir(frame.basis.z)*sign0*1.42
  var a=_point(g,start+rim)
  var b=_point(g,frame.origin+rim-handle)
  if not _leg(g,brain,start,a,true,false,frame):continue
  if _leg(g,brain,a,target,true,false,frame):return [a,target]
  if _leg(g,brain,a,b,true,false,frame) and _leg(g,brain,b,target,true,false,frame):return [a,b,target]
 return []

func _plan(g,brain):
 # Try the near verge first. Bias towards the side of the bicycle facing
 # the car, so the person needn't step across its frame to get a grip.
 var start=original.origin
 var along=_dir(original.basis.z)
 var side=_dir(original.basis.x)
 var outward=_dir(art.global_basis.x)
 var f=_dir(art.global_basis.z)
 if g.road_distance(start.x+outward.x,start.z+outward.z)<g.road_distance(start.x-outward.x,start.z-outward.z):outward=-outward
 var first=1. if (entry-start).dot(side)>0. else -1.
 var options=[]
 for sign0 in [first,-first]:
  var handle=side*sign0*.49-along*.012
  var route=_walk_path(g,brain,handle)
  if route:options.append({"handle":handle,"route":route,"sign":sign0})
 if options.is_empty():return {}
 for distance in [2.6,3.25,3.92,4.62,5.26,6.12,7.,8.]:
  for edge in [outward,-outward]:
   for advance in [0.,.47,-.41,.85]:
    var end=_point(g,start+(edge+f*advance)*distance)
    if not _roadside(g,end,along):continue
    for option in options:
     if _push_path(g,brain,end,option.handle):
      option.end=end
      option.frame=_ground_bike(g,end)
      option.back=_way_back(g,brain,option.frame,option.handle)
      if option.back:return option
 return {}

func _exit_safe(g,brain):
 # Keep the entire sweep free before unlatched doors move out into an
 # opposing lane. A bus conductor uses the passenger-side stairwell.
 var face=_dir(art.global_basis.x)
 var side=1. if coach else -1.
 var landing=_point(g,entry)
 if not _on_land(g,landing):return false
 if not _clear(brain,landing,face,WALK,false,true):return false
 if hinge:
  var hinge_point=hinge.hinge.global_position
  var extent=Vector2(.61,.64)
  var centre=hinge_point+face*side*.55-_dir(art.global_basis.z)*.39
  if not _clear(brain,centre,face,extent,false,true):return false
 return true

func _cabin(g,c):
 coach=c.get("coach",false)
 art=g.bus_art if coach else c.art
 var key=g.service_model if coach else c.model
 var local
 scale0=Cab.SCALE[key]
 seat=art.get_node("Conductor" if coach else "Driver").position
 hinge={}
 if coach:
  local=Vector3(2.47,0.,g.bus_entry(art))
  duration=10. if local.z<0. else 5.44
 elif c.kind=="auto":
  local=Vector3(-1.21,-.49,.229)
  duration=2.4
 else:
  if not art.has_node("FrontR"):return false
  var type="saloon" if c.kind=="taxi" else c.kind
  var curb=_point(g,art.to_global(Vector3(-1.42,-.49,seat.z)))
  var y=art.to_local(curb).y
  hinge=Hinge.plan(art,type,-1.,y,seat,scale0,2.82 if c.kind in ["matador","lorry"] else 2.21)
  local=hinge.start
  duration=hinge.duration
 entry=_point(g,art.to_global(local))
 return true

func _person(g):
 var profile=Cab.uniform(name0)
 profile.towel=false
 if coach:
  profile.shirt=Color("b29868")
  profile.bottom=4
  profile.hair=0
  profile.cloth=Color("846947")
 var seed0=g.rng.state
 helper=g.person(entry,profile.shirt,profile.cloth,0,false,0.,Identity.derive(profile))
 g.rng.state=seed0
 helper.pedestrian=false
 helper.holding_cup=true
 helper.attention=0.
 helper.root.name="RoadsideHelper"
 helper.root.hide()

func _visible(flag):
 if coach:
  for part in ["Conductor","ConductorChest","ConductorHead"]:art.get_node(part).visible=flag
 else:Cab.occupant(art,flag)
 helper.root.visible=not flag

func request(g,brain,c):
 if busy():return c.body==owner.body
 # A stop line can be nearer than the actual hazard. Only leave the cab
 # when the swept lane identifies the bicycle itself as the first obstacle.
 if cooldown>0. or c.reason not in ["bicycle","junction"] or absf(c.vel)>.015 or c.headway>4.65 or c.rollback>0.:return false
 if c.sees!=g.bicycle:return false
 if not g.has_method("bus_entry") or g.mode=="bike" or not g.bicycle.visible or not is_instance_valid(g.fork):return false
 if c.get("borrowed",false) or c.body.has_meta("borrowed") or not g.board.is_empty():return false
 if not c.get("coach",false) and (c.called or c==g.hailed or c.get("open",0.)>.01):return false
 if not brain.by_body.has(c.body):return false
 if _flat(g.actor.position).distance_to(_flat(g.bicycle.position))<1. and g.mode=="foot":return false
 if g.road_distance(g.bicycle.position.x,g.bicycle.position.z)>3.9:return false
 if not _cabin(g,c):return false
 if not g.walls.has_meta("district_grid"):
  var contact=preload("res://wheel_contact.gd").new()
  contact.g=g
  contact._map()
 grid=g.walls.get_meta("district_grid")
 owner=c
 original=g.bicycle.global_transform
 expected=original
 origin_car=c.body.global_transform
 plan=_plan(g,brain) if _exit_safe(g,brain) else {}
 if plan.is_empty():
  owner={}
  cooldown=1.
  return false
 c.clearing=true
 c.body.set_meta("clearing",true)
 g.bicycle.set_meta("clearing",true)
 name0="Jose" if coach else c.driver
 _person(g)
 c.vel=0.
 c.rollback=0.
 c.readout="clearing bicycle"
 if coach:g.bus_speed=0.
 trail=plan.route.duplicate()
 grip_error=0.
 _change("exit")
 if g.actor.position.distance_to(entry)<28.:g.message(name0+"   ·   I’ll move that bicycle to the verge.",3.4)
 return true

# While a door is open, protect the standing area with an ordinary
# pedestrian hull. It participates in the same swept checks as all walkers.
func _door(g,t,dt,out):
 helper.pedestrian=false
 var m=helper
 var local=art.to_local(entry)
 if coach:
  var open=smoothstep(.012,.092,t)*(1.-smoothstep(.873,.993,t))
  g.bus_panel(art,open)
  var progress=clampf((t-.095)/.774,0.,1.)
  var q=Stairs.progress(art,seat,progress)
  Stairs.place(g,m,art,local,seat,scale0,q,out,dt)
 elif not hinge.is_empty():
  Hinge.play(g,m,hinge,duration*(1.-t if out else t),out,dt)
 else:
  # The rickshaw's driver exits on the open right side at the front.
  # Place the feet relative to that opening rather than the rear bench.
  Step.place(g,m,art,local,seat,scale0,t,out,dt,"auto",-1.)
  var s=art.to_local(m.root.global_position)
  s.z+=(seat.z+.232)*smoothstep(.0,.25,t)*(1.-smoothstep(.40,.89,t))
  m.root.global_position=art.to_global(s)
 g.finish_clothes(m)

func _walk(g,p,turn_target,dt,speed):
 helper.pedestrian=true
 var v=turn_target
 v.y=0
 if v.length_squared()>.00001:
  facing=rotate_toward(facing,atan2(-v.x,-v.z),dt*5.7)
 helper.root.global_transform=Transform3D(Basis(U,facing),p)
 g.pose(helper,dt,speed)
 if helper.get("heels",false):g.contacts.emit(g,"shoe",p,-15.)
 g.finish_clothes(helper)

func _hands(g,p,dt,w,pace):
 # Face across the bicycle. One palm loops over the nearest rubber grip,
 # the opposite hand supports the leather saddle. This gives a short lift
 # instead of wheels skating sideways while in contact with the ground.
 var direction=-plan.handle.normalized()
 _walk(g,p,direction,dt,pace)
 var m=helper
 var pivot=m.hips.position
 var rotation0=Basis(R,-.207*w)
 var shift=Transform3D(rotation0,pivot-rotation0*pivot)
 m.body.transform*=shift
 for leg in m.legs:leg.transform=shift.inverse()*leg.transform
 m.head.rotation.x=-.31*w
 for i in 2:
  var front=(i==1)==(plan.sign>0.)
  var target=g.fork.to_global(Vector3(.324*plan.sign,.287,.132)) if front else g.bicycle.to_global(Vector3(.074*plan.sign,.945,.257))
  var arm=m.arms[i]
  var wish=m.hands[i].to_global(Vector3.DOWN*.052).lerp(target,w)
  var d=wish-arm.global_position
  arm.global_position+=d.normalized()*clampf(d.length()-.56,0.,.10)*w
  g.grasp(m,i,wish,w)
  if w>.997:grip_error=maxf(grip_error,target.distance_to(m.hands[i].to_global(Vector3.DOWN*.052)))
 g.finish_clothes(m)

func _finish(g,brain):
 if is_instance_valid(art):
  _visible(true)
  if coach:g.bus_panel(art,0.)
  elif not hinge.is_empty():hinge.hinge.rotation.y=0.
 g.cast.erase(helper)
 brain.by_body.erase(helper.root)
 helper.root.queue_free()
 helper={}
 if is_instance_valid(owner.body):owner.body.remove_meta("clearing")
 g.bicycle.remove_meta("clearing")
 owner.clearing=false
 owner.clear_action=""
 owner.readout="clear"
 owner.pause=0.
 owner.retry=0.
 owner.next_scan=0.
 owner.sees=null
 owner.resolve_for=null
 owner={}
 phase=""
 cooldown=.62

func _move(g,brain,dt):
 var p=helper.root.global_position
 var goal=trail[0]
 var difference=goal-p
 var desired=1.44 if trail.size()>1 else clampf(difference.length()*3.,.33,1.22)
 stage_speed=move_toward(stage_speed,desired,dt*3.7)
 var next=_point(g,p.move_toward(goal,stage_speed*dt))
 var near_door=goal.distance_to(entry)<1.45
 if not _clear(brain,next,R,WALK,true,near_door,false):
  paused+=dt
  _walk(g,p,difference,dt,0.)
  if paused>2.5:
   owner.clear_action="Waiting for a safe gap to pass"
   if paused-dt<=2.5 and p.distance_to(g.actor.position)<4.:g.message(name0+"   ·   Could you give me a little room?",3.)
  return
 paused=0.
 owner.clear_action=NAME[phase]
 _walk(g,next,difference,dt,p.distance_to(next)/maxf(dt,.001))
 if next.distance_to(goal)>.022:return
 trail.pop_front()
 if trail:return
 _change("grip" if phase=="walk" else "enter")

func _carry(g,brain,dt):
 var from=original.origin
 var to=plan.end
 var duration0=from.distance_to(to)/.68
 var portion=smoothstep(0.,1.,(elapsed+dt)/duration0)
 var next=_ground_bike(g,from.lerp(to,portion))
 var pos0=_point(g,next.origin+plan.handle)
 var p=helper.root.global_position
 if not _clear(brain,next.origin,next.basis.x,BIKE,true,false,false) or not _clear(brain,pos0,R,WALK,true,false,false):
  paused+=dt
  _hands(g,p,dt,1.,0.)
  if paused>2.:
   owner.clear_action="Waiting for a clear path to the verge"
   if paused-dt<=2. and p.distance_to(g.actor.position)<4.:g.message(name0+"   ·   Could you give me a little room?",3.)
  return
 paused=0.
 owner.clear_action=NAME[phase]
 elapsed+=dt
 next.origin+=U*.119
 g.bicycle.global_transform=next
 expected=next
 _hands(g,pos0,dt,1.,p.distance_to(pos0)/maxf(.0001,dt))
 if portion>=1.:_change("park")

func tick(g,brain,dt):
 cooldown=maxf(0.,cooldown-dt)
 if not busy():return
 # A player reset, save restore or explicit vehicle takeover wins.
 if not is_instance_valid(art) or not owner.body.visible or not owner.body.global_transform.is_equal_approx(origin_car) or g.mode=="bike" or not g.bicycle.global_transform.is_equal_approx(expected):
  if g.mode!="bike" and g.bicycle.global_transform.is_equal_approx(expected) and phase in ["grip","carry","park"]:g.bicycle.global_transform=_ground_bike(g,expected.origin)
  _finish(g,brain)
  return
 if phase!="carry":elapsed+=dt
 var out=phase=="exit"
 match phase:
  "exit","enter":
   if out and not helper.root.visible:_visible(false)
   var u=clampf(elapsed/duration,0.,1.)
   _door(g,1.-u if out else u,dt,out)
   if u>=1.:
    if out:
     facing=helper.root.rotation.y
     _change("walk")
    else:_finish(g,brain)
  "walk","return":_move(g,brain,dt)
  "grip","park":
   var up=phase=="grip"
   var t=clampf(elapsed/1.24,0.,1.)
   var u=t if up else 1.-t
   var point=original if up else plan.frame
   var ground=point.origin
   point.origin+=U*.119*smoothstep(.73,.998,u)
   expected=point
   g.bicycle.global_transform=point
   g.fork.rotation.y=move_toward(g.fork.rotation.y,0.,dt*1.45)
   _hands(g,_point(g,ground+plan.handle),dt,smoothstep(.30,.73,u),0.)
   if t>=1.:
    if up:_change("carry")
    else:
     trail=plan.route.duplicate()
     trail.reverse()
     trail.pop_front()
     trail=plan.back+trail
     done+=1
     _change("return")
     g.contacts.emit(g,"latch",g.bicycle.position,-14.)
     if g.actor.position.distance_to(entry)<28.:g.message(name0+"   ·   Your bicycle is safe at the side.",3.)
  "carry":_carry(g,brain,dt)
 if busy():
  var bike=brain.by_body.get(g.bicycle)
  if bike:bike.set_pose(g.bicycle.global_transform)
  var walker=brain.by_body.get(helper.root)
  if walker:walker.set_pose(helper.root.global_transform)
