extends RefCounted
const U=Vector3.UP

# Each nursery plant is part of the existing shared mesh. Keep the same
# seeded random stream for the fruit cycle and every subsequent village lot.
static func grow(b,base:Vector3,crown:Vector3,rng:RandomNumberGenerator,distant=false,over_parking=false):
 var first=b.vertices.size()
 _stalk(b,base,crown,distant)
 # The separately animated bunch anchors at the crown. The sheaths stay
 # rigid, even when several plantains are baked into a single garden mesh.
 b.bend.resize(b.vertices.size())
 b.axis.resize(b.vertices.size())
 for k in range(first,b.vertices.size()):
  b.bend[k]=Vector2.ZERO
  b.axis[k]=Vector2.ZERO
 var species=6. if over_parking else 3.
 var count=8 if distant else 9
 var steps=5 if distant else 10
 var twist=sin(crown.x*8.43+crown.z*2.41)
 for i in count:
  var age=float(i)/(count-1)
  var length=rng.randf_range(1.54,2.13)
  var bend=rng.randf_range(.86,1.18)
  var shade=rng.randf_range(0.,.16)
  var a=2.4*i+twist+(bend-1.)*.73
  var f=Vector3(sin(a),0.,cos(a))
  var axis=Vector2(f.x,f.z)
  var side=f.cross(U)
  # New blades unroll almost vertically. Older fans lean out under the
  # weight of their tips, and split from the margin towards the midrib.
  var open=smoothstep(-.08,.31,age)
  var reach=length*(.16+.84*open)
  var width=(.09+.255*open)*(.96+.07*sin(a))
  if distant:width*=rng.randf_range(.93,1.08)
  var tint=Color("a5c940").lerp(Color("397a35"),smoothstep(0.,.54,age))
  tint=tint.lerp(Color("879038"),smoothstep(.67,1.,age)).darkened(shade)
  var start=crown-U*.19*age
  var central=start
  var rib=side*.032
  var edges=[start-rib,start+rib]
  for j in steps:
   var t=float(j+1)/steps
   var lift=sin(t*PI*.73)*(.79-.16*age)+t*(1.1-.94*age)-t*t*1.41*age*age*bend
   # Preserve clearance above parked two-wheelers in the front garden.
   if over_parking:lift=maxf(lift,2.09-start.y)
   var tip=start+f*reach*t+U*lift+side*(bend-1.)*.83*t*t
   var end_rib=side*(.032-.029*t)
   var w=width*pow(sin(PI*minf(.994,t)),.51)
   var from_rib=species+.5*j/steps
   var to_rib=species+.5*t
   if j==0 or not distant:
    b.face(central-rib,central+rib,tip+end_rib,tip-end_rib,Color("acc55d").darkened(.16*age))
    b.bend.resize(b.vertices.size())
    b.axis.resize(b.vertices.size())
    for v in 4:
     b.bend[-4+v]=Vector2(from_rib if v<2 else to_rib,0.)
     b.axis[-4+v]=axis
   if j==0:
    edges[0]=tip-end_rib
    edges[1]=tip+end_rib
   else:
    for index in 2:
     var k=2*index-1
     var variation=rng.randf()
     var edge=tip+(side*k+f*.32-U*(.24+.35*age+variation*.18))*w
     var old=edges[index]
     var col=tint.darkened(.055*variation+.053*index)
     if j>1 and variation<age*.39:
      old+=f*reach*.024-U*(.045+.074*age)
     if age>.83 and (j==steps-1 or variation<.055):col=col.lerp(Color("b27838"),.67)
     var left=central+rib*k
     var right=tip+end_rib*k
     # Fan out from the petiole. Distant plants share the central seam.
     if j==1 or distant:left=central
     if distant:right=tip
     if k==1:b.face(left,old,edge,right,col)
     else:b.face(left,right,edge,old,col)
     # Broad leaf veins catch the light nearest the centre, with a darker,
     # slightly curled edge. Keep the veins in the same draw surface.
     var corner=b.colors.size()-4
     b.bend.resize(b.vertices.size())
     b.axis.resize(b.vertices.size())
     for v in 4:
      var tip_end=v==2 or (v==3 if k==1 else v==1)
      var margin=v==2 or (v==1 if k==1 else v==3)
      # The first outer corner is still attached to the petiole.
      var free_edge=margin and (tip_end or j>1)
      b.bend[corner+v]=Vector2(to_rib if tip_end else from_rib,float(free_edge))
      b.axis[corner+v]=axis
      if not distant:
       # One continuous coordinate across each half leaf. Sweep the
       # fine lateral veins forward from the rib, following every tear.
       var pigment=col.darkened(.1) if margin else col.lightened(.045)
       b.colors[corner+v]=Color(pigment,(36+6*(j+int(tip_end))-int(margin))/255.)
     edges[index]=edge
   central=tip
   rib=end_rib

# The overlapping leaf sheaths form the trunk. Add peeling dry edges over
# the older, wider sheaths low on the pseudostem.
static func _stalk(b,base:Vector3,crown:Vector3,distant:bool):
 var n=6 if distant else 10
 for i in n:
  var a=i*TAU/n
  var f=Vector3(sin(a),0.,cos(a))
  var q=Vector3(sin(a+TAU/n),0.,cos(a+TAU/n))
  var tone=Color("948448").lerp(Color("719142"),.5+.45*sin(i*2.4))
  var low=base-U*(.4 if distant else .09)
  var bottom=low+f*.176
  var upper=crown+f*.082
  b.face(bottom,low+q*.176,crown+q*.082,upper,tone)
  b.colors[-4]=Color("64452d")
  b.colors[-3]=Color("7e5b35")
  b.colors[-2]=tone.lightened(.13)
  if not distant:
   var lip=bottom.lerp(upper,.36+.25*sin(i*2.3))+f*.014
   var peel=lip-U*(.15+.16*absf(cos(a)))+f*.05
   var side=f.cross(U)*.041
   b.face(bottom,lip-side,lip+side,bottom+side*.8,Color("80522f"))
   b.face(lip-side,lip+side,peel+side*.49,peel,Color("b3834e"))
