extends RefCounted

# Yard tree, origin at the base. Araucaria-like whorls of ferny sprays.
# All foliage is static, with no per-branch nodes or global RNG changes.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const R=Vector3.RIGHT
const Z=Vector3.BACK
const RED=Color("c40d2b")
const GOLD=Color("ffbf38")
const CREAM=Color("ffeab5")
const LIGHTS=[Color("ffdb7c"),Color("ff2447"),Color("ffe589"),Color("16ffe4"),Color("ffbb38"),Color("ff4682"),Color("ffe89c"),Color("80baff")]
const PAPERS=[Color("cb1826"),Color("008579"),Color("eaa322"),Color("7b2247"),Color("ffebbc"),Color("173f68")]

static func build(parent:Node3D) -> void:
 var foliage=Craft.new()
 var ornaments=Craft.new()
 var fire=Craft.new()
 var gifts=Craft.new()
 ornaments.anatomical=true
 ornaments.material.metallic=.19
 ornaments.material.roughness=.39
 foliage.rod(Vector3.ZERO,U*4.71,.134,Color("66321c"),.018,12)
 for tier in 7:
  var y=.81+tier*.517
  var r=1.355-tier*.155
  _sprays(foliage,tier,y,r)
  _trim(ornaments,fire,tier,y,r)
 _topper(ornaments,fire)
 _parcels(gifts)
 # Vertex colors keep the paper star and each bulb distinct after dusk.
 fire.material.emission_enabled=true
 fire.material.emission=Color.WHITE
 fire.material.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
 fire.material.emission_energy_multiplier=1.95
 fire.material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 for group in [[foliage,"IslandPine",96.],[ornaments,"Garlands",76.],[gifts,"Parcels",48.],[fire,"ChristmasLights",110.]]:
  var item=group[0].flush(parent)
  item.name=group[1]
  item.visibility_range_end=group[2]
  item.visibility_range_end_margin=3.
  if group[0]==fire:item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 for pair in [[Vector3(-.54,1.25,1.34),Color("ffb86a"),1.05,3.05],[Vector3(.48,3.46,.76),Color("ffe190"),.83,2.54]]:
  var glow=OmniLight3D.new()
  glow.position=pair[0]
  glow.light_color=pair[1]
  glow.light_energy=pair[2]
  glow.omni_range=pair[3]
  glow.distance_fade_enabled=true
  glow.distance_fade_begin=23.
  glow.distance_fade_length=8.
  parent.add_child(glow)

static func _axis(a):
 return Vector3(sin(a),0,cos(a))

static func _sprays(b,tier,y,r):
 var n=29-tier*2
 var peak=U*(y+.844)
 var low=U*(y+.17)
 var shade=Color("0a3c30")
 for j in n:
  var a=TAU*(j+tier*.43)/n
  var f=_axis(a)
  var x=_axis(a+PI*.5)
  var h=sin(13.*a+tier)*.042
  var length0=r+.034*cos(4.4*j+1.3*tier)
  var w=3.58*length0/n
  var tip=f*length0+U*(y+h)
  var joint=f*length0*.59+U*(y+.438+h)
  var base=f*length0*.31+U*(y+.57)
  var foil=Color("126442").lerp(Color("398043"),.45+.39*cos(a*7.+tier))
  var mid=shade.lerp(foil,.58)
  # A folded dark inner skirt closes the spaces between the boughs.
  var edge=U*(y+.088)+_axis(a-PI/n)*(.86*r)
  var other=U*(y+.088)+_axis(a+PI/n)*(.86*r)
  b.face(edge,other,peak,peak,shade)
  b.face(low,other,edge,edge,shade.darkened(.22))
  for s in [-1,1]:
   var elbow=joint+w*x*s-U*.088
   var tail=tip-f*.17*r+x*w*s*.89-U*.007
   b.face(peak,joint,elbow,elbow,mid)
   b.face(joint,tip,tail,elbow,mid if s>0 else mid.darkened(.15))
   # Paired leaflets emerge along the rachis and turn up at their tips.
   for k in 6:
    var q=(k+.1)/6.
    var leaf=base.lerp(tip,q)+U*(.107*sin(q*PI))
    var end=leaf+f*length0*.178+U*(.008-.164*q)
    var rib=leaf.lerp(end,.67)+x*w*s*(1.15-.59*q)+U*.053
    var lip=rib+f*.119*length0-x*s*.026+U*.028
    var tint=mid.lerp(foil,.17+.14*k)
    b.face(leaf,end,lip,rib,tint)
    b.face(leaf,rib,rib-U*.06,end,tint.darkened(.23))
    b.face(rib,rib-U*.06,lip,lip,foil)

static func _swag(a,y,r,spans,offset):
 var c=cos(spans*a+offset)
 return _axis(a)*(r-.018+.082*c)+U*(y+.224-.124*c)

static func _trim(b,fire,tier,y,r):
 var spans=8-int(tier/2.)
 var n=spans*12
 var offset=.41+tier*2.317
 var p=_swag(0.,y,r,spans,offset)
 for j in n:
  var a=TAU*(j+1)/n
  var out=_axis(a)
  var q=_swag(a,y,r,spans,offset)
  var m=(q+p)*.5
  var silk=GOLD if j%3 else Color("ffe47a")
  b.face(p-U*.025,q-U*.025,q+U*.025,p+U*.025,silk)
  b.face(p+U*.022,q+U*.022,q+U*.032,p+U*.032,CREAM)
  b.face(p,q,m+out*.043+U*.022,m+out*.043-U*.02,Color("ffdd64"))
  if j%2==0:
   var bulb=q+out*.037-U*.071
   b.rod(q,bulb,.009,Color("58431b"),.012,5)
   fire.egg(bulb,Vector3(.034,.048,.034),LIGHTS[(j/2+tier*3)%LIGHTS.size()],7,4)
  p=q
 for j in spans:
  var a=(TAU*j+PI-offset)/spans
  var out=_axis(a)
  var side=_axis(a+PI*.5)
  var q=_swag(a,y,r,spans,offset)+out*.028
  if j%2==0:
   _bow(b,q+out*.042,side,U,out,.158-.009*tier,RED)
  else:
   var bauble=q-U*.191+out*.042
   b.rod(q,bauble,.005,CREAM)
   _ornament(b,bauble,.087 if tier<4 else .071,RED if tier%2 else GOLD)
  if tier<6:
   var a2=a+PI/spans
   var bauble=_swag(a2,y,r,spans,offset)
   b.rod(bauble,bauble-U*.182,.005,GOLD)
   _ornament(b,bauble-U*.184,.069,GOLD if j%2 else RED)

static func _ornament(b,p,r,c):
 b.rod(p+U*(r*.92),p+U*(r*1.2),r*.31,GOLD)
 b.egg(p,Vector3.ONE*r,c,12,7)
 b.egg(p+Vector3(-.42,.42,.78)*r,Vector3.ONE*.133*r,CREAM,6,4)

static func _bow(b,p,x,y,z,w,c):
 for s in [-1,1]:
  var side=x*s*w
  var high=p+side*.87+y*.62*w
  var low=p+side-y*.38*w
  var knot=p+side*.12
  var mid=p+side*.73+z*.43*w+y*.075*w
  b.face(knot,high,mid,mid,c.lightened(.11))
  b.face(knot,mid,low,low,c)
  b.face(low,mid,high,high,c.darkened(.17))
  b.face(low,high,knot,knot,c)
  var tip=p+side*.67-y*w*1.22
  var inner=tip-side*.43
  var cut=(tip+inner)*.5+y*w*.241
  b.face(knot,tip,cut,p,c)
  b.face(p,cut,inner,p-side*.13,c.darkened(.09))
 b.egg(p+z*.18*w,Vector3.ONE*.276*w,c,8,5)

static func _topper(b,fire):
 var p=U*5.036
 b.rod(U*4.58,p,.03,GOLD)
 for i in 5:
  var f=U.rotated(Z,TAU*i/5.)
  var spike=p+f*.364
  for s in [-1,1]:
   var notch=p+f.rotated(Z,PI*s/5.)*.154
   for z in [-1,1]:
    var peak=p+Z*z*.118
    fire.face(peak,spike,notch,notch,Color("ffdd68") if s>0 else Color("ff7311"))
    fire.rod(peak,spike,.008,Color("fff6bf"),.005,5)
   fire.rod(notch,spike,.009,Color("fff5af"),.009,5)

static func _parcels(b):
 for i in 13:
  var a=(i+.064*cos(i*2.8))*TAU/13.
  var x=_axis(a+PI*.5)
  var z=_axis(a)
  var h=.282+.14*(1.+sin(3.45*i+1.37))
  var w=.37+.053*cos(i*1.72)
  var d=.36+.07*sin(i*1.77)
  var p=z*(1.039+.082*cos(3.*i))+U*h*.5
  var basis=Basis(U,a)
  var paper=PAPERS[(i*5)%PAPERS.size()]
  var ribbon=[GOLD,RED,CREAM][i%3] if i%6!=2 else RED
  b.box(p,Vector3(w,h,d),paper,basis)
  b.box(p+U*(h*.5-.033),Vector3(w+.014,.065,d+.014),paper.lightened(.086),basis)
  b.box(p+U*.004,Vector3(w+.019,h+.008,.063),ribbon,basis)
  b.box(p+U*.005,Vector3(.067,h+.01,d+.019),ribbon,basis)
  _bow(b,p+U*(h*.5+.038),x,z,U,w*.367,ribbon)
