extends RefCounted

# Unpowered travel. Units are metres, seconds and kilograms. Force and drag
# constants are game tuning for the village, not measured vehicle data.
const U=Vector3.UP
const Separation=preload("res://separation.gd")
const R=Vector3.RIGHT
const RADIUS=.355
const AXLES=1.13
const COMBINED_MASS=84.
var effort=0.
var backward=0.
var front_spin=0.
var coast_time=0.
var walking=0.
var pushing=0. # Side of the frame occupied by the walker.
var stride=0.
var check_box=BoxShape3D.new()
var query=PhysicsShapeQueryParameters3D.new()
var drift=0.
var sweep=0.
var float_pitch=0.
var float_roll=0.
var trim_velocity=0.
var heel_velocity=0.
var draw=0.

func _init():
 check_box.size=Vector3(.34,.69,1.79)
 query.shape=check_box
 query.collision_mask=1|2|4|16

func restore_bicycle(g,x=-4.43,z=8.6,yaw=0.):
 pushing=0.
 # A saved bicycle may coincide with a new driver or a changed roadside.
 # Test both tyres and allow the actor to emerge next to a clear frame.
 var home=Vector3(-4.43,0.,8.6)
 if not is_finite(x) or not is_finite(z) or not is_finite(yaw) or not g.in_region(x,z,1.1):
  x=home.x
  z=home.z
  yaw=0.
 var requested=Vector3(x,0,z)
 var places=[requested,home,Vector3(-4.44,0,6.9),Vector3(-4.3,0,12.9),Vector3(-4.1,0,14.6)]
 for p in places:
  var angle=yaw if p==requested else 0.
  var f=Basis(U,angle).z
  if not g.riding.dry(g,p+f*.94) or not g.riding.dry(g,p-f*.94):continue
  if not Separation.parking_clear(g,g.bicycle,"bike",p,angle):continue
  p.y=g.surface_height(p.x,p.z)+.03
  var slope=atan2(g.surface_height(p.x-f.x*.565,p.z-f.z*.565)-g.surface_height(p.x+f.x*.565,p.z+f.z*.565),AXLES)
  var axes=Basis(U,angle)*Basis(R,slope)
  query.transform=Transform3D(axes,p+axes.y*.495)
  if not g.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():continue
  g.bicycle.transform=Transform3D(axes,p)
  return true
 return false

func take_grip(g):
 if g.tea:
  g.message("Finish the tea first.")
  return
 var first=-1. if g.bicycle.to_local(g.actor.position).x<=0. else 1.
 for side in [first,-first]:
  var p=g.bicycle.to_global(Vector3(side*.62,0.,-.10))
  p.y=g.surface_height(p.x,p.z)+.045
  if not g.riding.dry(g,p) or g.actor.test_move(g.actor.transform,p-g.actor.position):continue
  if g.cast.any(func(m):return m!=g.hero and m.root.visible and m.root.global_position.distance_squared_to(p)<.38):continue
  pushing=side
  g.actor.position=p
  g.actor.velocity=Vector3.ZERO
  g.heading=g.bicycle.rotation.y
  g.hero.root.rotation.y=g.heading
  g.fork.rotation.y=0.
  g.speed=0.
  return
 g.message("Move beside the bicycle on clear ground.")

func push(g,dt,move):
 var turn=-move.x*dt*1.45
 var course=g.heading+turn
 var axes=Basis(U,course)
 var step=-axes.z*move.y*dt*(1.32 if move.y>0 else .76)
 var old=g.actor.position
 var offset=axes*Vector3(.62*pushing,0.,-.10)
 var centre=g.bicycle.position+step
 var target=centre+offset
 var half=axes.z*.565
 var front=g.surface_height(centre.x-half.x,centre.z-half.z)
 var rear=g.surface_height(centre.x+half.x,centre.z+half.z)
 var slope=atan2(front-rear,AXLES)
 centre.y=(front+rear)*.5+.03
 g.speed=0.
 g.actor.velocity=Vector3.ZERO
 if move.is_zero_approx():return
 if not g.riding.dry(g,target) or not bike_clear(g,centre,course,slope,true):return
 var v=(target-old)*Vector3(1,0,1)/dt
 g.actor.velocity=g.presence.walk(g,v,dt)-U*.64
 g.actor.move_and_slide()
 if ((g.actor.position-target)*Vector3(1,0,1)).length()>.003:
  g.actor.position=old
  g.actor.velocity=Vector3.ZERO
  return
 g.speed=(g.actor.position-old).length()/dt
 g.heading=course
 g.hero.root.rotation.y=course
 g.bicycle.transform=Transform3D(axes*Basis(R,slope),centre)
 g.fork.rotation.y=move_toward(g.fork.rotation.y,-move.x*.38,dt*3.)
 g.spoke_angle=fposmod(g.spoke_angle+step.dot(axes.z)/RADIUS,TAU)
 for wheel in g.wheels:wheel.basis=Basis(R,g.spoke_angle)
 if g.gaze_return<=0.:g.yaw=lerp_angle(g.yaw,course,1.-exp(-dt*3.7))

func mount_cycle(g):
 pushing=0.
 effort=0.
 backward=0.
 coast_time=0.
 walking=0.
 stride=0.
 front_spin=g.spoke_angle
 g.bike_angle=g.fork.rotation.y
 g.actor.velocity=Vector3.ZERO

func tie():
 sweep=0.
 drift=0.
 trim_velocity=0.
 heel_velocity=0.
 float_roll=0.
 float_pitch=0.
 draw=0.

func travel(g,dt,move,braking):
 if g.mode=="boat":
  paddle(g,dt,move,braking)
 else:
  ride(g,dt,move,braking)

# Wheel force is limited by both the rider's peak torque and power.
# Braking and steering share a friction budget. Gravity acts independently.
func rolling(v,dt,pedal,brake,grade,grip,corner,road):
 var limit=sqrt(maxf(.01,grip*grip-corner*corner))
 var work=minf(365.,780./maxf(1.,v))*pedal
 var roll=(.012 if road else .033)*9.81
 var drag=.39*v*absf(v)
 var driving=clampf((work-drag)/COMBINED_MASS,-limit,limit)
 var acceleration=driving-9.81*sin(grade)
 var speed=move_toward(v+dt*acceleration,0.,dt*(roll+(limit if brake else 0.)))
 return clampf(speed,-1.05,13.)

func bike_clear(g,origin,course,grade,led=false):
 var previous=g.bicycle.position if led else g.actor.position
 var contact={}
 if not Separation.passage(g,g.bicycle,"bike",origin,course,previous,g.heading,.035,contact):
  if not led and g.get("incidents"):
   contact.velocity=-g.bicycle.basis.z*g.speed
   g.incidents.committed(g,"bike","bike",g.bicycle.get_node("Bike"),contact.reason,contact)
  return false
 var turn=Basis(U,course)
 var fore=-turn.z
 var frame=turn*Basis(R,grade)
 for offset in [-.86,.86]:
  var wheel=origin+fore*offset
  if not g.riding.dry(g,wheel):return false
 query.transform=Transform3D(frame,origin+frame.y*.495)
 var world=g.get_world_3d().direct_space_state
 if not world.intersect_shape(query,1).is_empty():
  # Allow recovery if a traffic body has already pulled into a wheel.
  query.transform=Transform3D(frame,previous+frame.y*.495)
  if world.intersect_shape(query,1).is_empty():
   if not led and g.get("incidents"):g.incidents.small_wall(g,"bike",g.bicycle.get_node("Bike"),-g.bicycle.basis.z*g.speed,origin,frame,query.shape,g.actor)
   return false
 for i in range(1,g.cast.size()):
  var person=g.cast[i].root
  if not person.visible or person.position.distance_squared_to(origin)>3.:continue
  var delta=turn.transposed()*(person.position-origin)
  if absf(delta.x)<.45 and absf(delta.z)<1.115 and absf(delta.y)<1.:
   if origin.distance_squared_to(person.position)<previous.distance_squared_to(person.position):
    if not led and g.get("incidents"):g.incidents.committed(g,"bike","bike",g.bicycle.get_node("Bike"),"Pedestrian",{"other":person,"velocity":-g.bicycle.basis.z*g.speed})
    return false
 return true

func ride(g,dt,move,braking):
 var frame=g.bicycle.get_node("Bike")
 if frame.has_meta(&"walker_brake"):
  braking=true
  move.y=0.
  if absf(g.speed)<.05:frame.remove_meta(&"walker_brake")
 var start=g.actor.position
 var forward=Vector3(-sin(g.heading),0,-cos(g.heading))
 var half=forward*(AXLES*.5)
 var fy=g.surface_height(start.x+half.x,start.z+half.z)
 var ry=g.surface_height(start.x-half.x,start.z-half.z)
 var grade=atan2(fy-ry,AXLES)
 var road=g.road_distance(start.x,start.z)<2.96
 var mu=(.69 if road else .55)*(1.-.35*clampf(g.weather_amount,0.,1.))
 var rear_drop=g.wheels[0].get_meta(&"tyre_drop",0.)
 var front_drop=g.wheels[1].get_meta(&"tyre_drop",0.)
 var grip=9.81*mu*cos(grade)*(1.-.32*(smoothstep(0.,.025,front_drop)+smoothstep(0.,.025,rear_drop)))
 var v=g.speed
 var prev=g.heading
 var held=move.y<-.1 and not braking
 var brake=braking or (held and v>.01)
 if held and v<=.05:backward+=dt
 else:backward=0.
 var push=backward>.23
 var request=move.y>.1 and not brake and v>=0.
 effort=move_toward(effort,1. if request else 0.,dt*(7. if request else 12.))
 if not request:coast_time=0.
 else:coast_time+=dt
 # Let a short launch effort taper into a sustainable cruise.
 var output=effort*(1.-.56*smoothstep(1.,3.8,coast_time))
 var steering=minf(.58,atan(.8*grip*AXLES/maxf(1.,v*v)))
 g.bike_angle=move_toward(g.bike_angle,-signf(move.x)*steering,dt*2.45)
 var curve=clampf(tan(g.bike_angle)/AXLES,-.87*grip/maxf(1.,v*v),.87*grip/maxf(1.,v*v))
 var corner=v*v*curve
 var next=rolling(v,dt,output if request else 0.,brake,grade,grip,corner,road)
 if push:next=move_toward(v,-.87,dt*clampf(1.65+grade*2.,.62,2.2))
 elif v<0.:next=move_toward(v,0.,dt*(grip if braking else 2.42))
 elif next<0. or (v<.02 and not request):next=0.
 var distance=.5*(v+next)*dt
 var turn=distance*curve
 var course=wrapf(prev+turn,-PI,PI)
 var mid=Basis(U,prev+turn*.5)
 var step=-mid.z*distance+(forward+Basis(U,course).z)*(-AXLES*.5)
 if absf(distance)>.000001 and not bike_clear(g,start+step*cos(grade),course,grade):
  next=v*frame.get_meta(&"walker_retained",0.)
  if frame.has_meta(&"walker_retained"):frame.remove_meta(&"walker_retained")
  course=prev
  step=Vector3.ZERO
  if g.left<.01:g.message("Path blocked. Hold S to walk back.",1.5)
 g.speed=next
 g.actor.velocity=step/maxf(.0001,dt)-U*(1. if g.actor.is_on_floor() else 4.)
 g.actor.move_and_slide()
 g.avoid_bus(start)
 if g.actor.is_on_wall():g.speed=0.
 if g.actor.position.y< -2.5:
  g.rescue()
  return
 if not Separation.passage(g,g.bicycle,"bike",g.actor.position,course,start,prev):
  g.actor.position=start
  g.speed=0.
 if g.actor.position.x< -7.05 and g.actor.position.x> -15.45 and absf(g.actor.position.z-23.)<4.7:
  g.actor.position=start
  g.speed=0.
  if g.left<.01:g.message("Leave the bicycle outside the veranda.")
 # Roll only as far as the contact points have travelled. When coasting
 # the 20T freewheel clicks past the chain and the 48T crank stays still.
 var actual=(g.actor.position-start).dot(-mid.z)/maxf(.74,cos(grade))
 if absf(actual)>.00001:g.heading=course
 g.spoke_angle=fposmod(g.spoke_angle-actual/(RADIUS-rear_drop),TAU)
 front_spin=fposmod(front_spin-actual/((RADIUS-front_drop)*cos(g.bike_angle)),TAU)
 if request or actual<0.:g.crank=fposmod(g.crank-actual/RADIUS*20./48.,TAU)
 walking=move_toward(walking,1. if push or g.speed<0 else 0.,dt*5.5)
 stride=fposmod(stride-minf(actual,0.)*TAU/.83,TAU)
 g.bicycle.position=g.actor.position
 g.bicycle.rotation.y=g.heading
 g.bicycle.rotation.x=lerpf(g.bicycle.rotation.x,grade,1.-exp(-dt*14.))
 var lean=atan(corner/9.81)*smoothstep(.27,1.6,absf(g.speed))
 g.bicycle.rotation.z=lerpf(g.bicycle.rotation.z,clampf(lean,-.406,.406),1.-exp(-dt*8.5))
 g.fork.rotation.y=g.bike_angle
 g.wheels[0].basis=Basis(R,g.spoke_angle)
 g.wheels[1].basis=Basis(R,front_spin)
 if g.gaze_return<=0.:g.yaw=lerp_angle(g.yaw,g.heading,1.-exp(-dt*3.7))
 g.hero.root.rotation.y=g.heading


# When a rider walks a roadster back, slide off the saddle. Alternate
# planted feet in relation to the actual distance travelled, not wall time.
func foot(g,index):
 var phase=stride+index*PI
 var back=.138*cos(phase)
 var point=g.bicycle.to_global(Vector3((index*2.-1.)*.259,.0,-.018+back))
 point.y=g.surface_height(point.x,point.z)+.081+.064*maxf(0.,-sin(phase))
 return point

# A canoe's momentum has both surge and sway components. Changing the
# heading rotates the velocity into new hull axes before applying the next
# stroke. Crossflow drag kills most sideslip in a few boat lengths.
func water_forces(g,tick,move,braking,loaded):
 var mass=201. if loaded else 143.
 var straight=0. if braking else move.y
 var side=-move.x
 var request=straight
 if absf(side)>.01 and absf(request)<.01:request=.68
 if braking and absf(g.speed)>.07:request=-signf(g.speed)*.77
 if is_zero_approx(g.pull) and request!=0.:g.stroke_phase=PI if request<0. else 0.
 g.pull=move_toward(g.pull,0. if g.pull*request<0. else request,tick*4.1)
 var cycle=signf(g.pull)*(2.32+2.22*absf(g.pull)+.93*smoothstep(1.,3.3,absf(g.speed)))
 g.stroke_phase=fposmod(g.stroke_phase+tick*cycle,TAU)
 var u=g.stroke_phase/TAU
 var power=smoothstep(.132,.19,u)*(1.-smoothstep(.432,.49,u))
 var blade_load=power*smoothstep(.24,.54,absf(g.pull))
 var push=g.pull*blade_load*(1020. if g.pull>0. else 655.)*(1.-.57*smoothstep(1.6,3.3,g.speed*signf(g.pull)))
 if straight*g.pull<=0.:push=0.
 if braking:
  # Holding the blade broadside also slows the hull between strokes.
  g.speed=move_toward(g.speed,0.,tick*(255.+590.*blade_load+37.*g.speed*g.speed)/mass)
 var drag=g.speed*(11.+12.*absf(g.speed))*(1.1 if loaded else 1.)
 g.speed=clampf(g.speed+tick*(push-drag)/mass,-3.2,4.7)
 # A loaded stern increases yaw inertia and the opposing force on the hull.
 var moment=(474. if loaded else 395.)
 var torque=side*blade_load*(2200. if absf(straight)<.1 else 2030.)
 var damping=520.+95.*absf(g.speed)+320.*absf(g.boat_yaw)
 g.boat_yaw+=tick*(torque-damping*g.boat_yaw)/moment
 g.boat_yaw=clampf(g.boat_yaw,-1.22,1.22)
 drift/=1.+tick*(235.+365.*absf(drift)+99.*absf(g.speed))/mass
 draw=lerpf(draw,side,1.-exp(-tick*6.))
 sweep=blade_load
 return push

func water_motion(g,step,loaded):
 var p=g.canoe.position
 var delta=g.boat_yaw*step
 var course=wrapf(g.heading+delta,-PI,PI)
 var f=-Basis(U,g.heading).z
 if absf(delta)>.000001:
  if g.can_float(p,course):
   g.heading=course
   f=-Basis(U,course).z
   var surge=g.speed
   g.speed=surge*cos(delta)-drift*sin(delta)
   drift=surge*sin(delta)+drift*cos(delta)
  else:
   # The end of the hull touched a bank or jetty. Allow a short lateral
   # reaction, so the end can pivot around contact without a warp inland.
   var reaction=signf(28.75+g.reach_offset(p.z)-p.x)*minf(.82,absf(g.boat_yaw)*2.4)
   var inward=R*reaction*step
   if g.can_float(p+inward,course):
    p+=inward
    g.heading=course
    f=-Basis(U,course).z
   elif g.can_float(p+inward,g.heading):p+=inward
   g.boat_yaw*=.65
 var right=f.cross(U)
 var along=f.z*g.speed*signf(p.z)
 if absf(p.z)>g.CHANNEL_LIMIT-20. and along>0.:
  g.speed=move_toward(g.speed,0.,step*7.*smoothstep(g.CHANNEL_LIMIT-20.,g.CHANNEL_LIMIT-3.,absf(p.z)))
  if not g.near_end:g.message("Float barrier ahead. Turn around or back away.",4.)
 g.near_end=absf(p.z)>g.CHANNEL_LIMIT-20.
 # Paddle forces and drag use speed through water. Add downstream flow
 # exactly once for the bank collision sweep and subtract it on contact.
 var current=g.current_at(p)
 var velocity=f*g.speed+right*drift+current
 var candidate=p+velocity*step
 if g.can_float(candidate,g.heading):
  p=candidate
 else:
  # A bow hitting a sloping shoal at a glancing angle slides along it.
  # Project velocity onto increasingly steep bank tangents. Check the
  # entire loaded hull after each projection, including the trailing end.
  var flow=signf(28.75+g.reach_offset(p.z)-p.x)
  var resolved=false
  if absf(velocity.z)>.012 and velocity.x*flow>-.72*absf(velocity.z):
   for slope in [.15,.32,.54,.78,1.08]:
    var along_bank=Vector3(slope*flow,0.,signf(velocity.z)).normalized()
    var glide=along_bank*maxf(0.,velocity.dot(along_bank))
    var hit=p+glide*step
    if g.can_float(hit,g.heading):
     p=hit
     velocity=glide
     resolved=true
     break
  if not resolved:
   var slide=p+Vector3(0,0,velocity.z*step)
   if g.can_float(slide,g.heading):
    p=slide
    velocity.x=0.
   else:
    slide=p+Vector3(velocity.x*step,0,0)
    if g.can_float(slide,g.heading):
     p=slide
     velocity.z=0.
    else:velocity=Vector3.ZERO
  velocity-=current
  g.speed=velocity.dot(f)*.99
  drift=velocity.dot(right)*.85
 g.canoe.position=p

func paddle(g,dt,move,braking):
 var loaded=g.passengers.chosen and g.passengers.chosen.kind=="boat"
 var slices=maxi(1,ceili(minf(dt,1.)*90.))
 var tick=minf(dt,1.)/slices
 var wave=g.water_clock*2.7+g.canoe.position.z*.34
 for i in slices:
  var push=water_forces(g,tick,move,braking,loaded)
  water_motion(g,tick,loaded)
  # Hydrostatic restoring moments on the trim and heel axes.
  var trim=.013*cos(wave)-.000015*push+(.009 if loaded else 0.)
  var roll=.027*sin(wave*.7)+.017*g.boat_yaw*g.speed-.016*sweep
  var k=26. if loaded else 36.
  trim_velocity+=tick*(k*(trim-float_pitch)-7.3*trim_velocity)
  heel_velocity+=tick*(k*(roll-float_roll)-6.5*heel_velocity)
  float_pitch+=trim_velocity*tick
  float_roll+=heel_velocity*tick
 var p=g.canoe.position
 p.y=lerpf(p.y,g.wave_height(p,g.water_clock)+.144-(.024 if loaded else 0.),1.-exp(-dt*11.))
 g.canoe.position=p
 g.canoe.rotation=Vector3(float_pitch,g.heading,float_roll)
 g.actor.position=g.canoe.to_global(U*.33)
 g.hero.root.rotation.y=g.heading
 if g.crossing_at(p.x,p.z) or g.crossing_at(p.x,p.z-2.5) or g.crossing_at(p.x,p.z+2.5):
  g.pitch=move_toward(g.pitch,.115,dt*2.4)
 if g.camera_free<=0.:g.yaw=lerp_angle(g.yaw,g.heading+.32,1.-exp(-dt*3.))
 g.camera_free=maxf(0.,g.camera_free-dt)

