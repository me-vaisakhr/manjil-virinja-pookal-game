extends RefCounted
# Narrow phase for an already blocked step. Normals point out of the
# obstacle. The contact point sits on the shared span of the two faces.
const Hull=preload("res://separation.gd")
static func plane(a:Vector2,ax:Vector2,ah:Vector2,b:Vector2,bx:Vector2,bh:Vector2):
 var ay=Vector2(-ax.y,ax.x)
 var by=Vector2(-bx.y,bx.x)
 var best=-INF
 var n=ax
 for axis in [ax,ay,bx,by]:
  var distance=(a-b).dot(axis)
  var gap=absf(distance)-ah.x*absf(ax.dot(axis))-ah.y*absf(ay.dot(axis))-bh.x*absf(bx.dot(axis))-bh.y*absf(by.dot(axis))
  if gap>best:
   best=gap
   n=axis if distance>=0. else -axis
 var tangent=Vector2(-n.y,n.x)
 var ar=ah.x*absf(ax.dot(tangent))+ah.y*absf(ay.dot(tangent))
 var br=bh.x*absf(bx.dot(tangent))+bh.y*absf(by.dot(tangent))
 var mid=(b-a).dot(tangent)
 var lo=maxf(-ar,mid-br)
 var hi=minf(ar,mid+br)
 var lateral=(lo+hi)*.5
 # Contact width in metres along the common tangent. Restrict the span
 # when either vehicle is presenting a corner rather than a broad face.
 var span=maxf(0.,(hi-lo)*.5)
 for axis in [ax,bx]:
  var skew=minf(absf(axis.dot(n)),absf(axis.dot(tangent)))
  if skew>.08:span=minf(span,.10/skew)
 var p=a-n*(ah.x*absf(ax.dot(n))+ah.y*absf(ay.dot(n)))+tangent*lateral
 return {"point":Vector3(p.x,0.,p.y),"normal":Vector3(n.x,0.,n.y),"span":span}

static func shape(key,art):
 var side=Hull.flat(art.global_basis.x).normalized()
 var front=Vector2(-side.y,side.x)
 var half=Hull.SMALL.get(key)
 var center=Hull.flat(art.global_position)
 if not half:
  var e=Hull.ENVELOPE[key]
  half=Vector2(e.x,(e.y+e.z)*.5)
  center+=front*((e.z-e.y)*.5)
  if key in ["bus","privatebus"]:center-=front*.815
 return [center,side,half]

static func solve(key,art,raw,other):
 if raw.has("normal"):return {"point":raw.point,"normal":raw.normal}
 var a=shape(key,art)
 if raw.has("box"):
  return plane(a[0],a[1],a[2],raw.box[0],Vector2.RIGHT,raw.box[1])
 if other:
  var b=shape(other.key,other.art)
  return plane(a[0],a[1],a[2],b[0],b[1],b[2])
 if is_instance_valid(raw.get("other")):
  var node=raw.other
  var cart=raw.get("cart",false)
  return plane(a[0],a[1],a[2],Hull.flat(node.global_position),Hull.flat(node.global_basis.x).normalized() if cart else a[1],Vector2(1.02,2.68) if cart else Vector2(.31,.31))
 var normal=-raw.velocity.normalized()
 return {"point":art.global_position-normal*a[2].y,"normal":normal}

static func record(key,art,world,relative,paint):
 var n=world.normal
 var v=maxf(0.,-relative.dot(n))
 var p=art.to_local(world.point)
 # Set the vertical anchor on the bumper belt for 2-D sweeps.
 p.y={"bus":.87,"privatebus":.87,"lorry":.36,"classic":.36,"goods":.36,"bike":.51,"scooter":.55,"bullet":.55}.get(key,.16)
 return {"span":world.get("span",0.),"point":p,"normal":art.global_basis.inverse()*n,"speed":v,"slide":absf(relative.cross(n).y),"paint":paint}

static func paint(art):
 if not art:return Color("ac967b")
 var finish=art.get_meta("stream_paint",{})
 if finish.get("body") is Color:return finish.body
 # Sample the authored paint once at impact for vehicles without a livery.
 var key=art.get_meta("fleet_key","")
 return {"taxi":Color("24272a"),"saloon":Color("dfdfcf"),"bus":Color("a84438"),"jeep":Color("555f40"),"lorry":Color("edb531"),"auto":Color("342d2e"),"pinkauto":Color("da6483")}.get(key,Color("888583"))
