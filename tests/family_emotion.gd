extends SceneTree
# Exercise the real cloned face, cloth, arm and walking solvers. No map,
# shared random stream or save file is needed to sample these reactions.
const Cast=preload("res://family_cast.gd")
const Home=preload("res://family_home.gd")
const Work=preload("res://family_work.gd")
const Day=preload("res://family_day.gd")
const Step=1./60.
class Village extends "res://cast.gd":
 var pos=Vector3(.57,0.,-1.24)
 var school={"people":preload("res://school_cast.gd").new()}
 func surface_height(_x,_z):return 0.

var cast=Cast.new()
var home=Home.new()
var work=Work.new()
var clock=0.
var errors=0

func check(ok,reason):
 if not ok:
  if errors<10:printerr("FAIL ",reason)
  errors+=1

func _initialize():run.call_deferred()

func _pose(g,h,a):
 clock+=Step
 var m=a.m
 work.hide_tools(a)
 if a.task in Day.HOME_POSES:
  cast.show_tool(g,a,"")
  a.p=Home.station(h,a.slot,a.task)
  home.pose(g,h,a,Step,clock)
 else:
  m.root.position=Vector3.ZERO
  m.root.rotation=Vector3.ZERO
  m.head.rotation=Vector3.ZERO
  m.pedestrian=true
  g.pose(m,Step,1.44 if a.walking else 0.)
  if a.task in ["Working","Lunch break"]:
   cast.show_tool(g,a,"")
   work.pose(g,a,Step,clock)
  else:cast.animate(g,h,a,clock,Step)
  g.finish_clothes(m)
 var fixed=[m.root,m.body,m.legs[0],m.legs[1],m.knees[0],m.knees[1],m.feet[0],m.feet[1],m.hands[1]]
 if a.walking or a.task not in ["Getting ready","Resting"]:fixed.append(m.hands[0])
 if a.task=="Sleeping":fixed.append(m.head)
 var before=fixed.map(func(v):return v.global_transform)
 cast.react(g,a,clock,Step)
 for j in fixed.size():
  check(before[j].is_equal_approx(fixed[j].global_transform),a.task+" displaced a locked joint "+str(j))
 check(m.head.transform.is_finite() and m.hands[0].global_transform.is_finite(),"non-finite reaction")
 a.greet=maxf(a.greet-Step,0.)

func _sample(g,h,a,mood,style):
 a.greet=3.
 a.mood=mood
 a["trait"]=style
 var m=a.m
 var prev=Vector3.ZERO
 var step=0.
 var angle=0.
 var high=-1.
 var low=1.
 var peak=0.
 var brow=0.
 var talk=0.
 var smile=0.
 for frame in 193:
  _pose(g,h,a)
  var hand=m.body.to_local(m.hands[0].global_position)
  if frame>0:step=maxf(step,prev.distance_to(hand))
  prev=hand
  if frame>36 and frame<75:
   high=maxf(high,hand.x)
   low=minf(low,hand.x)
  peak=maxf(peak,hand.y)
  angle=maxf(angle,absf(m.head.rotation.x))
  talk=maxf(talk,m.face_anim.mouth.get_blend_shape_value(1))
  if frame==58:
   smile=m.face_anim.mouth.get_blend_shape_value(0)
   brow=m.face_anim.brows.position.y
 print(a.task," ",style," ",mood," peak ",snappedf(peak,.01)," wave ",snappedf(high-low,.01)," peak step ",snappedf(step,.001)," smile ",snappedf(smile,.01)," pitch ",snappedf(angle,.01)," brow ",snappedf(brow,.0001))
 check(talk>.15,"no speech during greeting")
 check(step<.132,"arm jerk in "+mood)
 check(m.family_reaction.weight<.01,"gesture did not settle")
 return {"height":peak,"span":high-low,"brow":brow,"smile":smile,"angle":angle}

func run():
 var g=Village.new()
 root.add_child(g)
 var h={"preset":8,"who":"Thankamma","frame":Transform3D.IDENTITY,"k":1.,"index":6}
 Day.assign(h,0)
 var original=g.rng.state
 var a=h.family[0]
 var kid=h.family[2]
 cast.build(g,a)
 cast.build(g,kid)
 a.task="Getting ready"
 var other=kid.m.face_anim.mouth.get_blend_shape_value(0)
 _sample(g,h,a,"neutral","practical")
 for i in 40:_pose(g,h,a)
 check(not a.m.has("family_reaction"),"neutral pose retained the gesture")
 var lively=_sample(g,h,a,"happy","lively")
 var quiet=_sample(g,h,a,"warm","reserved")
 var wary=_sample(g,h,a,"wary","practical")
 var concerned=_sample(g,h,a,"worried","friendly")
 var grateful=_sample(g,h,a,"grateful","friendly")
 var thinking=_sample(g,h,a,"thoughtful","practical")
 check(lively.span>.135 and lively.height>1.49 and lively.smile>.90,"no clear wave or smile")
 check(quiet.span<lively.span*.8 and quiet.height<lively.height-.07,"reserved gesture too big")
 check(wary.brow<-.003 and concerned.brow>.003 and concerned.smile<.08,"brows or smile mismatch")
 check(grateful.angle>.2 and grateful.smile>.68,"thanks did not produce a bow and smile")
 check(thinking.height>1.34 and thinking.smile<.24,"missing thoughtful chin touch")
 check(kid.m.face_anim.mouth.get_blend_shape_value(0)==other,"expression leaked to sibling")
 kid.task="Resting"
 var seated=_sample(g,h,kid,"happy","friendly")
 check(seated.span>.13 and seated.height>1.45,"no visible seated reaction")
 # A change in mood alone can elicit a quieter reaction without speaking.
 kid.mood="grateful"
 for i in 56:_pose(g,h,kid)
 check(kid.m.family_reaction.weight>.9 and kid.m.face_anim.mouth.get_blend_shape_value(1)<.02,"silent reaction failed")
 for task in ["Working","Lunch break","Walking home","Cooking","Sorting vegetables","Sweeping","Winnowing","Playing","Eating","Studying","Sleeping"]:
  var actor=kid if task in ["Playing","Studying"] else a
  actor.task=task
  actor.walking=task=="Walking home"
  actor.trip.job="Field worker"
  actor.greet=3.
  actor.mood="happy"
  for i in 90:_pose(g,h,actor)
  if task=="Sleeping":check(not actor.m.face_anim.shell.visible,"sleeping eyes opened")
 check(g.rng.state==original and g.cast.is_empty(),"modified village cast or RNG")
 print("Family emotion tests ",errors," problems")
 quit(int(errors>0))
