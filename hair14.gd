extends RefCounted

# The cap follows the portrait's actual skin surface. Curves and ornaments
# use the same head-local coordinates, facing -Z. All distances are metres.
const Portrait=preload("res://portrait.gd")
const PART=0
const WAVES=1
const CURL=2
const CREW=3
const HIGH=4
const BUN=5
const BRAID=6
const LOOSE=7
const SWEEP=8
const BALD=9
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const FILM=Color("c2bcae")

# Wrap a rectangular lattice around a curve, sharing vertices so highlights
# roll continuously over the crown and around each lock.
static func _strip(b,start:int,rings:int,n:int):
 var verts:PackedVector3Array=b.vertices
 for j in rings:
  var row=start+j*n
  for i in n:
   var a=row+i
   var c=row+(i+1)%n
   var across=verts[c]-verts[row+(i+n-1)%n]
   var along=verts[a+(n if j<rings-1 else 0)]-verts[a-(n if j>0 else 0)]
   var face=along.cross(across).normalized()
   b.normals.append(face if face.length_squared()>.5 else UP)
   if j==rings-1:continue
   b.indices.append(a)
   b.indices.append(c)
   b.indices.append(a+n)
   b.indices.append(c)
   b.indices.append(c+n)
   b.indices.append(a+n)

static func _tone(col:Color,f:float)->Color:
 return Color(minf(1.,col.r*f),minf(1.,col.g*f),minf(1.,col.b*f))

# Variable-section lock. The oval's shallow direction is radial so combed
# strands join the underlying mass without looking like parallel ropes.
static func _lock(b,points:Array,radii:Array,col:Color,guide:Vector3,flat=.64,n=7):
 var start=b.vertices.size()
 var last=guide
 for i in points.size():
  var u:float=float(i)/(points.size()-1)
  var f:Vector3=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
  var h=f.cross(last)
  if h.length_squared()<.0001:h=f.cross(UP if absf(f.y)<.98 else X)
  h=h.normalized()
  var v=h.cross(f)
  last=v
  var tint=_tone(col,.82+.21*sin(u*PI))
  for k in n:
   var a=k*TAU/n
   b.vertices.append(points[i]+(v*flat*cos(a)-h*sin(a))*radii[i])
   b.colors.append(_tone(tint,.95+.085*cos(a)+.037*sin(3.*a)))
 _strip(b,start,points.size(),n)

static func _edge(style:int,a:float)->float:
 var w=absf(a)
 var high=[.228,.221,.219,.232,.29,.231,.226,.218,.239][style]
 var cut=high+.014*smoothstep(.43,.81,w)-.007*exp(-41.*a*a)
 if style==PART:cut+=.014*exp(-68.*pow(a-.45,2.))
 if style==HIGH:cut+=.016*exp(-13.*pow(w-.55,2.))-.051*smoothstep(.62,1.19,w)
 if style==WAVES:cut+=.011*sin(5.*a+.9)
 if style==CURL:cut+=.010*cos(9.*a)
 if style in [LOOSE,BRAID]:
  # Hair tapers into the forehead and curls around the ear.
  cut=.233-.004*exp(-43.*a*a)+.006*sin(3.9*w)+.005*exp(-32.*pow(w-.74,2.))
  cut-=.015*smoothstep(.45,1.,w)
 var ridge=lerpf(cut,.182,smoothstep(.61 if style==HIGH else .77,1.15,w))
 var sideburn=[.042,.045,.046,.026,.024,.019,.023,.029,.043][style]
 if style in [LOOSE,BRAID]:
  ridge=lerpf(cut,.176,smoothstep(.70,1.26,w))
  sideburn=.012
 ridge-=sideburn*exp(-78.*pow(w-1.235,2.))
 ridge=lerpf(ridge,.180,smoothstep(1.26,1.45,w))
 var nape=.057+.022*(1.-smoothstep(2.,3.03,w))
 if style==CREW:nape+=.021
 if style in [BRAID,BUN]:nape-=.014
 ridge=lerpf(ridge,nape,smoothstep(1.69,2.24,w))
 return ridge+.0025*sin(a*19.)+.002*cos(a*12.)

static func _cap(b,p,dye:Color,grey:float,steps=76,rows=19):
 var style:int=p.hair
 var start=b.vertices.size()
 var loft=[.026,.034,.036,.009,.013,.016,.017,.029,.028][style]
 for j in rows:
  var t=float(maxi(0,j-1))/(rows-2)
  for i in steps:
   var a=(float(i)/steps-.5)*TAU
   var y=lerpf(_edge(style,a),.323,sin(t*PI*.5))
   var q=Portrait.scalp(p,y,a)
   var out=Vector3(q.x,(y-.19)*.92,q.z+.0095).normalized()
   var front=1.-smoothstep(.7,2.25,absf(a))
   var rise=smoothstep(.0,.4,t)
   var blend=1.-smoothstep(.73,1.,t)
   var phase=a*21.+(5.1 if style in [PART,WAVES,SWEEP] else 3.6)*t
   if style in [BUN,BRAID,LOOSE,SWEEP]:
    phase=absf(a)*17.+y*48.-smoothstep(.5,2.4,absf(a))*10.
   elif style==CURL:phase+=2.*sin(a*8.+t*21.)
   elif style==CREW:phase=a*31.+t*69.
   var ridges=(sin(phase)+.48*sin(phase*2.1+.67))*blend
   var thickness=loft*(.42+.58*rise)*(.72+.28*front*blend)
   thickness+=loft*.10*ridges
   if style in [PART,SWEEP,WAVES]:thickness+=.009*front*blend*rise
   if style==CURL:thickness+=.007*cos(a*12.+sin(t*19.))*blend
   var seam=0.
   if style in [PART,BUN,BRAID,LOOSE]:
    var line=.047-t*.017 if style==PART else 0.
    var dx=(q.x-line)/.006
    seam=exp(-dx*dx)*(1.-smoothstep(-.048,-.006,q.z))
    thickness*=1.-seam*.66
   if style in [BRAID,LOOSE]:
    thickness*=.38+.62*smoothstep(.0,.19,t)
   if j==0:thickness=-.005
   if j==rows-1:
    q=Vector3(0,.323,-.0095)
    out=UP
    thickness=loft*.72
   var point=q+out*thickness
   if style==PART:point.x-=.012*rise
   if style==WAVES:point.x+=.008*rise
   if style==SWEEP:point.z+=.022*rise
   if style in [BUN,BRAID,LOOSE]:point.z+=.006*rise
   var temple=exp(-6.*pow(absf(a)-1.35,2.))*(1.-smoothstep(.0,.65,t))
   var tone=dye.lerp(FILM,grey*temple*clampf(.82+.17*ridges,0.,1.))
   var shade=.90+.09*rise+.082*ridges+.052*blend*sin(a*9.+t*6.)
   if seam>.05:tone=tone.lerp(p.skin,clampf(.19*seam,0.,.19))
   b.vertices.append(point)
   b.colors.append(_tone(tone,shade))
 _strip(b,start,rows,steps)

static func _front(b,style:int,dye:Color,p):
 # Sweeps start in the part and settle into the temple above the ear.
 if style in [PART,WAVES]:
  var wave=style==WAVES
  for i in 5:
   var k=i*.25
   var start=Vector3(.048,.239+.079*k,-.124+.091*k)
   var c1=Vector3(.011,.213+.132*k,-.194+.112*k)
   var c2=Vector3(-.112,.303+.054*k,-.152+.093*k)
   var end=Vector3(-.125,.185+.063*k,-.041+.11*k)
   var points=[]
   var widths=[]
   for j in 13:
    var u=j/12.
    var spot=start.bezier_interpolate(c1,c2,end,u)
    if wave:
     spot.y+=.019*sin(11.*u+k*1.6)*sin(PI*u)-.013
     spot.z-=.008*sin(PI*u)
    points.append(spot)
    widths.append(.002+(.026 if wave else .027)*pow(sin(u*PI),.60))
   _lock(b,points,widths,_tone(dye,1.04+.042*sin(i*11.)),Vector3(0,.4,-1.),.48,9)
  for i in 3:
   var k=i*.5
   var points=[]
   var widths=[]
   for j in 9:
    var u=j/8.
    var start=Vector3(.045,.235+.08*k,-.125+.09*k)
    var c1=Vector3(.096,.255+.078*k,-.145+.08*k)
    var c2=Vector3(.136,.255+.036*k,-.075+.09*k)
    var end=Vector3(.117,.176+.02*k,-.016+.087*k)
    points.append(start.bezier_interpolate(c1,c2,end,u))
    widths.append(.002+.023*sin(u*PI))
   _lock(b,points,widths,_tone(dye,1.04),Vector3(.58,.3,-1.),.54,8)
 elif style in [LOOSE,BRAID]:
  # Sweep the hairline over the actual forehead rather than placing
  # separate bangs across it. The lower strand turns behind each ear.
  for side in [-1.,1.]:
   for strand in 2:
    var points=[]
    var widths=[]
    for i in 23:
     var u=i/22.
     var a=side*(.035+1.95*u)
     var y=.230+.018*strand+.023*sin(PI*u)-.052*smoothstep(.24,.77,u)-.032*smoothstep(.77,1.,u)
     var pos=Portrait.scalp(p,y,a)
     var radial=Vector3(pos.x,y-.19,pos.z+.0095).normalized()
     var lift=(.006 if style==BRAID else .011)*sin(PI*u)
     points.append(pos+radial*(lift+.004*strand))
     widths.append(.0006+(.014 if style==BRAID else .019)*sin(u*PI))
    _lock(b,points,widths,_tone(dye,1.025+.042*strand),Vector3(.16*side,.25,-1.),.42,8)
   if style==LOOSE:
    # Short flyaway with the base tucked beneath the temple.
    var points=[]
    var widths=[]
    for j in 13:
     var u=j/12.
     points.append(Vector3(.101*side,.230,-.068).bezier_interpolate(Vector3(.141*side,.198,-.066),Vector3(.107*side,.150,-.096),Vector3(.124*side,.124,-.065),u))
     widths.append(.0002+.006*(1.-u*u))
    _lock(b,points,widths,dye,Vector3(side,0.,-.7),.67,7)
 elif style==SWEEP:
  for i in range(-4,5):
   var x=i*.0235
   var w=absf(i/4.)
   var points=[]
   var widths=[]
   for j in 14:
    var u=j/13.
    points.append(Vector3(x,.246,-.129+w*w*.055).bezier_interpolate(Vector3(x*1.26,.39-w*w*.077,-.162+w*w*.067),Vector3(x*1.33,.361-w*w*.054,.091),Vector3(x*.83,.184,.126-w*w*.027),u))
    widths.append(.001+.021*sin(PI*u))
   _lock(b,points,widths,_tone(dye,.98+.1*cos(i*4.)),Vector3.FORWARD,.77,8)

static func _curl(b,p,dye:Color):
 # Overlapping, rounded bends make a short natural curl pattern.
 for ring in 4:
  var count=[20,17,12,7][ring]
  for k in count:
   var a=((k+.39*(ring%2))/count-.5)*TAU
   var w=absf(a)
   if ring==0 and w>1.2 and w<1.92:continue
   var lower=_edge(CURL,a)
   var u=.074+.205*ring+.031*sin(k*1.37)
   var y=lerpf(lower,.323,sin(u*PI*.5))
   var q=Portrait.scalp(p,y,a)
   var radial=Vector3(q.x,y-.19,q.z+.0095).normalized()
   var side=Vector3(cos(a),0.,sin(a))
   var up=side.cross(radial).normalized()
   var points=[]
   var widths=[]
   for j in 8:
    var t=j/7.
    var angle=(4.5+.86*sin(k*1.87))*t+a*5.+ring
    var pos=q+radial*(.004+.020*sin(PI*t)+.008*u)+side*(.024*cos(angle))+up*(.018*sin(angle))
    points.append(pos)
    widths.append(.0007+(.021+.003*sin(k*13.1))*pow(sin(PI*t),.78))
   _lock(b,points,widths,_tone(dye,1.02+.12*cos(3.*a+ring)),radial,.85,6)

static func _bun(b,dye:Color):
 var n=36
 var rows=20
 var start=b.vertices.size()
 for i in rows:
  var phi=(i/float(rows-1)-.5)*3.137
  for j in n:
   var a=j*TAU/n
   var wave=cos(phi*7.+a*5.)
   var r=cos(phi)*(.078+.003*wave)
   b.vertices.append(Vector3(r*sin(a),.069+.067*sin(phi),.146-r*.86*cos(a)))
   b.colors.append(_tone(dye,.97+.109*wave+.073*sin(phi*15.+a*10.)))
 _strip(b,start,rows,n)
 for j in 3:
  var points=[]
  var widths=[]
  for i in 25:
   var t=i/24.
   var a=TAU*t+j*TAU/3.
   var d=.066-.046*t
   points.append(Vector3(sin(a)*d,.068+cos(a)*d*.86,.149+.066*sqrt(1.-pow(d/.078,2.))))
   widths.append(.001+.012*sin(PI*t))
  _lock(b,points,widths,_tone(dye,1.08),Z,.61,6)

static func _braid(b,dye:Color,back:float):
 # Each of three tresses alternates passing above or beneath the others.
 var drop=back+.017-.119
 for j in 3:
  var points=[]
  var widths=[]
  for i in 55:
   var t=i/54.
   var a=TAU*(t*3.24+j/3.)
   var w=.027*(1.-.61*t)
   var shift=drop*smoothstep(.04,.51,t)
   points.append(Vector3(cos(a)*w,-.393*t,shift+.004*sin(PI*t)+.011*sin(2.*a)*(1.-.5*t)))
   widths.append(.022*(1.-.50*t))
  _lock(b,points,widths,_tone(dye,1.+j*.055),Z,.95,8)
 b.rod(Vector3(0,-.409,drop),Vector3(0,-.391,drop),.021,Color("832e31"),.023,12)
 for k in range(-2,3):
  _lock(b,[Vector3(0,-.404,drop),Vector3(k*.005,-.429,drop),Vector3(k*.009,-.464+.003*k*k,drop-.006+.002*k)],[.015,.014,.001],dye,Z,.73,7)

# The hair is a closed envelope around the nape, not separate cylindrical
# strands. Follow the skull down to the ears before turning over the back.
const FALL_ROOT=Vector3(0.,.159,.111)
static func _loose(b,dye:Color,back:float):
 var start=b.vertices.size()
 # A cross-section follows the skull, gathers behind the ears and
 # narrows as it drapes onto the upper back. Keep the tangent gradual
 # over the shoulders so the underside stays hidden from a low camera.
 var n=72
 var rows=36
 for row in rows:
  var t=float(row)/(rows-1)
  var rise=smoothstep(.0,.176,t)
  var sweep=smoothstep(.12,.68,t)
  var taper=smoothstep(.60,1.,t)
  var crown=sqrt(1.-pow(.72*maxf(0.,1.-t/.19),2.))
  var width=(.135-.045*sweep-.036*taper)*crown
  var depth=(.019+.028*rise-.025*sweep)*sqrt(maxf(0.,1.-taper))
  var centre=.072+.035*rise+(back-.084)*sweep
  var curl=rise*(.069-.050*sweep)
  for j in n:
   var a=TAU*j/n
   var w=sin(a)
   var c=cos(a)
   var u=w+.062*sin(t*8.+w*2.2)*sin(t*PI)
   var x=width*u+.006*sin(14.*t)*sweep
   var wave=sin(w*17.+1.09*sin(10.*t+2.*w))
   var ripple=sin(w*28.+.71*sin(t*12.+w*5.)+2.*w)
   var z=centre-curl*w*w+depth*c
   z+=rise*(.0033*wave+.0012*ripple+.006*sin(14.*t+w*2.)*sweep)
   # The inner and outer surfaces converge at an oval, feathered end.
   var y=.283-.590*t+(.072*(1.-sqrt(maxf(0.,1.-w*w)))+.005*sin(w*7.)+.003*wave)*smoothstep(.68,1.,t)
   var shade=1.02+.091*wave+.056*ripple-.03*taper
   b.vertices.append(Vector3(x,y,z)-FALL_ROOT)
   b.colors.append(_tone(dye,shade))
 _strip(b,start,rows,n)

# The free length bends below the nape. The two lateral profiles share
# the load in a steady breeze, but the tip can trail the upper section
# through a reversal. Bake once so clones share all four targets.
static func _fall_mesh(b,parent,source:Vector3,length:float,pin:float,side:float=0.):
 var mesh=ArrayMesh.new()
 mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
 var base=[]
 base.resize(Mesh.ARRAY_MAX)
 base[Mesh.ARRAY_VERTEX]=b.vertices
 base[Mesh.ARRAY_NORMAL]=b.normals
 base[Mesh.ARRAY_COLOR]=b.colors
 base[Mesh.ARRAY_INDEX]=b.indices
 var shapes=[]
 for label in ["Lift","Bend","Trail","Rise"]:
  var a=[]
  a.resize(Mesh.ARRAY_MAX)
  var v=PackedVector3Array()
  var normals=PackedVector3Array()
  for i in b.vertices.size():
   var pos=b.vertices[i]
   var n=b.normals[i]
   var t=clampf((-pos.y-pin)/length,0.,1.)
   # Zero slope and offset at the nape keep the hairline fixed.
   var offset=Vector3.ZERO
   var slope=Vector3.ZERO
   match label:
    "Lift":
     # Preserve the signed first target used by swim_pose.
     offset=-Z*.40*t*t*(2.-t)
     slope=-Z*.40*t*(4.-3.*t)
    "Bend":
     offset=X*.32*t*t*(3.-2.*t)
     slope=X*1.92*t*(1.-t)
    "Trail":
     offset=X*.24*t*t*t
     slope=X*.72*t*t
    "Rise":
     offset=UP*.24*t*t
     slope=UP*.48*t
   # Tip the cross section with the curve so the ties stay square
   # across each plait. Use the inverse transpose for the normals.
   var lateral=pos.x
   if side!=0.:
    var u=clampf(-pos.y/.295,0.,1.)
    lateral-=side*(.046*sin(1.97*u)+.009*u)
   var tilt=slope.x*(.22 if source==FALL_ROOT else .84)
   v.append(pos+length*offset+UP*lateral*tilt)
   n.y=(n.y+n.x*slope.x+n.z*slope.z)/(1.-slope.y+slope.x*tilt)
   n.x-=n.y*tilt
   normals.append(n.normalized())
  a[Mesh.ARRAY_VERTEX]=v
  a[Mesh.ARRAY_NORMAL]=normals
  mesh.add_blend_shape(label)
  shapes.append(a)
 b.vertices=PackedVector3Array()
 b.normals=PackedVector3Array()
 b.colors=PackedColorArray()
 b.indices=PackedInt32Array()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,shapes)
 mesh.surface_set_material(0,b.material)
 var node=MeshInstance3D.new()
 node.mesh=mesh
 node.custom_aabb=mesh.get_aabb().grow(length*.58)
 node.position=source
 parent.add_child(node)
 return node

static func _jasmine(b,style:int):
 var white=Color("fff5dc")
 var shade=Color("edd5ac")
 var leaf=Color("586339")
 var spread=style in [BUN,BRAID,LOOSE]
 var count=(12 if style==BRAID else 16) if spread else 5
 for i in count:
  var u=i/float(count-1)
  var pos:Vector3
  if spread:
   var a=(u-.5)*3.9
   var center=.067 if style==BUN else .088
   pos=Vector3(.081*sin(a),center+.065*cos(a),.158+.007*cos(a))
   if style==BRAID:pos=Vector3(.059*sin(a),.083+.048*cos(a),.110+.026*cos(a))
   if style==LOOSE:pos.z=.164-.012*cos(a)
  else:
   pos=Vector3(.133+.005*sin(PI*u),.172+.019*sin(PI*u),-.024+.085*u)
  pos.y+=.003*sin(i*13.)
  var out=Z if spread else X
  var side=X if spread else Z
  var stem=pos-out*.008
  b.egg(stem,Vector3.ONE*.012,leaf,6,4)
  for j in 3:
   var aa=i*1.9+j*TAU/3.
   var petal=pos+(UP*cos(aa)+side*sin(aa))*.006
   b.egg(petal,Vector3.ONE*.0089,white.lerp(shade,.36+.28*cos(i*1.37+j)),6,4)
  b.egg(pos+out*.008,Vector3.ONE*.0055,Color("ffe6ad"),5,3)

# Double school plaits tied with cotton ribbons behind each ear.
# All points are relative to the tie at the nape, which stays fixed.
static func _plait(b,dye:Color,ribbon:Color,side:float):
 for lock in 3:
  var points=[]
  var widths=[]
  for k in 47:
   var t=k/46.
   var angle=TAU*(3.08*t+lock/3.)
   var radius=.018*(1.-t*.47)
   var x=side*(.046*sin(1.97*t)+.009*t)+radius*cos(angle)
   var z=.076*smoothstep(0.,.68,t)+.009*sin(PI*t)+.008*sin(2.*angle)*(1.-.44*t)
   points.append(Vector3(x,-.295*t,z))
   widths.append(.0165*(1.-.44*t))
  _lock(b,points,widths,_tone(dye,1.+.048*lock),Z,.99,8)
 var tie=Vector3(.0514*side,-.295,.076)
 b.rod(tie+UP*.006,tie-UP*.009,.016,ribbon,.015,12)
 for s in [-1.,1.]:
  _lock(b,[tie-UP*.004,tie+Vector3(.003*s,-.022,.001),tie+Vector3(.007*s,-.047,.006),tie+Vector3(.012*s,-.065,.001)],[.009,.012,.006,.0001],dye,Z,.85,7)
 var knot=Vector3(side*.026,-.04,.033)
 for j in [-1.,1.]:
  var out=Vector3(.69,0.,-side*.72)*j
  var up=UP*(1.+.06*j)
  var tip=knot+.053*out
  _lock(b,[knot,knot+.021*out+.014*up,tip+.019*up,tip+.005*up,knot+.024*out-.005*up,knot],[.006,.01,.009,.009,.009,.004],_tone(ribbon,1.13),Vector3(.72*side,0.,.69),.36,7)
  _lock(b,[knot,knot+.016*out-.026*up,knot+.021*out-.058*up+Z*.01,knot+.026*out-.08*up+Z*.021],[.008,.01,.012,.012],ribbon,Vector3(.72*side,0.,.69),.24,7)
 b.egg(knot,Vector3(.015,.012,.016),ribbon,10,7)

# Keep a broad, soft response on dark fibres as the sun crosses the
# shoulder. The hair has a dedicated material to preserve skin shading.
static func _finish_hair(hair):
 var mat=hair.mesh.surface_get_material(0).duplicate()
 mat.diffuse_mode=BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
 mat.roughness=.77
 mat.metallic_specular=.24
 mat.vertex_color_use_as_albedo=true
 hair.mesh.surface_set_material(0,mat)
 for part in hair.get_children():
  if part is MeshInstance3D:part.mesh.surface_set_material(0,mat)

static func build(g,m,p):
 var b=g.b
 var style:int=p.hair
 m.hair_motion=null
 m.fringe=null
 m.second_plait=null
 if style==BALD:return
 var young=p.get("child",p.age<18)
 var silver=smoothstep(37.,79.,p.age)
 var dye=p.hair_color.lerp(FILM,.72*silver)
 var smooth=b.anatomical
 b.anatomical=true
 _cap(b,p,dye,smoothstep(31.,67.,p.age)*.6)
 if style==BUN:_bun(b,dye)
 if style==BRAID:
  if young:
   for side in [-1.,1.]:
    # Draw the parted sections into the ribbons immediately behind
    # each ear so the plaits have no ball joint visible at the root.
    var fan=[]
    var widths=[]
    for j in 17:
     var u=j/16.
     fan.append(Vector3(side*.062,.217,.058).bezier_interpolate(Vector3(side*.083,.159,.070),Vector3(side*.089,.107,.083),Vector3(side*.104,.057,.097),u))
     widths.append(.026+.018*sin(PI*u))
    _lock(b,fan,widths,dye,Vector3(0.,0.,1.),.72,16)
  else:b.egg(Vector3(0,.089,.105),Vector3(.060,.046,.039),dye,20,11)
 if p.flower:_jasmine(b,style)
 var hair=b.flush(m.head)
 hair.name="Hair"
 hair.scale=Portrait.proportions(p)
 hair.position=Portrait.mount(p)
 # The pinned cap never rotates. Only the swept fringe and short tufts
 # have a separately weighted hinge. Very close crops have no loose hair.
 if style in [PART,WAVES,CURL,BRAID,LOOSE,SWEEP]:
  _front(b,style,dye,p)
  if style==CURL:_curl(b,p,dye)
  var pivot=Vector3(0.,.237,-.091) if style!=CURL else Vector3(0.,.19,0.)
  for j in b.vertices.size():b.vertices[j]-=pivot
  var fly=b.flush(hair,pivot)
  fly.name="Fringe"
  m.fringe=fly
  m.fringe_gain=[.44,.74,.52,0.,0.,0.,.29,1.,.56,0.][style]
 if style==BRAID and young:
  for side in [-1.,1.]:
   var ribbon=p.get("trim",Color("d84d52")).lerp(Color("f8ebd5"),.64)
   _plait(b,dye,ribbon,side)
   var end=_fall_mesh(b,hair,Vector3(side*.098,.092,.087),.304,.056,side)
   end.name="SchoolLeft" if side<0. else "SchoolRight"
   if side<0.:m.hair_motion=end
   else:m.second_plait=end
 elif style in [BRAID,LOOSE]:
  # Fit the hanging length to this person's shirt profile and sari drape.
  var back=([.154,.132,.168,.179,.170][p.get("build",0)]+(.009 if p.get("female",false) else 0.))*.88
  back+=.034 if p.get("sari",false) or p.get("dupatta",false) else .007
  back+=.025 # Clearance for the fitted cap scale and upper back.
  var source=Vector3(0,.086,.119) if style==BRAID else FALL_ROOT
  if style==BRAID:_braid(b,dye,back)
  else:_loose(b,dye,back)
  var end=_fall_mesh(b,hair,source,.432,.033) if style==BRAID else _fall_mesh(b,hair,source,.406,.066)
  end.name="Braid" if style==BRAID else "Waves"
  m.hair_motion=end
 _finish_hair(hair)
 b.anatomical=smooth

static func _bend(hair,shift:Vector2,trail:float):
 var x=clampf(shift.x,-1.,1.)
 var z=clampf(shift.y,-1.,1.)
 var tip=clampf(trail,-1.,1.)
 hair.set_blend_shape_value(0,-z)
 hair.set_blend_shape_value(1,x)
 hair.set_blend_shape_value(2,tip)
 # A swinging lock should rise on its arc instead of stretching.
 hair.set_blend_shape_value(3,minf(1.,.4*x*x+.32*tip*tip+.38*z*z))

static func animate(m,time:float,motion:float):
 var hair=m.get("hair_motion")
 var fringe=m.get("fringe")
 if not hair and not fringe:return
 var intensity=clampf(motion,0.,1.)
 var phase=m.get("phase",0.)*TAU
 var head=m.head.rotation
 var wind:Vector3=m.get("breeze",Vector3.ZERO)
 var facing=m.body.rotation.y+head.y
 wind=wind.rotated(UP,-facing).limit_length(1.)
 var strength=wind.length()
 var ripple=strength*(.57*sin(6.2*time+phase*.12)+.43*sin(8.8*time))
 if fringe:
  var gain=m.fringe_gain
  fringe.rotation=Vector3((wind.z*.026+ripple*.016)*gain,-wind.x*gain*.036,(-wind.x*.047+.009*ripple)*gain)
 if not hair:return
 var loose=hair.name=="Waves"
 var school=m.get("second_plait")!=null
 var yaw=m.root.rotation.y+facing
 var s=m.get("hair_spring")
 # Pose previews and distant actors can skip time or change clocks.
 # Never turn a seek or crossing +/-PI into a large impulse.
 if s==null or time<s.time or time-s.time>.25:
  s={"time":time,"yaw":yaw,"shift":Vector2.ZERO,"velocity":Vector2.ZERO,"tip":0.}
  m.hair_spring=s
 var dt=time-s.time
 if dt>0.:
  var rate=clampf(wrapf(yaw-s.yaw,-PI,PI)/dt,-4.,4.)
  s.time=time
  s.yaw=yaw
  var sway=wind.x*(.95 if loose else .81)+.062*ripple
  sway+=.39*intensity*sin(phase-.58)-.16*rate-.68*head.y-1.24*head.z
  var lift=.64*maxf(0.,wind.z)+.24*absf(wind.x)+.12*absf(rate)
  lift+=maxf(0.,sway*head.y)+.18*intensity*(1.+sin(phase*2.-.92))+2.3*head.x
  var goal=Vector2(clampf(sway,-.98,.98),clampf(lift,-.78,.94))
  # Bound the spring step on low frame rates. A second, slower follower
  # lets the last few inches catch up after the head has stopped.
  var steps=ceili(dt*90.)
  var h=dt/steps
  var stiffness=205. if school else (136. if loose else 155.)
  var follow=1.-exp(-h*(10. if school else 7.8))
  for i in steps:
   s.velocity+=((goal-s.shift)*stiffness-15.*s.velocity)*h
   s.shift+=s.velocity*h
   s.tip=lerpf(s.tip,s.shift.x,follow)
 if school:
  var flutter=.10*(absf(s.tip)+absf(s.shift.y))*sin(time*5.+phase)
  _bend(hair,s.shift,s.tip-flutter)
  _bend(m.second_plait,s.shift,s.tip+flutter)
 else:_bend(hair,s.shift,s.tip)
