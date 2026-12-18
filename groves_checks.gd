extends SceneTree
# Isolated component test, no production game or save files.
class Trial extends "res://cast.gd":
 var mode="foot"
 var board={}
 var swimming={"wet":false}
 var in_house=false
 var umbrellas={"requested":false}
 var tea=false
 var weather_amount=.64
 var active=""
 var prompt=""
 var pos=Vector3.ZERO
 var hero
 var cam
 var game_time=0.
 var mins=780.
 var yaw=0.
 var pitch=0.
 var speed=0.
 var day=1
 var fruit=0
 var note=""
 func message(t,_seconds):note=t
 func sound(_hz,_duration,_fall,_volume):pass
 func at(x,z):return height_at(x,z)
 func setup():
  grade()
  for lot in VILLAGE_PLAN:
   house_sites.append(Vector3(lot[0],height_at(lot[0],lot[1]),lot[1]))
   house_radii.append(plot_radius(lot[2]%2!=0))
  walls=StaticBody3D.new()
  add_child(walls)
  cam=Camera3D.new()
  add_child(cam)
  plaster=ShaderMaterial.new()
  grass_shader=ShaderMaterial.new()
  rng.seed=19840614
  trees()
  river_country()
  finish_palms()
  survey=self
  var yard=preload("res://plots16.gd").new()
  yard.setup(self)
  yard.local_buildings()
  Woods.new().orchard(self)
  hero=person(Vector3.ZERO,Color("336877"),ivory)

var g=Trial.new()
var orchard=preload("res://groves.gd").new()
var failures=0
func _initialize():call_deferred("run")

func check(p,why):
 if p:print("PASS ",why)
 else:
  failures+=1
  printerr("FAIL ",why," (phase ",orchard.phase,", note ",g.note,")")

func advance(seconds,dt=1./60.):
 for i in ceili(seconds/dt):
  g.game_time+=dt
  orchard.tick(g,dt)
  orchard.animate(g,dt)

func move(at):
 g.pos=at
 g.hero.root.position=at
 g.cam.position=at+Vector3(0,2.3,3.)
 g.cam.look_at(at+Vector3(0,1.7,-1.))

func run():
 root.add_child(g)
 g.setup()
 orchard.setup(g)
 await physics_frame
 await physics_frame
 print("Trees ",g.mango_sites.map(func(a):return a.center))
 check(orchard.orchards.size()>=5,"mango groves distributed across village")
 check(g.wind_trees.size()>orchard.orchards.size(),"banyan leaf fall")
 var trees=0
 var clear=true
 for child in g.get_children():
  if child is MultiMeshInstance3D:
   for i in child.multimesh.instance_count:
    var p=child.position+child.multimesh.get_instance_transform(i).origin
    trees+=1
    clear=clear and not g.in_field(p.x,p.z)
 check(trees>80 and clear,"batched palms keep all paddy plots clear (%d trees)"%trees)
 var first=orchard.orchards[0]
 var clear_huts=true
 for tree in orchard.orchards:
  for hut in g.hut_sites:
   var dist=(tree.center-hut.center).abs()-hut.half
   if maxf(dist.x,dist.z)<3.:clear_huts=false
 check(clear_huts,"mango canopies clear nearby huts")
 move(first.center+Vector3(0.,0.,2.63))
 check(orchard.prompt(g) and g.active=="Grove","pebble pick-up prompt")
 orchard.interact(g)
 advance(.88)
 check(orchard.holding and orchard.phase=="aim" and orchard.stone.visible,"reach down and aim")
 check(orchard.stone.position.distance_to(orchard._hand(g.hero))<.002,"stone anchored to hand")
 var prev=orchard.target
 check(orchard.control(g,KEY_TAB) and orchard.target!=prev,"cycle fruit")
 check(orchard.control(g,KEY_Q) and orchard.target==prev,"reverse target order")
 check(orchard.control(g,KEY_ESCAPE) and not orchard.holding and not orchard.stone.visible,"cancel without throwing")
 orchard.interact(g)
 advance(1.6)
 var fruit=orchard.target
 orchard.interact(g)
 advance(orchard.RELEASE+.06)
 check(orchard.phase=="flight" and not orchard.holding,"release stone")
 check(orchard._arc(orchard.duration).distance_to(fruit.at)<.08 and orchard._arc(.5*orchard.duration).y>(orchard.launch.y+fruit.at.y)*.5,"ballistic stone trajectory")
 advance(.66)
 check(fruit.state=="fall" and fruit.obj.position.y<fruit.at.y,"separate mango flight")
 advance(1.7)
 check(fruit.state=="ground" and fruit.hits>=1 and fruit.v.is_zero_approx(),"energy dissipates before the mango comes to rest")
 var dropped=fruit.obj.position
 orchard.restore(orchard.snapshot())
 check(orchard.settled.size()==1 and fruit.obj.position.distance_to(dropped)<.001,"fallen fruit survives save/load")
 move(fruit.obj.position+Vector3(-.32,-.106,.53))
 check(orchard.prompt(g) and "mango" in g.prompt,"collect fallen mango")
 orchard.interact(g)
 advance(1.)
 check(g.fruit==1 and not fruit.obj.visible,"award once after pick-up")
 var data=orchard.snapshot()
 orchard.reset()
 orchard.restore(data)
 advance(.2)
 check(fruit.state=="taken" and not fruit.obj.visible,"no duplicate harvest on load")
 g.day+=1
 advance(.1)
 check(fruit.state=="ripe" and fruit.obj.visible,"fresh crop the following day")
 orchard.interact(g)
 g.mode="drive"
 advance(.1)
 check(not orchard.holding and not orchard.stone.visible,"driving cancels throw")
 g.mode="foot"
 move(first.center+Vector3(0.,0.,2.63))
 orchard.interact(g)
 advance(.96)
 orchard.control(g,KEY_ESCAPE)
 for dt in [1./30.,1./120.]:
  orchard.interact(g)
  advance(1.6,dt)
  orchard.interact(g)
  advance(3.85,dt)
  check(orchard.settled.size()==1 and not orchard.busy(),"timed throw completes at %d Hz"%roundi(1./dt))
  orchard.reset()
 orchard.interact(g)
 advance(.84)
 orchard.interact(g)
 advance(4.)
 check(orchard.settled.is_empty() and orchard.phase=="idle","underpowered miss awards no fruit")
 orchard.interact(g)
 advance(1.6)
 orchard.trim=1.
 orchard.interact(g)
 advance(4.)
 check(orchard.settled.is_empty(),"bad horizontal aim misses the target")
 orchard.reset()
 orchard.interact(g)
 advance(1.6)
 orchard.control(g,KEY_Q)
 check(is_same(orchard.target,first.bird),"cycle to perched myna")
 orchard.control(g,KEY_E)
 advance(orchard.RELEASE+.72)
 check(first.bird.state=="flee" and first.bird.obj.position.distance_to(first.bird.at)>1.,"startle and bank away")
 advance(7.8)
 check(first.bird.state=="perch" and first.bird.obj.position==first.bird.at,"return to branch")
 orchard.reset()
 g.mins=180.
 advance(.1)
 check(not first.bird.obj.visible and orchard._choices(g).size()==first.crop.size(),"no exposed birds at night")
 g.mins=780.
 advance(.1)
 orchard.interact(g)
 advance(1.6)
 var chosen=orchard.target
 var other=first.crop[0] if not is_same(chosen,first.crop[0]) else first.crop[1]
 orchard.interact(g)
 advance(orchard.RELEASE)
 other.obj.position=orchard._arc(orchard.duration*.40)
 advance(3.)
 check(chosen.state=="ripe" and other.state=="ground" and orchard.settled.size()==1,"nearer mango intercepts the shot, no double award")
 orchard.reset()
 orchard.interact(g)
 advance(1.6)
 var wall=g.pos+Vector3(0,0,-.93)
 g.solid(wall.x,wall.z,4.,.25,5.,wall.y)
 await physics_frame
 await physics_frame
 orchard.interact(g)
 advance(2.4)
 check("other side" in g.note and orchard.flying.is_empty(),"solid barrier intercepts pebble")
 check(orchard.leaves.any(func(a):return a.obj.visible),"pooled leaves falling")
 g.free()
 print("GROVES failures = ",failures)
 quit(1 if failures else 0)
