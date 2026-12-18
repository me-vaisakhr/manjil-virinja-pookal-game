extends RefCounted
# Small, resolution-independent shop illustrations in a 128-unit square.
const GOLD="efae3e"
const SUN="ffdc72"
const PAPER="fff0cc"
const LEAF="86ad54"
const INK="1d2823"
const LEATHER="99542f"
const RED="dc5037"
const EDGE="53685b"
var h
var c:Vector2

static func draw(hud,key:String,center:Vector2):
 var art=new()
 art.h=hud
 art.c=center
 art.paint(key)

func oval(x,y,rx,ry,color):
 var pts=PackedVector2Array()
 for i in 36:
  var a=TAU*i/36.
  pts.append(c+Vector2(x+rx*cos(a),y+ry*sin(a)))
 h.draw_colored_polygon(pts,Color(color))

func dot(x,y,r,color):
 h.draw_circle(c+Vector2(x,y),r,Color(color),true,-1,true)

func box(x,y,w,d,color,r=3):
 h.box(Rect2(c+Vector2(x,y),Vector2(w,d)),Color(color),r)

func poly(points,color):
 var pts=PackedVector2Array()
 for i in range(0,points.size(),2):pts.append(c+Vector2(points[i],points[i+1]))
 h.draw_colored_polygon(pts,Color(color))

func line(x,y,u,v,w,color):
 h.draw_line(c+Vector2(x,y),c+Vector2(u,v),Color(color),w,true)

func arc(x,y,r,a,b,w,color):
 h.draw_arc(c+Vector2(x,y),r,a,b,40,Color(color),w,true)

func paint(key):
 oval(0,46,43,6,"0c211c86")
 match key:
  "thread":
   oval(0,32,37,11,LEATHER)
   box(-27,-32,54,64,"af422a")
   for i in 17:
    line(-26,-30+i*3.7,26,-28+i*3.7,2,"f69059" if i%3==0 else "d95a36")
   oval(0,-32,37,12,"be7840")
   oval(0,-36,37,11,"f2c37d")
   oval(0,-36,11,5,"76492b")
   line(22,4,42,25,2,"f39258")
   arc(51,19,11,.3,2.6,2,"f39258")
  "rod":
   line(-45,45,22,-38,5,"c68639")
   line(-45,44,22,-39,2,SUN)
   line(-46,46,-27,23,9,LEATHER)
   for i in 6:line(-46+i*3,42-i*3.6,-40+i*3,47-i*3.6,1.5,GOLD)
   line(20,-38,40,-47,3,SUN)
   line(40,-47,40,15,1.5,PAPER)
   oval(40,-4,5,10,RED)
   line(35,-5,45,-5,3,PAPER)
   arc(32,15,8,0.,3.4,2,PAPER)
   line(24,12,28,15,2,PAPER)
  "paper":
   box(-40,-39,89,83,"bcad88",2)
   box(-44,-43,88,82,PAPER,2)
   box(-36,-35,72,10,"663129",0)
   line(-36,-21,36,-21,2,INK)
   box(-36,-15,33,23,"819480",0)
   poly([-36,8,-23,-7,-16,0,-10,-5,-3,8],EDGE)
   dot(-9,-10,3,SUN)
   for i in 8:
    line(3,-14+i*6,36-(7 if i%4==3 else 0),-14+i*6,2,EDGE)
    if i>=5:line(-36,-14+i*6,-5,-14+i*6,2,EDGE)
  "rice","dal","spice":
   var dye={"rice":PAPER,"dal":"ffcb59","spice":"db522b"}[key]
   poly([-48,-3,48,-3,38,28,21,41,-21,41,-38,28],"ac5633")
   oval(0,-4,49,14,"ed9a5c")
   oval(0,-6,44,11,"64341d")
   oval(0,-13,38,17,dye)
   oval(0,-6,42,10,dye)
   for i in 35:
    var x=34*sin(i*7.2)
    var y=-14.+(12.-abs(x)*.23)*cos(i*3.6)
    line(x,y,x+(5 if key=="rice" else 2),y+1.5,2.3,Color(dye).darkened(.19) if i%2 else Color(dye).lightened(.44))
   line(-42,13,42,13,3,SUN)
   line(-34,28,34,28,2,GOLD)
   for j in range(-3,4):dot(j*10,21,2,PAPER)
   if key=="spice":
    line(-40,-30,19,-26,6,"723a25")
    line(-35,-35,20,-31,4,"af572b")
    poly([4,-25,19,-44,42,-44,26,-29],LEAF)
  "banana":
   for i in 2:
    var x=-5+13*i
    var y=-15+8*i
    arc(x,y,42,.11,2.85,17,"c07d28")
    arc(x,y-2,41,.11,2.85,14,SUN if i==1 else GOLD)
    arc(x,y-2,38,.34,2.57,2,PAPER)
    line(x+41,y+6,x+39,y-14,8,"c5b541")
    line(x+39,y-14,x+38,y-19,7,LEATHER)
    dot(x-40,y+12,4,"6a4521")
  "fruit":
   oval(-3,6,33,39,"da7830")
   oval(-7,3,32,37,GOLD)
   oval(-14,-6,19,24,"ffc858")
   oval(-21,-12,5,9,PAPER)
   line(-1,-30,11,-47,5,LEATHER)
   poly([6,-39,21,-45,36,-42,51,-29,26,-27],LEAF)
   line(6,-39,44,-32,2,"bdce6f")
   for i in 7:dot(16+6*sin(4*i),8+i*3,1.3,"b27227")
  "okra":
   for i in range(-1,2):
    var x=i*24
    poly([x-9,-35,x+9,-35,x+8,-13,x+9+i*7,43,x-6,0],"79a244")
    line(x-4,-30,x+7+i*7,34,3,"beda63")
    box(x-10,-36,21,9,"548143",2)
    line(x,-36,x,-45,7,"95bc53")
  "fish":
   poly([-22,-9,-5,-32,23,-24,30,-11],"bf9758")
   poly([25,-1,54,-27,50,-3,55,23],"9cb4a1")
   oval(-7,0,42,26,"759d92")
   oval(-8,5,40,20,"b0ceba")
   for j in range(-2,3):line(5+j*9,-21+2*abs(j),j*9,14-2*abs(j),5,"425f59")
   for i in 12:dot(-13+(i%6)*7,-7+floori(i/6)*13,1.5,PAPER)
   arc(-44,0,22,-1.1,1.1,2,"405d56")
   dot(-34,-5,6,SUN)
   dot(-34,-5,3,INK)
   line(-48,6,-40,6,2,EDGE)
   poly([0,17,12,31,21,25,16,15],"bd8442")
  "chicken":
   for i in [-11,10]:
    line(i,21,i,42,4,GOLD)
    line(i-10,43,i+5,43,4,GOLD)
   poly([13,-6,42,-31,54,-24,50,-2,36,19,21,23],INK)
   oval(1,6,36,28,"c77836")
   oval(9,8,22,14,LEATHER)
   arc(7,4,13,.3,2.4,3,GOLD)
   for i in 3:dot(-34+i*8,-35,6,RED)
   oval(-25,-10,15,23,"eb983d")
   dot(-26,-21,15,"f5b553")
   poly([-39,-24,-55,-17,-38,-14],SUN)
   dot(-31,-24,4,INK)
   oval(-36,-9,5,8,RED)
  "lungi","sari":
   var silk=key=="sari"
   box(-44,-33,88,76,"73552f",6)
   box(-44,-39,88,76,PAPER if silk else "46588f",6)
   if not silk:
    for i in range(-2,3):
     line(i*16,-39,i*16,37,6,"354775")
     line(-44,i*15,44,i*15,6,"374876")
     line(i*16,-39,i*16,37,1,"b5d1c7")
     line(-44,i*15,44,i*15,1,"b5d1c7")
   for k in [18,30]:line(-44,k,44,k,3,GOLD if silk else PAPER)
   if silk:
    line(-44,24,44,24,6,"e6b246")
    line(13,-39,13,37,9,GOLD)
    line(23,-39,23,37,2,GOLD)
    for i in range(-4,5):line(i*9,37,i*9+2,45,3,SUN)
  "kurta":
   poly([-14,-40,-35,-32,-53,9,-39,15,-28,-6,-30,44,30,44,28,-6,39,15,53,9,35,-32,14,-40],"bd5733")
   poly([-14,-40,14,-40,0,-24],"7c3422")
   line(-14,-40,0,-24,3,GOLD)
   line(14,-40,0,-24,3,GOLD)
   for i in 3:dot(0,-18+i*8,2,SUN)
   line(-29,36,29,36,3,GOLD)
   line(10,-11,23,-11,2,SUN)
  "sandal","chappal","shoes":
   for x in [-23,23]:
    var straps=key=="sandal"
    var leather=key=="shoes"
    box(x-18,-41,36,86,INK if leather else ("d79b59" if straps else PAPER),16)
    box(x-15,-38,30,79,"4d3527" if leather else ("b27041" if straps else "ddd4b6"),14)
    if leather:
     box(x-12,11,24,26,INK,11)
     line(x-14,-20,x+14,-20,2,LEATHER)
     for j in 4:line(x-8,-14+j*6,x+8,-14+j*6,2.5,PAPER)
    elif straps:
     box(x-18,-23,36,14,"744027")
     box(x-18,-1,36,12,"744027")
     box(x-4,-19,8,27,LEATHER)
     box(x+6,0,9,8,GOLD,1)
    else:
     line(x-16,4,x,-21,6,"2d6382")
     line(x,-21,x+16,4,6,"2d6382")
     dot(x,-21,4,"5385ab")
  "watch":
   box(-15,-53,30,106,LEATHER,5)
   for i in [-11,11]:line(i,-50,i,50,1,GOLD)
   dot(0,0,33,GOLD)
   dot(0,0,29,PAPER)
   for i in 12:
    var d=Vector2.RIGHT.rotated(i*TAU/12.)
    h.draw_line(c+d*22.,c+d*26.,Color(INK),2,true)
   for mins in [720.,60.]:
    var hand=Vector2.UP.rotated(h.g.mins*TAU/mins)*(16. if mins==720. else 21.)
    line(0,0,hand.x,hand.y,3,INK)
   dot(0,0,3,RED)
  "bracelet","band":
   if key=="bracelet":
    for x in [-13,0,13]:
     arc(x,0,36,0.,TAU,8,"a67229")
     arc(x,0,36,0.,TAU,5,SUN)
     arc(x,0,36,3.4,5.,3,PAPER)
   else:
    for i in 3:arc(0,0,33+i*4,0.,TAU,3,RED)
    dot(0,37,7,GOLD)
    line(-2,37,-26,49,4,RED)
    line(3,37,27,51,4,RED)
  "crop","part","shave":
   box(-14,11,28,27,"aa623b",6)
   oval(0,42,34,9,"648c86")
   oval(0,0,29,35,"bf7646")
   for x in [-10,10]:dot(x,-1,2.5,INK)
   arc(0,9,9,.8,2.35,2,INK)
   if key=="crop":
    box(-29,-37,58,22,INK,10)
   else:
    oval(-12,-27,23,15,INK)
    oval(19,-25,14,12,INK)
    line(9,-37,6,-24,2,"c68553")
   if key!="shave":oval(0,10,12,4,INK)
   else:
    line(32,3,44,34,6,"b5d5d2")
    line(19,9,44,-1,9,PAPER)
  "snack":
   oval(0,15,48,21,PAPER)
   oval(0,13,40,15,"dab06a")
   for x in [-17,14]:
    dot(x,3,21,"be702b")
    dot(x,0,20,"edac44")
    dot(x,0,7,"8b4c24")
    for i in 6:dot(x+13*cos(i),13*sin(i),1.6,"8b4c24")
