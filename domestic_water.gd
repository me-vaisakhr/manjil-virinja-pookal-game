extends RefCounted

# Water for the village houses. The player's existing well and gardening
# quest remain independent. Build two shared models, animate only one.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const TEAK=Color("624027")
const ROPE=Color("c29554")
const IRON=Color("383d3a")
const BRASS=Color("c79446")
const WATER=Color("4f9692")
const HUB=Vector3(0,1.99,.27)
const R=.18
const KNOT=.405
var sites=[]
var regional=[]
var nearby=[]
var field:MultiMesh
var pour:Node3D
var scan=Vector3.INF
var active
var elapsed=0.

static func _mesh(b,parent,name0,at=Vector3.ZERO):
 var obj=b.flush(parent,at)
 obj.name=name0
 obj.visibility_range_end=53.
 obj.visibility_range_end_margin=4.
 return obj

# Lathe profile in (radius, height). Leaving out end caps keeps the
# opening of a pot, the inside of the well and the bucket visible.
static func _turn(b,center,profile,colors,n=16):
 for j in range(1,profile.size()):
  var a=profile[j-1]
  var c=profile[j]
  for i in n:
   var v=Z.rotated(U,i*TAU/n)
   var w=Z.rotated(U,(i+1)*TAU/n)
   b.face(center+v*a.x+U*a.y,center+w*a.x+U*a.y,center+w*c.x+U*c.y,center+v*c.x+U*c.y,colors[j-1])

static func _well():
 var node=Node3D.new()
 node.name="Kinar"
 var b=Craft.new()
 # Staggered laterite blocks, worn lime cap, dark damp inner stones.
 for j in 4:
  for i in 16:
   var angle=(i+.5*j)*TAU/16.
   var shade=Color("c3ae87") if j==3 else (Color("675740") if j==0 else Color("9e5939"))
   var axis=Z.rotated(U,angle)
   var height=.148 if j==3 else .196
   var y=.654 if j==3 else .075+.2*j
   var thick=.236 if j==3 else .194
   b.box(axis*.553+U*y,Vector3(.237,height,thick),shade*(.89+.105*sin(i*67.+j*18.)),Basis(U,angle))
 b.rod(U*(-.18),U*.036,.642,Color("5b5441"),.637,20)
 b.rod(U*.037,U*.204,.474,Color("255556"),.474,24)
 for side in [-1.,1.]:
  var at=Vector3(.47*side,0,HUB.z)
  b.box(at+U*1.402,Vector3(.104,1.376,.105),TEAK)
  b.box(at+U*.792,Vector3(.128,.131,.127),IRON)
  b.rod(at+U*1.71,at+U*2.156-X*.21*side,.038,TEAK)
  for j in 3:b.box(at+U*(1.864+j*.026),Vector3(.112,.02,.117),ROPE)
 b.box(HUB+U*.274,Vector3(1.25,.117,.154),TEAK)
 b.rod(HUB-X*.57,HUB+X*.57,.027,IRON)
 for i in 12:
  var a=HUB-Z.rotated(X,PI*i/12.)*R
  var c=HUB-Z.rotated(X,PI*(i+1)/12.)*R
  b.rod(a,c,.012,ROPE,-1.,5)
 var end=HUB+Z*R
 b.rod(end,end-U*1.16,.011,ROPE)
 for j in 4:b.rod(end-U*(1.16-j*.039),end-U*(1.13-j*.039),.022,TEAK)
 _mesh(b,node,"Stonework")
 for i in 6:b.rod(Vector3.ZERO,U.rotated(X,i*PI/3.)*.166,.014,TEAK)
 b.ring(Vector3.ZERO,U,Z,.157,.018,TEAK,16)
 b.rod(-X*.057,X*.057,.053,BRASS)
 _mesh(b,node,"Pulley",HUB)
 b.rod(Vector3.ZERO,U,.011,ROPE,-1.,6)
 _mesh(b,node,"Line")
 _turn(b,Vector3.ZERO,[Vector2(.107,0),Vector2(.14,.23),Vector2(.147,.232),Vector2(.145,.245),Vector2(.133,.245),Vector2(.10,0)],[Color("829492"),IRON,Color("bac7c1"),IRON,Color("4e5d59")])
 b.rod(U*.001,U*.008,.109,IRON)
 for i in 10:b.rod(U*.236+X.rotated(Z,i*PI/10.)*.15,U*.236+X.rotated(Z,(i+1)*PI/10.)*.15,.009,IRON)
 b.rod(U*.371,U*KNOT,.024,TEAK)
 var bucket=_mesh(b,node,"Pail")
 b.rod(Vector3.ZERO,U*.01,.131,WATER,-1.,16)
 _mesh(b,bucket,"Water")
 return node

static func _tap():
 var node=Node3D.new()
 node.name="Kudam"
 var b=Craft.new()
 var post=Vector3(0,0,-.222)
 b.box(U*(-.226),Vector3(.665,.605,.682),Color("745649"))
 b.box(U*.076,Vector3(.672,.047,.69),Color("b39775"))
 b.rod(post+U*.092,post+U*.88,.034,Color("446451"))
 b.rod(post+U*.76,post+U*.94,.046,BRASS)
 b.rod(post+U*.852,Vector3(0,.852,.08),.03,BRASS)
 b.rod(Vector3(0,.852,.08),Vector3(0,.768,.08),.033,BRASS)
 b.rod(post+U*.93,post+U*1.007,.019,IRON)
 b.rod(post+U*1.007-X*.095,post+U*1.007+X*.095,.021,BRASS)
 var clay=Color("a34a2a")
 var rim=Color("d79059")
 _turn(b,Z*.08,[Vector2(.11,.098),Vector2(.19,.17),Vector2(.209,.25),Vector2(.205,.28),Vector2(.178,.352),Vector2(.104,.418),Vector2(.105,.466),Vector2(.127,.478),Vector2(.128,.495),Vector2(.093,.495),Vector2(.093,.401)],[clay*.72,clay,rim,clay*1.1,clay,clay*.9,rim,clay,rim,clay*.53])
 b.rod(Z*.08+U*.392,Z*.08+U*.402,.096,IRON)
 _mesh(b,node,"Standpipe")
 b.rod(Vector3.ZERO,U,.012,Color("8cc4c0"),.017)
 _mesh(b,node,"Stream",Z*.08)
 b.rod(Vector3.ZERO,U*.006,.092,WATER,-1.,16)
 _mesh(b,node,"Water",Z*.08)
 return node

func setup(g):
 var models=[_tap(),_well()]
 for i in g.house_sites.size():
  if g.VILLAGE_PLAN[i].size()!=4:continue
  for court in g.courts:
   if not court.central or court.center!=g.house_sites[i]:continue
   # From the veranda edge at +3.40 to the inside of the compound wall.
   # Keep the full central stair and both gate leaves clear.
   var well=court.d>=5.28
   var size=1.36 if well else .70
   var side=1. if i%2 else -1.
   # The ferry lane drops steeply just beyond the east-bank house.
   # Keep taps tight to the veranda and sink the stone base into the grade.
   var depth=(3.4+court.d-.18)*.5 if well else 3.805
   var point=court.center+court.right*side*3.46+court.front*depth
   point.y=g.surface_height(point.x,point.z)
   if not well:
    for dx in [-.34,.34]:
     for dz in [-.34,.34]:point.y=maxf(point.y,g.surface_height(point.x+dx,point.z+dz))
   var base=models[int(well)].duplicate()
   g.add_child(base)
   base.transform=Transform3D(Basis(court.front*side,U,-court.right*side),point)
   g.solid(point.x,point.z,size,size,.96,point.y-.13)
   var block=g.walls.get_child(-1)
   block.set_meta("property","Yard well" if well else "Yard tap")
   g.plot_blockers.append(block)
   var row={"house":i,"court":court,"base":base,"point":point,"well":well,"block":block}
   if well:
    row.pail=base.get_node("Pail")
    row.tile=base.get_node("Pail/Water")
    row.line=base.get_node("Line")
    row.wheel=base.get_node("Pulley")
   else:
    row.tile=base.get_node("Water")
    row.stream=base.get_node("Stream")
   sites.append(row)
   _pose(row,0.)
   break
 _regional(g,models[0])
 for model in models:
  if model!=pour:model.free()

# Outlying houses share the same mesh, collision shape and animated water.
# Only nearby standpipes enter the render batch. The solid remains in the
# yard even when the camera is far away, including after loading a save.
func _regional(g,tap):
 var plots={}
 for plot in g.courts:
  if not plot.central:plots[plot.center]=plot
 var shape=BoxShape3D.new()
 shape.size=Vector3(.70,.96,.70)
 for i in g.frontages.size():
  var f=g.frontages[i]
  if f.kind!="house" or not f.get("regional",false):continue
  var plot=plots[f.center]
  var side=1. if i%2 else -1.
  # The smallest plot ends at z=4.38, with a plinth ending at 3.23.
  # Stay beyond its edge and the porch meter, beside the kitchen.
  var point=f.center+plot.right*side*3.46+plot.front*3.69
  point.y=g.surface_height(point.x,point.z)
  for dx in [-.34,.34]:
   for dz in [-.34,.34]:point.y=maxf(point.y,g.surface_height(point.x+dx,point.z+dz))
  var frame=Transform3D(Basis(plot.front*side,U,-plot.right*side),point)
  var block=CollisionShape3D.new()
  block.shape=shape
  block.position=point+U*.35
  block.set_meta("property","Yard tap")
  g.walls.add_child(block)
  g.plot_blockers.append(block)
  regional.append({"house":1000+i,"court":plot,"point":point,"frame":frame,"well":false,
   "block":block,"tile":tap.get_node("Water"),"stream":tap.get_node("Stream")})
 nearby.assign(sites)
 if regional.is_empty():return
 field=MultiMesh.new()
 field.transform_format=MultiMesh.TRANSFORM_3D
 field.mesh=tap.get_node("Standpipe").mesh
 field.instance_count=regional.size()
 var taps=MultiMeshInstance3D.new()
 taps.name="Village standpipes"
 taps.multimesh=field
 g.add_child(taps)
 tap.get_node("Standpipe").free()
 pour=tap
 pour.hide()
 g.add_child(pour)
 _refresh(g.pos)

func _refresh(p:Vector3):
 if not field or scan.distance_squared_to(p)<64.:return
 scan=p
 nearby.assign(sites)
 var count=0
 for row in regional:
  if p.distance_squared_to(row.point)>55.*55.:continue
  field.set_instance_transform(count,row.frame)
  count+=1
  nearby.append(row)
 field.visible_instance_count=count

func _pose(row,t):
 if row.well:
  var lift=.5*(smoothstep(1.13,1.61,t)+smoothstep(1.71,2.21,t))
  var drop=smoothstep(.2,.96,t)-lift
  var y=.864-.805*drop
  row.pail.position=Vector3(0,y,HUB.z-R)
  row.line.position=row.pail.position+U*KNOT
  row.line.scale.y=HUB.y-row.line.position.y
  row.wheel.rotation.x=drop*.805/R
  row.tile.visible=t>.9
  row.tile.position.y=.199*smoothstep(.9,1.2,t)
 else:
  var level=.405+.071*smoothstep(.3,1.48,t)
  row.tile.position.y=level
  row.stream.visible=t>.2 and t<1.55
  row.stream.position.y=level
  row.stream.scale.y=.768-level

func _near(g):
 if g.mode!="foot" or not g.board.is_empty() or g.groves.holding or g.cafe.locked():return null
 _refresh(g.pos)
 for row in nearby:
  if g.pos.distance_squared_to(row.point)>2.25:continue
  var local=row.frame.affine_inverse()*g.pos if row.has("frame") else row.base.to_local(g.pos)
  # Only from the yard, never through the boundary or from inside.
  if local.z<.16 or absf(local.x)>.82 or absf(local.y)>.54:continue
  var depth=(g.pos-row.court.center).dot(row.court.front)
  if depth>=row.court.d-.08 or depth<3.41:continue
  return row
 return null

func prompt(g):
 var row=_near(g)
 if not row:return false
 g.active="YardWater"
 if active:g.prompt="Drawing water…" if row.well else "Filling the kudam…"
 else:g.prompt="Draw well water" if row.well else "Fill the kudam"
 return true

func use(g):
 if active:return
 active=_near(g)
 if not active:return
 if active.has("frame"):
  pour.transform=active.frame
  pour.show()
 elapsed=0.
 _pose(active,0.)
 g.hand_anim=1.
 g.contacts.emit(g,"wood" if active.well else "latch",active.point+U*.8,-11.)

func tick(g,dt):
 _refresh(g.pos)
 if not active:return
 if _near(g)!=active:
  _pose(active,0.)
  if active.has("frame"):pour.hide()
  active=null
  return
 var d=active.point-g.pos
 g.hero.root.rotation.y=rotate_toward(g.hero.root.rotation.y,atan2(-d.x,-d.z),dt*9.)
 var before=elapsed
 elapsed+=dt
 _pose(active,elapsed)
 var splash=.89 if active.well else .23
 var end=2.65 if active.well else 1.96
 var at=active.point+U*.69
 if before<splash and elapsed>=splash:g.contacts.emit(g,"splash",at,-8.)
 if active.well and before<1.3 and elapsed>=1.3:g.contacts.emit(g,"pull",at,-10.)
 if before<end-.65 and elapsed>=end-.65:g.hand_anim=1.
 if elapsed>=end:
  g.contacts.emit(g,"sip",g.pos+U*1.44,-10.)
  g.stamina=minf(100.,g.stamina+12.)
  g.message("A drink of cool water restores your energy.")
  if active.has("frame"):pour.hide()
  active=null
