extends SceneTree
# godot --headless --path . --script res://dining_checks.gd
const Dining=preload("res://dining.gd")
const Food=preload("res://refreshments.gd")
const Identity=preload("res://identity.gd")
const DT=.05
var failures=0
var count=0
var peak=0.
var worst=""
var meals=0
class Audio:
 var sounds=[]
 func emit(_g,sound,_pt,_db):sounds.append(sound)
class Trial extends "res://cast.gd":
 var mins=940.
 var contacts=Audio.new()
 var chaya=preload("res://chaya.gd").new()
 func surface_height(_x,_z):return 0.
func _init():call_deferred("run")
func check(ok,label):
 count+=1
 if not ok:
  failures+=1
  if failures<22:printerr("FAIL ",label)
func run():
 var g=Trial.new()
 root.add_child(g)
 g.rng.seed=482
 var food=Food.new()
 var meal=Dining.new()
 for cfg in [[0,178],[2,155],[5,166],[11,190],[13,137],[14,108]]:
  var p=Identity.preset(cfg[0])
  p.height=cfg[1]
  var m=g.person(Vector3.ZERO,g.ivory,g.teal,0,false,-1.286,p)
  var size0=p.height/178.
  for stance in 4:
   var sitting=stance==0
   var pocket=stance==2
   var items=["banana","biscuit","murukku","unda"] if stance==3 else (Food.SIP+Food.PORTIONS.keys() if not pocket else ["banana","pazhampori"])
   for id in items:
    var label="%s %s %s"%[cfg,stance,id]
    var axis=m.root.global_basis.orthonormalized()
    var height=.315 if sitting else (.865 if stance==3 else 1.201)
    height=minf(height,.35*size0 if sitting else 1.06*size0)
    var distance=.43 if sitting else (.515 if stance==3 else .50)
    distance=minf(distance,(.725 if stance==3 else .735)*size0)
    var offset=(.13 if id!="banana" else -.13) if stance==3 else 0.
    var pos=axis*Vector3(offset,height+.009,-distance)
    var model=food.make(g,id)
    var transform=Transform3D(axis,pos)
    model.global_transform=transform
    g.contacts.sounds.clear()
    check(meal.begin(g,m,model,id,sitting,pocket),label+" starts")
    var prior=1.
    var dip=false
    var held=false
    var ok=true
    var stamp=0.
    var largest=0.
    var overlap=0.
    var eyes=true
    while meal.active:
     g.pose(m,DT,0.,2 if sitting else 0)
     g.small_motion(m,DT)
     meal.tick(g,DT)
     if meal.wrist_error>peak:
      peak=meal.wrist_error
      worst=label+" at "+str(snappedf(meal.elapsed,.01))
     if meal.wrist_error>largest:
      largest=meal.wrist_error
      stamp=meal.elapsed
     dip=dip or meal.dipping
     held=held or meal.in_hand
     ok=ok and meal.fraction<=prior+.001 and meal.fraction>=-.0001 and m.hands[1].global_transform.is_finite()
     prior=meal.fraction
     for iris in m.face_anim.pupils:
      eyes=eyes and absf(iris[0].position.y-iris[1].y)<.0022
     if sitting:
      # Six points along each forearm against the upper desk edge.
      for k in 2:
       var elbow=m.fore[k].global_position
       for r in 6:
        var q=axis.inverse()*elbow.lerp(m.hands[k].global_position,r*.2)
        var radius=lerpf(.053,.035,r*.2)*size0
        overlap=maxf(overlap,radius-maxf(q.z+.25,q.y-height))
    check(eyes,label+" gaze")
    if sitting:check(overlap<.001,label+" elbow clearance "+str(overlap))
    check(held and meal.contacts>0 and meal.lip_error<.001,label+" lips")
    check(ok and prior==0.,label+" empty")
    check(meal.wrist_error<.005,label+" wrist error "+str(1000.*largest)+" mm at "+str(snappedf(stamp,.01)))
    check(dip==(id in Food.DISH),label+" dip")
    check(g.contacts.sounds.count(meal._sound)==meal._count and g.contacts.sounds.count("glass")==int(id in Food.SIP),label+" audio")
    check(m.hands[1].visible and not m.holding_cup and model.global_transform.is_equal_approx(transform),label+" reset")
    meals+=1
    model.free()
  var model=food.make(g,"chaya")
  model.position=m.root.global_basis.orthonormalized()*Vector3(0.,.3,-.4)
  var original=model.global_transform
  meal.begin(g,m,model,"chaya",true)
  g.pose(m,DT,0.,2)
  meal.tick(g,1.7)
  meal.cancel()
  check(m.hands[1].visible and not m.holding_cup and model.global_transform.is_equal_approx(original) and not meal.active,"interruption")
  model.free()
  m.root.free()
  g.cast.clear()
 print("Dining checks ",count," meals ",meals," failures ",failures," peak wrist ",peak," ",worst)
 g.free()
 quit(1 if failures else 0)
