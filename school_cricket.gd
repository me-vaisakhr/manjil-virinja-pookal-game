extends RefCounted
# Pair cricket. Both children bat for all six balls, losing two runs per
# dismissal. X is down the pitch. Vector2.y on the pitch is world Z.
const STRIKE=Vector2(-5.4,-.46)
const BACKUP=Vector2(5.43,.7)
const MARK=Vector2(9.4,-.55)
const RELEASE=Vector2(4.88,-.52)
const BAT_X=-4.93
const G=9.81
const R=.048
const bowler=2
const keeper=3
const target=12
var pos=[]
var facing=[]
var kick=[]
var ball=Vector3.ZERO
var velocity=Vector3.ZERO
var controlled=-1
var striker=0
var score=""
var hint=""
var finished=false
var result=""
var phase=""
var runs=0
var wickets=0
var balls=0
var human=false
var wet=false
var rng=RandomNumberGenerator.new()
var marks=[]
var elapsed=0.
var opening=0
var bounced=false
var swung=false
var lead=0.
var aim=Vector2.ZERO
var flight_at_bat=0.
var ai_swing=0.
var pending_run=false
var running=false
var taken=0
var fielder=-1
var pickup=Vector3.ZERO
var stump=Vector3.ZERO
var travel=0.
var verdict=""
var recovery=0.

func start(player:bool,damp:bool,seed_value:int):
 human=player
 wet=damp
 rng.seed=seed_value
 striker=0
 runs=0
 wickets=0
 balls=0
 travel=0.
 verdict=""
 finished=false
 result=""
 pos=[STRIKE,BACKUP,MARK,Vector2(-8.1,0.),Vector2(2.,-5.),Vector2(2.,5.)]
 facing=[Vector2.RIGHT,Vector2.LEFT,Vector2.LEFT,Vector2.RIGHT,Vector2.LEFT,Vector2.LEFT]
 kick=[0.,0.,0.,0.,0.,0.]
 marks=pos.duplicate()
 _ready_ball()

func _score():
 score="Cricket   %d/%d   ·   %d/6 balls   ·   Target %d"%[runs+taken,wickets,balls,target]

func _hand(i):
 return Vector3(pos[i].x,1.03,pos[i].y)

func _ready_ball():
 opening=striker
 controlled=striker if human else -1
 elapsed=0.
 taken=0
 running=false
 pending_run=false
 swung=false
 bounced=false
 fielder=-1
 phase="runup"
 ball=_hand(bowler)
 facing[striker]=Vector2.RIGHT
 facing[1-striker]=Vector2.LEFT
 facing[bowler]=Vector2.LEFT
 velocity=Vector3.ZERO
 _score()
 hint="Time your swing   ·   Aim sideways or forward to loft" if human else "Bowler running in"

func _release():
 phase="delivery"
 elapsed=0.
 kick[bowler]=1.
 ball=Vector3(RELEASE.x,1.67,-.23)
 # Solve the first bounce, then account for the turf slowing the delivery.
 var pace=rng.randf_range(8.3,10.3)
 var length=rng.randf_range(-3.12,-1.60)
 var t=(ball.x-length)/pace
 flight_at_bat=t+(length-BAT_X)/(pace*_skid())
 var line=rng.randf_range(-.225,.205)
 velocity=Vector3(-pace,(R-ball.y)/t+.5*G*t,(line-ball.z)*pace/(ball.x-BAT_X))
 ai_swing=flight_at_bat-rng.randf_range(-.07,.37)
 hint="Watch the bounce"

func _skid():
 return .78 if wet else .87

func _swing(stick):
 swung=true
 aim=stick.limit_length(1.)
 lead=flight_at_bat-elapsed
 kick[striker]=1.
 hint="Too early" if lead>.34 else "Swing"

func _hit():
 # A well timed shot has the highest speed and the smallest angular error.
 var timing=(lead-.135)/.205
 var quality=1.-absf(timing)
 var arc=deg_to_rad(7.+maxf(0.,aim.x)*35.+absf(timing)*9.)
 var pace=(5.25+quality*9.1)*(1.+minf(0.,aim.x)*.59)
 var azimuth=aim.y*1.32+timing*.69-ball.z*1.34
 velocity=Vector3(cos(azimuth)*cos(arc),sin(arc),sin(azimuth)*cos(arc))*pace
 elapsed=0.
 phase="live"
 bounced=false
 hint="Run?   ·   Watch the fielders" if human else "Into the gap"

func _move(i,goal,speed,dt):
 var change=goal-pos[i]
 if change.length_squared()>.000001:
  facing[i]=change.normalized()
  pos[i]=pos[i].move_toward(goal,speed*dt)
 else:
  var look=Vector2(ball.x,ball.z)-pos[i]
  if look.length_squared()>.0001:facing[i]=look.normalized()

func _avoid(i,obstacle,radius):
 var away=pos[i]-obstacle
 if away.length_squared()>=radius*radius:return
 var normal=away.normalized() if away!=Vector2.ZERO else Vector2.RIGHT
 pos[i]=obstacle+normal*radius
 # Step around an obstacle even when the desired path heads straight at it.
 if normal.dot(facing[i])<-.91:
  var side=-1. if obstacle.x>0. else 1.
  var tangent=normal.orthogonal()
  pos[i]+=tangent*(.016 if tangent.y*side>=0. else -.016)

func _clear_pitch(i):
 if absf(pos[i].y)>1.25:return
 _avoid(i,Vector2(6.,0.),.365)
 _avoid(i,Vector2(-6.,0.),.365)
 for j in 2:_avoid(i,pos[j],.53)

func _physics(dt):
 var rolling=ball.y<R+.00001 and velocity.y==0.
 ball+=velocity*dt
 if not rolling:
  ball.y-=.5*G*dt*dt
  velocity.y-=G*dt
 if ball.y<=R:
  ball.y=R
  if rolling:
   velocity=velocity.move_toward(Vector3.ZERO,(3.95 if wet else 2.45)*dt)
  else:
   velocity.y=-velocity.y*(.48 if wet else .64)
   if velocity.y<.8:velocity.y=0.
   velocity.x*=_skid()
   velocity.z*=_skid()
   bounced=true

func _delivery(dt,stick,action):
 if not swung:
  if human and action:_swing(stick)
  elif not human and elapsed>=ai_swing:_swing(Vector2(rng.randf_range(-.32,.87),rng.randf_range(-1.,1.)))
  elif elapsed>=flight_at_bat-.32:hint="Swing now!" if human else "On the bounce"
 var before=ball.x
 _physics(dt)
 if ball.x<=BAT_X and swung and lead>=-.07 and lead<=.34 and ball.x> -5.85:
  _hit()
 elif before> -6. and ball.x<= -6. and absf(ball.z)<.175 and ball.y<.72:
  _dead("Bowled",0,true)
 elif ball.x<=pos[keeper].x+.35 or velocity.length_squared()<.01:
  _dead("Missed" if swung else "Dot ball",0,false)

func _lane(i,dest):
 if absf(dest.x-pos[i].x)>1.7:
  dest.y=-.64 if i==opening else .64
  dest.x=clampf(dest.x,pos[i].x-1.5,pos[i].x+1.5)
 return dest

func _between_wickets(dt):
 if not running and pending_run:
  pending_run=false
  running=true
 if not running:return
 # Separate running lanes. A completed run changes who faces the next ball.
 for i in 2:
  var dest=BACKUP if i==striker else STRIKE
  _move(i,_lane(i,dest),4.65 if wet else 5.25,dt)
 if pos[striker].x>=5.15 and pos[1-striker].x<=-5.15:
  striker=1-striker
  controlled=striker if human else -1
  taken+=1
  running=false
  _score()
  hint="One more?" if human else "Safe"

func _field(dt):
 _physics(dt)
 if absf(ball.x)>=14. or absf(ball.z)>=9.:
  striker=opening
  taken=0
  _dead("Four!" if bounced else "Six!",4 if bounced else 6,false)
  return
 var at=Vector2(ball.x,ball.z)
 var predicted=(at+Vector2(velocity.x,velocity.z)*.25).clamp(Vector2(-13.8,-8.8),Vector2(13.8,8.8))
 var nearest=INF
 var chaser=2
 for i in range(2,6):
  var distance=pos[i].distance_to(predicted)
  if distance<nearest:
   nearest=distance
   chaser=i
 if not human and not running and taken==0 and elapsed>.16 and elapsed<.22:
  var deep=at+Vector2(velocity.x,velocity.z)*1.30
  var gap=INF
  for i in range(2,6):gap=minf(gap,pos[i].distance_to(deep))
  pending_run=gap>5.35 and nearest>1.6
 _between_wickets(dt)
 for i in range(2,6):
  if elapsed>.25:
   var goal=predicted if i==chaser else marks[i]
   if i==keeper and i!=chaser:goal=Vector2(-6.56,0.)
   if i==bowler and i!=chaser:goal=Vector2(6.55,-.41)
   _move(i,goal,3.85 if wet else 4.35,dt)
   _clear_pitch(i)
  if pos[i].distance_to(at)<.55 and ball.y<1.66:
   if not bounced:
    striker=opening
    taken=0
    _dead("Caught!",0,true)
   else:
    fielder=i
    phase="return"
    elapsed=0.
    pickup=ball
    hint="Throw to the wicket!"
   return
 # A long chase can finish only once the ball is collected or crosses the line.
 if elapsed>9.:_dead("Ball dead",0,false)

func _throw_back(dt):
 _between_wickets(dt)
 for i in range(2,6):_clear_pitch(i)
 # A child stoops, sets their feet and takes a little longer on wet grass.
 var gather=.86 if wet else .69
 if elapsed<gather:
  ball=pickup.lerp(_hand(fielder),elapsed/gather)
  return
 if travel==0.:
  kick[fielder]=1.
  pickup=_hand(fielder)
  stump=Vector3(6. if pickup.x>0. and fielder==bowler else -6.,.45,0.)
  travel=maxf(.15,pickup.distance_to(stump)/9.5)
  facing[fielder]=Vector2(stump.x-pickup.x,-pickup.z).normalized()
 var t=minf(1.,(elapsed-gather)/travel)
 ball=pickup.lerp(stump,t)
 ball.y+=.5*G*travel*travel*t*(1.-t)
 if t>=1.:
  var short=running and (pos[striker].x<5.15 if stump.x>0. else pos[1-striker].x> -5.15)
  _dead("Run out" if short else ("Dot ball" if taken==0 else "%d run%s"%[taken,"" if taken==1 else "s"]),0,short)

func _dead(call_text,boundary,out):
 balls+=1
 runs+=taken+boundary
 taken=0
 if out:
  wickets+=1
  runs-=2
 verdict=call_text+("   −2" if out else "")
 phase="dead"
 elapsed=0.
 travel=0.
 velocity=Vector3.ZERO
 running=false
 pending_run=false
 pickup=ball
 recovery=maxf(.75,pickup.distance_to(_hand(bowler))/14.)
 controlled=striker if human else -1
 marks[striker]=STRIKE
 marks[1-striker]=BACKUP
 # Change the field for the next ball.
 for i in [4,5]:
  marks[i]=Vector2(rng.randf_range(-.8,5.),rng.randf_range(4.3,6.7)*(-1 if i==4 else 1))
 _score()
 hint=verdict
 if balls==6:
  result=("Target reached!" if runs>=target else "Over complete")+"   ·   %d runs, %d wickets"%[runs,wickets]

func _recover(dt):
 var ready=true
 for i in 6:
  var target_pos=marks[i]
  # A boundary can cancel a run just as the pair cross. Return along
  # separate lanes instead of walking straight through the other batter.
  if i<2:target_pos=_lane(i,target_pos)
  _move(i,target_pos,4.1,dt)
  if i>=2 and elapsed<6.:_clear_pitch(i)
  if pos[i].distance_to(marks[i])>.03:ready=false
 var t=clampf((elapsed-.32)/recovery,0.,1.)
 ball=pickup.lerp(_hand(bowler),t)
 ball.y+=.5*G*recovery*recovery*t*(1.-t)
 if elapsed>=1.65 and t>=1. and ready:
  if balls==6:finished=true
  else:_ready_ball()

func tick(dt:float,stick:Vector2,action:bool,secondary:bool):
 # Web uses 30 Hz. Substeps keep the ball from skipping a fielder.
 if finished or dt<=0.:return
 var steps=clampi(ceili(dt*120.),1,24)
 var h=minf(dt,.2)/steps
 if secondary and human and (phase=="live" or (phase=="delivery" and swung)):
  pending_run=true
 for step in steps:
  elapsed+=h
  for i in 6:kick[i]=maxf(0.,kick[i]-h*3.3)
  match phase:
   "runup":
    if elapsed>.52:
     _move(bowler,RELEASE,3.7,h)
     if pos[bowler].distance_to(RELEASE)<.5:kick[bowler]=1.
    ball=_hand(bowler)
    ball.y+=.63*smoothstep(.65,0.,pos[bowler].distance_to(RELEASE))
    if pos[bowler].distance_to(RELEASE)<.005:_release()
   "delivery":_delivery(h,stick,action and step==0)
   "live":_field(h)
   "return":_throw_back(h)
   "dead":_recover(h)
  if finished:return
