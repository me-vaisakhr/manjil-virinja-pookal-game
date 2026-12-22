extends SceneTree
# godot --headless --path . --script res://well21_checks.gd
# Use a real avatar rig and a private copy of the courtyard so the tests
# never grant water to a saved character.
class Sounds:
 var notes=[]
 func emit(_g,kind,_at,_level):notes.append(kind)

class Yard:
 extends "res://cast.gd"
 var actor=CharacterBody3D.new()
 var cam=Camera3D.new()
 var well=preload("res://well21.gd").new()
 var umbrellas=preload("res://umbrella.gd").new()
 var contacts=Sounds.new()
 var mode="foot"
 var board={}
 var hero
 var hand_anim=0.
 var call_gesture=0.
 var active="Well"
 var prompt=""
 var speed=0.
 var flags={}
 var stamina=55.
 var finishes=0
 var failures=0
 func finished(_msg):finishes+=1
 func message(_msg,_time):pass
 func check(ok,label):
  if ok:print("PASS ",label)
  else:
   failures+=1
   push_error(label)
 func setup():
  grade()
  walls=StaticBody3D.new()
  add_child(walls)
  add_child(actor)
  add_child(cam)
  well.setup(self,well.CENTER)
  hero=person(Vector3.ZERO,Color.WHITE,Color.WHITE)
  hero.avatar=true

func _initialize():
 call_deferred("_test")

func _test():
 var g=Yard.new()
 root.add_child(g)
 g.setup()
 _exercise(g,g)
 var n=g.failures
 g.free()
 quit(n)

static func run(host):
 var g=Yard.new()
 host.add_child(g)
 g.setup()
 _exercise(g,host)
 g.free()

static func _exercise(g,host):
 var w=g.well
 var m=g.hero
 g.actor.position=w.base.to_global(Vector3(0.,0.,-1.46))
 w.start(g)
 host.check(not w.busy,"no drawing through the rear of the yard")
 g.actor.position=w.base.to_global(Vector3(.41,0.,1.62))
 w.start(g)
 var ok=true
 for i in 300:
  w.step(g,1./30.)
  var at=w.base.to_local(g.actor.position)
  var edge=Vector2(maxf(0.,absf(at.x)-w.HALF),maxf(0.,absf(at.z)-w.HALF))
  if edge.length()<.318:ok=false
  if w.elapsed>1.8:break
 host.check(ok and w.elapsed>1.8 and w.fill.visible and w.pail.position.y+.235<w.LEVEL,"approach from gate, submerge and fill")
 w.cancel(g)
 host.check(not w.busy and not g.flags.has("water") and not w.fill.visible and g.finishes==0 and g.stamina==55.,"cancelled draw restores bucket without water or stamina")
 for height in [178,108,190]:
  var dt=1./60. if height==178 else 1./30.
  m.profile.height=height
  m.root.scale=Vector3.ONE*(height/178.)
  g.actor.position=w.base.to_global(Vector3(-.39,0.,1.46))
  g.stamina=55.
  g.flags.clear()
  g.finishes=0
  g.contacts.notes.clear()
  w.start(g)
  var error=0.
  var slip=0.
  var grip=0.
  var beats=[0,0]
  var travel=0.
  var on_screen=true
  var paid_early=false
  var raised=false
  var splashed=false
  var peak=0.
  for i in 540:
   w.step(g,dt)
   if not w.busy:break
   m.root.position=g.actor.position
   g.pose(m,dt,g.speed)
   var ankles=[m.feet[0].global_position,m.feet[1].global_position]
   w.animate(g,dt)
   w.camera(g,dt)
   var knot=w.pail.to_global(Vector3.UP*w.KNOT)
   if w.elapsed>.2:
    var view=g.cam.to_local(w.pail.to_global(Vector3.UP*.11))
    if absf(view.x)>-view.z*.77 or absf(view.y)>-view.z*.53:on_screen=false
   if w.elapsed>w.HAUL and w.elapsed<w.TOP:
    travel=maxf(travel,absf(w.pail.position.y+w.bindings[1].position.y-w.HIGH-w.FIRST_WRAP-w.WRAP_GAP))
   error=maxf(error,w.load_line.global_position.distance_to(knot))
   error=maxf(error,w.load_line.to_global(Vector3.UP).distance_to(w.base.to_global(w.DROP+Vector3.UP*w.AXLE)))
   for j in 2:
    slip=maxf(slip,ankles[j].distance_to(m.feet[j].global_position))
    if w.hands[j].visible and w.elapsed>w.HAUL and w.elapsed<w.TOP:
     beats[j]+=1
     grip=maxf(grip,w.hands[j].global_position.distance_to(w.targets[j]))
   if w.spray.any(func(d):return d.visible):splashed=true
   if w.elapsed>w.HAUL and w.fill.visible:
    peak=maxf(peak,w.pail.position.y)
    if w.pail.position.y>.8:raised=true
   if g.flags.has("water") or g.stamina!=55.:paid_early=true
   if i==50:w.start(g)
  print("Well ",height," cm · rope ",error," grip ",grip," ankle ",slip," peak ",peak)
  host.check(on_screen and travel<.004 and grip<.003 and slip<.003 and error<.001 and mini(beats[0],beats[1])>10,"attached rope, alternating grip and planted feet at %d cm"%height)
  host.check(raised and splashed and w.strokes==3 and g.contacts.notes.count("pull")==3 and g.contacts.notes.count("splash")==1,"visible splash, three pulls and full pail lifted over rim")
  host.check(not paid_early and not w.busy and g.flags.get("water",false) and g.finishes==1 and g.stamina==71. and w.pail.position.is_equal_approx(w.REST) and w.fill.visible and m.hands[0].visible and m.hands[1].visible,"single water reward on set-down, then release hands")
