extends RefCounted

# Five real stones and the village's normal harvest. Rounds award points
# only. The same mango cannot be collected from a score and from the floor.
const LIMIT=5
const GOLD=50
var active=false
var best=0
var score=0
var streak=0
var hits=0
var spent=0
var bonus=null
var home=Vector3.ZERO
var end_time=0.
var record=false
var feedback=""
var pulse=0.
var markers=[]
var last=null

func start(g,tree):
 if not tree:return false
 var ripe=tree.crop.filter(func(f):return f.state=="ripe")
 if ripe.is_empty():
  g.message("No ripe mangoes here. Try the next tree.",2.4)
  return false
 home=tree.center
 active=true
 end_time=0.
 record=false
 spent=0
 hits=0
 streak=0
 score=0
 markers.clear()
 last=null
 feedback="Gold ring   +50     ·     Chain hits for bonus points"
 pulse=3.2
 return true

func choose(list):
 # Pick from the accessible half of the tree when possible. The actual
 # collision, including a nearer fruit in the way, always settles the score.
 var pool=[]
 for c in list:
  if c.f is Dictionary and c.f.state=="ripe" and not is_same(c.f,last):pool.append(c.f)
 if pool.is_empty():
  for c in list:
   if c.f is Dictionary and c.f.state=="ripe":pool.append(c.f)
 if pool.is_empty():return false
 bonus=pool[spent%mini(3,pool.size())]
 return true

func finish():
 active=false
 bonus=null
 last=null
 record=score>best
 best=maxi(score,best)
 end_time=6.

func cancel():
 active=false
 last=null
 bonus=null
 end_time=0.
 pulse=0.

func settle(g,target,fruit,launch,reason):
 if not active:return
 spent+=1
 last=bonus
 var gold=is_same(fruit,bonus) and fruit!=null
 var points=0
 if fruit:
  hits+=1
  var aimed=is_same(fruit,target)
  streak=streak+1 if aimed else 0
  var far=launch.distance_to(fruit.at)>=4.3
  points=(100 if aimed else 40)+(GOLD if gold else 0)+(30 if far else 0)+25*maxi(0,streak-1)
  feedback="+"+str(points)+("   Golden mango!" if gold else ("   Direct hit!" if aimed else "   Deflection"))
  if far:feedback+="   ·   Long shot"
  score+=points
  g.sound(472.+73.*streak+(160. if gold else 0.),.18,1.48,.16)
 else:
  streak=0
  feedback=reason
 markers.append(points)
 pulse=2.35
 bonus=null
 if spent>=LIMIT:finish()

func draw(h):
 var mid=h.size.x*.5
 var y=h.size.y
 if not active:
  if end_time>0. and not h.g.groves.holding:
   h.box(Rect2(mid-210,29,420,112),h.ink,17)
   h.line_text(mid,55,"NEW BEST" if record else "MANGO TOSS     /     ROUND OVER",15,h.gold,null,true)
   h.line_text(mid,119,feedback,15,h.mint,null,true)
   h.line_text(mid,89,"%d points     ·     %d/%d hit     ·     Best %d"%[score,hits,spent,best],20,h.white,null,true)
  return
 h.box(Rect2(mid-253.,25.,506.,90.),h.panel,18)
 h.line_text(mid-230,52,"MANGO TOSS",15,h.gold)
 h.line_text(mid-230,91,"%d pts"%score,28,h.white,h.title)
 h.line_text(mid,52,"%d in a row"%streak if streak>1 else "Five stones",16,h.mint,null,true)
 for i in LIMIT:
  var point=Vector2(mid+(i-2)*29.,83.)
  h.draw_circle(point,8.,Color("edd59f40"))
  if i<spent:
   if markers[i]>0:h.diamond(point,9.,h.gold)
   else:
    for s in [-1,1]:h.draw_line(point+Vector2(-4,-4*s),point+Vector2(4,4*s),Color("fba48d"),2.,true)
  elif i==spent:h.draw_arc(point,8.,0.,TAU,24,h.white,2.,true)
  else:h.draw_circle(point,4.,h.mint)
 h.line_text(mid+141.,52,"BEST   "+str(best),15,h.gold)
 h.line_text(mid+141.,89,"Esc   Leave",16,h.mint)
 if bonus and bonus.state=="ripe" and not h.g.cam.is_position_behind(bonus.at):
  var tip=h.g.cam.unproject_position(bonus.at)
  if Rect2(Vector2.ZERO,h.size).grow(-25.).has_point(tip):
   var r=23.+2.*sin(h.g.game_time*4.)
   h.draw_arc(tip,r,0.,TAU,44,h.shadow,5.,true)
   h.draw_arc(tip,r,0.,TAU,44,h.gold,2.7,true)
   h.box(Rect2(tip.x-23,tip.y-52,46,22),h.ink,7)
   h.line_text(tip.x,tip.y-36,"+50",15,h.gold,null,true)
 if pulse>0.:
  h.box(Rect2(mid-230,y-168,460,36),h.panel,11)
  h.line_text(mid,y-144,feedback,16,h.gold,null,true)
