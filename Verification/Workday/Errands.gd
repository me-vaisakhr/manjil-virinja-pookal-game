extends SceneTree
const J=preload("res://pedestrian_jobs.gd")
const D=preload("res://district_life.gd")
const S=preload("res://shop_hours.gd")
const C=preload("res://country.gd")
var day=1
var mins
var raining=false
var shops=S.new()
var c=C.new()
func road(z):return c.road(z)
func path_z(x):return c.path_z(x)
func surface_height(x,z):return 0.
func _initialize():
 var fail=false
 for time in [490.,940.]:
  for who in ["Sasi","Mary","Kannan","Radha","Babu","Suma","Unni","Latha","Jose"]:
   mins=time
   var w={"who":who,"m":{"root":Node3D.new(),"profile":{"child":who in ["Unni","Latha"]}},"speed":1.22}
   J.setup(self,w,mins)
   var events=[]
   var dt=.04
   var close=0
   for k in 12000:
    mins+=dt*.24
    if w.abode:break
    var label=J.describe(self,w)
    if k%5==0 and (events.is_empty() or events[-1]!=label.current):events.append(label.current)
    if J.hold(self,w,dt):continue
    var root=w.m.root
    var aim=J.aim(self,w)
    var diff=aim-root.position
    diff.y=0.
    if diff.length()<.12 and Vector2(root.position.x-w.route[w.next].x,root.position.z-w.route[w.next].z).length()<.17:
     J.arrive(w)
    elif diff.length()>.001:
     root.position+=diff.normalized()*minf(dt*J.pace(self,w),diff.length())
    for pole in [-30.,-17.,-3.,11.,25.]:
     if root.position.distance_to(Vector3(road(pole)-3.95,0.,pole))<.36:close+=1
   if not w.abode or close>0:
    print("FAIL ",who," ",w.index," ",w.m.root.position," goal ",w.route[w.next]," poles ",close)
    fail=true
   else:print("PASS ",who," ",events)
   w.m.root.free()
 for id in 40:
  var w={"child":id%3==1,"watch":id%3==2,"speed":1.4,"length":45.}
  J.district_plan(w,id,"shop","hut")
  var last=0.
  for i in ceili(w.period*50.)*2:
   var travel=D.progress(w,.02*i)
   if absf(travel-last)>.0285:fail=true
   last=travel
 c.free()
 print("ALL ",not fail)
 quit(int(fail))
