extends SceneTree
# The pose runs above the actual stride and character code. Compare both
# arms in world space, including the final wrist and elbow positions.
const Identity=preload("res://identity.gd")
const Swim=preload("res://swim_pose.gd")
const Jump=preload("res://swimming.gd")
class Trial extends "res://cast.gd":
 var mode="foot"
 var board={}
 func surface_height(_x,_z):return 0.
var faults={}
var samples=0
var reach=INF
var clearance=INF
var move=0.
var turn=0.
var lengths=0.
func check(valid,msg):
 if not valid:faults[msg]=1
func _initialize():run.call_deferred()

func stroke(g,m,hz):
 var s=Swim.new()
 var dt=1./hz
 var scale0=m.root.scale.y
 m.root.position.y=Swim.SURFACE-1.27*scale0
 var highest=[-INF,-INF]
 var recovery=[-INF,-INF]
 var contacts=[0,0]
 var offset=[-INF,-INF]
 var last=[]
 var last_rot=[]
 var old=-1
 var eyes=-INF
 var kicks=[0.,0.]
 var yaw=0.
 for k in 10*hz:
  var t=k*dt
  var effort=1.19*smoothstep(0.,.85,t)+.46*smoothstep(1.5,2.04,t)-1.65*smoothstep(7.5,8.36,t)
  var blend=smoothstep(0.,1.15,t)*(1.-smoothstep(8.56,9.88,t))
  g.pose(m,dt,0.)
  s.pose(g,dt,blend,m,effort,0.)
  var now=[]
  var rot=[]
  for i in 2:
   var upper=m.arms[i].global_position
   var joint=m.fore[i].global_position
   var wrist=m.hands[i].global_position
   lengths=maxf(lengths,absf(upper.distance_to(joint)/scale0-.284))
   lengths=maxf(lengths,absf(joint.distance_to(wrist)/scale0-.23))
   now.append(wrist)
   rot.append(m.hands[i].global_basis.orthonormalized().get_rotation_quaternion())
   check(m.hands[i].global_transform.is_finite(),"finite hand")
   if last.size()==2:
    var shift=wrist.distance_to(last[i])/scale0
    move=maxf(move,shift*hz)
    check(shift*hz<10.5,"bounded arm motion")
    turn=maxf(turn,last_rot[i].angle_to(rot[i])*hz)
   if t>3. and t<7.5:
    highest[i]=maxf(highest[i],(joint.y-Swim.SURFACE)/scale0)
    recovery[i]=maxf(recovery[i],(wrist.y-Swim.SURFACE)/scale0)
    offset[i]=maxf(offset[i],(m.hands[1-i].global_position.z-wrist.z)/scale0)
    kicks[i]=maxf(kicks[i],(m.feet[i].global_position.y-m.feet[1-i].global_position.y)/scale0)
  if t>3. and t<7.5:
   yaw=maxf(yaw,absf(m.root.global_basis.x.normalized().dot(m.head.global_basis.z.normalized())))
   eyes=maxf(eyes,m.head.get_node("Portrait").to_global(Vector3(0.,.18,-.142)).y-Swim.SURFACE)
   if s.splash:
    check(s.impact_arm in [0,1] and s.impact_arm!=old,"alternating palm entries")
    if s.impact_arm>=0:contacts[s.impact_arm]+=1
    old=s.impact_arm
  if absf(t-1.45)<dt:check(s.crawl<.01 and s.pace>.92,"breaststroke at normal pace")
  if absf(t-8.55)<dt:check(s.crawl<.01,"return to treading")
  last=now
  last_rot=rot
  samples+=1
 for i in 2:
  reach=minf(reach,offset[i])
  clearance=minf(clearance,highest[i])
  check(contacts[i]>=3,"repeated water entry")
  check(highest[i]>.14 and recovery[i]>.01,"both arms recover above water")
  check(offset[i]>.77,"one hand reaches forward, the other pushes back")
  check(kicks[i]>.18,"flutter kick")
 check(yaw>.43 and eyes>.07,"side breath above water")
 check(s.crawl==0. and s.pace==0. and s.phase==0. and not s.splash,"dry reset")

func leap(g,m,vault):
 var j=Jump.new()
 j.vault=vault
 j.duration=1.43 if vault else .94
 m.root.position=Vector3.ZERO
 var width=0.
 var tuck=0.
 for k in range(-6,61):
  j.air=j.duration*(1.-k/60.) if k>=0 else j.duration-float(k)*j.PUSH_TIME/6.
  g.pose(m,1./60.,0.)
  j.airborne(m)
  g.finish_clothes(m)
  if k<=0:
   for i in 2:
    var local=m.root.to_local(m.feet[i].global_position)
    var target=Vector3((i*2.-1.)*.104,.061,0.)
    check(local.distance_to(target)<.001,"feet fixed through crouch")
   if k==0:
    check(m.hips.position.y-m.root.to_local(m.hips.global_position).y>.23,"loaded crouch")
  width=maxf(width,m.hands[0].global_position.distance_to(m.hands[1].global_position)/m.root.scale.y)
  tuck=maxf(tuck,m.root.to_local(m.knees[0].global_position).y)
  if k==60:
   check(absf(m.knees[0].rotation.x)<.01 and absf(m.arms[0].rotation.z)<.18,"feet-first entry")
  samples+=1
 check(width>1.29 and tuck>(.86 if vault else .72),"arm spread and lead knee")
func run():
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=4866
 for id in [7,9,11,13,16]:
  var p=Identity.preset(id)
  var m=g.person(Vector3.ZERO,p.shirt,p.cloth,p.hair,p.female,0.,p)
  m.pedestrian=true
  for hz in [30,60]:stroke(g,m,hz)
  for vault in [false,true]:leap(g,m,vault)
  m.root.free()
 check(lengths<.0001,"arm lengths")
 check(turn<45.,"continuous wrist roll")
 for key in faults:printerr("FAIL ",key)
 print("H6 swim ",samples," samples, minimum peak arm separation ",reach,", minimum elbow clearance ",clearance,", peak wrist speed ",move,", peak wrist rotation ",turn,", arm length error ",lengths,", failures ",faults.size())
 g.free()
 quit(int(not faults.is_empty()))
