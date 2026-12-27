extends RefCounted

# Two resolutions of the same coconut palm. The village and district
# generators share their RNG with later buildings, crops and paths. Keep
# their original draw counts and derive extra variation from position.
const UP=Vector3.UP

# The rib and its leaflets share the same longitudinal bend. The second
# component lets the free edges flutter without pulling the rib apart.
static func _blade(b,axis:Vector2,a:Vector2,c:Vector2,d:Vector2,e:Vector2):
 var end=b.vertices.size()
 b.bend.resize(end)
 b.axis.resize(end)
 b.bend[end-4]=a
 b.bend[end-3]=c
 b.bend[end-2]=d
 b.bend[end-1]=e
 for i in range(end-4,end):b.axis[i]=axis

static func build(b,rng:RandomNumberGenerator,distant:bool):
 var lean=Vector3(1.28,0,0)
 var height=11.2
 if not distant:
  lean=Vector3(rng.randf_range(-1.,1.),0,rng.randf_range(-1.,1.))*1.6
  height=rng.randf_range(8.,14.)
 var top=_stem(b,rng,distant,lean,height)
 var count=13 if distant else 14
 for i in count:
  var spread=rng.randf()
  var bend=rng.randf()
  var shade=1. if distant else rng.randf_range(.87,1.13)
  _frond(b,rng,distant,top,i,float(i)/(count-1),spread,bend,shade)
 # Two folded, upright new leaves fill the void inside the splayed crown.
 for i in 2:
  var d=Vector3(sin(1.+i*3.),0,cos(1.+i*3.))
  var axis=Vector2(d.x,d.z)
  var side=d.cross(UP)
  var mid=top+UP*1.58+d*.32
  var tip=top+UP*(3.18-.52*i)+d*(.62+.8*i)
  for sign_x in [-1.,1.]:
   var rim=mid+side*sign_x*.15-d*.14
   var col=Color("94ac45") if sign_x>0. else Color("6e8e35")
   b.face(top,mid,rim,top+side*sign_x*.05,col.darkened(.23))
   _blade(b,axis,Vector2(2.,0.),Vector2(2.25,0.),Vector2(2.25,.5),Vector2(2.,0.))
   b.face(mid,tip,tip+side*sign_x*.02,rim,col)
   _blade(b,axis,Vector2(2.25,0.),Vector2(2.5,0.),Vector2(2.5,1.),Vector2(2.25,.5))
 _fruit(b,rng,distant,top)

# Continuous rings follow the curved centre line. Each old leaf scar has
# a narrow shadowed lip, with the broad base flaring only near the soil.
static func _stem(b,rng,distant,lean,height):
 var first=b.vertices.size()
 var steps=12 if distant else 15
 var sides=5 if distant else 7
 var at=-UP*(.64 if distant else .24)
 var radius=.27
 for i in steps:
  var t=(i+1.)/steps
  var end=UP*height*t+(lean*(t+.524*sin(t*PI)) if distant else lean*sin(t*2.1))
  var bark=Color("877562").lerp(Color("746853"),t)*rng.randf_range(.89,1.09)
  var taper=.202-.077*t+.056*pow(1.-t,10.)+.026*smoothstep(.86,1.,t)
  var lip=end.lerp(at,.052)
  for j in sides:
   var a=TAU*j/sides
   var u=Vector3(cos(a),0.,sin(a))
   var v=Vector3(cos(a+TAU/sides),0.,sin(a+TAU/sides))
   var base=at+u*radius
   var next=at+v*radius
   var rib=lip+u*(taper+.009)
   var edge=lip+v*(taper+.009)
   var col=bark*(.96+.055*sin(a*3.+i))
   var start=b.vertices.size()
   if distant:
    b.face(base,rib,edge,next,col)
   else:
    var l=base.lerp(rib,.48+.046*sin(a+i))
    var r=next.lerp(edge,.48+.046*sin(a+TAU/sides+i))
    b.face(base,l,r,next,col.darkened(.055))
    b.face(l,rib,edge,r,col)
    b.colors[-1]=col.darkened(.19)
    b.colors[-4]=col.darkened(.19)
   # Smooth the bark around the stem, keeping the old frond scars crisp.
   for k in range(start,b.vertices.size(),4):
    b.normals[k]=u
    b.normals[k+1]=u
    b.normals[k+2]=v
    b.normals[k+3]=v
   b.face(rib,end+u*taper,end+v*taper,edge,col.darkened(.38))
   for k in range(start,b.vertices.size()):b.colors[k].a=.45
  at=end
  radius=taper
 b.bend.resize(b.vertices.size())
 b.axis.resize(b.vertices.size())
 for k in range(first,b.vertices.size()):
  b.bend[k]=Vector2(1.+.5*clampf(b.vertices[k].y/height,0.,1.),0.)
  b.axis[k]=Vector2.ZERO
 return at

static func _frond(b,rng,distant,top,i,age,spread,bend,shade):
 var a=i*2.39996+(spread-.5)*.25
 var d=Vector3(sin(a),0.,cos(a))
 var axis=Vector2(d.x,d.z)
 var side=d.cross(UP)
 var reach=(2.16+1.78*sin(PI*age)+age*.88)*(.9+.21*spread)
 var fall=2.68-5.42*age+(bend-.5)*1.1
 var lift=1.02+.68*age+.45*spread
 var leaf=Color("90a942").lerp(Color("3f753c"),smoothstep(.0,.52,age))
 leaf=leaf.lerp(Color("687332"),smoothstep(.64,.99,age))*shade
 var steps=7 if distant else 12
 var q=top
 var rib=side*.093
 for j in steps:
  var t=(j+1.)/steps
  # The central stalk turns down towards the last leaflets. The two
  # rows hang at different angles along the stalk, with separated tips.
  var along=t+.27*t*(1.-t)
  var p=top+d*reach*along+UP*(sin(PI*t)*lift+t*fall)+side*(bend-.5)*t*t*.61
  var edge=side*(.006+.087*(1.-t)*(1.-t))
  b.face(q-rib,q+rib,p+edge,p-edge,Color("9b9a46").lerp(leaf,t))
  var from_rib=Vector2(2.+.5*j/steps,0.)
  var to_rib=Vector2(2.+.5*t,0.)
  _blade(b,axis,from_rib,from_rib,to_rib,to_rib)
  for k in [-1.,1.]:
   var v=rng.randf()
   if j==0:continue
   var n=2 if not distant or (j>=2 and j<=5) else 1
   for blade in n:
    var u=(blade+.11*(v-.5))/n
    var f=(j+u+.45/n)/steps
    var width=pow(maxf(0.,sin(PI*f)),.59)*(.84+.10*spread)+.047
    var split=sin(a+j*2.59+k+blade*3.14)
    var blade_size=width*(.88+.15*v+.088*split)
    var tip_dir=side*k*(.95-.24*f)+d*(.26+.47*f+.047*split)-UP*(.29+.36*age+.23*split+.49*f)
    var start=q.lerp(p,u)
    var end=q.lerp(p,u+.98/n)
    var root_a=Vector2(2.+.5*(j+u)/steps,0.)
    var root_b=Vector2(2.+.5*minf(1.,(j+u+.98/n)/steps),0.)
    var tip=start.lerp(end,.42)+tip_dir*blade_size
    var point=(end-start)*(.12 if distant else .085)
    var tint=leaf*(.79+.26*v+.084*split)
    var dry=smoothstep(.71,1.,age)*(.30+.47*v)
    var edge_col=tint.lightened(.063).lerp(Color("bc8c42"),dry)
    if not distant and j>=3 and j<=8:
     # Curve the long central leaflets down to a fine, free tip.
     var arc=UP*blade_size*(.085+.045*v)
     var left=start.lerp(tip,.56)+arc
     var right=end.lerp(tip,.56)+arc
     b.face(start,end,right,left,tint)
     _blade(b,axis,root_a,root_b,Vector2(root_b.x,.5),Vector2(root_a.x,.5))
     var idx=b.vertices.size()-1
     b.vertices.append(tip)
     b.bend.append(Vector2(lerpf(root_a.x,root_b.x,.42),1.))
     b.axis.append(axis)
     b.colors.append(edge_col)
     b.normals.append((right-left).cross(tip-left).normalized())
     b.indices.append_array(PackedInt32Array([idx,idx+1,idx-1]))
    else:
     b.face(start,end,tip+point,tip-point,tint)
     _blade(b,axis,root_a,root_b,Vector2(root_b.x,1.),Vector2(root_a.x,1.))
     b.colors[-1]=edge_col
     b.colors[-2]=edge_col
  q=p
  rib=edge

static func _fruit(b,rng,distant,top):
 # Stagger the fruit on short, inclined stems immediately below the crown.
 var first=b.vertices.size()
 for i in (4 if distant else 6):
  var v=.5 if distant else rng.randf()
  var w=.5 if distant else rng.randf()
  var a=i*2.4+(w-.5)*.16
  var d=Vector3(sin(a),0,cos(a))
  var p=top+d*(.33+.1*v)-UP*(.26+.26*(i%2)+.08*w)
  b.face(top-d.cross(UP)*.039,p-d.cross(UP)*.024,p+d.cross(UP)*.024,top+d.cross(UP)*.039,Color("a0803d"))
  var col=Color("88a433").lerp(Color("ba923b"),v*.8)
  b.egg(p,Vector3(.164,.215,.164),col,5,3 if distant else 4)
 b.bend.resize(b.vertices.size())
 b.axis.resize(b.vertices.size())
 for k in range(first,b.vertices.size()):
  b.bend[k]=Vector2(1.5,0.)
  b.axis[k]=Vector2.ZERO
