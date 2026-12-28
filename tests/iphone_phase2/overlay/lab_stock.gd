extends RefCounted
# Only change meshes on the existing display nodes. The stock count, labels,
# grip positions and individual food the player receives are independent.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const Z=Vector3.BACK
var displays=[]
var reduced=0

func setup(g):
 var cache={}
 for display in g.cafe_layout.displays:
  var parts=[]
  for child in display.node.get_children():
   if not child.has_meta("stock") or not child is MeshInstance3D:continue
   var index=child.get_meta("stock")
   var key=display.id+str(index if display.id=="banana" else 0)
   if not cache.has(key):cache[key]=_shape(display.id,index)
   parts.append([child,child.mesh,cache[key]])
  if parts.size():displays.append({"parts":parts,"at":display.pos,"far":false})
 tick(g)

func tick(g):
 var eye=g.cam.global_position
 reduced=0
 for d in displays:
  var gap=eye.distance_squared_to(d.at)
  var far=gap>(2.5*2.5 if d.far else 3.*3.)
  if far:reduced+=1
  if far==d.far:continue
  d.far=far
  for row in d.parts:row[0].mesh=row[2 if far else 1]

func _shape(kind,index):
 var b=Craft.new()
 b.anatomical=true
 match kind:
  "biscuit":
   for i in 6:
    var p=Z.rotated(U,TAU*i/6.)*.067
    for j in 3:
     var bottom=p+U*(.0125*j)
     b.rod(bottom,bottom+U*.011,.03,Color("d69846").lightened(.055*j),.029,6)
  "murukku":
   for height in [.010,.029]:
    var p=U*height
    for radius in [.029,.064]:
     b.ring(p,Vector3.RIGHT,Z,radius,.012,Color("d17a26"),9)
  "unda":
   for i in 12:
    var p=Z.rotated(U,i*TAU/(8. if i<8 else 4.))*(.081 if i<8 else .038)
    b.egg(p+U*.019,Vector3(.021,.019,.021),Color("ab5723").lightened(.05*(i%4)),5,3)
  "banana":
   var count=10-index/2
   for i in count:
    var radius=Z.rotated(U,index*.476+i*TAU/count)
    var base=U*(-.126-index*.105)+radius*.023
    var reach=radius*(.17-.007*index+.019*sin(index*21+i*5)+.006*cos(i*2.))
    var fall=.131+.013*cos(i+2.*index)
    var mid=base+reach*.58-U*fall*.95
    var end=base+reach-U*fall*sin(2.06+.21*sin(i+4.*index))+U.cross(radius)*.023
    var col=Color("f2ad16").lerp(Color("fce65e"),.48+.4*sin(index*3+i*8))
    b.rod(base,mid,.011,col,.023,6)
    b.rod(mid,end,.023,col,.006,6)
    b.rod(end,end+radius*.009,.006,Color("46301f"),.004,4)
 var holder=Node3D.new()
 var mesh=b.flush(holder).mesh
 holder.free()
 return mesh
