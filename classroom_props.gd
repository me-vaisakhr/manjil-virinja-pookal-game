extends RefCounted
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var equipment=[]

func _share(b,parent):
 var asset=b.flush(parent)
 equipment.append(asset.mesh)
 asset.hide()
 return asset

func setup(m):
 # Use the same meshes in every room. The open register has ruled rolls,
 # two facing pages, a centre binding and red ticks in the margin.
 if equipment.is_empty():
  var b=Craft.new()
  b.box(Vector3.ZERO,Vector3(.177,.091,.05),Color("ab6833"))
  b.box(-Z*.037,Vector3(.187,.098,.025),Color("645850"))
  m.duster=_share(b,m.root)
  b.box(Vector3.ZERO,Vector3(.347,.019,.235),Color("773a2c"))
  for side in [-1.,1.]:
   var page=X*side*.082+U*.011
   b.box(page,Vector3(.157,.012,.217),Color("ffe9bd"))
   for j in 7:
    var turn=page+U*.007+Z*(j-3)*.026
    b.box(turn,Vector3(.138,.002,.002),Color("968578"))
    b.box(turn-X*.054-Z*.008,Vector3(.01,.002,.004),Color("9d4834"))
   b.box(page+U*.007-X*.037,Vector3(.002,.002,.20),Color("9d4834"))
  m.register=_share(b,m.root)
  b.rod(-U*.049,U*.098,.005,Color("263945"),.008,6)
  b.rod(-U*.059,-U*.049,.001,Color("ebab4d"),.005,6)
  m.pen=_share(b,m.root)
  return
 for k in 3:
  var item=MeshInstance3D.new()
  item.mesh=equipment[k]
  m.root.add_child(item)
  item.hide()
  m[["duster","register","pen"][k]]=item

static func pose(c,m,kind,f):
 if kind=="wipe":
  var wave=sin(f*TAU*11.)
  # The lead foot steps right and the other closes the gap. Counter the
  # root's sideways travel while each sole is planted.
  var phase=f*TAU*5.
  for j in 2:
   var side=1. if j else -1.
   var lift=maxf(0.,side*cos(phase))
   m.legs[j].rotation.z=side*.116*sin(phase)
   m.legs[j].rotation.x+=.27*lift
   m.knees[j].rotation.x-=.49*lift
   m.feet[j].rotation.z=-m.legs[j].rotation.z
  m.body.rotation.x=-.074+.084*wave
  m.head.rotation=Vector3(.16*wave,.13-.22*f,.022)
  var x=lerpf(-.305,-.029,f)+.048*cos(f*TAU*11.)
  c._hand(m,0,Vector3(x,1.374+.355*wave,-.405/m.root.scale.y))
  c._hand(m,1,Vector3(.303,.953-.059*wave,-.218))
 elif kind=="roll":
  var mark=smoothstep(.51,.68,f)-smoothstep(.85,.99,f)
  m.head.rotation=Vector3(lerpf(-.42,-.07,smoothstep(.06,.26,f))-mark*.39,.09*sin(f*TAU),0.)
  c._hand(m,1,Vector3(.115,1.075,-.367))
  c._hand(m,0,Vector3(-.159+.173*mark,1.145+.082*(1.-mark),-.354-.051*mark+.017*sin(37.*f)))
 elif kind=="correct":
  var gesture=smoothstep(.035,.28,f)-smoothstep(.61,.91,f)
  m.head.rotation=Vector3(-.16+.11*sin(f*TAU*2.),.075*sin(f*TAU*3.),.054)
  c._hand(m,0,Vector3(-.26,.834,-.103).lerp(Vector3(-.163,1.337+.06*sin(f*TAU*3.),-.52),gesture))
  c._hand(m,1,Vector3(.239,.96,-.1))

static func attach(c,m,kind):
 m.duster.visible=kind=="wipe"
 m.register.visible=kind=="roll"
 m.pen.visible=m.register.visible
 if kind=="wipe":
  m.duster.position=c._palm(m,0)-Z*.041
  m.duster.rotation.z=m.head.rotation.x*.54
 if kind=="roll":
  m.register.position=c._palm(m,1)+Vector3(-.1,.017,0.)
  m.register.basis=Basis(X,.22)
  m.pen.position=c._palm(m,0)
  m.pen.basis=Basis(Z,.41)*Basis(X,-.38)
