extends SceneTree
const Rain=preload("res://monsoon.gd")
var failures=0

func check(result,label):
 if result:print("PASS ",label)
 else:
  failures+=1
  printerr("FAIL ",label)

func _initialize():
 var m=Rain.new()
 check(m.pool(1.,1.)==0. and m.hollows==null,"Dry land skips the depression lookup")
 m.collect(1.,.4)
 check(m.film>m.fill*4. and m.fill<.05,"Stone darkens before hollows fill")
 m.collect(1.,12.)
 check(m.film==1. and m.fill==1. and m.roof_flow>.99,"Stored water is bounded in a sustained storm")
 var wet=[]
 for z in 240:wet.append(m.pool(1.94,z*.125))
 check(wet.min()==0. and wet.max()>.93,"Dry ridges remain between the deep pools")
 m.collect(0.,1.)
 check(m.roof_flow>.41 and m.roof_flow<.61,"Residual water drips after rain stops")
 m.collect(0.,45.)
 check(m.film==0. and m.roof_flow==0. and m.fill>.5,"Film and tile runoff dry before deep hollows")
 var shrinking=true
 var retained=0
 var lost=0
 for z in wet.size():
  var depth=m.pool(1.94,z*.125)
  shrinking=shrinking and depth<=wet[z]
  if depth>.25:retained+=1
  if depth==0. and wet[z]>.1:lost+=1
 check(shrinking and retained>0 and lost>0,"Sun erodes shallow puddle margins first")
 m.collect(0.,160.)
 check(m.fill==0. and m.pool(1.94,7.)==0.,"Ground eventually dries")
 m.restore({"rainwater":.72})
 check(m.fill==.72 and m.film==.72 and m.roof_flow==0.,"Older saves preserve accumulated water")
 m.restore({"rainwater":.4,"road_film":.66,"roof_water":.83})
 check(m.fill==.4 and m.film==.66 and m.roof_flow==.83,"Wet film, roof and pool levels restore separately")
 var twin=Rain.new()
 for hz in [15,30,60]:
  m.reset_surface()
  twin.reset_surface()
  for stage in [[.82,7],[0.,4]]:
   m.collect(stage[0],stage[1])
   for i in hz*stage[1]:twin.collect(stage[0],1./hz)
  check(is_equal_approx(m.fill,twin.fill) and is_equal_approx(m.film,twin.film) and is_equal_approx(m.roof_flow,twin.roof_flow),"Consistent wetting at %d Hz"%hz)
 m.collect(0.,28.,1.)
 twin.collect(0.,28.,0.)
 check(m.fill<twin.fill and m.film<twin.film,"Surface dries more slowly after sunset")
 quit(1 if failures else 0)
