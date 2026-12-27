extends SceneTree
# Check contact with the actual ladder in sand_sites, in both directions.
const Motion=preload("res://sand_motion.gd")
const Identity=preload("res://identity.gd")
class Trial extends "res://cast.gd":
 var grade0=Vector3.ZERO
 func surface_height(x,z):return grade0.dot(Vector3(x,0.,z))
var faults={}
var frames=0
var peak_toe=0.
var peak_rail=0.
var peak_slip=0.
var min_deck=1.
var min_knee=1.
var max_lift=0.
var span=0.
var samples=0
func _initialize():run.call_deferred()
func check(ok,reason):
 if not ok:faults[reason]=true
func trial(g,size_cm,grade,reverse):
 var spec=Identity.preset(7 if size_cm==178 else (3 if size_cm==190 else 2))
 spec.height=size_cm
 var m=g.person(Vector3.ZERO,spec.shirt,spec.cloth,spec.hair,spec.female,1.1,spec)
 var axis=m.root.basis.orthonormalized()
 var size0=m.root.scale.x
 var rise=1.85+grade
 g.grade0=-axis.z*grade/3.22
 var prev=[null,null]
 var support=-1
 for n in 241:
  var t=(240.-n)/240. if reverse else n/240.
  var up=smoothstep(0.,.63,t)
  var over=smoothstep(.63,.84,t)
  var settle=smoothstep(.84,1.,t)
  var root_at=Vector3(0.,(rise+.05)*up+(.312 if not reverse else -.958)*settle,-.58*up-.4*over)
  m.root.position=axis*root_at
  Motion.pose(g,m,"climb",t,n/120.)
  frames+=1
  var rung=roundi(up*7.)
  var fixed=1-rung%2
  var nearest=10.
  for i in 2:
   var ankle=axis.transposed()*m.feet[i].global_position
   var toe=ankle-Vector3(0.,.061,.116)*size0
   var palm=axis.transposed()*m.hands[i].to_global(Vector3.DOWN*.052)
   var knee=axis.transposed()*m.knees[i].global_position
   check(ankle.is_finite() and palm.is_finite(),"invalid limb")
   if t<=.63 and i==fixed:
    var centre=Vector3(toe.x,rise*rung/7.+(.023 if rung else 0.),-.58*rung/7.)
    peak_toe=maxf(peak_toe,centre.distance_to(toe))
   if t>=.112 and t<=.346 and i!=fixed:
    var rail=Vector3((i*2.-1.)*.31,palm.y,-.58*palm.y/rise)
    peak_rail=maxf(peak_rail,rail.distance_to(palm))
    if support==i and prev[i]!=null:peak_slip=maxf(peak_slip,prev[i].distance_to(palm))
    support=i
    prev[i]=palm
    samples+=1
   if t>=.63:
    min_knee=minf(min_knee,knee.y-root_at.y)
    if t>=.84:min_deck=minf(min_deck,toe.y-root_at.y)
    max_lift=maxf(max_lift,toe.y-root_at.y)
    nearest=minf(nearest,minf(absf(toe.y-root_at.y),absf(toe.y-rise-.023)))
   if t>=.62 and t<.80:
    var shoulder=axis.transposed()*m.arms[i].global_position
    span=maxf(span,absf(palm.x)/size0)
    check(palm.z<=shoulder.z+.02,"hands behind shoulders during step over")
  if t>=.63:check(nearest<.002,"both feet unsupported over rail")
 m.root.free()
func run():
 var g=Trial.new()
 root.add_child(g)
 for size_cm in [155,178,190]:
  for grade in [-.09,0.,.18]:
   for reverse in [true,false]:trial(g,size_cm,grade,reverse)
 check(peak_toe<.002,"support foot lost rung")
 check(peak_rail<.003,"palm left ladder")
 check(peak_slip<.003,"moving planted palm")
 check(min_deck>-.001,"foot penetrated deck")
 check(min_knee>.085,"knee penetrated deck")
 check(max_lift>.13 and span>.45,"step over and balancing reach")
 print("H6 ladder ",frames," frames, ",samples," rail contacts. Max errors in m, rung ",peak_toe,", rail ",peak_rail,", held palm drift ",peak_slip,", deck ",min_deck,", knee height ",min_knee,", lift ",max_lift,", span ",span)
 for key in faults:printerr("FAIL ",key)
 g.free()
 quit(int(not faults.is_empty()))
