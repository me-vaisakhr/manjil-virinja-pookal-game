extends RefCounted
# Folded stocks seen from the shop counter. +Z is the display face.
# The same cloth colours are used for the outfits in trading.gd.
const Craft=preload("res://craft.gd")
const GOLD=Color("d5a83b")
const PALE=Color("b3d2cc")
const RUST=Color("a34929")
const THREAD=Color("f1bc70")
const LUNG=Color("303d73")
const IVORY=Color("fff4d4")
const FACE=Vector3.BACK
var weave:Shader

func _fabric(dye:Color,pattern:int):
 if not weave:
  weave=Shader.new()
  weave.code="""
shader_type spatial;
render_mode cull_disabled;
uniform vec4 dye : source_color;
uniform vec4 edging : source_color;
uniform int style;
float band(float x,float w){
 float aa=max(.0001,fwidth(x)*.65);
 return 1.-smoothstep(w-aa,w+aa,abs(x));
}
void fragment(){
 vec2 p=UV;
 vec3 base=dye.rgb;
 float metal=0.;
 vec2 c=abs(fract(p*vec2(6.,7.)+.5)-.5);
 if(style==1){
  float checks=band(c.x,.187)+band(c.y,.187);
  base*=1.43-.305*checks;
  float stripe=max(band(c.x,.028),band(c.y,.028));
  float fine=max(band(c.x-.293,.012),band(c.y-.293,.012));
  base=mix(base,edging.rgb,max(stripe*.94,fine*.52));
  float hem=max(band(p.y-.079,.024),band(p.y-.132,.005));
  hem=max(hem,band(p.y-.038,.004));
  base=mix(base,edging.rgb,hem);
 }
 if(style==2){
  float a=p.y-.104;
  float b=p.x-.812;
  float broad=max(band(a,.050),band(b,.059));
  float trim=max(band(abs(a)-.067,.004),band(abs(b)-.081,.005));
  trim=max(trim,max(band(a-.088,.002),band(b+.101,.002)));
  float diamond=abs(fract(p.x*22.)-.5)+abs(a)*8.;
  float diamonds=band(diamond-.30,.049);
  metal=max(broad,trim);
  vec3 zari=edging.rgb*(.85+.36*diamonds+.19*band(abs(b)-.045,.002));
  base=mix(base,zari,metal);
 }
 if(style==3){
  float hem=max(band(p.y-.059,.005),band(p.y-.073,.002));
  base=mix(base,edging.rgb,hem*.75);
 }
 // Fade the cotton threads when they become smaller than one pixel.
 vec2 stitch=p*vec2(141.,173.);
 float detail=1.-smoothstep(.24,.88,max(fwidth(stitch.x),fwidth(stitch.y)));
 float grain=cos(stitch.x*6.283185)*.046+sin(stitch.y*6.283185)*.038;
 ALBEDO=base*(1.+grain*detail);
 METALLIC=.46*metal;
 ROUGHNESS=.91-.55*metal;
}
"""
 var mat=ShaderMaterial.new()
 mat.shader=weave
 mat.set_shader_parameter("style",pattern)
 mat.set_shader_parameter("dye",dye)
 mat.set_shader_parameter("edging",PALE if pattern==1 else (THREAD if pattern==3 else GOLD))
 return mat

# Each layer closes around its rolled edge. Continuous UVs carry the
# pattern over the folded seams and the small corrugations at the hem.
func _fold(root,label,at:Vector3,size:Vector3,tint:Color,style=0,angle=0.):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var n=36
 var stride=n+1
 for side in 2:
  var first=side*stride*stride
  for row in stride:
   for col in stride:
    var uv=Vector2(col,row)/float(n)
    var x=uv.x*2.-1.
    var y=uv.y*2.-1.
    var pinch=.025*pow(absf(x*y),6.)
    var bulge=sqrt(maxf(0.,(1.-pow(absf(x),17.))*(1.-pow(absf(y),17.))))
    var crease=.003*sin(23.*x+2.*y)+.0015*sin(39.*x-4.*y)
    var wave=.005*sin(x*6.+y*1.8)+.003*cos(y*5.-x*1.6)
    var p=Vector3(x*size.x*(.5-pinch),y*size.y*(.5-pinch),wave)
    p.x+=.003*sin(4.*y+x*1.4)
    p.y+=.003*cos(8.*x+y*2.)
    if side==0:p.z+=(size.z*.5+crease)*bulge
    else:p.z-=size.z*.5*bulge
    st.set_uv(uv)
    st.add_vertex(p)
    if row>0 and col>0:
     var k=first+row*stride+col
     for idx in ([k-stride-1,k-1,k,k-stride-1,k,k-stride] if side==0 else [k-stride-1,k,k-1,k-stride-1,k-stride,k]):st.add_index(idx)
 st.generate_normals()
 var node=MeshInstance3D.new()
 node.name=label
 node.mesh=st.commit()
 node.material_override=_fabric(tint,style)
 node.position=at
 node.rotation.z=angle
 root.add_child(node)
 return node

func _wrap(root,c,silk):
 var cloth=IVORY if silk else LUNG
 var edge=GOLD if silk else PALE
 var match_tint=Color("77402b") if silk else Color("f6eedf")
 _fold(root,"Blouse" if silk else "Shirt",Vector3(-.038,.012,-.094),Vector3(.695,.846,.082),match_tint,0,.054)
 _fold(root,"ReturnedFold",Vector3(.026,-.008,-.021),Vector3(.688,.862,.085),cloth.darkened(.13),2 if silk else 1,-.037)
 _fold(root,"Kasavu" if silk else "Indigo",Vector3(0,.018,.053),Vector3(.676,.844,.088),cloth,2 if silk else 1)
 # A narrow fold visible along the binding, with twisted silk tassels.
 for i in 36:
  var t=(i+.5)/36.
  var x=lerpf(-.311,.311,t)
  var y=-.398+.003*cos(23.*x)
  var knot=Vector3(x,y,.065+.005*sin(t*12.))
  if silk:
   var twist=knot+Vector3(.004*sin(4.*i),-.022,.012)
   c.rod(knot,twist,.0043,edge,.0026,7)
   c.egg(twist,Vector3(.005,.006,.005),edge.lightened(.12),8,5)
   for k in range(-1,2):
    var end=twist+Vector3(.004*k+.008*sin(t*17.),-.042+.005*cos(i*1.8),.007*k)
    c.rod(twist,end,.0027,edge.lightened(.16+.095*k),.0018,6)
  else:
   c.rod(knot,knot+Vector3(.009,0.,0.),.0017,edge)
 if silk:
  # Darker fold inside the border distinguishes the overlapping end.
  for i in 16:
   var a=float(i)/16.
   var b=float(i+1)/16.
   c.rod(Vector3(.331,-.37+.78*a,.062),Vector3(.331,-.37+.78*b,.062),.0029,edge,.0032,7)

func _kurta(root,c):
 var shadow=Color("713620")
 _fold(root,"CreamTrousers",Vector3(.008,-.026,-.085),Vector3(.612,.868,.093),Color("f8e6c3"),0,-.045)
 _fold(root,"FoldedCotton",Vector3(0,-.02,-.015),Vector3(.592,.82,.087),RUST.darkened(.11))
 _fold(root,"Chest",Vector3(0,0,.046),Vector3(.566,.818,.084),RUST,3)
 for side in [-1.,1.]:
  var sleeve=_fold(root,"Sleeve",Vector3(.262*side,.013,.018),Vector3(.173,.704,.089),RUST.darkened(.05),0,.18*side)
  _fold(sleeve,"Cuff",Vector3(0,-.277,.046),Vector3(.179,.108,.032),RUST,3)
  c.egg(sleeve.transform*Vector3(.049*side,-.272,.071),Vector3(.008,.008,.003),THREAD,12,6)
 # A standing collar with a recessed opening and a narrow bound V.
 c.egg(Vector3(0,.335,.098),Vector3(.128,.08,.018),Color("522518"),32,10)
 var prev=Vector3.ZERO
 var old_base=Vector3.ZERO
 for i in 49:
  var a=lerpf(.15,TAU-.15,float(i)/48.)
  var collar=Vector3(.136*sin(a),.338-.093*cos(a),.158+.031*sin(a*.5))
  var base=Vector3(collar.x*1.06,collar.y,.079)
  if i>0:
   c.face(old_base,base,collar,prev,RUST.lightened(.04))
   c.rod(prev,collar,.0034,THREAD,.0034,7)
   c.rod(old_base+FACE*.017,base+FACE*.017,.003,shadow,.003,6)
  prev=collar
  old_base=base
 c.box(Vector3(0,.115,.099),Vector3(.046,.266,.011),RUST.lightened(.055))
 for side in [-1.,1.]:
  c.rod(Vector3(.022*side,.244,.101),Vector3(.022*side,-.017,.101),.0018,shadow)
  for j in 22:
   var pt=Vector3(.017*side,.239-j*.0116,.106)
   c.rod(pt,pt-Vector3.UP*.006,.00087,THREAD,.00087,5)
 for i in 4:
  var p=Vector3(0,.215-.062*i,.106)
  c.rod(p,p+FACE*.006,.0105,Color("eec889"),.009,18)
  for side in [-1.,1.]:
   var pin=p+Vector3(side*.003,0,.0061)
   c.rod(pin,pin+FACE*.0006,.0013,shadow,.0013,7)
 var pocket=_fold(root,"Pocket",Vector3(.151,.061,.097),Vector3(.138,.167,.019),RUST.lightened(.055))
 for i in 12:
  var a=Vector3(-.059+i*.01,.069,.016)
  c.rod(pocket.transform*a,pocket.transform*(a+Vector3.RIGHT*.006),.0013,THREAD)

func build(key:String,_minutes:float)->Node3D:
 if key not in ["lungi","sari","kurta"]:return null
 var root=Node3D.new()
 root.name=key.capitalize()
 var c=Craft.new()
 c.anatomical=true
 if key=="kurta":_kurta(root,c)
 else:_wrap(root,c,key=="sari")
 c.flush(root).name="Finishing"
 return root
