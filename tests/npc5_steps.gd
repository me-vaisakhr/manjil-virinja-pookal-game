extends SceneTree
# Check the actual foot path against the consecutive stair noses. The
# rotated leather sole has a longer forward reach than its ankle pivot.
const Flight=preload("res://veranda.gd")
const U=Vector3.UP
var failed={}
var samples=0
var worst=0.
var travel=0.
var highest=0.
var toe=0.
var heel=0.
func check(ok,label):
 if not ok:failed[label]=true

func inspect(r,direction,size,w):
 var facing=r.inside*direction
 var prior=[null,null]
 for n in range(-180,721):
  var q=float(n)/180.+.0001
  var k=floori(q)
  var ground=r.start+r.inside*(Flight.RUN*q)+r.side*.139+U*clampf(q*Flight.RISE,0.,Flight.TOP)
  for i in 2:
   samples+=1
   var a=Flight.pitch(r,ground,facing,i,w)
   var s=sin(a)
   var c=cos(a)
   var sole=.035*c-.051*s+Vector2(.026*c,.136*s).length()
   var ankle=Flight.contact(r,ground,facing,size,i,w,sole,a)
   var f=ankle-r.start
   var base=f.y-sole*size
   var along=f.dot(r.inside)+(.051*c+.035*s)*direction*size
   var radius=Vector2(.1365*c,.026*s).length()*size
   var edge=floori((along+radius)/Flight.RUN)
   var err=Flight.height(edge)-base
   worst=maxf(worst,err)
   check(err<.0001,"toe or heel hits riser")
   if posmod(k,2)==i or w==0.:
    check(absf(along-Flight.RUN*(k+.5))<.0001,"centred stance")
    check(absf(base-Flight.height(k))<.0001 and a==0.,"flat support")
    var flat=Flight.contact(r,ground,facing,size,i,w)
    check(flat.distance_to(ankle)<.0001,"neutral sandal compatibility")
   elif w==1.:
    toe=maxf(toe,a)
    heel=minf(heel,a)
    highest=maxf(highest,base-Flight.height(k+1))
    check(absf(a)<.39,"ankle pitch range")
   if w==1. and prior[i]!=null:
    travel=maxf(travel,ankle.distance_to(prior[i]))
   prior[i]=ankle
   var lower=Flight.contact(r,ground,facing,size,i,w,sole-.006,a)
   check(lower.distance_to(ankle-.006*size*U)<.0001,"alternate sole height")

func boundaries(r):
 # Exactly on a step boundary, the old phase test could leave one foot
 # standing on the lower tread even after motion had gone to zero.
 for k in range(-1,5):
  var p=r.start+r.inside*(k*Flight.RUN)
  for direction in [-1.,1.]:
   var face=r.inside*direction
   var a=Flight.contact(r,p,face,1.,0,0.)
   var b=Flight.contact(r,p,face,1.,1,0.)
   check(absf((a-b).dot(r.inside))<.0001 and absf(a.y-b.y)<.0001,"both feet on same tread at rest")
   for i in 2:
    var from=Flight.contact(r,p-r.inside*.00001,face,1.,i)
    var to=Flight.contact(r,p+r.inside*.00001,face,1.,i)
    check(from.distance_to(to)<.0001,"crossing an integer phase")

func _initialize():
 var f=Flight.new()
 for yaw in [0.,2.39]:
  var rot=Basis(U,yaw)
  f.add(Vector3(3.,.23,4.),rot,1.1)
  var r=f.runs.back()
  boundaries(r)
  for dir in [-1.,1.]:
   for size in [.67,1.,1.0675]:
    for motion in [0.,.2,.5,.84,1.]:
     inspect(r,dir,size,motion)
 check(travel<.014,"continuous swing")
 check(highest>.05 and highest<.09,"upper lip clearance")
 check(toe>.2 and heel<-.3,"direction dependent pitch")
 for error in failed:printerr("FAIL ",error)
 print("H5 steps ",samples," poses, riser overlap ",worst," m, max swing increment ",travel," m, peak clearance ",highest," m, failures ",failed.size())
 quit(int(not failed.is_empty()))
