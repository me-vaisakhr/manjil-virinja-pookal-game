extends RefCounted
# Detailed stand-alone pieces for inspection. Never reparent gameplay meshes.
const Craft=preload("res://craft.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const THREAD=Color("d7ae73")
const DARK=Color("211916")
const LEATHER=Color("754126")
const POLISH=Color("46291c")
const GOLD=Color("edac45")
const RED=Color("ac3322")

const WATCHES=["watch","watch_navy","watch_rose"]
# Strap, metal, porcelain, hands and the polished bezel.
static func finish(wrist):
 match wrist:
  4:return [Color("193453"),Color("aabcce"),Color("162e4e"),Color("e8f6fc"),Color("e8f3fe")]
  5:return [Color("bc6b32"),Color("cb765f"),Color("ffdfbb"),Color("643024"),Color("ffd0a9")]
  _:return [Color("824327"),Color("c59550"),Color("fff2cf"),Color("35261e"),Color("ffe5a3")]

func build(key:String,minutes:float)->Node3D:
 if key not in ["shoes","chappal","sandal","band","bracelet"] and key not in WATCHES:return null
 var root=Node3D.new()
 root.name="Keepsake_"+key
 match key:
  "watch","watch_navy","watch_rose":_watch(root,minutes,[1,4,5][WATCHES.find(key)])
  "bracelet","band":_bangles(root,key=="band")
  _:_shoe(root,key)
 return root

# A longitudinal last. Each station describes half-width, toe spring and
# crown height. Interpolate the sections to put eyelets and seams on the hide.
const LAST=[
 [-1.,.008,0.,.27],[-.989,.095,0.,.36],[-.947,.18,0.,.425],
 [-.868,.233,0.,.462],[-.76,.248,0.,.47],[-.62,.257,0.,.455],
 [-.47,.25,0.,.449],[-.32,.246,0.,.475],[-.24,.25,0.,.51],
 [-.16,.255,0.,.49],[-.055,.271,0.,.426],[.06,.313,0.,.375],
 [.19,.344,0.,.323],[.34,.364,0.,.292],[.49,.356,.006,.278],
 [.61,.34,.016,.272],[.735,.303,.033,.25],[.85,.246,.055,.21],
 [.922,.18,.07,.173],[.976,.09,.085,.115],[.993,.052,.092,.075],[1.,.005,.095,.036]]
func _section(x:float):
 for i in range(1,LAST.size()):
  var l=LAST[i-1]
  var r=LAST[i]
  if x<=r[0]:
   return Vector3(l[1],l[2],l[3]).lerp(Vector3(r[1],r[2],r[3]),inverse_lerp(l[0],r[0],x))
 return Vector3(.005,.095,.036)

func _top(x:float,a:float):
 var dims=_section(x)
 return Vector3(x*.977,.128+dims.y+dims.z*cos(a),sin(a)*dims.x*.906)

func _shoe(n,key):
 var b=Craft.new()
 b.anatomical=true
 b.material.roughness=.56
 var shoe=key=="shoes"
 var thong=key=="chappal"
 var footbed=Color("533123") if thong else Color("ab734b")
 var bands=[[0.,.93,DARK],[.014,.99,DARK],[.072,1.,Color("30231f")],[.081,1.,Color("b18051")],[.107,1.,LEATHER],[.126,.96,footbed],[.136,.91,footbed]]
 if thong:
  bands[3][2]=Color("e3c687")
  bands[4][2]=Color("453027")
 var last=[]
 for xw in LAST:
  var row=[]
  var x=xw[0]
  for band in bands:
   row.append(Vector3(x,xw[2]+band[0],xw[1]*band[1]))
  if not last.is_empty():
   for side in [-1.,1.]:
    var flip=Vector3(1,1,side)
    for j in range(1,row.size()):
     var a=last[j-1]*flip
     var c=row[j-1]*flip
     var d=row[j]*flip
     var e=last[j]*flip
     if side>0:b.face(a,c,d,e,bands[j][2])
     else:b.face(e,d,c,a,bands[j][2])
   var mirror=Vector3(1,1,-1)
   b.face(last[-1],row[-1],row[-1]*mirror,last[-1]*mirror,footbed)
   b.face(last[0]*mirror,row[0]*mirror,row[0],last[0],DARK)
  last=row
 for x in [-1.,1.]:b.box(Vector3(x,.066+_section(x).y,0),Vector3(.006,.131,.01),DARK)
 # Tread blocks taper toward the toe. A recessed waist separates the heel.
 for j in range(31):
  var x=-.921+j*.06
  var q=_section(x)
  if shoe and x>-.46 and x<-.16:continue
  var height=.047 if shoe and x<-.46 else .018
  b.box(Vector3(x,q.y-height*.5+.003,0),Vector3(.043,height+.012,q.x*1.62),DARK)
 if not thong:
  for side in [-1.,1.]:
   for j in 37:
    var x=-.925+j*.05
    var q=_section(x)
    var r=_section(x+.026)
    b.rod(Vector3(x,.127+q.y,side*q.x*.948),Vector3(x+.026,.127+r.y,side*r.x*.948),.0047,THREAD,-1,6)
 if shoe:_oxford(b)
 elif thong:_flip_flop(b)
 else:_sandal(b)
 b.flush(n).name="Footwear"

func _oxford(b):
 # The collar is open. Bridge the rim down to a lined, shadowed foot cavity.
 var step=PI/32.
 for i in range(1,LAST.size()):
  var x=LAST[i-1][0]
  var end=LAST[i][0]
  var opened=x>=-.868 and end<=-.24
  for j in range(-16,16):
   if opened and j>=-9 and j<9:continue
   var a=j*step
   var p=_top(x,a)
   var q=_top(end,a)
   var r=_top(end,a+step)
   var s=_top(x,a+step)
   b.face(p,s,r,q,POLISH if x<.49 else Color("503023"))
  if opened:
   for side in [-1.,1.]:
    var a=side*9.*step
    var edge=_top(x,a)
    var tip=_top(end,a)
    b.rod(edge,tip,.018,Color("35221b"),-1,12)
    b.face(edge,tip,tip-Y*.26,edge-Y*.26,Color("271915"))
 for cutoff in [-.868,-.24]:
  for j in range(-9,9):
   var a=_top(cutoff,j*step)
   var d=_top(cutoff,(j+1)*step)
   b.rod(a,d,.017,Color("37251a"),-1,12)
   b.face(a,d,d-Y*.28,a-Y*.28,DARK)
 b.egg(Vector3(-.54,.174,0),Vector3(.32,.037,.185),Color("37221a"),24,9)
 for x in [-1.,1.]:
  b.egg(Vector3(x*.977,.13+_section(x).y+_section(x).z*.5,0),Vector3(.006,_section(x).z*.52,.01),POLISH,10,6)
 # Twin rows of brogue stitching across the toe cap.
 for x in [.464,.489]:
  for j in range(-16,16):
   var a=j*step
   b.rod(_top(x,a),_top(x,a+.063),.005,Color("c99766"),-1,6)
 var last_pair=[]
 for i in 5:
  var x=-.172+.109*i
  var pair=[]
  for side in [-1.,1.]:
   var loc=_top(x,side*.412)+Y*.011
   var dir=Vector3(.39,.8,side*.59).normalized()
   b.rod(loc-dir*.019,loc+dir*.006,.032,Color("aa7440"),-1,16)
   b.rod(loc+dir*.006,loc+dir*.009,.02,DARK,-1,12)
   pair.append(loc+dir*.011)
  for j in 2:
   if last_pair.is_empty():continue
   var a=last_pair[j]
   var d=pair[1-j]
   var mid=_top(x-.0545,0.)+Y*(.018+.024*j)
   b.rod(a,mid,.011,THREAD,-1,9)
   b.rod(mid,d,.011,THREAD,-1,9)
   b.egg(mid,Vector3.ONE*.011,THREAD)
  last_pair=pair
 b.rod(last_pair[0],_top(.264,0.)+Y*.015,.011,THREAD)
 b.rod(last_pair[1],_top(.264,0.)+Y*.015,.011,THREAD)
 for side in [-1.,1.]:
  var knot=_top(-.166,0.)+Y*.044
  b.egg(knot,Vector3(.041,.024,.03),THREAD)
  var loop=knot
  for i in range(1,21):
   var a=TAU*i/20.
   var p=knot+Vector3(.064*sin(a),-.03*sin(a)-.028*(1.-cos(a)),side*.12*(1.-cos(a)))
   b.rod(loop,p,.01,THREAD,-1,7)
   loop=p
  b.rod(knot,knot+Vector3(.196,-.066,side*.121),.009,THREAD)

func _sandal(b):
 for i in 3:
  var x=-.164+.328*i
  var height=.445-.064*i
  var last=[]
  for j in 25:
   var a=PI*j/24.
   var row=[]
   var normal=Vector3(0,sin(a),cos(a))
   for side in [-1.,1.]:
    var u=x+side*.091
    var p=Vector3(u,.119+height*sin(a),.93*_section(u).x*cos(a))
    row.append(p)
    if j>0:
     b.rod(last[row.size()-1],p,.014,Color("462716"),-1,8)
     var pt=p-X*side*.016+normal*.014
     if j%2==0:b.rod(pt,pt.lerp(last[row.size()-1]-X*side*.016+normal*.014,.69),.005,THREAD)
   if j>0:
    b.face(last[1],row[1],row[0],last[0],LEATHER)
   last=row
  for side in [-1.,1.]:
   var p=Vector3(x,.181,_section(x).x*side*.938)
   b.rod(p,p+Z*side*.023,.023,GOLD,-1,12)
 var p=Vector3(-.164,.339,.231)
 var dy=Vector3(0,.093,-.036)
 for side in [-1.,1.]:
  b.rod(p+X*.101*side-dy,p+X*.101*side+dy,.012,GOLD)
  b.rod(p+dy*side-X*.101,p+dy*side+X*.101,.012,GOLD)
 b.rod(p-X*.101,p+X*.029,.012,GOLD)

func _flip_flop(b):
 var toe=Vector3(.533,.375,-.049)
 b.rod(Vector3(.59,.131,-.054),toe,.034,POLISH,-1,12)
 for side in [-1.,1.]:
  var prev=toe
  for j in range(1,21):
   var t=j/20.
   var p=toe.bezier_interpolate(Vector3(.279,.445,.144*side),Vector3(-.07,.402,.21*side),Vector3(-.17,.136,.211*side),t)
   b.rod(prev,p,.038,LEATHER,-1,12)
   b.rod(prev+Y*.034,p+Y*.034,.008,THREAD)
   prev=p
  b.egg(prev,Vector3(.071,.016,.063),POLISH)
 b.egg(toe,Vector3.ONE*.047,LEATHER)

func _bangles(n,braid):
 var b=Craft.new()
 b.anatomical=true
 b.material.metallic=.08 if braid else .61
 b.material.roughness=.66 if braid else .29
 if braid:
  # Twist three cords together. The two free ends hang from a bound knot.
  for j in 3:
   var prev
   for i in 289:
    var a=TAU*i/288.
    var thread=a*24.+TAU*j/3.
    var pt=(X*cos(a)+Y*sin(a))*(.73+.038*cos(thread))+Z*.038*sin(thread)
    if i>0:b.rod(prev,pt,.035,[RED,Color("e05738"),Color("882e1c")][j],-1,7)
    prev=pt
  for i in range(-3,4):
   b.rod(Vector3(.033*i-.015,-.726,0),Vector3(.033*i+.015,-.726,0),.09,GOLD,-1,18)
  for s in [-1.,1.]:
   var a=Vector3(s*.033,-.795,0)
   var d=Vector3(s*.179,-1.025,s*.031)
   b.rod(a,d,.032,RED,-1,10)
   b.egg(d,Vector3.ONE*.054,GOLD,12,8)
   for i in 5:b.rod(d,d+Vector3(s*.061+i*.015,-.129,.028*(i-2)),.014,RED,.008,7)
 else:
  for i in 5:
   var center=Z*(i-2)*.13
   var r=.788+.009*i
   var col=GOLD if i%2==0 else Color("ffd590")
   b.ring(center,X,Y,r,.053,col,80)
   for side in [-1.,1.]:
    b.ring(center+Z*(.043*side),X,Y,r+.024,.011,Color("ffda87"),80)
   for j in 40:
    var a=TAU*j/40.+.047*i
    var dir=X*cos(a)+Y*sin(a)
    b.egg(center+dir*(r+.053),Vector3.ONE*.016,col.lightened(.22),7,4)
    if i==4 and j%2==0:
     b.egg(center+dir*r+Z*.05,Vector3.ONE*.026,Color("b94928") if j%4==0 else Color("246d5b"),10,6)
 b.flush(n).name="Thread" if braid else "Bangles"

func _watch(n:Node3D,minutes:float,wrist=1):
 var b=Craft.new()
 b.anatomical=true
 var palette=finish(wrist)
 var ink=palette[3]
 var metal=palette[1]
 var gilt=palette[4]
 var hide=palette[0]
 var edge=hide.darkened(.39)
 var stitches=hide.lightened(.54)
 # Rolled leather edges, contrasting lining and individual saddle stitches.
 for side in [-1.,1.]:
  var length=.55 if side>0. else .635
  var p=Y*side*.389-Z*.022
  var q=p+Y*length*side
  var m=p.lerp(q,.5)
  b.box(m,Vector3(.364,length,.062),hide)
  b.box(m-Z*.034,Vector3(.359,length,.012),Color("b97c4f"))
  for k in [-1.,1.]:
   var d=X*k*.178
   b.rod(p+d,q+d,.03,edge,-1,12)
   for j in 12:
    var s=p.lerp(q,(j+.13)/12.)+X*k*.148+Z*.031
    b.rod(s,s+Y*(length*side*.055),.004,stitches,-1,6)
  if side<0.:
   for j in 4:
    var at=p.lerp(q,.33+j*.17)
    b.rod(at+Z*.031,at+Z*.033,.021,Color("bc8552"),-1,18)
    b.rod(at-Z*.041,at+Z*.034,.014,ink,-1,16)
  else:
   b.box(q-Y*.14,Vector3(.429,.078,.091),edge)
   b.box(q-Y*.14+Z*.044,Vector3(.404,.057,.01),hide)
 b.flush(n).name="Leather"
 b.material=b.material.duplicate()
 b.material.roughness=.32
 b.material.metallic=.46
 # Two pairs of lugs and the buckle.
 for k in [-1.,1.]:
  b.rod(Vector3(k*.22,.925,-.017),Vector3(k*.22,1.047,-.017),.02,metal,-1,16)
 b.rod(Vector3(-.22,1.047,-.017),Vector3(.22,1.047,-.017),.02,gilt,-1,18)
 b.rod(Vector3(0,.929,.014),Vector3(0,1.055,.006),.019,metal,-1,16)
 b.flush(n).name="Buckle"
 for k in [-1.,1.]:
  for side in [-1.,1.]:
   var p=Vector3(.22*k,.448*side,-.012)
   b.rod(Vector3(.24*k,.303*side,.01),p,.055,metal,.028,20)
   b.rod(p,p+X*k*.032,.014,ink,-1,16)
 # Recessed caseback, stepped brass bezel and fluted crown.
 b.rod(-Z*.119,-Z*.092,.348,Color("b1a389"),.394,72)
 b.rod(-Z*.092,-Z*.066,.414,metal,.438,80)
 b.rod(-Z*.066,Z*.07,.438,metal,.438,80)
 b.rod(Z*.07,Z*.099,.438,metal,.412,80)
 b.rod(Z*.099,Z*.112,.412,gilt,.393,80)
 b.rod(Z*.112,Z*.116,.393,metal.darkened(.34),.38,80)
 b.rod(X*.426,X*.489,.049,metal,-1,32)
 for j in 24:
  var rim=Y.rotated(X,j*TAU/24.)*.048
  b.rod(X*.443+rim,X*.485+rim,.006,gilt,-1,6)
 b.flush(n)
 b.material=b.material.duplicate()
 b.material.metallic=.04
 b.material.roughness=.71
 b.rod(Z*.115,Z*.118,.376,palette[2],-1,80)
 for j in 60:
  var heavy=j%5==0
  var frame=Basis(Z,-TAU*j/60.)
  var at=Z*.12+frame.y*(.325 if heavy else .346)
  b.box(at,Vector3(.018 if heavy else .005,.057 if heavy else .021,.003),Color("a53a26") if j==0 else ink,frame)
 b.flush(n)
 var font=SystemFont.new()
 font.font_names=PackedStringArray(["Georgia","Palatino","Noto Serif"])
 font.font_weight=600
 var numeral_mat=StandardMaterial3D.new()
 numeral_mat.albedo_color=ink
 for number in [3,6,9,12]:
  var type=TextMesh.new()
  type.font=font
  type.font_size=64
  type.pixel_size=.00142
  type.depth=.002
  type.text=str(number)
  var digit=MeshInstance3D.new()
  digit.mesh=type
  digit.material_override=numeral_mat
  digit.position=Z*.122+Y.rotated(Z,-TAU*number/12.)*.225
  n.add_child(digit)
 b.rod(-Y*.047,Y*.201,.014,ink,.009,10)
 b.rod(Y*.201,Y*.219,.009,ink,.001,10)
 var hour=b.flush(n,Z*.142)
 hour.name="Hour"
 b.rod(-Y*.047,Y*.299,.009,ink,.004,10)
 var minute_hand=b.flush(n,Z*.168)
 minute_hand.name="Minute"
 b.rod(Z*.125,Z*.186,.025,metal,.023,24)
 b.egg(Z*.187,Vector3(.014,.014,.005),gilt,12,6)
 b.flush(n)
 preload("res://village_clock.gd").set_pair(hour,minute_hand,Z,minutes)
