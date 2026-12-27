extends SceneTree
const Air=preload("res://air_volume.gd")
const Rain=preload("res://monsoon.gd")
const Fx=preload("res://road_effects.gd")
var failures=0
func check(ok,label):
 if ok:print("PASS ",label)
 else:failures+=1;push_error(label)
func _initialize():run.call_deferred()
func legacy_field(a,where,sun):
 var image=Image.create_empty(Air.SIZE,Air.SIZE,false,Image.FORMAT_RG8)
 var low=where-Vector2.ONE*Air.WIDTH*.5
 var slope=Vector2(sun.x,sun.z)/maxf(sun.y,.12)
 for c in a.crowns:
  var radius=absf(c.w)
  var at=(Vector2(c.x,c.z)-slope*c.y-low)/Air.PIXEL
  var r=radius/Air.PIXEL
  var stretch=1.+.12*minf(3.,slope.length())
  var ext=r*stretch*1.65
  if at.x+ext<0. or at.x-ext>=Air.SIZE or at.y+ext<0. or at.y-ext>=Air.SIZE:continue
  var seed=sin(c.x*1.81+c.z*.73)*7.
  for y in range(maxi(0,floori(at.y-ext)),mini(Air.SIZE,ceili(at.y+ext)+1)):
   for x in range(maxi(0,floori(at.x-ext)),mini(Air.SIZE,ceili(at.x+ext)+1)):
    var d=(Vector2(x+.5,y+.5)-at)/r
    if slope.length_squared()>.01:
     var horizontal=slope.normalized()
     d-=horizontal*d.dot(horizontal)*(1.-1./stretch)
    var length=d.length()
    if length>=1.65:continue
    var leaf=.5+.5*cos(atan2(d.y,d.x)*9.+seed+length*4.)
    var shade=(1.-smoothstep(.39,1.,length))*(.42+.58*leaf if c.w>0. else .79+.21*leaf)
    var cover=1.-smoothstep(.75,1.65,length)
    var old=image.get_pixel(x,y)
    image.set_pixel(x,y,Color(1.-(1.-old.r)*(1.-shade),maxf(old.g,cover),0))
 return image.get_data()
func old_sample(img,x,z):
 var q=Vector2(x,z)*512.-Vector2.ONE*.5
 var u=floori(q.x)
 var v=floori(q.y)
 var a=u&511
 var b=v&511
 var c=(u+1)&511
 var d=(v+1)&511
 var lo=lerpf(img.get_pixel(a,b).r,img.get_pixel(c,b).r,q.x-u)
 var hi=lerpf(img.get_pixel(a,d).r,img.get_pixel(c,d).r,q.x-u)
 return lerpf(lo,hi,q.y-v)
func run():
 var rain=Rain.new()
 var img=rain.hollows_image()
 check(img.get_width()==512 and img.get_height()==512,"Original wet-road texture stays unchanged")
 var max_error=0.
 var skipped=0
 for fill in [.08,.42,.83,1.]:
  rain.fill=fill
  for i in 4000:
   var x=sin(i*.38)*70.
   var z=cos(i*.11)*120.
   var first=.68*old_sample(img,x/67.,z/67.)
   var expected=fill*smoothstep(.768-.30*fill,.93-.30*fill,first+.32*old_sample(img,(x*.8+z*.6)/143.+.37,(z*.8-x*.6)/143.+.19))
   if first+.32<=.768-.30*fill or first>=.93-.30*fill:skipped+=1
   max_error=maxf(max_error,absf(expected-rain.pool(x,z)))
 print("Puddle peak difference ",max_error,", safely skipped ",skipped,"/16000 second samples")
 check(max_error<.0000001 and skipped>0,"Exact bound skips only samples that cannot change the puddle result")
 var g=load("res://village.tscn").instantiate()
 root.add_child(g)
 current_scene=g
 if not g.ready_to_play:await g.village_loaded
 g.set_physics_process(false)
 g.muted=true
 var a=g.atmosphere.air
 for row in [[Vector2(-9.,29.),Vector3(.91,.24,-.34).normalized()],[Vector2(30.,-56.),Vector3(-.86,.15,.48).normalized()],[Vector2(-38.,117.),Vector3(.51,.74,.44).normalized()]]:
  var times_old=[]
  var times_new=[]
  var expected
  for trial in 5:
   var start=Time.get_ticks_usec()
   expected=legacy_field(a,row[0],row[1])
   times_old.append((Time.get_ticks_usec()-start)*.001)
   start=Time.get_ticks_usec()
   a.rebuild(row[0],row[1])
   times_new.append((Time.get_ticks_usec()-start)*.001)
  times_old.sort()
  times_new.sort()
  print("Interleaved canopy median (old CPU raster / new raster+upload) ",times_old[2]," / ",times_new[2]," ms")
  var actual=a.image.get_data()
  var changed=0
  var max_byte=0
  for i in actual.size():
   var diff=absi(int(actual[i])-int(expected[i]))
   if diff:changed+=1
   max_byte=maxi(max_byte,diff)
  print("Canopy differing bytes ",changed," of ",actual.size(),", peak ",max_byte,", candidates ",a.last_candidates,"/",a.crowns.size())
  check(max_byte<=1 and changed<actual.size()*.01,"Packed canopy field preserves the original shade and cover")
  check(a.last_candidates<a.crowns.size(),"Spatial query avoids scanning the entire village")
 var one=g.damage.effects
 var two=Fx.new()
 two.setup(g)
 one.clear()
 two.clear()
 one.phase=0.
 two.phase=0.
 one.rng.seed=1801
 two.rng.seed=1801
 for fx in [one,two]:
  for i in 32:fx.spawn(i%6,Vector3(i*.08,.5,2.),Vector3(.2,.9,.12),1.4,.4)
 var n=two.presentations
 for frame in 12:
  for step in 3:
   one.tick(g,1./120.)
   two.tick(g,1./120.,false)
  two.present(g)
 check(two.presentations-n==12,"Three physics ticks submit one particle batch")
 check(one.live==two.live,"Deferred submission leaves physics, ages, tint and randomness unchanged")
 check(one.batch.visible_instance_count==two.batch.visible_instance_count,"Visible particle count matches eager submission")
 var same=true
 for i in one.batch.visible_instance_count:
  same=same and one.batch.get_instance_transform(i).is_equal_approx(two.batch.get_instance_transform(i))
 check(same,"Visual instance transforms match the eager renderer")
 n=two.presentations
 two.present(g)
 check(two.presentations==n,"Stationary paused view reuses the existing batch")
 g.cam.rotation.y+=.37
 two.present(g)
 check(two.presentations==n+1,"Paused camera rotation refreshes particle billboards")
 two.tick(g,3.,false)
 two.present(g)
 check(two.live.is_empty() and two.batch.visible_instance_count==0 and not two.cloud.visible,"Expired particles release the visible batch")
 one.clear()
 print("Phase 18 failures ",failures)
 quit(failures)
