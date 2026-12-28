extends SceneTree
# Test the web pack, where Craft is the mobile geometry overlay.
const Craft=preload("res://craft.gd")
class Street extends "res://cast.gd":
 func surface_height(_x,_z):return 0.

var failures=0
var fractions=[]

func check(ok,label):
 if ok:print("PASS ",label)
 else:
  push_error(label)
  failures+=1

func check_trim():
 for axes in [[Vector3.RIGHT,Vector3.UP],[Vector3.RIGHT*2.,Vector3.BACK]]:
  var b=Craft.new()
  var steps=22
  b.box(Vector3.ZERO,Vector3.ONE,Color.BLACK)
  var offset=b.vertices.size()
  var first=b.indices.size()
  b.ring(Vector3.ZERO,axes[0],axes[1],.12,.005,Color.WHITE,steps)
  check(b.vertices.size()-offset==steps*4 and b.indices.size()-first==steps*24,"Tube shares both seams without end caps")
  var smooth=true
  var edges={}
  for i in range(first,b.indices.size(),3):
   var a=b.indices[i]
   var c=b.indices[i+1]
   var d=b.indices[i+2]
   var normal=(b.vertices[d]-b.vertices[a]).cross(b.vertices[c]-b.vertices[a])
   if normal.dot(b.normals[a])<=0.:smooth=false
   for j in 3:
    var j0=b.indices[i+j]
    var j1=b.indices[i+(j+1)%3]
    var edge=Vector2i(mini(j0,j1),maxi(j0,j1))
    edges[edge]=edges.get(edge,0)+1
  check(smooth and edges.size()==steps*12 and edges.values().all(func(n):return n==2),"Closed, consistently wound trim")
  check(b.vertices[offset].is_equal_approx(axes[0]*.12+Vector3.RIGHT*.005),"Authored outer edge")

func stage(_label,fraction):
 fractions.append(fraction)
 await process_frame

func roster(staged):
 var g=Street.new()
 root.add_child(g)
 g.rng.seed=19840614
 var avatar=await g.people(stage if staged else Callable())
 var result=[g.rng.state,g.cast.size(),g.walker.size(),avatar==g.cast[0]]
 for w in g.walker:result.append([w.who,w.route,w.delay,w.speed])
 g.free()
 return result

func _initialize():run.call_deferred()
func run():
 check_trim()
 var direct=await roster(false)
 var staged=await roster(true)
 check(staged==direct and staged[1]==16 and staged[2]==9 and staged[3],"Identical actor order, routes, speeds and random state across yields")
 var previous=.43
 var ok=fractions.size()==7
 for f in fractions:
  ok=ok and f>previous and f<.53
  previous=f
 check(ok,"Seven ordered loading updates during character creation")
 quit(failures)
