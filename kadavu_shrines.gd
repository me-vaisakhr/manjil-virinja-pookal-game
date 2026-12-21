extends RefCounted

# Kerala courtyard buildings. Scale is metres, entrances are on the +Z side.
# Bundle all of the small carvings and each bank of oil lamps in shared draws.
const Craft=preload("res://craft.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const TEAK=Color("64351f")
const EBONY=Color("381e1b")
const HONEY=Color("b86e35")
const CLAY=Color("ad462c")
const BRASS=Color("d99837")
const RIM=Color("ffd87a")
const RUBBLE=Color("625752")
const IVORY=Color("f2e1c9")
const JADE=Color("197265")
const PINE=Color("16483f")
const CELADON=Color("7db99a")

static func temple(parent:Node3D):
 var w=Workshop.new()
 w.courtyard(parent)
 w.finish(parent)

static func mosque(parent:Node3D):
 var w=Workshop.new()
 w.palli(parent)
 w.finish(parent)

class Workshop:
 var b=Craft.new()
 var d=Craft.new()
 var gold=Craft.new()
 var glow=Craft.new()
 var embers=Craft.new()
 var rng=RandomNumberGenerator.new()

 func _init():
  rng.seed=196712
  gold.anatomical=true
  gold.material.roughness=.37
  gold.material.metallic=.39
  glow.material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED

 func finish(parent):
  for pair in [[b,152.,"Structure"],[d,54.,"Joinery"],[gold,80.,"Metalwork"],[glow,86.,"Lamplight"]]:
   var builder=pair[0]
   if builder.vertices.is_empty():continue
   var part=builder.flush(parent)
   part.name=pair[2]
   part.visibility_range_end=pair[1]
   if builder==glow or builder==d:part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if embers.vertices.is_empty():return
  # Each light's four corners share a local origin in the vertex buffer.
  # Use camera-space offsets to keep their glows soft from all directions.
  var effect=Shader.new()
  effect.code="""
shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,shadows_disabled;
varying vec2 point;
varying float pulse;
void vertex(){
 point=COLOR.xy*2.-1.;
 pulse=.85+.09*sin(7.*TIME+12.*VERTEX.x)+.06*sin(11.*TIME+16.*VERTEX.y);
 vec4 p=MODELVIEW_MATRIX*vec4(VERTEX,1.);
 p.xy+=point*COLOR.z*pulse;
 p.z+=.026;
 POSITION=PROJECTION_MATRIX*p;
}
void fragment(){
 float d=dot(point,point);
 ALBEDO=vec3(1.,.37,.066);
 ALPHA=pulse*(.52*exp(-20.*d)+.16*exp(-4.8*d));
}"""
  var halo=ShaderMaterial.new()
  halo.shader=effect
  var dust=embers.flush(parent)
  dust.name="LampBloom"
  dust.material_override=halo
  dust.extra_cull_margin=.7
  dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  dust.visibility_range_end=38.

 func light(parent,p,power,r,col):
  var l=OmniLight3D.new()
  l.light_color=col
  l.light_energy=power
  l.omni_range=r
  l.distance_fade_enabled=true
  l.distance_fade_begin=21.
  l.distance_fade_length=9.
  l.shadow_enabled=false
  parent.add_child(l)
  l.position=p

 func sparkle(p,r):
  var n=embers.colors.size()
  embers.face(p,p+X*.0001,p+X*.0001+U*.0001,p+U*.0001,Color.WHITE)
  for k in 4:embers.colors[n+k]=Color(float(k==1 or k==2),float(k>1),r)

 func board(parent,p,title,w,h,tint):
  b.box(p,Vector3(w,h,.115),tint)
  for s in [-1,1]:
   gold.box(p+U*s*(h*.5-.032)+Z*.062,Vector3(w-.04,.026,.018),BRASS)
  var label=Label3D.new()
  label.font=preload("res://fonts/board.tres")
  label.language="ml"
  label.text=title
  label.font_size=64
  label.pixel_size=minf((w-.22)/label.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,64).x,h/108.)
  label.modulate=Color("ffe5a7")
  label.outline_size=0
  label.double_sided=false
  label.visibility_range_end=43.
  label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  parent.add_child(label)
  label.position=p+Z*.069

 # An open lathed profile. Adjacent segments share an edge, avoiding the
 # hidden caps that would otherwise fill the inside of a turned pillar.
 func lathe(c,p,y,r,top,r2,col,n=16):
  for i in n:
   var a=Z.rotated(U,TAU*i/n)
   var e=Z.rotated(U,TAU*(i+1)/n)
   var shade=.97+.048*sin(7.4*i)
   c.face(p+a*r+U*y,p+e*r+U*y,p+e*r2+U*top,p+a*r2+U*top,col*shade)

 func finial(p,k):
  var profile=[[0.,.17],[.043,.204],[.104,.083],[.22,.152],[.296,.136],[.377,.052],[.407,.1],[.439,.075],[.618,.001]]
  for j in range(1,profile.size()):
   var a=profile[j-1]
   var e=profile[j]
   lathe(gold,p,k*a[0],k*a[1],k*e[0],k*e[1],BRASS if j%2 else RIM,12)

 func flame(p,k):
  var v=p+U*.049*k
  var tip=v+Vector3(.012,.059,0.)*k
  for a in [X,Z]:
   glow.face(p,v+a*.024*k,tip,v-a*.024*k,Color("ffdc6a"))
  sparkle(v,.29*k)

 func nilavilakku(p,k,levels,wicks=null):
  var source=self if wicks==null else wicks
  gold.rod(p,p+U*.09*k,.27*k,BRASS,.15*k,12)
  gold.rod(p+U*.08*k,p+U*.32*k,.151*k,BRASS,.053*k,12)
  gold.rod(p+U*.32*k,p+U*(.59+.332*levels)*k,.062*k,BRASS,.044*k)
  for i in levels:
   var at=p+U*(.55+.332*i)*k
   var r=(.303-.021*i)*k
   gold.rod(at-U*.17*k,at-U*.105*k,.072*k,RIM,.108*k)
   gold.rod(at-U*.106*k,at-U*.071*k,.11*k,BRASS,.078*k)
   gold.rod(at-U*.072*k,at,.08*k,BRASS,r,16)
   gold.rod(at,at+U*.025*k,r,RIM,r*1.02,16)
   gold.rod(at+U*.025*k,at+U*.029*k,r*.95,TEAK,r*.95,16)
   for j in 8:source.flame(at+Z.rotated(U,j*TAU/8.)*r*.96+U*.024*k,k)
  finial(p+U*(.485+.332*levels)*k,k*.85)

 func pillar(x,z,floor_y,beam_y,paint,trim):
  var p=Vector3(x,floor_y,z)
  var high=beam_y-floor_y
  b.box(p+U*.125,Vector3(.45,.25,.45),RUBBLE)
  b.box(p+U*.294,Vector3(.391,.088,.391),trim)
  b.rod(p+U*.338,p+U*(high-.364),.176,paint,.143,8)
  for y in [.388,.52,high-.59,high-.426]:
   d.box(p+U*y,Vector3(.343,.043,.343),trim,Basis(U,PI/4.))
  b.box(p+U*(high-.308),Vector3(.42,.17,.42),paint)
  b.box(p+U*(high-.201),Vector3(.52,.061,.52),trim)
  b.box(p+U*(high-.084),Vector3(.75,.175,.63),paint)
  for s in [-1,1]:
   d.rod(p+U*(high-.63),p+U*(high-.042)+X*s*.61,.081,paint,.105,5)
   d.box(p+U*(high-.165)+X*s*.4,Vector3(.146,.146,.076),trim,Basis(Z,PI/4.))

 # A Mangalore-tile hip with separate clay courses, roll caps and a
 # deeply projecting dark timber fascia. The top ring can carry a gallery.
 func roof(p,x,z,h,tx,tz,c):
  b.box(p-U*.095,Vector3(2*x,.19,2*z),EBONY)
  b.box(p-U*.14,Vector3(2*x+.075,.047,2*z+.075),HONEY)
  for s in [-1,1]:
   pitch(p+Vector3(-x*s,0,z*s),p+Vector3(x*s,0,z*s),p+Vector3(-tx*s,h,tz*s),p+Vector3(tx*s,h,tz*s),c)
   pitch(p+Vector3(x*s,0,z*s),p+Vector3(x*s,0,-z*s),p+Vector3(tx*s,h,tz*s),p+Vector3(tx*s,h,-tz*s),c)
  if tz>.04:b.box(p+U*(h-.049),Vector3(2.*tx,.098,2.*tz),TEAK)
  else:b.rod(p+Vector3(-tx,h,0),p+Vector3(tx,h,0),.097,c.lightened(.18),.097,8)

 func pitch(a,e,j,k,c):
  b.face(a,e,k,j,c)
  b.rod(a,j,.085,c.lightened(.13),.079,7)
  var n=ceili(a.distance_to(e)/.245)
  for i in n:
   var f=i/float(n)
   var u=a.lerp(e,f)
   var v=j.lerp(k,f)
   var lip=(e-a).normalized()*.068
   var col=c*rng.randf_range(.82,1.24)
   d.face(u-lip,u+U*.054,v+U*.044,v-lip*.52,col)
   d.face(u+U*.054,u+lip,v+lip*.52,v+U*.044,col.darkened(.12))
   if i%2==0:d.box(u-U*.196-(v-u).normalized()*.04,Vector3(.112,.124,.105),TEAK)
  var rows=ceili(((a+e)-(j+k)).length()/.58)
  for i in range(1,rows):
   var f=i/float(rows)
   var l=a.lerp(j,f)+U*.023
   var r=e.lerp(k,f)+U*.023
   d.face(l,r,r-U*.032,l-U*.032,c.darkened(.32))

 func gable(p,w,h,wood,trim,base):
  var top=p+U*h
  b.face(p-X*w,p+X*w,top,top,base)
  for s in [-1,1]:
   var corner=p+X*w*s
   b.rod(corner,top,.103,wood,.103,6)
   d.rod(corner+Z*.091,top+Z*.091,.034,trim,.034,5)
   var heel=corner-X*s*.205
   for j in 7:
    var f=j*.111
    var a=heel.lerp(top,f)+Z*.068-U*.127
    d.rod(Vector3(a.x,p.y,a.z),a,.028,wood,.03,5)
  d.box(p+U*.064,Vector3(w*2.,.143,.196),wood)
  d.box(p+U*.145,Vector3(w*1.92,.041,.22),trim)
  d.box(p+U*(h*.5),Vector3(.105,h,.272),wood)
  var o=p+U*(h*.46)+Z*.175
  for n in 8:
   var m=X.rotated(Z,n*PI/4.)
   var t=U.rotated(Z,n*PI/4.)*.054
   d.face(o,o+m*.172-t,o+m*.274,o+m*.172+t,trim)
  gold.rod(o,o+Z*.046,.08,BRASS,.06)
  d.rod(top,top-Z*1.65,.089,CLAY.lightened(.23),.075)
  for side in [-1,1]:
   var e=p+X*w*side
   var far=e-Z*1.65
   if side>0:b.face(e,far,top-Z*1.65,top,CLAY)
   else:b.face(far,e,top,top-Z*1.65,CLAY)
   for i in 8:
    var a=e.lerp(top,i/8.)
    d.rod(a,a-Z*1.65,.049,CLAY,.044,5)

 func courtyard(parent):
  # Vatta sreekovil behind an open namaskara mandapam. The inner door
  # is screened by wooden leaves and no camera needs to enter the sanctum.
  var p=Vector3(0,0,-3.32)
  b.rod(p-U*.07,p+U*.36,2.88,RUBBLE,2.84,32)
  for j in 4:
   var y=.35+.109*j
   b.rod(p+U*y,p+U*(y+.109),2.68+.08*(j%2),[IVORY,TEAK,CLAY,HONEY][j],2.64,32)
  b.rod(p+U*.756,p+U*2.86,2.47,IVORY,2.47,32)
  for i in 32:
   var a=i*TAU/32
   var r=Z.rotated(U,a)
   var turn=Basis(U,a)
   var pillar_base=p+r*2.493
   d.box(pillar_base+U*1.81,Vector3(.088,2.12,.117),TEAK,turn)
   if i%4==0 and i:
    b.box(pillar_base+U*1.71,Vector3(.53,1.07,.14),CLAY,turn)
    d.box(pillar_base+U*1.71+r*.079,Vector3(.426,.96,.02),EBONY,turn)
    for j in 3:
     d.box(pillar_base+U*1.71+r*.111+turn.x*(j-1)*.112,Vector3(.035,.98,.054),HONEY,turn)
   d.rod(p+r*2.52+U*2.37,p+r*3.25+U*2.77,.078,TEAK,.079,6)
  b.rod(p+U*2.69,p+U*2.89,3.45,EBONY,3.5,40)
  b.rod(p+U*2.85,p+U*3.82,3.53,CLAY,2.11,40)
  b.rod(p+U*3.78,p+U*4.55,2.11,TEAK,2.11,40)
  b.rod(p+U*4.36,p+U*4.56,2.82,EBONY,2.84,40)
  b.rod(p+U*4.54,p+U*6.95,2.91,Color("af6534"),.136,48)
  for j in 48:
   var r=Z.rotated(U,j*TAU/48)
   d.rod(p+r*3.523+U*2.87,p+r*2.095+U*3.83,.066,CLAY*rng.randf_range(.79,1.22),.044,5)
   d.rod(p+r*2.89+U*4.56,p+r*.116+U*6.965,.046,HONEY*rng.randf_range(.72,1.17),.017,5)
   if j%2==0:d.box(p+r*2.105+U*4.1,Vector3(.104,.681,.11),HONEY,Basis(U,j*TAU/48))
  for row in [[2.794,3.515],[3.83,2.136],[4.41,2.851],[5.19,2.206],[5.993,1.276],[6.57,.61]]:
   var y=row[0]
   lathe(gold,p,y,row[1],y+.052,row[1]-.035,BRASS,48)
  finial(p+U*6.938,1.45)
  var entry=p+Z*2.68
  b.box(entry+U*1.726,Vector3(1.78,2.1,.49),EBONY)

  for s in [-1,1]:
   gold.box(entry+Vector3(.649*s,1.739,.32),Vector3(.067,2.,.07),BRASS)
   nilavilakku(entry+X*s*1.18+Z*.681+U*.3,.92,1)
  gold.box(entry+U*2.66+Z*.359,Vector3(1.74,.083,.09),RIM)
  b.box(Vector3(0,.152,1.893),Vector3(5.44,.304,5.61),RUBBLE)
  b.box(Vector3(0,.32,1.893),Vector3(5.52,.068,5.64),Color("a88268"))
  for i in 2:
   b.box(Vector3(0,.058*(2-i),4.758+.144*i),Vector3(3.15,.116*(2-i),.31),RUBBLE.lightened(.076*i))
  for s in [-1.,1.]:
   for z in [.304,4.145]:pillar(s*2.24,z,.351,2.974,TEAK,HONEY)
   b.box(Vector3(s*2.24,3.015,2.216),Vector3(.296,.22,4.72),EBONY)
   b.box(Vector3(0.,2.98,2.17+s*1.971),Vector3(5.41,.21,.265),TEAK)
   # Five rows of lamps run along each outer chuttambalam wall.
   var at=X*s*4.739+Z*2.846
   b.box(at+U*1.27,Vector3(3.9,2.54,.54),Color("9e4930"))
   b.box(at+U*1.41+Z*.284,Vector3(3.77,1.841,.097),EBONY)
   b.box(at+U*.23,Vector3(4.,.46,.84),RUBBLE)
   roof(at+U*2.65,2.174,1.,.73,1.478,0.,CLAY)
   for j in 4:
    d.box(at+Vector3((j-1.5)*1.211,1.41,.356),Vector3(.074,1.836,.102),TEAK)
   for row in 5:
    var rack=at+Vector3(0,.57+row*.355,.415)
    d.box(rack,Vector3(3.85,.065,.213),HONEY)
    for i in 11:
     var at_lamp=rack+X*(i-5)*.342+Z*.047+U*.038
     lathe(gold,at_lamp,0.,.034,.043,.083,BRASS,7)
     flame(at_lamp+Z*.053+U*.04,.927)
   light(parent,at+Z*1.025+U*1.47,1.05,3.64,Color("ff8f31"))
   # Low side walls leave the sky visible behind the copper upper roof.
   b.box(Vector3(6.345*s,.682,-1.76),Vector3(.43,1.364,8.91),Color("ad5637"))
   b.box(Vector3(6.345*s,1.4,-1.76),Vector3(.55,.148,8.95),IVORY)
  roof(Vector3(0,3.285,2.391),3.1,2.61,1.74,.646,.0,CLAY)
  gable(Vector3(0,3.259,5.06),1.747,1.171,EBONY,BRASS,TEAK)
  for s in [-1.,1.]:finial(Vector3(.526*s,5.051,2.391),.74)
  board(parent,Vector3(0,2.965,4.966),"കടവ് ക്ഷേത്രം",2.94,.46,Color("772b1e"))
  # The central lamp stands on its own granite base.
  var lamp=Z*5.472
  b.rod(lamp,lamp+U*.193,.404,RUBBLE,.35,10)
  # Only the six-tier lamp is beyond the tiled eaves. Keep its brass
  # in the shared metalwork mesh when the wicks are extinguished.
  var exposed=Node3D.new()
  exposed.name="ExposedWicks"
  parent.add_child(exposed)
  var outer=Workshop.new()
  nilavilakku(lamp+U*.19,1.118,6,outer)
  outer.finish(exposed)
  light(exposed,lamp+U*1.762+Z*.29,1.76,4.6,Color("ffac44"))
  light(parent,Vector3(0.,1.7,.83),1.42,3.36,Color("ffab4f"))

 # Recessed timber arches frame the qibla niche and the open pillared hall.
 # The two arcs meet at a pointed crown above each bay.
 func arcade(origin,w,h,tint,band):
  var previous=origin-X*w
  for i in range(1,17):
   var a=i/8.-1.
   var y=h*sqrt(maxf(0.,1.-(.64*absf(a)+.36)**2))/.933
   var current=origin+X*w*a+U*y
   var l=Vector3(previous.x,origin.y+h+.061,origin.z)
   var r=Vector3(current.x,l.y,origin.z)
   b.face(previous,current,r,l,tint)
   b.face(current,previous,previous-Z*.154,current-Z*.154,tint.darkened(.13))
   d.rod(previous,current,.043,band,.043,5)
   d.rod(previous+U*.088,current+U*.088,.018,band,.018,5)
   previous=current

 func lantern(p,k):
  var bottom=p-U*.687*k
  # Turned brass caps above and below faceted amber glass.
  gold.rod(p,bottom+U*.315*k,.011*k,BRASS,.009*k,5)
  gold.rod(bottom+U*.289*k,bottom+U*.373*k,.156*k,BRASS,.034*k,8)
  glow.rod(bottom+U*.058*k,bottom+U*.29*k,.11*k,Color("ffedbd"),.14*k,8)
  gold.rod(bottom,bottom+U*.061*k,.047*k,BRASS,.14*k)
  for i in 6:
   var e=Z.rotated(U,TAU*i/6.)
   d.rod(bottom+(U*.058+e*.113)*k,bottom+(U*.29+e*.144)*k,.009*k,TEAK,.009*k,4)
  sparkle(bottom+U*.157*k+Z*.127*k,.64*k)

 func niche():
  var p=Vector3(0,.324,-4.826)
  b.box(p+U*1.39,Vector3(2.045,2.782,.187),PINE)
  b.box(p+U*1.36+Z*.1,Vector3(1.74,2.74,.086),JADE)
  b.box(p+U*1.27+Z*.152,Vector3(1.445,2.54,.031),Color("153635"))
  arcade(p+U*1.776+Z*.338,.749,.853,JADE,RIM)
  for s in [-1.,1.]:
   b.rod(p+X*s*.775+Z*.317,p+Vector3(s*.775,1.796,.317),.112,IVORY,.095,10)
   for y in [.075,1.66]:
    gold.rod(p+Vector3(s*.775,y,.317),p+Vector3(s*.775,y+.116,.317),.144,BRASS,.135)
   d.box(p+Vector3(s*.941,1.38,.208),Vector3(.053,2.76,.072),RIM)
  # Small carved mimbar to the right of the mihrab.
  var a=p+X*1.987+Z*.326
  for j in 5:
   var step=.192*(5-j)
   b.box(a+Vector3(0,step*.5,j*.246),Vector3(.976,step,.268),TEAK)
   d.box(a+Vector3(0,step,j*.246+.133),Vector3(1.,.036,.048),HONEY)
  for s in [-1.,1.]:
   var base=a+X*.456*s
   b.box(base+U*1.023,Vector3(.092,2.046,.126),TEAK)
   d.box(base+Vector3(0,.49,1.045),Vector3(.065,.98,.109),TEAK)
   b.rod(base+U*1.746,base+Vector3(0,.99,1.05),.049,HONEY,.05)
   for k in 3:
    var t=.25*(k+1)
    d.rod(base+Vector3(0,.938-.775*t,.99*t),base+Vector3(0,1.746-.756*t,1.05*t),.024,TEAK,.023,6)
   finial(base+U*2.045,.44)
  b.box(a+U*1.45,Vector3(.924,.996,.106),TEAK)
  for n in 5:d.box(a+Vector3((n-2)*.164,1.49,.074),Vector3(.048,.756,.033),HONEY)

 func shutter(p,turn,w,h):
  b.box(p,Vector3(w,h,.114),PINE,turn)
  for s in [-1.,1.]:
   b.box(p+turn.x*s*(w*.5+.056),Vector3(.112,h+.19,.151),TEAK,turn)
   b.box(p+U*s*(h*.5+.046),Vector3(w+.35,.092,.197),TEAK,turn)
   d.box(p+U*s*(h*.5+.045)+turn.z*.11,Vector3(w+.36,.027,.04),HONEY,turn)
  for j in 8:
   d.box(p+U*h*((j-3.5)/8.)+turn.z*.085,Vector3(w,h*.09,.128),JADE.lightened(.046*(j%3)),turn*Basis(X,.305))
  d.box(p+turn.z*.134,Vector3(.058,h,.058),TEAK,turn)

 func moon(p):
  # Hammered crescent cut as a pair of curved brass edges.
  var last=p+U*.327
  var inner=last
  for i in range(1,24):
   var angle=i*PI/23.
   var outer=p+U*.327*cos(angle)-X*.377*sin(angle)
   var next=p+U*.327*cos(angle)-X*.232*sin(angle)
   gold.face(last,outer,next,inner,RIM)
   gold.face(inner-Z*.059,next-Z*.059,outer-Z*.059,last-Z*.059,BRASS)
   gold.face(outer,last,last-Z*.059,outer-Z*.059,BRASS)
   gold.face(inner,next,next-Z*.059,inner-Z*.059,BRASS)
   last=outer
   inner=next
  gold.rod(p-U*.553,p-U*.321,.027,BRASS,.023)

 func palli(parent):
  # Malabar timber masjid. Roof lantern and timber shutters ventilate the
  # open prayer space below. No ornamental images around the prayer niche.
  b.box(Vector3(0,.095,-.4),Vector3(11.84,.41,11.),RUBBLE)
  b.box(Vector3(0,.306,-.4),Vector3(11.872,.036,11.042),IVORY)
  for i in 2:
   var h=.108*(2-i)
   b.box(Vector3(0,h*.5,5.315+.39*i),Vector3(4.97,h,.446),Color("a29382"))
   b.box(Vector3(0,h-.016,5.527+.39*i),Vector3(4.987,.032,.045),IVORY)
  # Continuous woven rows. Worshippers line up together facing local -Z.
  for row in 5:
   var p=Z*(2.592-1.65*row)
   b.box(p+U*.329,Vector3(9.864,.01,1.641),Color("257362") if row%2 else Color("206556"))
   for direction in [-1.,1.]:
    for j in 3:
     var at=p+Z*direction*(.765-.047*j)+U*.336
     d.face(at-X*4.915-Z*.014,at-X*4.915+Z*.014,at+X*4.915+Z*.014,at+X*4.915-Z*.014,IVORY if j==0 else Color("d5ad64"))
   for j in range(-6,7):
    var o=p+Z*.565+X*j*.736+U*.336
    d.face(o-X*.116,o+Z*.069,o+X*.116,o-Z*.069,Color("b89750"))
  b.box(Vector3(0,1.951,-5.139),Vector3(10.854,3.26,.472),IVORY)
  for y in [.518,2.814,3.221]:
   b.box(Vector3(0.,y,-5.113),Vector3(10.995,.132,.48),JADE)
  for side in [-1.,1.]:
   var x=5.26*side
   var turn=Basis(U,side*PI*.5)
   b.box(Vector3(x,1.94,-.423),Vector3(.318,3.236,9.108),IVORY)
   for y in [.518,2.814,3.221]:
    b.box(Vector3(x,y,-.425),Vector3(.397,.132,9.14),JADE)
   for j in 4:
    var at=Vector3(x,1.744,-3.787+j*2.196)
    shutter(at+turn.z*.198,turn,1.113,1.598)
    shutter(at-turn.z*.198,turn*Basis(U,PI),1.113,1.598)
   shutter(Vector3(3.838*side,1.832,-4.861),Basis.IDENTITY,1.187,1.414)
   b.box(Vector3(side*5.357,1.828,4.217),Vector3(.388,3.028,.446),PINE)
   b.box(Vector3(side*5.357,1.832,4.455),Vector3(.207,2.633,.04),JADE)
  niche()
  for x in [-5.19,-1.73,1.73,5.19]:
   pillar(x,4.375,.324,3.512,PINE,CELADON)
  for i in [-1,0,1]:
   arcade(Vector3(3.46*i,2.418,4.417),1.73,1.,JADE,IVORY)
   lantern(Vector3(3.46*i,3.55,3.639),1.14)
  for x in [-2.7,0.,2.7]:lantern(Vector3(x,3.55,-1.347),1.181)
  b.box(Vector3(0,3.53,4.377),Vector3(11.637,.225,.506),TEAK)
  for k in 26:
   d.box(Vector3((k-12.5)*.436,3.572,0),Vector3(.104,.136,11.2),TEAK)
  # Two hipped tile roofs with a timber clerestory.
  roof(Vector3(0,3.866,-.362),6.834,6.175,1.597,4.247,3.462,Color("99432d"))
  b.box(Vector3(0,6.149,-.362),Vector3(8.473,1.416,6.91),IVORY)
  for side in [-1.,1.]:
   for j in 5:
    shutter(Vector3((j-2)*1.567,6.185,-.362+3.46*side),Basis(U,0. if side>0 else PI),1.096,.853)
   for j in 4:
    shutter(Vector3(side*4.246,6.185,-.362+(j-1.5)*1.613),Basis(U,side*.5*PI),1.062,.853)
   b.box(Vector3(0,5.548,-.362+3.46*side),Vector3(8.558,.188,.125),PINE)
   b.box(Vector3(4.22*side,5.548,-.362),Vector3(.13,.188,7.007),PINE)
  roof(Vector3(0,6.996,-.362),4.995,4.206,2.258,1.085,0.,Color("b04a2e"))
  gable(Vector3(0,6.99,3.918),1.38,1.06,PINE,RIM,JADE)
  gold.rod(Vector3(0,9.236,-.362),Vector3(0,9.834,-.362),.051,BRASS,.03)
  moon(Vector3(0,10.164,-.362))
  board(parent,Vector3(0,3.486,5.858),"കടവ് ജുമാ മസ്ജിദ്",3.734,.587,PINE)
  for side in [-1.,1.]:
   gold.rod(Vector3(1.46*side,3.715,5.853),Vector3(1.46*side,3.926,5.761),.021,BRASS)
  light(parent,Vector3(0,2.552,2.617),1.28,7.,Color("ffe3a9"))
  light(parent,Vector3(0,2.166,-2.89),1.07,5.45,Color("ffdb98"))
