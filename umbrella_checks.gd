extends RefCounted
const Keys=preload("res://livery_checks.gd")
const Cover=preload("res://umbrella.gd")
const DT=1./60.

# Distance in the character's reference metres from the centre of the
# cranium to the shaft and the closest point on the opening dome.
static func gap(m):
 var a=m.umbrella
 var head=a.node.to_local(m.head.to_global(Vector3(0.,.16,-.005)))
 var r=Vector2(head.x,head.z).length()
 var lowest=r
 for i in 21:
  var u=i*.05
  var h=Cover.CROWN-Cover.DROP*(.157*u+.843*u*u)*a.cloth.scale.y
  var d=Vector2(head.y-h,r-Cover.SPAN*u*a.cloth.scale.x).length()
  lowest=minf(lowest,d)
 return lowest

static func wrist_error(m):
 return m.umbrella.node.to_global(Cover.WRIST).distance_to(m.hands[1].global_position)

static func run(g):
 if not g.test:return
 g.rescue()
 g.dialogue=""
 g.help=false
 g.show_map=false
 g.frozen=false
 var had_tea=g.tea
 var wet=g.raining
 var wanted=g.umbrellas.requested
 g.tea=false
 g.hand_anim=0.
 g.call_gesture=0.
 var m=g.hero
 var point=g.actor.position
 m.root.position=point
 g.umbrellas.requested=false
 Keys._key(g,KEY_4)
 var peak=0.
 var clear=INF
 var partial=false
 for j in 64:
  g.pose(m,DT,1.3)
  g.small_motion(m,DT,true,j>38,false)
  g.umbrellas.apply(g,m,DT)
  if not m.has("umbrella"):
   g.check(false,"4 deploys the player umbrella")
   return
  peak=maxf(peak,wrist_error(m))
  clear=minf(clear,gap(m))
  partial=partial or (m.umbrella.open>.12 and m.umbrella.open<.88)
 g.check(g.umbrellas.covered(m) and not m.hands[1].visible and partial and clear>.18,"4 raises a folded umbrella clear of the head before opening it")
 m.root.position=Vector3(-11.,.35,23.)
 g.umbrellas.apply(g,m,.71)
 g.check(not m.umbrella.node.visible and m.hands[1].visible,"indoors stows the umbrella and returns the open hand")
 m.root.position=point
 g.umbrellas.apply(g,m,.81)
 var outside=g.umbrellas.covered(m)
 g.tea=true
 g.umbrellas.apply(g,m,DT)
 g.check(outside and not m.umbrella.node.visible and m.hands[1].visible,"outside restores cover and tea delivery takes priority over the grip")
 g.tea=false
 g.umbrellas.apply(g,m,.81)
 Keys._key(g,KEY_4)
 g.umbrellas.apply(g,m,.59)
 g.check(not m.umbrella.node.visible and not g.umbrellas.requested and m.hands[1].visible,"putting away the umbrella releases the gripping hand")
 _stagger(g)
 var guards=[]
 for index in [0,6,7]:
  var w=g.walker[index]
  var actor=w.m
  var origin=actor.root.transform
  actor.root.position=Vector3(2.4,.1,12.)
  g.raining=true
  for k in 70:
   g.pose(actor,DT,1.44)
   g.small_motion(actor,DT,k>40,k>54,false)
   g.umbrellas.tick_walker(g,w,DT)
   g.umbrellas.apply(g,actor,DT)
   if actor.umbrella.lift>.01:
    peak=maxf(peak,wrist_error(actor))
    clear=minf(clear,gap(actor))
  var open=w.shade.visible and g.umbrellas.covered(actor) and not actor.hands[1].visible
  g.raining=false
  g.umbrellas.tick_walker(g,w,.65)
  guards.append(open and not w.shade.visible and actor.hands[1].visible)
  actor.root.transform=origin
  g.pose(actor,DT,0.)
  g.raining=wet
  g.umbrellas.tick_walker(g,w,.85)
  g.umbrellas.apply(g,actor,DT)
 print("UMBRELLA  maximum socket error %.6f m  minimum scalp-centre distance %.3f m"%[peak,clear])
 g.check(guards.all(func(ok):return ok) and peak<.0003 and clear>.175,"adult and both school walkers hold the shaft through gait and speech, releasing in dry weather")
 g.raining=wet
 g.tea=had_tea
 g.umbrellas.requested=wanted
 g.pose(m,DT,0.)
 g.umbrellas.apply(g,m,.88)

static func _stagger(g):
 var rises={}
 var folds={}
 var responsive=true
 # Use the game's seeded actors, including both schoolchildren.
 for w in g.walker:
  if not w.m.has("umbrella"):continue
  var m=w.m
  var saved=m.umbrella
  # Avoid changing the live actors or hit testing a service worker.
  var node=Node3D.new()
  node.hide()
  var trial={"umbrella":{"node":node,"lift":0.,"owned":false,"open":0.,"request":false,"delay":0.,
   "raise_delay":saved.raise_delay,"stow_delay":saved.stow_delay}}
  var raised=false
  for tick in 65:
   g.umbrellas._react(trial,DT,true,false)
   if node.visible and not raised:
    raised=true
    rises[tick]=true
  responsive=responsive and trial.umbrella.lift==1.
  for tick in 40:
   g.umbrellas._react(trial,DT,false,false)
   if not node.visible:
    folds[tick]=true
    break
  responsive=responsive and not node.visible
  g.umbrellas._react(trial,.33,true,false)
  g.umbrellas._react(trial,DT,false,true)
  responsive=responsive and not node.visible and trial.umbrella.delay==0.
  node.free()
 print("Umbrella deployment frames ",rises.keys()," stow frames ",folds.keys())
 g.check(responsive and rises.size()>=3 and not rises.has(0) and folds.size()>=2,"NPC shade deployment and stow are staggered without delaying shelter")
