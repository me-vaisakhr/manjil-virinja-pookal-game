extends RefCounted
# Parallel loading from the jetty. Dock feet are measured in a fixed space,
# the supporting hand and hull feet follow heel and immersion.
const U=Vector3.UP
const F=Vector3.FORWARD
const X=Vector3.RIGHT
static func ratio8(a,b,t):
 return smoothstep(a,b,t)
static func linear(keyframes,t):
 for k in range(1,keyframes.size()):
  var a=keyframes[k-1]
  var b=keyframes[k]
  if t<=b[0]:
   var f=clampf((t-a[0])/(b[0]-a[0]),0.,1.)
   return a[1].lerp(b[1],f*(.6+.4*f*(3.-2.*f)))
 return keyframes[-1][1]

static func placed(g,m,art,entry,seat,scale0,t,out,dt):
 var side=signf(entry.x)
 var lead=0 if side>0 else 1
 var z=seat.z-.371
 var fixed=Transform3D(Basis.IDENTITY,Vector3(art.position.x,-.08,art.position.z))
 var origin=fixed*entry
 var edge=Vector3(side*1.024,.2,z)
 var arrive=clampf(t/.285,0.,1.)
 var stride_len=edge.distance_to(entry)
 var moving=1.24*(1.-ratio8(.218,.302,t))
 var scale_now=lerpf(1.,scale0,ratio8(.38,.91,t))
 var turning=ratio8(.526,.847,t)
 var facing=side*PI*.5*(1.-turning)
 var bow=ratio8(.249,.453,t)-.48*ratio8(.508,.647,t)+.135*ratio8(.65,.745,t)-.655*ratio8(.75,.959,t)
 var sit=ratio8(.734,.971,t)
 var bearing=ratio8(.477,.676,t)
 # Pelvis goes down first, then over the gunwale, before it settles back on the seat.
 var p=linear([[.285,Vector3(1.024,.969,-.373)],[.376,Vector3(1.048,.729,-.38)],
  [.454,Vector3(.898,.628,-.37)],[.527,Vector3(.616,.597,-.38)],
  [.592,Vector3(.437,.51,-.409)],[.686,Vector3(.219,.493,-.376)],
  [.779,Vector3(.041,.579,-.241)],[.91,Vector3(.014,.453,-.037)],
  [.969,Vector3(0,.33+.101*scale0,0)]],t)
 p.x*=side
 p.z+=seat.z
 var base=fixed*(p-U*(.101*scale_now))
 if t<.285:
  var f=arrive
  base=origin.lerp(fixed*edge,f)+U*(.667+.012*sin(f*stride_len*10.))
  var dir=edge-entry
  if dir.length()>.09:
   var approach=atan2(-dir.x,-dir.z)+(PI if out else 0.)
   facing=lerp_angle(approach,facing,ratio8(.06,.281,t))
 var at=base.lerp(art.to_global(p-U*(.101*scale_now)),bearing)
 if t<.285:at=base
 var orient=Basis(U,facing)
 var bend=Quaternion(Basis.IDENTITY).slerp(art.global_basis.get_rotation_quaternion(),bearing)
 m.root.global_transform=Transform3D((Basis(bend)*orient).scaled(Vector3.ONE*scale_now),at)
 g.pose(m,dt,moving,0)
 m.lap_mix=sit
 m.body.rotation=Vector3(-1.08*bow,side*.105*sin(PI*turning),side*.11*bow)
 m.body.position=U*.101-m.body.basis*(U*.79)
 if t<.285:
  m.body.position+=U*.67
  m.root.global_position-=U*.67
 var step=ratio8(.208,.285,t)
 for i in 2:
  var first=i==lead
  var start=.395 if first else .576
  var finish=.567 if first else .756
  var sw=ratio8(start,finish,t)
  var off=Vector3(0,0,.114 if first else -.114)
  var dock=fixed*(edge+off+U*.061+X*side*(-.063 if first else .044))
  var inside=art.to_global(Vector3(side*(-.067 if first else .121),-.043+.061*scale_now,z+(.034 if first else -.03)))
  var landing=art.to_global(Vector3((2*i-1)*.11,-.043+.061*scale_now,seat.z-.405))
  var foot=dock.lerp(inside,sw)
  foot.y+=sin(PI*sw)*(.358 if first else .351)
  var finish_foot=ratio8(.725 if first else .787,.861 if first else .925,t)
  foot=foot.lerp(landing,finish_foot)+U*.041*sin(PI*finish_foot)
  var toe=Basis(U,side*PI*.5*(1-ratio8(start,finish+.023,t)))*F
  if step<1.:
   foot=m.feet[i].global_position.lerp(foot,step)
  if step>0.:g.plant(m,i,foot,toe)
  # Hold a stationary rail or plank while crossing, then change over to the moving rim.
  var gun_z=seat.z-(.127 if first else .573)
  var rail=art.to_global(Vector3(side*(.556-.056*pow(gun_z,2)),.358,gun_z))
  var support=ratio8(.296,.421,t)*(1.-ratio8(.59,.761,t))
  if first:
   rail=rail.lerp(art.to_global(Vector3(-side*.53,.356,seat.z-.159)),ratio8(.592,.716,t))
   support*=1.-(ratio8(.556,.601,t)-ratio8(.724,.779,t))
  g.grasp(m,i,rail,support)
 if t>.792:g.rest_lap(m,smoothstep(.792,.967,t))
 if m.has("head"):m.head.rotation.x=.50*bow-.28*(ratio8(.138,.301,t)-ratio8(.749,.918,t))

