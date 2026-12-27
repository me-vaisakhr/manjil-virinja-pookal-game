extends RefCounted
# All meshes share the grazing rig's -Z forward frame and withers-height
# units. Tail, yoke, reins and the reduced distance rig use these pivots.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const LEG=Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
const CREAM=Color("fff1d7")
const HIDE=Color("352326")
const IRON=Color("21191b")
const ROPE=Color("be4727")
const GOLD=Color("ecaf52")
var b
var coat
var ox
var calf
var flank

func _join(start,n,length):
 for j in length:
  for i in n:
   var p=start+j*n+i
   var q=start+j*n+(i+1)%n
   var side=b.vertices[q]-b.vertices[start+j*n+(i+n-1)%n]
   var along=b.vertices[p+(n if j+1<length else 0)]-b.vertices[p-(n if j else 0)]
   b.normals[p]=side.cross(along).normalized()
   if j:b.indices.append_array(PackedInt32Array([p-n,p,q,q,q-n,p-n]))

# The white flank, dorsal shading and facial blaze are part of the hide.
# Local variation breaks up the edges without overlaying raised markings.
func _mark(area,v,c,up):
 var x=absf(v.x)
 var z=v.z
 var y=v.y
 var grain=.012*sin(z*47.+v.x*21.)+.013*sin(y*43.+z*28.)+.006*cos(z*76.+y*81.)
 if area=="body":
  c=c.lerp(flank,smoothstep(.24,.86,-up))
  if ox:return c.darkened(.25*smoothstep(.15,.46,-z)*smoothstep(-.21,.19,y))
  var patch=minf(Vector2((z-.017)/.18,(y+.108)/.296).length(),Vector2((z-.407)/.128,(y-.07)/.169).length())
  patch=minf(patch,Vector2((z-.112)/.154,(y-.126)/.081).length())
  patch=maxf(patch,2.-Vector2((z-.128)/.091,(y-.026)/.065).length())
  return c.lerp(CREAM,1.-smoothstep(.77,1.08,patch+grain*4.))
 if area=="face":
  var shade=1.-smoothstep(.018,.126,Vector2(y-.039,z+.133).length())
  c=c.darkened(shade*(.64 if ox else .29))
  var stripe=1.-smoothstep(.012,.046,x+grain*.38-.09*maxf(0.,z+.27))
  return c.lerp(CREAM,maxf(stripe*smoothstep(.0,.66,up),1.-smoothstep(-.31,-.257,z+grain*.45)))
 return c

# Rows are longitudinal position, vertical offset, two elliptical radii,
# optional ring colour. The hump rises from the same surface as the ribs.
func _skin(rows,n,base,area="",basis=Basis.IDENTITY,origin=Vector3.ZERO,slices=1):
 var start=b.vertices.size()
 var count=(rows.size()-1)*slices+1
 for j in count:
  var f=float(j)/slices
  var k=mini(rows.size()-2,floori(f))
  var a=rows[k]
  var d=rows[k+1]
  var t=f-k
  var z=lerpf(a[0],d[0],t)
  var h=lerpf(a[1],d[1],t)
  var w=lerpf(a[2],d[2],t)
  var depth=lerpf(a[3],d[3],t)
  if slices>1 and k>0 and k<rows.size()-2:
   var before=rows[k-1]
   var after=rows[k+2]
   var shape=Vector3(a[1],a[2],a[3]).cubic_interpolate_in_time(
    Vector3(d[1],d[2],d[3]),Vector3(before[1],before[2],before[3]),Vector3(after[1],after[2],after[3]),
    t,d[0]-a[0],before[0]-a[0],after[0]-a[0])
   h=shape.x
   w=shape.y
   depth=shape.z
  var color=(a[4] if a.size()>4 else base).lerp(d[4] if d.size()>4 else base,t)
  for i in n:
   var phi=TAU*i/n
   var up=sin(phi)
   var v=Vector3(w*cos(phi),h+up*depth,z)
   if area=="body":
    v.y+=(.166 if ox else (.026 if calf else .077))*exp(-pow((z+.341)/.132,2.))*pow(maxf(up,0.),4.)
   elif area=="neck":
    v.y-=.086*pow(maxf(-up,0.),7.)*exp(-pow((z+.158)/.162,2.))
   b.vertices.append(origin+basis*v)
   b.colors.append(_mark(area,v,color,up) if area!="" else color)
   b.normals.append(Vector3.ZERO)
 _join(start,n,count)

# Fine tapered hairs grow in small fans from the poll, dewlap and ear rims.
func _brush(root,axis,flow,normal,n,shade):
 for i in n:
  var f=(i+.5)/n
  var p=root+axis*(f-.5)+flow*(.09*sin(i*9.71))
  var tip=p+flow*(.91+.23*sin(i*2.83))+axis*(.048*cos(i*2.5))
  var width=axis*.79/n
  var c=shade.darkened(.10+.097*sin(i*17.3))
  var k=b.vertices.size()
  b.vertices.append_array(PackedVector3Array([p-width,p+width,tip]))
  for j in 3:
   b.normals.append(normal)
   b.colors.append(c.lerp(CREAM,.14) if j==2 else c)
  b.indices.append_array(PackedInt32Array([k,k+1,k+2]))

func _body():
 _skin([
  [-.645,.053,.004,.006],[-.594,.020,.128,.161],[-.512,-.014,.186,.259],
  [-.433,-.038,.221,.306],[-.344,-.046,.234,.313],[-.222,-.051,.244,.311],
  [-.055,-.063,.262,.311],[.084,-.069,.271,.325],[.227,-.052,.251,.306],
  [.341,-.031,.234,.295],[.456,-.031,.225,.292],[.54,-.029,.192,.263],
  [.601,-.017,.139,.202],[.636,.016,.081,.114],[.646,.027,.003,.003]
 ],28,coat,"body",Basis.IDENTITY,Vector3.ZERO,3)
 if not ox and not calf:
  b.egg(Vector3(0,-.331,.263),Vector3(.123,.105,.161),Color("bc846f"),12,6)
  for side in [-1.,1.]:
   for z in [.198,.286]:
    _skin([[0.,0.,.024,.024],[.046,0.,.015,.015],[.071,.005,.012,.012],[.077,.006,.003,.003]],7,Color("b4715d"),"",LEG,Vector3(.061*side,-.404,z))

func _neck():
 var neck=coat.darkened(.18 if ox else .105)
 _skin([
  [-.651,0.,.041,.044],[-.599,.015,.102,.115],[-.519,.007,.115,.125],
  [-.436,.004,.123,.134],[-.358,0.,.136,.145],[-.283,.004,.148,.153],
  [-.214,.013,.161,.168],[-.125,.021,.175,.185],[-.028,.026,.199,.20],
  [.053,.014,.18,.175],[.102,0.,.071,.084]
 ],18,neck,"neck",Basis.IDENTITY,Vector3.ZERO,2)
 for s in [-1.,1.]:
  _brush(Vector3(.051*s,-.17,-.179),Z*.20,Vector3(.006*s,-.081,.021),X*s,31,neck)
 # Leather strap with a narrow brass edge, taking the bells at mid-neck.
 if calf:return
 _skin([[-.334,0.,.136,.155],[-.332,-.013,.151,.18,GOLD],[-.326,-.013,.155,.185],
  [-.293,-.013,.16,.188],[-.286,-.013,.16,.188,GOLD],[-.283,0.,.137,.159]],18,ROPE)
 b.rod(Vector3(0,-.179,-.308),Vector3(0,-.226,-.308),.018,HIDE)
 _skin([[.0,0.,.021,.021],[.041,0.,.037,.037],[.068,0.,.058,.058],[.075,0.,.058,.058,Color("ad723d")]],12,GOLD,"",LEG,Vector3(0,-.206,-.308))
 b.egg(Vector3(0,-.286,-.308),Vector3.ONE*.017,IRON,7,4)

func _horn(s):
 var path=[Vector3(.074*s,.077,.014),Vector3(.112*s,.100,.013),Vector3(.154*s,.137,.012),
  Vector3(.192*s,.187,.012),Vector3(.214*s,.241,.017),Vector3(.217*s,.288,.019),
  Vector3(.203*s,.336,.019),Vector3(.176*s,.376,.008),Vector3(.135*s,.416,-.008)]
 var radii=[.053,.047,.04,.034,.029,.022,.016,.010,.0009]
 var start=b.vertices.size()
 for j in path.size():
  var axis=(path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]).normalized()
  var side=axis.cross(Z).normalized()
  var front=side.cross(axis).normalized()
  var p=path[0].lerp(path[j],1. if ox else .348)
  var hue=Color("dec49a").lerp(CREAM,smoothstep(.0,2.,j)).lerp(IRON,smoothstep(2.,6.,j))
  for i in 10:
   var a=TAU*i/10.
   b.vertices.append(p+(front*cos(a)+side*sin(a))*radii[j]*(1. if ox else .72))
   b.colors.append(hue)
   b.normals.append(Vector3.ZERO)
 _join(start,10,path.size())

func _face():
 _skin([
  [-.364,-.082,.065,.053],[-.326,-.079,.093,.075],[-.288,-.066,.092,.080],
  [-.248,-.049,.086,.077],[-.206,-.028,.099,.086],[-.159,-.004,.118,.102],
  [-.119,.008,.136,.118],[-.07,.011,.141,.139],[-.023,.005,.134,.143],
  [.021,.002,.111,.118],[.056,-.008,.066,.077],[.083,-.021,.008,.008]
 ],24,coat,"face",Basis.IDENTITY,Vector3.ZERO,2)
 _skin([[-.398,-.08,.0002,.0002],[-.392,-.08,.058,.041],[-.377,-.081,.088,.061],
  [-.354,-.079,.098,.067],[-.333,-.079,.096,.063],[-.319,-.08,.075,.048]],16,HIDE)
 for s in [-1.,1.]:
  b.egg(Vector3(.052*s,-.074,-.39),Vector3(.018,.012,.008),Color("100e11"),9,4)
  if not calf:
   _horn(s)
   var strap=[Vector3(.128,.033,-.029),Vector3(.144,-.009,-.078),Vector3(.121,-.052,-.153),
    Vector3(.095,-.084,-.211),Vector3(.066,-.114,-.268),Vector3(.089,-.072,-.27),
    Vector3(.085,-.027,-.271),Vector3(.049,.012,-.272),Vector3(0,.023,-.273)]
   for i in range(1,strap.size()):
    var mirror=Vector3(s,1,1)
    b.rod(strap[i-1]*mirror,strap[i]*mirror,.008 if i<5 else .01,ROPE,-1.,6)
 _brush(Vector3(0,.122,-.055),X*.121,Vector3(.021,.052,.014),Y,48,coat.darkened(.19))
 _brush(Vector3(0,.144,-.057),X*.103,Vector3(.012,-.032,-.085),Vector3(0,.8,-.6),45,coat)

func _ear(s):
 # Turn the pinna outward. The thinner, rosy lining curls under the
 # outer rim on both edges. Fold the tip down just past the widest part.
 var start=b.vertices.size()
 var rows=[[.0,.0,.024,.021],[.053,.016,.049,.028],[.11,.023,.067,.033],
  [.153,.012,.062,.029],[.194,-.011,.043,.018],[.222,-.033,.009,.006]]
 for j in rows.size():
  var row=rows[j]
  for i in 12:
   var a=i*TAU/12.
   var p=Vector3(s*row[0],row[1]+sin(a)*row[2],-s*cos(a)*row[3]-.019*pow(sin(a),2.))
   var pink=smoothstep(.34,.87,s*cos(a))*smoothstep(.0,.95,j)
   b.vertices.append(p)
   b.colors.append(coat.lerp(Color("d18b73") if ox else Color("883c26"),pink))
   b.normals.append(Vector3.ZERO)
 _join(start,12,rows.size())
 # Silky hair pointing away from the narrow base of the ear. Shorter
 # tufts follow the upper rim and leave the lower pink surface exposed.
 var tuft=coat.lerp(Color("d18b73") if ox else Color("883c26"),.49)
 _brush(Vector3(.048*s,.022,-.031),Y*.052,Vector3(.068*s,-.019,-.007),-Z,22,tuft)
 _brush(Vector3(.09*s,.064,-.034),Y*.019,Vector3(.049*s,-.018,-.009),-Z,12,tuft)

func _eye():
 var rim=Color("271c1c")
 b.egg(Vector3.ZERO,Vector3(.038,.023,.016),rim,16,7)
 # Lid margins curve back into the cheek at the corners. Keep them on
 # the same blink pivot as the iris, including the grazing pose.
 var lid=b.vertices.size()
 for j in 3:
  for i in 20:
   var a=TAU*i/20.
   var up=sin(a)
   var x=(.033+j*.007)*cos(a)
   var y=(.016+j*.007)*up*(.73+.27*absf(up))
   b.vertices.append(Vector3(x,y,[-.012,-.009,.011][j]))
   b.colors.append(rim.lerp(coat,.35*j))
   b.normals.append(Vector3.ZERO)
 _join(lid,20,3)
 var start=b.vertices.size()
 # Amber iris with radial pigment and a horizontal, dark pupil. The
 # glossy surface receives the same moving sky as other A9 eyes.
 for row in [[.018,.004,.0205],[.024,.012,.018],[.028,.016,.0135]]:
  for i in 32:
   var a=TAU*i/32.
   b.vertices.append(Vector3(cos(a)*row[0],sin(a)*row[1],-row[2]))
   var gold=Color("b37131").darkened(.22+.108*sin(i*22.53))
   b.colors.append(gold if row[0]<.026 else rim)
   b.normals.append(Vector3.ZERO)
 _join(start,32,3)
 b.egg(Vector3(0,0,-.0187),Vector3(.019,.006,.003),Color("100f11"),12,5)
 b.egg(Vector3(-.006,.009,-.0195),Vector3(.006,.0021,.0015),Color("fffbee"),7,4)
 b.egg(Vector3(.005,.007,-.020),Vector3.ONE*.0017,CREAM,6,3)

func _hoof():
 _skin([[-.041,.007,.035,.036],[-.016,.004,.044,.045],[.028,-.008,.044,.046],
  [.043,-.016,.041,.051],[.053,-.021,.027,.038]],10,flank,"",LEG)
 for s in [-1.,1.]:
  _skin([[.023,-.012,.019,.028],[.037,-.017,.027,.052,Color("7f5b40")],
   [.068,-.023,.03,.066],[.094,-.03,.031,.076,IRON],
   [.1,-.031,.03,.076,IRON],[.1,-.031,.001,.001,IRON]],10,HIDE,"",LEG,Vector3(.032*s,0,0))
  b.egg(Vector3(.023*s,-.019,.041),Vector3(.009,.017,.011),HIDE,6,4)

func _leg(r,i):
 var rear=i>=2
 var s=1. if i%2 else -1.
 var start=Vector3(.151*s,-.075,.382 if rear else -.379)
 var k=1. if rear else .846
 var light=coat.lerp(CREAM,.52)
 # The thigh and forearm taper into the patella and carpus. Their
 # origins sit inside the haunch and shoulder as the leg folds.
 _skin([[-.19,0.,.018,.049],[-.136,.012,.063*k,.117*k],[-.053,.013,.10*k,.178*k],
  [.044,0.,.118*k,.177*k],[.135,-.009,.107*k,.141*k],[.228,-.014,.078*k,.091*k],
  [.288,-.002,.059,.069],[.331,0.,.058,.063],[.363,.002,.043,.045],[.382,0.,.012,.013]],12,coat,"",LEG)
 var thigh=b.flush(r.body,start)
 _skin([[-.044,.0,.028,.031],[.0,.0,.053,.056],[.071,.013,.059,.067],
  [.152,.011,.046,.052],[.222,.004,.035,.041,light],[.28,.0,.038,.041,light],
  [.314,.0,.041,.047,light],[.344,.0,.029,.034,light],[.357,0.,.004,.006,light]],10,coat,"",LEG)
 var shin=b.flush(r.body)
 var hock=null
 if rear:
  _skin([[-.045,.022,.015,.024],[0.,.012,.045,.068],[.063,.002,.039,.044],
   [.127,0.,.033,.037],[.165,0.,.036,.041],[.194,0.,.042,.046],[.229,0.,.025,.026]],10,light,"",LEG)
  hock=b.flush(r.body)
 _hoof()
 r.legs.append({"upper":thigh,"lower":shin,"hock":hock,"foot":b.flush(r.body),"rear":rear,"origin":start})

func make(builder,r):
 b=builder
 coat=r.coat
 ox=r.ox
 calf=r.kind=="Calf"
 flank=coat.lerp(CREAM,.59)
 _body()
 r.body=b.flush(r.root)
 _neck()
 r.neck=b.flush(r.body,Vector3(0,.031,-.473))
 _face()
 r.head=b.flush(r.neck,-Z*.613)
 if calf:r.head.scale=Vector3.ONE*1.1
 for s in [-1.,1.]:
  _ear(s)
  r.ears.append(b.flush(r.head,Vector3(.096*s,.052,.014)))
  _eye()
  r.eyes.append(b.flush(r.head,Vector3(s*.110,.041,-.136),s*-.96))
 _skin([[-.194,.008,.025,.011],[-.165,.002,.069,.026],[-.121,-.005,.075,.034],
  [-.055,.001,.071,.032],[.015,.029,.063,.043],[.06,.051,.012,.018]],10,flank)
 r.jaw=b.flush(r.head,Vector3(0,-.126,-.167))
 preload("res://fauna_tail.gd").make(r,b.material)
 for i in 4:_leg(r,i)
 return r

# Shift weight forward onto each foreleg. The normal terrain solver then
# compensates for this pitch, leaving planted hooves fixed on the ground.
static func weight(r,t):
 var cycle=r.stride*TAU
 var carry=r.walk*(1.-r.nap)
 if not r.has("bells"):
  r.body.rotation.x=-.016*cos(cycle*2.-.44)*carry
  r.neck.rotation.x+=.034*cos(cycle*2.-.65)*carry
  r.head.rotation.x-=.026*cos(cycle*2.-.51)*carry
 r.jaw.position.x+=.004*sin(t*5.5)*r.get("graze",0.)
 for i in 2:
  var s=i*2.-1.
  r.eyes[i].rotation.y=-s*.96+clampf(.16*r.get("look",0.)+.031*sin(t*1.68),-.17,.17)
  r.ears[i].rotation.z=s*(.064*sin(t*1.48+i*1.53)-.19*r.nap+.057*cos(cycle*2.)*carry)

# Thigh section expands at load acceptance and narrows at toe-off. Both
# the cart and the free herd set the segment's length afresh each frame.
static func contact(r):
 var cart=r.has("bells")
 for i in 4:
  var leg=r.legs[i]
  var phase=fposmod(r.stride+([0.,.5,.26,.76][i] if cart else [0.,.5,.22,.72][i]),1.)
  var planted=.60 if cart else .62
  var swing=clampf((phase-planted)/(1.-planted),0.,1.)
  var load=sin(PI*clampf(phase/planted,0.,1.))*r.walk
  var swing_lift=sin(PI*swing)*r.walk
  leg.upper.basis=leg.upper.basis.scaled_local(Vector3(1.+.084*load,1.,1.+.057*load-.04*swing_lift))
  leg.foot.rotation.x=-r.body.rotation.x-.35*sin(swing*TAU)*swing_lift
