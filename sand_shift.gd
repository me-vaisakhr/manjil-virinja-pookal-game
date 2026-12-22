extends RefCounted
# Evaluate the same work clock for the simulation and the visible hands.
# Walking out of draw range never restarts a pan, a climb or a pay packet.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const DIG=3.8
const LIFT=1.8
const TIP=1.9
const ROUNDS=5
const STROKES=10
const STAGGER=5.
const SHOVEL=2.
const HANDOFF=2.6
const PAY_SLOT=13.
const CLIMB=2.
const STEP_IN=4.5
const LABELS={"screen":"Screening river sand","sort":"Picking out stones","level":"Levelling the work area","record":"Writing the wage book","dredge":"Scooping the riverbed","wet_lift":"Lifting wet sand","wet_return":"Wading back for sand","dump":"Tipping sand onto the bank","dig":"Filling a pan from the pile","lift":"Lifting the pan","carry":"Carrying sand","tip":"Loading the lorry","return":"Returning the empty pan","climb":"On the tailgate","unload":"Shovelling sand","pay":"Counting wages","receive":"Collecting wages","walk":"Walking","wait":"Waiting for the next load"}
var sites
var rest=[]
var stations=[]
# One clock per yard. This keeps the approach and return independent of
# which people's rigs are visible, including while following the lorry.
var prepping=[false,false]
var paths=[]
var ford=0.
var shore=0.
var wade=0.
var gather_cycle=0.
var gather_time=0.
const PUT_AWAY=5.3
const CAPACITY=2*ROUNDS
const TRANSIT=[1.2,2.6,1.1,1.2]
const BEATS=[2.5,3.2,2.4,3.2,4.]
const JOBS=["screen","sort","level","sort","record"]
var haul=0.
var back=0.
var cycle=0.
var approach=0.
var loading_time=0.
var unload_time=0.
var step_off=0.
var paying=-1
var handoff=Vector3.ZERO
var pay_turn=Vector3.ZERO

func setup(g,places):
 sites=places
 rest=[sites.foot(g,sites.river+4.35*X+Z),sites.foot(g,sites.river+3.54*X-3.04*Z),
  sites.foot(g,sites.site-2.36*X+3.36*Z),sites.foot(g,sites.site-1.54*X+4.01*Z),sites.foreman]
 var gravel=sites.river-Z*3.04
 gravel.x=g.bank_at(gravel.z,true)-.08
 stations=[sites.foot(g,sites.sieve-X*1.01),sites.foot(g,gravel),
  sites.foot(g,sites.site-X*3.45+Z*3.32),sites.foot(g,sites.site-X*1.83+Z*3.32)]
 # Walk around the two ends of the sand ridge. Leave the two
 # loading ramps and the player's relief path free of foot traffic.
 for i in 2:
  var bend=Vector3(sites.dump[i].x+.51,0.,rest[i].z)
  paths.append([rest[i],sites.foot(g,bend),sites.source[i]])
  var length=rest[i].distance_to(bend)+bend.distance_to(sites.source[i])
  ford=maxf(ford,length/1.13)
  shore=maxf(shore,sites.source[i].distance_to(sites.dump[i])/.89)
 wade=maxf(4.2,shore*1.06)
 gather_cycle=DIG+LIFT+shore+TIP+wade
 gather_time=ford+gather_cycle*ROUNDS-wade+PUT_AWAY+STAGGER
 var distance=sites.dig[0].distance_to(sites.tip[0])
 haul=distance/1.07
 back=maxf(5.,distance/1.4/.8)
 cycle=DIG+LIFT+haul+TIP+back
 approach=maxf(4.,rest[0].distance_to(sites.dig[0])/1.25)
 loading_time=approach*2.+cycle*ROUNDS+STAGGER
 # Let both workers reach the bed before shovelling. Take turns at
 # the rear ladder on the way back instead of crossing through each other.
 step_off=10.+SHOVEL*STROKES+1.
 unload_time=step_off+10.

static func count_at(elapsed,first,span):
 var n=0
 for i in 2:
  var since=elapsed-first-i*STAGGER
  n+=clampi(1+floori(since/span),0,ROUNDS)
 return n

func deposits(elapsed):
 return count_at(elapsed,ford+DIG+LIFT+shore+.73*TIP,gather_cycle)

func pickups(elapsed):
 return count_at(elapsed,approach+.95*DIG,cycle)

func tips(elapsed):
 return count_at(elapsed,approach+DIG+LIFT+haul+.73*TIP,cycle)

func shovels(elapsed):
 var n=0
 for i in 2:
  n+=clampi(1+floori((elapsed-10.-i-.76*SHOVEL)/SHOVEL),0,STROKES)
 return n

func _mark(a,point,yaw,action="wait",t=0.):
 a.world=point
 a.yaw=yaw
 a.sand_action=action
 a.sand_t=clampf(t,0.,1.)
 a.sand_label=LABELS[action]

func _walk(g,a,start,end,t,ground=true):
 t=clampf(t,0.,1.)
 var p=start.lerp(end,t)
 _mark(a,sites.foot(g,p) if ground else p,atan2(start.x-end.x,start.z-end.z),"walk",t)

# Finish the current stroke before walking back. Each worker has a
# separate lane away from the ramps and the reversing vehicle.
func clear_yard(yard):
 return positions[2*yard].walk<=0. and positions[2*yard+1].walk<=0.

func advance(dt,yard,active):
 prepping[yard]=active
 if not active and clear_yard(yard):return
 for i in range(yard*2,yard*2+2):
  var mark=stations[i]
  var travel=maxf(TRANSIT[i],rest[i].distance_to(mark)/1.17)
  var a=positions[i]
  if active:
   a.walk=minf(travel,a.walk+dt)
   if a.walk>=travel:a.phase=fmod(a.phase+dt,BEATS[i])
  elif a.phase>0.:
   a.phase+=dt
   if a.phase>=BEATS[i]:a.phase=0.
  else:a.walk=maxf(0.,a.walk-dt)


var positions=[{"walk":0.,"phase":0.},{"walk":0.,"phase":0.},{"walk":0.,"phase":0.},{"walk":0.,"phase":0.}]
func prepare(g,a,i):
 var active=prepping[i/2]
 var mark=stations[i]
 var travel=maxf(TRANSIT[i],rest[i].distance_to(mark)/1.17)
 var w=positions[i]
 if w.walk<=0.:return
 if w.walk<travel:
  if active:_walk(g,a,rest[i],mark,w.walk/travel)
  else:_walk(g,a,mark,rest[i],1.-w.walk/travel)
  a.sand_label=("Going to the sieve" if i==0 else "Walking to work") if active else "Returning to the lorry"
  return
 _mark(a,mark,[-PI*.5,-PI*.5,0.,.28][i],JOBS[i],w.phase/BEATS[i])

func gather(g,a,i,elapsed):
 var t=elapsed-i*STAGGER
 if t<0.:return
 if t<ford:
  walk_path(g,a,paths[i],t/ford)
  a.sand_label="Wading into the river"
  return
 t-=ford
 var last=gather_cycle*ROUNDS-wade
 if t<last:
  pan(g,a,i,fmod(t,gather_cycle),true)
 elif t<last+PUT_AWAY:
  # Take the empty pan around the end of the pile after the final
  # deposit and set it down by the ramp.
  var f=(t-last)/PUT_AWAY
  walk_path(g,a,[sites.dump[i],paths[i][1],rest[i]],minf(f/.8,1.))
  a.sand_action="return"
  a.sand_t=f
  a.sand_label="Putting the pan away"

func pan(g,a,i,t,wet=false):
 var dig=sites.source[i] if wet else sites.dig[i]
 var tip=sites.dump[i] if wet else sites.tip[i]
 var travel=shore if wet else haul
 var facing=PI*.5
 if t<DIG:
  _mark(a,dig,-facing,"dredge" if wet else "dig",t/DIG)
  return
 t-=DIG
 if t<LIFT:
  _mark(a,dig,lerp_angle(-facing,facing,smoothstep(.76,1.,t/LIFT)),"wet_lift" if wet else "lift",t/LIFT)
  return
 t-=LIFT
 if t<travel:
  _mark(a,sites.foot(g,dig.lerp(tip,t/travel)),facing,"carry",t/travel)
  if wet:a.sand_label="Carrying wet sand ashore"
  return
 t-=travel
 if t<TIP:
  _mark(a,tip,facing,"dump" if wet else "tip",t/TIP)
  return
 var f=clampf((t-TIP)/(wade if wet else back),0.,1.)
 var p=tip.lerp(dig,clampf((f-.06)/.74,0.,1.))
 _mark(a,sites.foot(g,p),lerp_angle(facing,-facing,smoothstep(0.,.066,f)),"wet_return" if wet else "return",f)

func loading(g,a,i,elapsed,relief):
 var t=elapsed-i*STAGGER
 if t<0.:return
 t-=approach
 if i==0 and relief>=0:
  var offset=t-relief*cycle
  if offset>=0. and offset<cycle:
   # Step inland as the relief approaches along the shore. Return from
   # the shore as the relief walks back towards the sign-up point.
   var turn=sites.dig[0]-X*1.21+Z*.31
   var aside=sites.dig[0]-X*1.42+Z*.87
   if offset<1.:_walk(g,a,sites.dig[0],turn,offset)
   elif offset<2.1:_walk(g,a,turn,aside,(offset-1.)/1.1)
   elif offset>cycle-1.:_walk(g,a,aside,sites.dig[0],offset-cycle+1.)
   else:_mark(a,sites.foot(g,aside),PI*.65,"sort",fmod((offset-2.1)/3.2,1.))
   return
 if t<0.:_walk(g,a,rest[i],sites.dig[i],1.+t/approach)
 elif t<cycle*ROUNDS:pan(g,a,i,fmod(t,cycle))
 elif t<cycle*ROUNDS+approach:_walk(g,a,sites.dig[i],rest[i],(t-cycle*ROUNDS)/approach)

func unloading(g,a,i,elapsed,level):
 var t=elapsed-i*STEP_IN
 var after=elapsed-step_off-(1-i)*STEP_IN
 if t<0. or after>=STEP_IN:return
 var base=sites.foot(g,sites.site+Z*3.22)
 var floor_y=.942+1.27*level
 var top=sites.site+Z*2.24+Y*floor_y
 var mark=sites.site-X*.30+Z*(.34+1.28*i)+Y*floor_y
 if after>=0.:t=STEP_IN-after
 if t<1.5:
  _walk(g,a,base,rest[i+2],1.-t/1.5) if after>=0. else _walk(g,a,rest[i+2],base,t/1.5)
 elif t<1.5+CLIMB:
  var q=(t-1.5)/CLIMB
  var p=base-Z*(.58*smoothstep(0.,.63,q)+.4*smoothstep(.63,.84,q))
  p.y=lerpf(base.y,sites.site.y+1.90,smoothstep(0.,.63,q))+(floor_y-1.90)*smoothstep(.84,1.,q)
  _mark(a,p,0.,"climb",q)
 elif t<STEP_IN:
  var f=t-1.5-CLIMB
  _walk(g,a,mark,top,1.-f,false) if after>=0. else _walk(g,a,top,mark,f,false)
 else:
  var work=elapsed-10.-i
  if work<0. or work>=SHOVEL*STROKES:_mark(a,mark,PI*.5)
  else:_mark(a,mark,PI*.5,"unload",fmod(work,SHOVEL)/SHOVEL)

# Measure each short polyline so someone turning a corner keeps walking
# at the same pace on both legs, including the walk back to their mark.
func walk_path(g,a,path,t):
 var length=0.
 for j in range(1,path.size()):length+=path[j-1].distance_to(path[j])
 var d=length*clampf(t,0.,1.)
 for j in range(1,path.size()):
  var span=path[j-1].distance_to(path[j])
  if d<=span or j==path.size()-1:
   _walk(g,a,path[j-1],path[j],d/maxf(span,.001))
   return
  d-=span

func collect(g,player,start,t):
 var hand=sites.foreman+X*1.04
 var d=start-sites.foreman
 var path=[start]
 if d.x<.36 and (absf(d.z)>.46 or d.x<0.):
  var side=Z*(-1. if d.z<=0. else 1.)
  if d.x<-.46:path.append(sites.foreman+X*d.x+side*1.17)
  path.append(sites.foreman+X*.53+side*1.12)
 path.append(hand)
 walk_path(g,player,path,t)

func pay(g,a,i,elapsed):
 var worker=2+floori(elapsed/PAY_SLOT)
 var t=fmod(elapsed,PAY_SLOT)
 var split=(PAY_SLOT-HANDOFF)*.5
 # A bystander may already be standing at the desk. Choose the open
 # side before each walk, keeping the same exchange point for both rigs.
 if paying!=worker:
  paying=worker
  var best=-1.
  var watcher=g.actor.position-sites.foreman
  watcher.y=0.
  # Check the whole approach, not just where the hands meet. If someone
  # is in the way, turn early or go round the front of the cab.
  for option in [Vector2(1.01,0.),Vector2(2.35,-1.16),Vector2(-.7,1.05)]:
   var corner=X*2.02+Z*option.x
   var hand=X.rotated(Y,option.y)*1.04
   var front=Geometry3D.get_closest_point_to_segment(watcher,X*2.02+Z*5.42,corner)
   var side=Geometry3D.get_closest_point_to_segment(watcher,corner,hand)
   var gap=minf(watcher.distance_to(front),watcher.distance_to(side))
   if gap>best:
    best=gap
    handoff=sites.foreman+hand
    pay_turn=sites.foreman+corner
   if gap>.79:break
 var delta=handoff-sites.foreman
 var yaw=atan2(delta.x,delta.z)
 if i==4:
  if t>=split and t<split+HANDOFF:_mark(a,sites.foreman,yaw-PI,"pay",(t-split)/HANDOFF)
  return
 if i!=worker:return
 if t>=split and t<split+HANDOFF:
  _mark(a,handoff,yaw,"receive",(t-split)/HANDOFF)
  return
 var path=[rest[i],sites.site-1.58*X+Z*3.02,pay_turn,handoff]
 if t>=split:
  path.reverse()
  t-=split+HANDOFF
 walk_path(g,a,path,t/split)
