extends RefCounted
# Counter coordinates in metres. The customer looks along -Z, down onto +Y.
const Craft=preload("res://craft.gd")
const Gear=preload("res://keepsake.gd")
const Cloth=preload("res://textile_models.gd")
const Stock=preload("res://provision_models.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const BRASS=Color("dfae56")
const BRIGHT=Color("ffdf95")
const STEEL=Color("cfdbdb")
const VELVET=Color("163e3b")
const INK=Color("163931")
const PAPER=Color("ffecb2")
const JADE=Color("40836e")
const LAC=Color("9d392a")

# Draw a fictional tender as flat, batched ink. No font or texture downloads
# are needed in the web build. Coordinates on the note are in millimetres.
const DIGITS=[
 [2,0,8,0,11,3,11,15,8,18,2,18,0,15,0,3,2,0],
 [1,4,6,0,6,18],[0,4,3,0,8,0,11,3,11,6,0,18,11,18],
 [0,0,10,0,4,8,8,8,11,11,11,15,8,18,1,18],
 [9,18,9,0,0,12,12,12],[11,0,1,0,0,8,8,8,11,11,11,15,8,18,0,18],
 [10,0,5,0,0,6,0,15,3,18,8,18,11,15,11,11,8,8,0,8],
 [0,0,11,0,3,18],[3,0,8,0,11,3,11,6,8,9,3,9,0,12,0,15,3,18,8,18,11,15,11,12,8,9,3,9,0,6,0,3,3,0],
 [1,18,6,18,11,12,11,3,8,0,3,0,0,3,0,7,3,10,11,10]
]

static func _stroke(b,points,at,scale0,thick,ink):
 var a=at+(X*points[0]+Z*points[1])*scale0
 for i in range(2,points.size(),2):
  var c=at+(X*points[i]+Z*points[i+1])*scale0
  var dir=(c-a).normalized()*thick*.5
  var side=Y.cross(dir)
  b.face(a-dir-side,c+dir-side,c+dir+side,a-dir+side,ink)
  a=c

static func cash(amount)->Node3D:
 var root=Node3D.new()
 root.name="Tender"
 var b=Craft.new()
 b.box(Vector3.ZERO,Vector3(.20,.00055,.094),PAPER)
 # A double keyline, block-printed corners and a fine wave border.
 for sign0 in [-1.,1.]:
  for i in 2:
   var u=.095-i*.004
   var v=.042-i*.004
   var w=.003 if i==0 else .001
   b.box(Vector3(0,.00031,v*sign0),Vector3(u*2.+w,.00005,w),JADE)
   b.box(Vector3(u*sign0,.00031,0),Vector3(w,.00005,v*2.),JADE)
  for j in range(-13,14):
   var p=Vector3(j*.006,.00039,.033*sign0)
   b.face(p-X*.003,p+Z*.002,p+X*.003,p-Z*.002,BRASS)
  for k in [-1.,1.]:
   var c=Vector3(sign0*.092,.00042,k*.039)
   b.box(c,Vector3(.009,.00005,.009),INK,Basis(Y,PI*.25))
   b.box(c+Y*.00008,Vector3(.005,.00005,.005),BRASS,Basis(Y,PI*.25))
 # A sunburst behind the local boat emblem.
 var o=Vector3(-.054,.00046,0)
 for j in 24:
  var v=Z.rotated(Y,TAU*j/24.)
  var d=Y.cross(v)
  b.face(o+v*.014,o+v*.023-d*.003,o+v*.031,o+v*.023+d*.003,JADE if j%2 else BRASS)
 b.rod(o,o+Y*.00014,.022,INK,-1,40)
 b.rod(o+Y*.00014,o+Y*.00024,.020,PAPER,-1,40)
 b.rod(o+Y*.00024,o+Y*.00033,.0176,LAC,-1,40)
 o+=Y*.00042
 b.face(o-X*.015+Z*.005,o-X*.009+Z*.010,o+X*.008+Z*.010,o+X*.015+Z*.005,BRIGHT)
 b.face(o-X*.001-Z*.014,o-X*.012+Z*.003,o-X*.001+Z*.003,o-X*.001-Z*.014,PAPER)
 b.face(o+X*.001-Z*.010,o+X*.001+Z*.003,o+X*.011+Z*.003,o+X*.001-Z*.010,BRIGHT)
 var value=str(absi(int(amount)))
 var unit=minf(.00242,.108/(18.+value.length()*16.))
 var a=Vector3(.030-(14.+value.length()*16.)*unit*.5,.0006,-9.*unit)
 _stroke(b,[0,0,12,0],a,unit,2.*unit,LAC)
 _stroke(b,[0,4,12,4],a,unit,2.*unit,LAC)
 _stroke(b,[4,0,8,2,8,6,5,9,0,9,9,18],a,unit,2.1*unit,LAC)
 for i in value.length():
  _stroke(b,DIGITS[int(value[i])],a+X*unit*(18.+16.*i),unit,2.25*unit,INK)
 b.flush(root)
 return root

# A stepped shell keeps the brass edge separate from the velvet lining.
static func _tray(root):
 var b=Craft.new()
 b.box(Y*.005,Vector3(.179,.010,.229),Color("542d21"))
 b.box(Y*.013,Vector3(.175,.010,.225),VELVET.darkened(.52))
 b.box(Y*.021,Vector3(.153,.008,.204),VELVET)
 for side in [-1.,1.]:
  for i in 2:
   var frame=Basis(Y,PI*.5*i)
   var at=frame.x*side*(.085 if i==0 else .110)
   var length=.230 if i==0 else .160
   b.box(at+Y*.019,Vector3(.010,.023,length),Color("763827"),frame)
   b.box(at+Y*.031,Vector3(.006,.001,length),BRASS,frame)
   b.box(at+Y*.010,Vector3(.0105,.002,length),BRASS,frame)
   var trim=at-frame.x*side*.011
   b.rod(trim+Y*.024-frame.z*length*.43,trim+Y*.024+frame.z*length*.43,.0012,Color("5a8d79"),-1,8)
  b.box(Vector3(side*.051,.025,0),Vector3(.030,.001,.174),VELVET.lightened(.045))
  for j in 17:
   b.box(Vector3(side*.061,.0259,(j-8)*.009),Vector3(.0009,.0006,.0045),Color("a99365"))
  b.egg(Vector3(0,.025,.051*side),Vector3(.024,.005,.030),VELVET.lightened(.055),18,8)
 b.box(Vector3(0,.018,.116),Vector3(.024,.014,.003),BRASS)
 b.box(Vector3(0,.018,.118),Vector3(.012,.008,.002),BRIGHT)
 b.flush(root)

static func _basket(root):
 var b=Craft.new()
 var straw=Color("da9345")
 b.rod(Vector3.ZERO,Y*.01,.094,Color("865321"),.096,36)
 b.flush(root).scale.z=.77
 for i in 16:
  var d=X*cos(TAU*i/16.)+Z*sin(TAU*i/16.)*.77
  b.rod(d*.090+Y*.005,d*.141+Y*.096,.004,Color("865321"),-1,6)
 for j in 13:
  b.ring(Y*(.010+.007*j),X,Z*.77,.093+.004*j,.0045,straw if j%2 else straw.darkened(.23),32)
 b.ring(Y*.099,X,Z*.77,.142,.006,Color("83582c"),32)
 b.flush(root)

static func _tools(item,key):
 var b=Craft.new()
 b.material.metallic=.5
 b.material.roughness=.26
 if key=="repair":
  b.ring(-X*.047,X,Z,.021,.005,BRASS)
  b.box(X*.014,Vector3(.080,.006,.013),BRASS)
  for i in 4:
   b.box(Vector3(.052-i*.009,0,.007),Vector3(.005,.006,.010+(i%2)*.008),BRASS)
  b.box(-X*.025,Vector3(.019,.012,.033),Color("29463e"))
 else:
  # Steel shears with a brass pivot, set beside the barber's comb.
  var at=-Z*.018
  for s in [-1.,1.]:
   var loop=at-X*.056+Z*.017*s
   b.ring(loop,X,Z,.014,.0032,STEEL)
   b.rod(loop+X*.013,at,.0032,STEEL,-1,8)
   var a=at+Y*.001*s
   b.face(a-Z*.005,a+Z*.005,a+X*.072-Z*.012*s,a+X*.061-Z*.013*s,STEEL)
  b.rod(at-Y*.004,at+Y*.005,.005,BRASS,-1,12)
  b.box(Z*.037,Vector3(.145,.005,.011),LAC)
  for i in 31:
   b.box(Vector3((i-15)*.0046,0,.027),Vector3(.0023,.004,.019),Color("722c18"))
 b.flush(item)

# A negative object scale inverts the backface lighting in WebGL. Reverse
# the right shoe's winding with the geometry so both buckles face outward.
static func _pair(k):
 var pair=Node3D.new()
 var left=Gear.new().build(k,0.)
 pair.add_child(left)
 left.position.z=.36
 var right=left.duplicate()
 pair.add_child(right)
 right.position.z=-.36
 var foot=right.get_node("Footwear")
 var arrays=foot.mesh.surface_get_arrays(0)
 for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
  var data=arrays[channel]
  for i in data.size():data[i].z*=-1.
  arrays[channel]=data
 var indices=arrays[Mesh.ARRAY_INDEX]
 indices.reverse()
 arrays[Mesh.ARRAY_INDEX]=indices
 var mirror=ArrayMesh.new()
 mirror.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 mirror.surface_set_material(0,foot.mesh.surface_get_material(0))
 foot.mesh=mirror
 return pair

static func _bounds(n,base,boxes):
 if not n is Node3D or not n.visible:return
 var t=base*n.transform
 if n is MeshInstance3D:boxes.append(t*n.get_aabb())
 for child in n.get_children():_bounds(child,t,boxes)

static func goods(g,key)->Node3D:
 var root=Node3D.new()
 root.name="CounterGoods"
 var item=Node3D.new()
 item.name="Item"
 root.add_child(item)
 var k=key.trim_prefix("-")
 if k=="snack":
  # A hot banana fritter passed over on a cut leaf.
  var b=Craft.new()
  b.box(Y*.001,Vector3(.197,.002,.118),Color("548443"))
  for side in [-1.,1.]:
   for i in 12:
    var start=X*(-.094+i*.015)+Y*.0023
    b.rod(start,start+Z*side*.058+X*.022,.0008,Color("759e48"),.00025,4)
   b.box(Z*side*.060+Y*.004,Vector3(.197,.002,.009),Color("679640"),Basis(X,-side*.57))
  b.flush(item)
  preload("res://refreshments.gd").new().make(item,"pazhampori").position.y=.002
  return root
 if k in Gear.WATCHES:
  _tray(root)
  var watch=Gear.new().build(k,g.mins)
  item.add_child(watch)
  item.position.y=.033
  watch.rotation.x=-PI*.5
  watch.scale=Vector3.ONE*.062
  return root
 if k in ["crop","part","shave","barber","repair"]:
  _tray(root)
  item.position.y=.038
  _tools(item,k)
  return root
 var model
 var limits=Vector3(.19,.16,.17)
 var lift=0.
 if k in ["band","bracelet"]:
  _tray(root)
  lift=.030
  model=Gear.new().build(k,g.mins)
  model.rotation.x=-PI*.5
  limits=Vector3(.095,.046,.126)
 elif k in ["shoes","sandal","chappal"]:
  model=_pair(k)
  limits=Vector3(.27,.12,.20)
 elif k in ["sari","kurta","lungi"]:
  model=Cloth.new().build(k,g.mins)
  model.rotation.x=-PI*.5
  limits=Vector3(.25,.10,.23)
 else:
  model=Stock.new().build(k,g.mins)
  if not model:
   root.free()
   return null
  if k=="chicken":
   _basket(root)
   limits=Vector3(.296,.244,.198)
   lift=.01
  elif k in ["paper","fish","rod","branch","branch_rod"]:
   model.rotation.x=-PI*.5
   limits=Vector3(.28,.104,.207)
  elif k in ["fruit","okra"]:
   model.rotation.x=-PI*.5
  elif k in ["thread","dal","rice","spice"]:
   model.get_child(0).rotation.x=0.
   limits=Vector3(.124,.145,.120)
 item.add_child(model)
 var boxes=[]
 _bounds(model,Transform3D.IDENTITY,boxes)
 var box=boxes[0]
 for next in boxes:box=box.merge(next)
 var ratios=limits/box.size.max(Vector3.ONE*.0001)
 var factor=ratios[ratios.min_axis_index()]
 model.scale*=factor
 model.position=-box.get_center()*factor
 item.position.y=lift+box.size.y*factor*.5
 return root
