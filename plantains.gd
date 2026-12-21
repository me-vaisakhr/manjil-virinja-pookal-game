extends RefCounted
# An accelerated three-day fruit cycle, staggered by clump. Calendar
# time is saved by the village, so a reload preserves each growing bunch.
const U=Vector3.UP
const PERIOD=4320.
const Craft=preload("res://craft.gd")
const COLORS=[Color("438037"),Color("77a93a"),Color("b8c33d"),Color("edc137"),Color("d99626")]
var sites=[]
var cells={}
var meshes=[]
var bud
var stalk
var stem
var active={}
var spare=[]
var refresh=0.

func add(crown,phase,scale=1.):
 var cell=Vector2i(floori(crown.x/32.),floori(crown.z/32.))
 if not cells.has(cell):cells[cell]=[]
 cells[cell].append(sites.size())
 sites.append({"crown":crown,"angle":phase,"size":scale,"start":fposmod(crown.x*331.+crown.z*573.,PERIOD)})

func _mesh(b,g):
 var obj=b.flush(g)
 var mesh=obj.mesh
 obj.free()
 return mesh

func setup(g):
 var b=Craft.new()
 var green=Color("80953f")
 b.rod(Vector3.ZERO,Vector3(.19,.073,0.),.043,green,.036,7)
 b.rod(Vector3(.19,.073,0.),Vector3(.366,.012,0.),.036,green,.033,7)
 b.rod(Vector3(.366,.012,0.),Vector3(.39,-.1,0.),.033,green,.028,7)
 stalk=_mesh(b,g)
 b.rod(Vector3.ZERO,-U,.025,green,.019,8)
 stem=_mesh(b,g)
 b.rod(Vector3.ZERO,-U*.069,.019,green,.024)
 b.rod(-U*.055,-U*.123,.045,Color("ae4755"),.078,10)
 b.rod(-U*.123,-U*.315,.078,Color("762346"),.005,10)
 for i in 6:
  var radial=Vector3(cos(i*TAU/6.),0,sin(i*TAU/6.))
  var side=radial.cross(U)
  var a=radial*.078-U*.119
  b.face(a-side*.03,a+side*.03,radial*.012-U*.294,a-side*.03,Color("9b3855"))
  b.rod(a-U*.005,a+radial*.02+U*.046,.007,Color("ebc773"),.004,5)
 bud=_mesh(b,g)
 for tint in COLORS:
  b.rod(U*.019,-U*.033,.029,green,.026,7)
  for i in 9:
   var a=i*TAU/9.
   var dir=Vector3(cos(a),0,sin(a))
   var side=dir.cross(U)
   # Radial fingers bend upwards from each hand. A dark taper marks
   # the old flower end. Join the rings directly to avoid internal caps.
   var prev=[]
   for j in 7:
    var center=dir*[.017,.063,.107,.144,.163,.167,.164][j]+U*[-.006,-.019,-.014,.02,.071,.114,.132][j]
    center+=U*.013*sin(i*2.1)+side*.015*sin(i+.8)*j/6.
    var radius=[.009,.024,.031,.033,.031,.017,.006][j]
    var tilt=[-.2,-.08,.37,.82,1.24,1.56,1.71][j]
    var normal=U*cos(tilt)-dir*sin(tilt)
    var row=[]
    for k in 6:
     var angle=k*TAU/6.
     row.append(center+radius*(side*cos(angle)+normal*sin(angle)))
    if j>0:
     for k in 6:
      var c=Color("543329") if j==6 else tint.lightened(.037*(i%3))
      if j==1:c=c.lerp(green,.42)
      b.face(prev[k],prev[(k+1)%6],row[(k+1)%6],row[k],c)
    prev=row
  meshes.append(_mesh(b,g))

func _part(parent,mesh):
 var node=MeshInstance3D.new()
 node.mesh=mesh
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(node)
 return node

func _new(g):
 var root=_part(g,stalk)
 root.name="Plantain bunch"
 var hands=[]
 for j in 5:hands.append(_part(root,meshes[0]))
 return {"root":root,"hands":hands,"stem":_part(root,stem),"flower":_part(root,bud),"ground":[]}

func _show(g,i):
 var s=sites[i]
 var r=_new(g) if spare.is_empty() else spare.pop_back()
 active[i]=r
 r.root.transform=Transform3D(Basis(U,s.angle).scaled(Vector3.ONE*s.size),s.crown)
 r.ground.clear()
 for j in 5:
  var pt=Vector3(.56+.30*sin(j*3.9),0.,.42*cos(j*1.7))
  var world=r.root.to_global(pt)
  pt.y=(g.tyre_height(world.x,world.z)-s.crown.y)/s.size+.048
  r.ground.append(pt)

func grow(r,age):
 r.root.visible=age>.04 and age<.962
 if not r.root.visible:return
 var size0=smoothstep(.048,.46,age)
 var bud_scale=smoothstep(.04,.11,age)*(1.-smoothstep(.48,.68,age))
 r.flower.visible=bud_scale>.01
 r.flower.scale=Vector3.ONE*maxf(.001,bud_scale)
 r.stem.position=Vector3(.39,-.086,0.)
 r.stem.scale.y=.026+.556*size0
 r.flower.position=r.stem.position-U*(r.stem.scale.y-.008)
 for j in 5:
  var hand=r.hands[j]
  var k=age-.012*j
  var scale0=smoothstep(.08,.41,k)*(1.-.037*j)
  hand.visible=scale0>.02 and k<.914
  if not hand.visible:continue
  var stage=0 if k<.32 else (1 if k<.53 else (2 if k<.63 else (3 if k<.735 else 4)))
  if hand.mesh!=meshes[stage]:hand.mesh=meshes[stage]
  var start=Vector3(.39,-.098-.106*j*size0,0.)
  var end=r.ground[j]
  # The oldest hands separate first, then tumble and settle on the soil.
  var t=clampf((k-.809)*PERIOD/.18,0.,1.)
  var pos=start.lerp(end,t)
  pos.y=lerpf(start.y,end.y,t*t)
  hand.position=pos
  hand.rotation=Vector3(0.,j*2.4+1.8*t,.17*t)
  hand.scale=Vector3.ONE*scale0

func tick(g,dt):
 refresh-=dt
 if refresh<=0.:
  refresh=.65
  for i in active.keys():
   if sites[i].crown.distance_squared_to(g.pos)>34.*34.:
    active[i].root.hide()
    spare.append(active[i])
    active.erase(i)
  var cell=Vector2i(floori(g.pos.x/32.),floori(g.pos.z/32.))
  for x in range(cell.x-1,cell.x+2):
   for z in range(cell.y-1,cell.y+2):
    for i in cells.get(Vector2i(x,z),[]):
     if sites[i].crown.distance_squared_to(g.pos)<31.*31. and not active.has(i):_show(g,i)
 for i in active:
  grow(active[i],fposmod(g.day*1440.+g.mins+sites[i].start,PERIOD)/PERIOD)
