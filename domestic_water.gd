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
# Both the garden well and the smaller household supplies use a kappi
# suspended from an iron strap. The rope runs over one grooved sheave.
const HUB=Vector3(0,2.09,.474)
const R=.24
const DROP=Vector3(0,0,.234)
const LINE=Vector3(0,0,.714)
const REST=Vector3(.084,.818,.535)
const RIM=.816
const LEVEL=.365
const CLEAR=.91
const LOW=.071
const OUTER=.665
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

static func masonry(b,g=null):
 # Cut the blocks as arcs so there is no jagged box sticking out of the
 # edge. The player's 72 colour draws keep the other village seeds stable.
 for j in 4:
  var outer=OUTER if j==3 else .643
  var inner=.412 if j==3 else .432
  var bottom=j*.204
  var h=.204
  var bed=Color("bfad87") if j==3 else Color("9b5c3a")
  for i in 18:
   var shade=bed*(g.rr(.83,1.04) if g else .93+.087*sin(i*67.+j*18.))
   var a=Z.rotated(U,(i+j*.5)*TAU/18.)
   var c=Z.rotated(U,(i+1.+j*.5)*TAU/18.)
   var foot=U*bottom
   var top=foot+U*h
   b.face(foot+a*outer,foot+c*outer,top+c*outer,top+a*outer,shade)
   b.face(foot+c*inner,foot+a*inner,top+a*inner,top+c*inner,shade.darkened(.38))
   if j==3:b.face(top+a*inner,top+a*outer,top+c*outer,top+c*inner,shade.lightened(.09))
   else:b.face(top+a*.623,top+a*.644,top+c*.644,top+c*.623,shade)
   var edge=a*(outer+.001)
   var next=c*(outer+.001)
   b.face(foot+edge,foot+next,foot+next+U*.012,foot+edge+U*.012,IRON)
   b.face(foot+edge,foot+edge.lerp(next,.038),top+edge.lerp(next,.038),top+edge,shade.darkened(.38))
 b.rod(-U*.24,U*.024,.641,Color("5b5441"),.635,18)
 b.rod(U*.026,U*LEVEL,.432,Color("225552"),.432,36)
 for i in 12:
  var p=Vector3(.23*sin(5.98*i),LEVEL+.001,.24*cos(3.89*i))
  b.rod(p,p+X*(.025+.019*sin(i)),.002,Color("589d91"),-1,5)

static func gantry(b):
 # Both uprights bear directly on the coping. The iron stirrup cradles
 # a short through-pin, leaving the groove and the two falls unobstructed.
 var lintel=HUB+U*.369
 for s in [-1.,1.]:
  var p=Vector3(.415*s,RIM,HUB.z-.092)
  var height=lintel.y-RIM-.074
  b.box(p+U*height*.5,Vector3(.125,height,.136),TEAK)
  b.box(p+U*.074,Vector3(.153,.158,.164),IRON)
  b.box(p+U*(height-.041),Vector3(.142,.076,.152),IRON)
  var cap=lintel+X*.415*s-Z*.092
  b.box(cap,Vector3(.069,.183,.189),IRON)
  b.rod(cap+Z*.094,cap+Z*.103,.017,Color("93826a"),-1.,6)
  var strap=HUB+X*.061*s
  b.box(strap+U*.174,Vector3(.018,.376,.064),IRON)
  b.rod(strap-X*.011,strap+X*.011,.049,IRON,-1.,12)
  b.rod(strap+X*s*.012,strap+X*s*.033,.027,Color("92775a"),-1.,6)
 b.box(lintel-Z*.092,Vector3(1.18,.162,.174),TEAK)
 b.box(lintel-Z*.053,Vector3(.147,.184,.236),IRON)
 b.rod(HUB-X*.085,HUB+X*.085,.018,IRON)
 var prev=HUB-Z*R
 for i in range(1,21):
  var q=HUB-Z.rotated(X,PI*i/20.)*R
  b.rod(prev,q,.013,ROPE,-1.,6)
  prev=q
 # Hang the free end outside the stonework so even the low grip on an
 # alternating pull never enters the coping.
 b.rod(LINE+U*HUB.y,LINE+U*.038,.012,ROPE,-1.,6)
 for i in 3:b.ring(LINE-X*.13+Z*.071+U*(.015+i*.021),X,Z,.089-i*.006,.011,ROPE,12)
 b.rod(LINE+U*.038,LINE-X*.076+U*.035,.012,ROPE)

static func sheave(b):
 # Recessed iron disc with two retaining flanges either side of the rope.
 var rust=Color("734c34")
 b.rod(-X*.019,X*.019,R-.012,rust,-1.,28)
 for s in [-1.,1.]:
  var prev=Z
  for i in range(1,29):
   var next=Z.rotated(X,i*TAU/28.)
   var foot=X*s*.016
   var edge=X*s*.034
   var a=foot+prev*(R-.012)
   var c=foot+next*(R-.012)
   var u=edge+prev*(R+.011)
   var v=edge+next*(R+.011)
   b.face(a,c,v,u,IRON)
   b.face(u,v,edge+next*(R-.047),edge+prev*(R-.047),Color("565044"))
   b.face(edge+prev*(R-.047),edge+next*(R-.047),c*.84,a*.84,IRON)
   prev=next
  b.rod(X*s*.015,X*s*.045,.069,IRON,-1.,16)
  for j in 3:
   var bolt=Z.rotated(X,j*TAU/3.)*.122
   b.rod(bolt+X*.018*s,bolt+X*.024*s,.014,IRON,-1.,6)

static func _well():
 var node=Node3D.new()
 node.name="Kinar"
 var b=Craft.new()
 masonry(b)
 gantry(b)
 _mesh(b,node,"Stonework")
 sheave(b)
 _mesh(b,node,"Pulley",HUB)
 b.rod(Vector3.ZERO,U,.012,ROPE,-1.,6)
 _mesh(b,node,"Line")
 for i in 3:
  b.rod(U*.131*i,U*(.131*i+.028),.016,TEAK,-1.,6)
 _mesh(b,node,"Whipping")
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
    row.whipping=base.get_node("Whipping")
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
  var rise=.5*(smoothstep(1.13,1.61,t)+smoothstep(1.71,2.21,t))
  var dip=smoothstep(.26,.94,t)-rise
  var over=smoothstep(.09,.26,t)-smoothstep(2.21,2.47,t)
  var raised=smoothstep(0.,.09,t)-smoothstep(2.47,2.6,t)
  var anchor=REST.lerp(DROP,over)
  anchor.y=lerpf(REST.y,CLEAR,raised)-(CLEAR-LOW)*dip
  var tilt=.22*(smoothstep(.74,.96,t)-smoothstep(1.08,1.35,t))
  row.pail.transform=Transform3D(Basis(Z,tilt),anchor)
  var knot=row.pail.transform*(U*KNOT)
  var line=DROP+U*HUB.y-knot
  var side=line.cross(Z).normalized()
  row.line.transform=Transform3D(Basis(side,line,side.cross(line).normalized()),knot)
  var paid=line.length()-(HUB.y-CLEAR-KNOT)
  row.wheel.rotation.x=-paid/R
  row.whipping.position=LINE+U*(.871+paid)
  row.tile.visible=t>.86
  row.tile.position.y=.199*smoothstep(.86,1.18,t)
  row.tile.rotation.z=-tilt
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
