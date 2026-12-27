extends SceneTree
const Grime=preload("res://road_grime.gd")
var failures=0
func check(ok,label):
 if ok:print("PASS ",label)
 else:
  push_error(label)
  failures+=1
func _initialize():
 var clear=Vector4.ZERO
 var asphalt=Grime.integrate(clear,4.,.025,0.,0.,.12)
 var dust=Grime.integrate(clear,4.,1.,0.,0.,.12)
 var clay=Grime.integrate(clear,4.,1.,.9,0.,.12)
 check(dust.x>asphalt.x*20.,"Loose soil deposits substantially more dust than asphalt")
 check(clay.y>dust.y and clay.x<dust.x,"Wet soil deposits mud rather than powder")
 check(Grime.integrate(clear,0.,1.,1.,0.,3.).y==0.,"Parked wheels cannot accumulate road mud")
 var dirty=Vector4(.8,.8,.2,.1)
 var rinse=Grime.integrate(dirty,4.,0.,1.,.8,.12)
 check(rinse.x<dirty.x and rinse.y<dirty.y,"Wet asphalt washes accumulated dirt")
 check(Grime.integrate(dirty,0.,0.,0.,1.,.5).x<dirty.x,"Rain gradually washes parked bodywork")
 var full=dirty
 for i in 200:full=Grime.integrate(full,8.,1.,1.,0.,.2)
 check(full.x<=1. and full.y<=1. and full.z<=1.,"Long drives clamp texture mask to safe values")
 check(Grime.skid_strength(2.,9.,8.)==0.,"Slow parking does not lay tyre marks")
 check(Grime.skid_strength(10.,1.,.1)==0.,"Ordinary cruise leaves no rubber skid")
 check(Grime.skid_strength(10.,10.,0.)>.9,"Hard deceleration leaves rubber")
 check(Grime.skid_strength(10.,0.,4.)>.9,"Lateral slide leaves rubber")
 var g=Grime.new()
 g.restore({"taxi":[.4,.8,.2,.1],"bad":[-1,1,2,0],"broken":["x",0,0,0]})
 check(absf(g.saved.taxi.y-.8)<.001 and g.saved.bad==Vector4(0,1,1,0) and not g.saved.has("broken"),"Persistence clamps malformed values")
 var saved=g.snapshot()
 g.restore(saved)
 check(absf(g.saved.taxi.x-.4)<.001,"Dirt survives save and reload")
 g.restore({})
 check(g.saved.is_empty(),"Old save without grime remains valid")
 quit(failures)
