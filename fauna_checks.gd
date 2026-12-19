extends SceneTree
# godot --headless --script res://fauna_checks.gd
class Trial extends "res://cast.gd":
 var fauna=preload("res://fauna.gd").new()
 var mode="foot"
 var dog_home=Vector3.ZERO
 var canine=CharacterBody3D.new()
 var hero
 var pos=Vector3.ZERO
 var swimming={"wet":false}
 var board={}
 var in_house=false
 var speed=0.
 var mins=550.
 var day=1
 var tea=false
 var fish=1
 var fruit=1
 var flags={}
 var active=""
 var prompt=""
 var actions=[]
 func menu(_label,list):actions=list
 func message(_words,_delay):pass
 func stay():pass
var bad=0
var passed=0
var g
var f
func check(ok,msg):
 if ok:passed+=1
 else:
  printerr("FAIL: ",msg)
  bad+=1
func _init():call_deferred("go")
func locate(p):
 g.pos=Vector3(p.x,g.surface_height(p.x,p.z),p.z)
 g.hero.root.position=g.pos
func step(n):
 for i in n:
  f.tick(g,.033)
  g.pose(g.hero,.033,0.)
  f.animate(g,.033)
func go():
 g=Trial.new()
 root.add_child(g)
 g.add_child(g.canine)
 g.rng.seed=19840614
 g.grade()
 g.hero=g.person(Vector3.ZERO,g.ivory,g.teal)
 f=g.fauna
 f.setup(g)
 check(f.herd.size()==4,"Four animal rigs")
 for r in f.herd:
  check(r.tail.size()==6 and r.eyes.size()==2 and r.legs.size()==4,r.title+" rig")
  var p=Vector2(r.root.position.x,r.root.position.z)
  var h=Vector2(.68,.97)
  check(f.blocks(p,Vector2.RIGHT,h,p,Vector2.RIGHT),r.title+" vehicle stops")
  check(not f.blocks(p+Vector2(9.,0),Vector2.RIGHT,h,p,Vector2.RIGHT),r.title+" escape permitted")
  var actor=r.root.position+r.root.basis.x.normalized()*(r.half.x+.303)
  check(f.slide(actor,-r.root.basis.x.normalized(),.303,.033).length()<.002,r.title+" walking contact")
  for feed in [false,true]:
   var offset=r.root.basis.x.normalized()*(r.half.x+.38)-r.root.basis.z*(1.08 if r.bovine else .49)
   locate(r.root.position+offset)
   step(15)
   check(f.prompt(g) and g.active=="Fauna",r.title+" prompt")
   f.interact(g)
   check(g.actions.size()==3,r.title+" menu")
   if g.actions.size()<3:continue
   g.actions[int(feed)][1].call()
   step(39)
   check(f.handling==r,r.title+" reaction")
   check(r.meal.visible==feed,r.title+" food in hand")
   var hand=g.hero.hands[1].to_global(Vector3(0,-.057,0))
   var aim=f.touch(r,g.pos)
   if not r.squirrel or feed:
    check(hand.distance_to(aim)<.026,r.title+" palm contact "+str(hand.distance_to(aim)))
   else:check(r.body.rotation.x>.52,r.title+" looks up with raised forepaws")
   step(55)
   check(not f.handling and not r.meal.visible,r.title+" release")
  f.prompt(g)
  f.interact(g)
  check(g.actions.size()==2,r.title+" digestion")
  check(g.flags.get("fed_"+r.kind,0)>g.day*1440.+g.mins,r.title+" feeding time saved")
 check(g.fish==0 and g.fruit==0,"One fish and one mango eaten")
 locate(Vector3(1,0,12))
 var travelled={}
 var lowest=999.
 var lowest_hoof=999.
 for i in 840:
  f.tick(g,.05)
  for r in f.herd:
   if r.home.distance_to(r.root.position)>.26:travelled[r.title]=true
   if r.bovine:
    var nose=r.head.to_global(Vector3(0,-.147,-.35))
    lowest=minf(nose.y-g.surface_height(nose.x,nose.z),lowest)
   for leg in r.legs:
    var pt=leg.foot.global_position-Vector3.UP*.1*r.height
    lowest_hoof=minf(pt.y-g.surface_height(pt.x,pt.z),lowest_hoof)
 print("grazing and foot clearance ",lowest," ",lowest_hoof)
 check(lowest>-.04,"Grazing height")
 check(lowest_hoof>-.024,"Foot height")
 check(travelled.size()==4,"Roaming")
 g.mins=183.
 step(65)
 for r in f.herd:
  check(r.nap>.95 and r.speed<.01 and r.eyes[0].scale.y<.1,r.title+" asleep")
  locate(r.root.position+Vector3(.56,0,0))
  check(f.prompt(g),"sleep prompt")
  f.interact(g)
  check(g.actions.size()==1,"No feeding during sleep")
 g.mins=615.
 step(63)
 for r in f.herd:check(r.nap<.02,r.title+" awake")
 for r in f.herd:
  if not r.squirrel:palm_checks(r)
 for r in f.herd:
  tail_checks(r)
  turn_checks(r)
 f.family(g)
 var kitten=f.herd[4]
 locate(kitten.root.position+Vector3.RIGHT*1.3)
 check(f.prompt(g,true) and g.prompt.begins_with("Pet") and not g.prompt.contains("Feed"),"Kitten at calling distance without fish")
 f.interact(g)
 g.actions[0][1].call()
 step(62)
 check(f.handling==kitten and not f.approaching and not f.feeding,"Malli walks into petting range")
 step(95)
 g.fish=1
 locate(kitten.root.position+Vector3.RIGHT*1.3)
 check(f.prompt(g,true) and g.prompt.contains("Feed fish"),"Offer fish")
 f.interact(g)
 g.actions[1][1].call()
 check(g.fish==1 and f.approaching,"Keep fish until kitten arrives")
 step(62)
 check(g.fish==0 and f.handling==kitten and f.feeding and g.flags.has("fed_Malli"),"Kitten eats one fish")
 step(96)
 check(f.prompt(g,true) and not g.prompt.contains("Feed"),"Pet after feeding")
 locate(Vector3(110.,0.,0.))
 var furthest={}
 for i in 480:
  f.tick(g,.25)
  for r in f.herd:furthest[r.title]=maxf(furthest.get(r.title,0.),r.root.position.distance_to(r.home))
 print("Maximum roam distance in metres ",furthest)
 check(furthest.values().filter(func(d):return d>6.).size()>=4,"Animals leave their original patches off camera")
 var birds=preload("res://village_birds.gd").new()
 birds.setup(g)
 for r in birds.flock:r.wait=0.
 var banked=false
 var landed=false
 for i in 480:
  birds.tick(g,1./30.,Vector3(0.,0.,30.),i/30.)
  for r in birds.flock:
   if r.flight>0. and absf(r.body.rotation.z)>.1 and r.legs.rotation.x< -1.:banked=true
   if r.flight<=0. and r.has("finish") and r.body.position==r.finish and not r.wings[0].visible and is_zero_approx(r.legs.rotation.x):landed=true
 check(banked and landed,"Birds tuck legs, bank and fold wings on landing")
 print("Fauna checks: ",passed," passed, ",bad," failed")
 quit(1 if bad else 0)

# Validate the actual skinned mesh and bone transforms, including both
# transitions to prone, a grazing pass, a lifted tail and a walk cycle.
func tail_checks(r):
 var rig=r.tail_rig
 var mesh=r.tail_mesh
 var arrays=mesh.mesh.surface_get_arrays(0)
 var vertices=arrays[Mesh.ARRAY_VERTEX]
 var skin=mesh.skin
 var weights=arrays[Mesh.ARRAY_WEIGHTS]
 var bones=arrays[Mesh.ARRAY_BONES]
 var min_height=INF
 var shortest=INF
 var longest=0.
 var min_x=INF
 var max_x=-INF
 var low=INF
 var steepest=0.
 var shift=0.
 var highest=-INF
 var last_tip=Vector3.ZERO
 var max_gap=0.
 var start=r.body.to_local(rig.global_position)
 check(start.z<(.60 if r.bovine else .54) and absf(start.x)<.01 and start.y<.18,r.title+" root embedded in rump")
 check(skin.get_bind_count()==6 and rig.get_bone_count()==6 and vertices.size()==190,r.title+" single weighted tail")
 for j in 420:
  var t=j/30.
  r.clock=t
  r.stride=fposmod(t*1.9,1.)
  r.walk=smoothstep(3.,4.,t)*(1.-smoothstep(6.,7.,t))
  r.tail_up=smoothstep(1.,2.,t)*(1.-smoothstep(5.,7.,t))
  r.graze=smoothstep(0.,1.,t)*(1.-smoothstep(2.,3.,t)) if r.bovine else 0.
  r.nap=smoothstep(8.,9.3,t)*(1.-smoothstep(11.,12.3,t))
  f.pose(g,r,1./30.)
  var pose=[]
  for i in 6:
   var joint=rig.get_bone_global_pose(i)
   var target=rig.get_bone_global_pose(i+1).origin if i<5 else r.tail_tip
   max_gap=maxf(max_gap,target.distance_to(joint*(Vector3.BACK*r.link)))
   shortest=minf(shortest,target.distance_to(joint.origin))
   longest=maxf(longest,target.distance_to(joint.origin))
   if i>0:steepest=maxf(steepest,rig.get_bone_pose_rotation(i).get_angle())
   pose.append(joint*skin.get_bind_pose(i))
  var tip=r.tail_tip
  if j>0:shift=maxf(shift,last_tip.distance_to(tip))
  last_tip=tip
  if t<7.:
   min_x=minf(min_x,tip.x)
   max_x=maxf(max_x,tip.x)
   low=minf(low,tip.y)
   highest=maxf(highest,tip.y)
  # Sample every ring at full radius in the poses nearest terrain.
  if j%6==0:
   for k in vertices.size():
    var p=Vector3.ZERO
    for slot in [k*4,k*4+1]:
     p+=(pose[bones[slot]]*vertices[k])*weights[slot]
    var at=rig.to_global(p)
    min_height=minf(min_height,at.y-g.surface_height(at.x,at.z))
 print(r.kind," tail ground %.4f, joint %.4f, step %.4f, travel %.4f, tip %.4f to %.4f"%[min_height,steepest,shift,max_x-min_x,low,highest])
 check(max_gap<.0001 and absf(shortest-r.link)<.0001 and absf(longest-r.link)<.0001,r.title+" connected fixed-length links")
 check(steepest<1.4,r.title+" continuous joint tangents")
 check(shift<.18,r.title+" no abrupt tip jumps")
 check(min_height>-.012,r.title+" fur stays above terrain")
 check(max_x-min_x>.21,r.title+" lateral tail motion")
 if r.bovine:check(low<-.69 and highest<-.40,r.title+" hanging switch")
 elif r.cat:check(low<-.29 and highest>.72,"Tabby raises and lowers her tail")
 else:check(highest>.68,"Squirrel arches its plume")

func palm_checks(r):
 var worst=0.
 for h in [108.,138.,155.,178.,190.]:
  g.hero.root.scale=Vector3.ONE*h/178.
  for side in [-1.,1.]:
   for z in [-1.1,-.46,.22]:
    locate(r.root.position+r.root.basis.x.normalized()*(r.half.x+.32)*side+r.root.basis.z*z)
    check(f.available(g,r),r.title+" approachable")
    f.begin(g,r,false)
    step(30)
    for i in 8:
     step(3)
     var palm=g.hero.hands[1].to_global(Vector3(0,-.057,0))
     worst=maxf(worst,palm.distance_to(f.touch(r,g.pos)))
    step(34)
 g.hero.root.scale=Vector3.ONE
 print(r.kind," maximum palm gap %.4f m"%worst)
 check(worst<.021,r.title+" visitor contact at five heights from both sides")


func turn_checks(r):
 var closest=INF
 var narrowest=INF
 r.walk=1.
 r.nap=0.
 for i in 620:
  r.clock=i*.033
  r.turn=sin(i*.012)
  r.stride=fposmod(i*.017,1.)
  f.pose(g,r,.033)
  for leg in r.legs:
   narrowest=minf(narrowest,leg.foot.position.x*signf(leg.origin.x))
   if not leg.rear:continue
   # Check each part of the tail against both parts of the hind leg.
   var heel=leg.hock.global_position
   for j in range(1,6):
    var a=r.tail_rig.to_global(r.tail[j].origin)
    var b=r.tail_rig.to_global(r.tail[j].origin+r.tail[j].basis.z*r.link)
    for end in [leg.lower.global_position,leg.foot.global_position]:
     var pair=Geometry3D.get_closest_points_between_segments(a,b,heel,end)
     closest=minf(closest,pair[0].distance_to(pair[1])/r.height)
 check(narrowest>.05,r.title+" no crossing feet during pivots")
 check(closest>(.103 if r.bovine else (.14 if r.cat else .22)),r.title+" tail clears both hocks")
