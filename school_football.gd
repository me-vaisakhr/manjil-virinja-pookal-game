extends RefCounted
# Schoolyard match, three players per side. Local ground axes
# are X and Z in metres. The player team attacks to the right.
const HALF=Vector2(14.,9.)
const RADIUS=.108
const HOME=[Vector2(-.45,0.),Vector2(-4.3,3.5),Vector2(-12.8,0.),
 Vector2(.45,0.),Vector2(4.3,-3.5),Vector2(12.8,0.)]
const PERIOD=90.
const RED=0
const BLUE=3
var pos:Array=[]
var facing:Array=[]
var kick:Array=[]
var ball=Vector3.ZERO
var controlled=-1
var score=""
var hint=""
var finished=false
var result=""

var _rng=RandomNumberGenerator.new()
var _velocity:Array=[]
var _cool:Array=[]
var _human=false
var _wet=false
var _flight=Vector3.ZERO
var _owner=-1
var _last=0
var _held=0.
var _think=0.
var _goals=[0,0]
var _clock=0.
var _dead_time=0.
var _restart=-1
var _kickoff=false
var _returning=false
var _flash=0.
var _message=""
var _aim=Vector2.ZERO

func start(human:bool,wet:bool,seed_value:int):
 _rng.seed=seed_value
 _human=human
 _wet=wet
 _clock=PERIOD
 _goals=[0,0]
 finished=false
 result=""
 var side=RED if human or _rng.randf()<.5 else BLUE
 pos=[]
 facing=[]
 kick=[]
 _velocity=[]
 _cool=[]
 for i in 6:
  pos.append(_spot(i,side))
  facing.append(Vector2(_sign(i),0.))
  kick.append(0.)
  _velocity.append(Vector2.ZERO)
  _cool.append(0.)
 ball=Vector3(0.,RADIUS,0.)
 controlled=RED if _human else -1
 _aim=Vector2.ZERO
 _dead_time=0.
 _restart=-1
 _kickoff=false
 _returning=false
 _claim(side)
 _show("Attack right" if human else "Kick-off",1.3)
 _hud()

static func _sign(i:int)->float:
 return 1. if i<BLUE else -1.

static func _side(i:int)->int:
 return RED if i<BLUE else BLUE

static func _partner(i:int)->int:
 return _side(i)+1-i%3

func _spot(i:int,side:int)->Vector2:
 var p=HOME[i]
 if i==BLUE-side:p.x*=(3.8/.45)
 return p

func _show(line:String,duration:float):
 _message=line
 _flash=duration

func _hud():
 var t=ceili(_clock)
 score="%d – %d   ·   %d:%02d"%[_goals[0],_goals[1],t/60,t%60]
 if finished:hint="Full time"
 elif _flash>0.:hint=_message
 elif _restart>=0:hint="Kick-off" if _kickoff else "Fetching ball"
 elif _human:
  if _owner==controlled:hint="Shoot · Pass"
  elif _owner==2:hint="Find space"
  else:hint="Tackle · Switch"
 else:hint="Rain football" if _wet else "Three a side"

func _claim(i:int):
 _owner=i
 _last=i
 _held=0.
 _think=_rng.randf_range(.24,.64)
 _flight=Vector3.ZERO
 if _human and i<2:controlled=i

func _release(i:int,target:Vector2,speed:float,loft:float):
 var dir=pos[i].direction_to(target)
 if dir.is_zero_approx():dir=Vector2(_sign(i),0.)
 facing[i]=dir
 kick[i]=1.
 _cool[i]=.35
 _last=i
 _owner=-1
 ball=Vector3(pos[i].x+dir.x*.42,RADIUS,pos[i].y+dir.y*.42)
 _flight=Vector3(dir.x*speed,loft,dir.y*speed)

func _pass(i:int):
 var mate=_partner(i)
 if i%3==2:
  var first=_side(i)
  mate=first if _room(first)>_room(first+1) else first+1
 var d=pos[i].distance_to(pos[mate])
 var target=pos[mate]+_velocity[mate]*minf(.68,d/14.)
 _release(i,target.clamp(-HALF+.6*Vector2.ONE,HALF-.6*Vector2.ONE),clampf(6.+.45*d,7.,14.),1.1 if d>8. else .5)
 if _human and mate<2:controlled=mate

func _shoot(i:int):
 var depth=14.-pos[i].x*_sign(i)
 var corner=0.
 if i==controlled:
  # Up / down picks a corner. A straight shot still aims at the mouth.
  corner=_aim.y*1.51+_rng.randf_range(-.12,.12)
 else:
  var keeper=BLUE-_side(i)+2
  corner=(-1. if pos[keeper].y>.0 else 1.)*_rng.randf_range(.48,1.88)
  corner+=_rng.randf_range(-.095,.095)*depth
 _release(i,Vector2(_sign(i)*14.,corner),_rng.randf_range(12.,15.),clampf(depth*.47,1.15,4.2))

func _room(i:int)->float:
 var d=INF
 for j in range(BLUE-_side(i),BLUE-_side(i)+3):
  d=minf(d,pos[i].distance_to(pos[j]))
 return d

func _nearest(team:int,point:Vector2)->int:
 return team if pos[team].distance_squared_to(point)<pos[team+1].distance_squared_to(point) else team+1

func _challenge(i:int):
 if _cool[i]>0.:return
 var target=Vector2(ball.x,ball.z)
 if _owner>=0:target=pos[_owner]
 var distance=pos[i].distance_to(target)
 _cool[i]=.72
 kick[i]=.9
 if distance>1.24 or ball.y>.88:return
 if _owner>=0:
  if _side(i)==_side(_owner):return
  _cool[_owner]=.46
 _claim(i)

func _think_ahead():
 if _owner<0 or _owner==controlled or _think>0.:return
 var i=_owner
 _think=_rng.randf_range(.16,.39)
 if i%3==2:
  _pass(i)
  return
 var distance=pos[i].distance_to(Vector2(_sign(i)*HALF.x,0.))
 if distance<_rng.randf_range(5.,9.) or _held>4.8:
  _shoot(i)
  return
 var teammate=_partner(i)
 var crowded=_room(i)<2.5
 if (_held>.64 and crowded and _room(teammate)>1.45) or (_held>1.9 and _rng.randf()<.36):
  _pass(i)

func _target(i:int,point:Vector2)->Vector2:
 var s=_sign(i)
 var team=_side(i)
 var moving_to=point+Vector2(_flight.x,_flight.z)*.17
 var forward=point.x*s
 if i%3==2:
  # Keepers cover the near post and come out for loose balls in the box.
  if _owner==i:return pos[i]
  if _owner==-1 and forward< -10. and absf(point.y)<3.5:return point
  var push=clampf((11.+forward)*.08,0.,1.4)
  return Vector2(s*(-12.93+push),clampf(moving_to.y*(.35 if forward< -5. else .2),-1.55,1.55))
 if i==_owner:
  var opponent=_nearest(BLUE-team,point)
  var lane=point.y*.26
  if _room(i)<3.3:lane=point.y+(-2. if pos[opponent].y>=point.y else 2.)
  return Vector2(s*minf(13.,forward+3.),clampf(lane,-5.,5.))
 if _owner>=0 and _side(_owner)==team:
  # Offer a diagonal through ball rather than following the carrier.
  var z=-3.3 if point.y>=0. else 3.3
  return Vector2(s*clampf(forward+3.,-6.,10.5),z)
 if i==_nearest(team,moving_to):
  if _owner>=0:
   if _held>.38 and _cool[i]<=0. and pos[i].distance_to(pos[_owner])<.99:
    # A missed tackle leaves its challenger recovering for a few steps.
    if _rng.randf()<(.51 if _wet else .58):_challenge(i)
    else:
     _cool[i]=.72
     kick[i]=.75
   return point
  return moving_to
 var other=_nearest(BLUE-team,point)
 var mark=pos[_partner(other)]
 return Vector2(s*clampf(forward-4.,-10.6,4.),clampf(mark.y*.67+point.y*.14,-5.,5.))

func _move(dt:float,stick:Vector2):
 var point=Vector2(ball.x,ball.z)
 for i in 6:
  var intent=stick
  if _restart>=0:
   var target=pos[i]
   if _kickoff:target=_spot(i,_side(_restart))
   if i==_restart and not _returning:target=point
   intent=(target-pos[i]).limit_length(.68)/.68
  elif i!=controlled:
   var target=_target(i,point)
   intent=(target-pos[i]).limit_length(.68)/.68
  var pace=4.65 if i!=_owner else 4.07
  if i%3==2:pace=4.15
  if i==controlled:pace+=.54
  if _restart>=0:pace=5.2
  if _wet:pace*=.91
  _velocity[i]=_velocity[i].move_toward(intent*pace,dt*(12. if _wet else 18.))
  pos[i]+=_velocity[i]*dt
  if kick[i]<.56:
   var look=_velocity[i] if _velocity[i].length_squared()>.08 else point-pos[i]
   if _owner==i and _velocity[i].length_squared()<.08:look=Vector2(_sign(i),0.)
   if i%3==2 and _owner!=i:look=point-pos[i]
   if not look.is_zero_approx():facing[i]=Vector2.from_angle(rotate_toward(facing[i].angle(),look.angle(),dt*10.))
 # Separate bodies independently of who owns the ball.
 for i in 6:
  for j in range(i+1,6):
   var gap=pos[i]-pos[j]
   if gap.length_squared()>=.64:continue
   var axis=Vector2.RIGHT if gap.is_zero_approx() else gap.normalized()
   var push=axis*(.8-gap.length())*.5
   pos[i]+=push
   pos[j]-=push
  var edge=HALF-Vector2.ONE*.48
  pos[i]=pos[i].clamp(-edge,edge)

# The nearest taker jogs to a dead ball. After a goal the conceding
# keeper rolls it back to the centre while the teams take up formation.
func _dead_ball(i:int,goal:bool,line:String):
 _restart=i
 _kickoff=goal
 _returning=false
 _dead_time=0.
 _flight=Vector3.ZERO
 _show(line,1.55 if goal else .85)

func _resume(dt:float):
 _dead_time+=dt
 _move(dt,Vector2.ZERO)
 var point=Vector2(ball.x,ball.z)
 var taker=_restart
 if _returning:
  ball=ball.move_toward(Vector3(0.,RADIUS,0.),dt*7.5)
  taker=_side(_restart)
  if _human:controlled=RED
  if point.length()>.13:return
  if pos[taker].distance_to(point)>1. and _dead_time<5.:return
 else:
  ball.y=maxf(RADIUS,ball.y-dt*5.)
  # A crowded touchline can block direct access to the ball.
  if pos[taker].distance_to(point)>1.02 and _dead_time<4.:return
  if _dead_time<.46:return
  if _kickoff:
   _returning=true
   kick[taker]=1.
   facing[taker]=point.direction_to(Vector2.ZERO)
   return
 _restart=-1
 _claim(taker)
 if _kickoff:
  facing[taker]=Vector2(_sign(taker),0.)
  _show("Kick-off",.7)
 else:_pass(taker)

func _loose(dt:float):
 var prev=ball
 ball+=_flight*dt
 _flight.y-=9.81*dt
 if ball.y<=RADIUS:
  ball.y=RADIUS
  _flight.y=-_flight.y*(.29 if _wet else .5) if _flight.y< -1. else 0.
  var rolled=Vector2(_flight.x,_flight.z).move_toward(Vector2.ZERO,(3.8 if _wet else 2.5)*dt)
  _flight.x=rolled.x
  _flight.z=rolled.y
 # Interpolate the crossing so a long tick cannot turn a near miss into a goal.
 if absf(ball.x)>=HALF.x:
  var side=RED if ball.x>0. else BLUE
  var cross=prev.lerp(ball,inverse_lerp(prev.x,ball.x,signf(ball.x)*HALF.x))
  if absf(cross.z)+RADIUS<2. and cross.y+RADIUS<1.95:
   _goals[side/3]+=1
   _dead_ball(BLUE-side+2,true,"Goal!")
  else:
   if _side(_last)==side:
    _dead_ball(BLUE-side+2,false,"Goal kick")
   else:
    # Small pitch rule. A defender deflection gives a short corner.
    _dead_ball(_nearest(side,Vector2(ball.x,ball.z)),false,"Corner")
  return
 if absf(ball.z)>=HALF.y:
  var edge=Vector2(ball.x,signf(ball.z)*(HALF.y-.1))
  var who=_nearest(BLUE-_side(_last),edge)
  _dead_ball(who,false,"Kick-in")
  return
 var ground=Vector2(ball.x,ball.z)
 var closest=-1
 var reach=INF
 for i in 6:
  var keeper=i%3==2
  if _cool[i]>.0 or ball.y>(1.55 if keeper else .83):continue
  var d=pos[i].distance_to(ground)
  var radius=.8 if keeper else (.54 if _flight.length()>10. else .72)
  if d<minf(radius,reach):
   closest=i
   reach=d
 if closest>=0:
  if closest%3==2 and _flight.length()>7.:_show("Saved!",.7)
  _claim(closest)

func _step(dt:float,stick:Vector2,action:bool,secondary:bool):
 _clock=maxf(0.,_clock-dt)
 _flash-=dt
 for i in 6:
  _cool[i]=maxf(.0,_cool[i]-dt)
  kick[i]=maxf(.0,kick[i]-dt*3.9)
 if _restart>=0:
  _resume(dt)
  return
 _held+=dt
 _think-=dt
 _aim=stick
 if _human:
  if action:
   if _owner==controlled:_shoot(controlled)
   else:_challenge(controlled)
  elif secondary:
   if _owner==controlled:_pass(controlled)
   else:controlled=1-controlled
 _think_ahead()
 _move(dt,stick)
 if _owner>=0:
  var foot=pos[_owner]+facing[_owner]*(.415+.045*sin(_held*14.))
  # Bring an intercepted ball under control over several frames.
  ball=ball.move_toward(Vector3(foot.x,RADIUS,foot.y),dt*13.)
 else:_loose(dt)

func tick(dt:float,stick:Vector2,action:bool,secondary:bool):
 if finished or dt<=0.:return
 var left=minf(dt,_clock)
 var direction=stick.limit_length()
 while left>0.000001:
  var step=minf(left,1./60.)
  _step(step,direction,action,secondary)
  action=false
  secondary=false
  left-=step
 if _clock<.00001:
  _clock=0.
  finished=true
  result="Full time"
  if _human:
   result="Draw" if _goals[0]==_goals[1] else ("You win" if _goals[0]>_goals[1] else "Visitors win")
  result+="   ·   %d – %d"%[_goals[0],_goals[1]]
 _hud()
