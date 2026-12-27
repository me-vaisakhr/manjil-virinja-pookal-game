extends RefCounted

# Attention belongs to the person on the route. The district may re-use the
# same physical body for another person later. Never store the encounter on it.
const ENTER=3.25
const LEAVE=6.25
const COOLDOWN=75.
var next_notice=0.

static func visible(g,m,to:Vector3):
 var query=PhysicsRayQueryParameters3D.create(m.head.global_position,to,1|2|4)
 return g.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

static func facing(root,delta:Vector3):
 return -root.global_basis.z.normalized().dot(delta.normalized())

# One signal at most. A hand opens *after* the elbow lifts and relaxes
# first. Keep lengths, the current gait and the other arm intact.
static func hand_wave(m,progress:float,side=1):
 var spread=smoothstep(.145,.396,progress)-smoothstep(.552,.85,progress)
 preload("res://hand_form.gd").flex(m.hands[side],spread,0.)
 if progress<=0. or progress>=1.:return
 var t=progress
 var reach=smoothstep(.0,.34,t)-smoothstep(.53,1.,t)
 var lift=smoothstep(.08,.38,t)-smoothstep(.55,.94,t)
 var tip=smoothstep(.26,.47,t)-smoothstep(.49,.70,t)
 var s=side*2.-1.
 var upper=Vector3(.73*s,-.31,-.66).normalized()
 var lower=Vector3((.13-.19*tip)*s,.96,-.26).normalized()
 var hinge=upper.cross(lower).normalized()
 var shoulder=Basis(hinge,-upper,hinge.cross(-upper))
 var elbow=Basis(hinge,-lower,hinge.cross(-lower))
 var fingers=Vector3((.2-.47*tip)*s,.97,-.13).normalized()
 var palm=fingers.cross(Vector3.FORWARD*s).normalized()
 var hand=Basis(fingers.cross(palm),-fingers,-palm)
 m.arms[side].basis=m.arms[side].basis.slerp(shoulder,reach)
 m.fore[side].basis=m.fore[side].basis.slerp(shoulder.inverse()*elbow,lift)
 m.hands[side].basis=m.hands[side].basis.slerp(elbow.inverse()*hand,lift)

func reply(g,w):
 # A direct conversation gets eye contact, not a second arrival greeting.
 w.erase("recognized")
 w.m.erase("passing_ack")
 w.answered=g.game_time+3.25
 w.close_by=true
 w.hello_until=g.game_time+COOLDOWN

func pass_by(g,w,dt):
 var m=w.m
 m.erase("passing_ack")
 var delta=g.actor.position-m.root.position
 var d=delta.length()
 var last=w.get("last_range",INF)
 w.last_range=d
 m.attention=0.
 m.replying=false
 if d>LEAVE:
  w.erase("recognized")
  w.close_by=false
  return
 if w.get("chatting",false):return
 var now=g.game_time
 var meeting=g.mode=="foot" and g.board.is_empty() and not g.in_house and m.root.visible
 if d<ENTER and not w.get("close_by",false):
  # Consume the crossing even if no gesture was chosen. Re-rolling every
  # frame makes even a shy passer-by certain to stop and wave eventually.
  w.close_by=true
  if meeting and d<last and d>1.0 and now>=next_notice and now>=w.get("hello_until",0.):
   var can_see=facing(m.root,delta)>.44 and facing(g.hero.root,-delta)>.12
   if can_see and visible(g,m,g.hero.head.global_position):
    # Street dialogue restores a week of introductions from the save.
    # Read it once per crossing, even if the actor was just streamed in.
    var day_met=w.get("met",-1)
    var acquainted=day_met>0 and day_met<=g.day and g.day-day_met<=7
    if not acquainted:
     acquainted=g.social.recalled(w.get("social_id","walker/"+w.who),"met",g.day,7)
    w.visits=w.get("visits",0)+1
    var sample=hash([w.who,m.profile.seed,w.visits,g.day,int(w.get("town",0))])
    var chance=posmod(sample,100)
    var warmth=[.32,.54,.13,.21,.27][m.profile.manner]
    if chance<(86 if acquainted else 19):
     w.familiar_signal=acquainted
     w.recognized=now+.11+.001*posmod(sample>>9,147)
     w.length_s=.81+.001*posmod(sample>>16,233)
     w.raise_hand=acquainted and chance<100.*warmth and not g.raining and not w.shade.visible
     w.hello_until=now+COOLDOWN
     next_notice=now+4.25
 if not meeting:return
 if now<w.get("answered",0.) and d<2.9:
  m.root.rotation.y=rotate_toward(m.root.rotation.y,atan2(-delta.x,-delta.z),dt*3.8)
  m.attention=smoothstep(0.,.52,w.answered-now)
  m.replying=w.answered-now>.46
  return
 if not w.has("recognized"):return
 var t=(now-w.recognized)/w.length_s
 if t<0. or t>=1.:return
 m.attention=(smoothstep(0.,.14,t)-smoothstep(.62,1.,t))*(1. if w.raise_hand else .61)
 if w.raise_hand:
  if not g.raining and not w.shade.visible and preload("res://social_pose.gd").available(m):hand_wave(m,t,0)
 else:
  m.passing_ack={"phase":t,"side":signf(delta.dot(m.root.global_basis.x)),"familiar":w.get("familiar_signal",false)}

# A person walking into a stationary player gives them a moment to move,
# then looks for a safe bypass. Walking past is unaffected.
static func yields(w,point,player,dt):
 var here=w.m.root.position.distance_squared_to(player)
 var there=point.distance_squared_to(player)
 if there>.80*.80 or there>=here:
  w.blocked_by_player=0.
  return false
 w.blocked_by_player=w.get("blocked_by_player",0.)+dt
 return true

# A customer at the counter gets a glance. Staff keep their working stance
# and return to it without following passers-by with their whole body.
func patron(g,m,dt,fixed):
 if not m.has("rest_yaw"):m.rest_yaw=m.root.rotation.y
 var toward=g.actor.position-m.root.position
 var d=toward.length()
 if d>4.5:m.customer=false
 if d<2.55 and not m.get("customer",false):
  m.customer=true
  if g.mode=="foot" and g.game_time>=m.get("notice_again",0.) and facing(g.hero.root,-toward)>.12 and visible(g,m,g.hero.head.global_position):
   m.notice_again=g.game_time+18.
   m.look_time=g.game_time
 var t=g.game_time-m.get("look_time",-10.)
 m.attention=smoothstep(.08,.41,t)-smoothstep(1.01,1.98,t) if d<3.3 else 0.
 if fixed:
  var yaw=atan2(-toward.x,-toward.z)
  var turn=clampf(angle_difference(m.rest_yaw,yaw),-.51,.51)
  m.root.rotation.y=rotate_toward(m.root.rotation.y,m.rest_yaw+turn*m.attention,dt*2.4)
 elif m.attention>.01:
  m.root.rotation.y=rotate_toward(m.root.rotation.y,atan2(-toward.x,-toward.z),dt*2.6*m.attention)
