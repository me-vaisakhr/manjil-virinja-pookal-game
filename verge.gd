extends RefCounted
const U=Vector3.UP
const R=Vector3.RIGHT
const Z=Vector3.BACK

static func flower(b,p,axis,r,color):
 var a=axis.normalized()
 var x=a.cross(Z if absf(a.z)<.9 else R).normalized()
 var y=a.cross(x)
 for i in 5:
  var t=TAU*i/5.
  var dir=x*cos(t)+y*sin(t)
  var side=a.cross(dir)
  var mid=p+(dir*.58+a*.19)*r
  var tip=p+(dir+a*.27)*r
  b.face(p,mid-side*r*.42,mid,mid+side*r*.42,color.darkened(.21))
  b.face(mid-side*r*.42,tip-side*r*.22,tip+side*r*.24,mid+side*r*.42,color.lightened(.06*i))
 if r>.055:
  b.rod(p,p+a*r*.92,r*.044,Color("ffc355"),r*.029,5)
  b.egg(p+a*r*.94,Vector3.ONE*r*.095,Color("ffbe37"),5,3)

static func leaves(b,p,hue,size,seed0):
 for j in 8:
  var t=seed0+j*2.4
  var v=Vector3(cos(t),.3+.38*sin(t*3.),sin(t))
  var side=v.cross(U)*size*.26
  var mid=p+v*size*.53+U*size*.17
  var tip=p+v*size
  var tint=hue.lerp(Color("b5c853"),.17+.15*sin(t))
  b.face(p,mid+side,tip,mid,tint)
  b.face(p,mid,tip,mid-side,tint.darkened(.16))

static func patch(b,p,seed0):
 var s=.65+.26*sin(seed0)
 for j in 7:
  var t=j*2.4+seed0
  var end=p+Vector3(.38*cos(t),.52+.26*sin(t*3.),.4*sin(t))*s
  b.rod(p,end,.013,Color("695334"),.005,4)
  leaves(b,p.lerp(end,.6),Color("274e31"),.28*s,t)
  leaves(b,end,Color("417236"),.23*s,t)
  if j%2==0:
   for k in 4:
    var a=Vector3(cos(k*2.4),1,sin(k*2.4))
    flower(b,end+a*.034,a,.036,Color("ff6241") if seed0%3 else Color("ffcd50"))
