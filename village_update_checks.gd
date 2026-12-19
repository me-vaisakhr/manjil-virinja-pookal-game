extends RefCounted

static func run(g):
 for fps in [30,60,120]:
  for speed in [2.,14.]:
   var spring=preload("res://sprung_mass.gd").new()
   var gap=0.
   for i in fps*6:
    var x=i*speed/fps-1.
    var ground=.2*pow(sin(PI*x/5.),2.) if x>0. and x<5. else 0.
    spring.step(1./fps,ground,.12,1.65)
    gap=maxf(gap,spring.y-ground-.12)
   g.check((.08<gap and gap<.18 if speed>10 else gap==0.) and absf(spring.y)<.001 and absf(spring.speed)<.001,"Crest and landing at %d m/s and %d Hz"%[speed,fps])
 var born=g.fauna.born
 var today=g.day
 for age in [0,7,14]:
  g.day=today+age
  g.fauna.grow(g,today)
  var pets=0
  for r in g.fauna.herd:
   if r.has("young") and r.stage in [["puppy","kitten"],["adolescent"],["adult"]][age/7]:pets+=1
  g.check(pets==2,"Both pets grow through day "+str(age))
 g.day=today
 g.fauna.grow(g,born)
