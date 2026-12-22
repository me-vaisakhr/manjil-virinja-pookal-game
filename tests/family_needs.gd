extends SceneTree
const Day=preload("res://family_day.gd")
const Needs=preload("res://family_needs.gd")
const Memory=preload("res://village_memory.gd")
var problems=0
var g={"mins":0.,"day":1,"raining":false}

func check(ok,label):
 if ok:return
 if problems<12:printerr("FAIL ",label)
 problems+=1

func home(serial):
 var h={"frame":Transform3D.IDENTITY,"who":"Radha","preset":2}
 Day.assign(h,serial)
 for a in h.family:
  a.trait=Memory.personality("family:%d:%d"%[serial,a.slot])
  var length=18.+posmod(a.seed*17,113)
  a.trip={"length":length,"facing":0.,"distances":[0.,length],"points":[Vector3.ZERO,Vector3.RIGHT*length]}
 return h

func choose(h,a,t):
 g.mins=t
 var task=Day.update(h,a,g.day,t)
 return Needs.choose(g,h,a,task)

func interruption():
 var h=home(0)
 var a=h.family[2]
 g.day=7
 Day.plan(h,a,g.day)
 var start=a.times[a.tasks.find("Playing")]+20.
 check(choose(h,a,start)=="Playing","Sunday morning play")
 a.greet=3.
 g.raining=true
 check(choose(h,a,start+.1)=="Playing","Optional transition during greeting")
 a.greet=0.
 var indoor=choose(h,a,start+.2)
 check(indoor in ["Studying","Resting"] and a.needs.reason=="Rain" and a.needs.resume=="Playing","Bring the ball inside")
 for j in 12:
  g.raining=j%2==1
  check(choose(h,a,start+.3+j*.12)==indoor,"Flickering weather changed rooms")
 g.raining=false
 check(choose(h,a,start+2.)==indoor,"Brief lull should not restart play")
 check(choose(h,a,start+8.)=="Playing" and a.needs.resume=="","Resume play after rain")
 # Hard appointments preempt even a shelter break or a visitor.
 var lunch=a.times[a.tasks.find("Eating",2)]
 choose(h,a,lunch-.1)
 a.greet=3.
 check(choose(h,a,lunch)=="Eating","Delayed family lunch")
 var before=a.needs.hunger
 choose(h,a,lunch+24.)
 check(before>.5 and a.needs.hunger<before*.5,"A meal should reduce hunger")
 g.day=1
 Day.plan(h,a,g.day)
 choose(h,a,a.depart-.25)
 check(choose(h,a,a.depart)=="Walking to school","Missed departure")
 var time=a.times[a.tasks.find("At school")]
 choose(h,a,time+1.)
 var fresh=a.needs.energy
 choose(h,a,749.)
 before=a.needs.hunger
 choose(h,a,796.)
 check(a.needs.energy<fresh and a.needs.hunger<before*.5,"Offsite school day, including lunch")

func preferences():
 var h=home(0)
 var a=h.family[0]
 g.day=1
 g.erase("raining")
 a.trait="friendly"
 var lively=choose(h,a,949.)
 a.needs={}
 a.trait="practical"
 var focused=choose(h,a,949.)
 check(lively=="Sweeping" and focused=="Winnowing","Same time and energy, different preference: "+lively+"/"+focused)
 g.raining=false

func survey():
 var counts={}
 var resumed=0
 var commitments=0
 var at_start=0
 var population=[]
 for j in 190:
  var h=home(j)
  population.append(h)
  for day in range(1,8):
   g.day=day
   for a in h.family:Day.plan(h,a,day)
   for a in h.family:
    for i in a.times.size():
     var start=a.times[i]
     var base=a.tasks[i]
     var got=choose(h,a,start)
     var n=a.needs
     if base not in Needs.FLEX:
      commitments+=1
      check(got==base and n.resume=="","Interrupted "+base)
     elif n.alternative!="":
      var mid=(n.begin+n.end)*.5
      got=choose(h,a,mid)
      check(got!=base and n.resume==base,"Missing detour from "+base)
      check((got in ["Playing","Studying","Resting"]) if a.child else (got in Day.CHORES or got=="Resting"),"Unsupported activity "+got)
      if n.reason=="Company":
       var other=h.family[2 if a.child else 0]
       check(n.companion==other.who and n.end<=n.shared_until,"Companion unavailable")
      counts[n.reason]=counts.get(n.reason,0)+1
      # Streaming back into a district or a save/load must make the same
      # decision without knowing which resident was rendered first.
      var expected=got
      a.needs={}
      check(choose(h,a,mid)==expected,"Changed after reload")
      check(choose(h,a,n.end+.1)==base and a.needs.resume=="","No return to "+base)
      resumed+=1
     for level in [n.energy,n.hunger,n.company,n.play]:
      check(level>=0. and level<=1.,"Invalid need value")
    if day==1 and choose(h,a,940.)!=a.needs.scheduled:at_start+=1
 for motive in ["Hunger","Rest","Company","Study","Play"]:check(counts.get(motive,0)>0,"Missing "+motive)
 check(at_start>0,"No visible decisions at village start")
 print("Weekly fixed slots ",commitments,", resumed ",resumed,", active at spawn time ",at_start,", decisions ",counts)
 g.day=1
 for j in 15:
  var h=population[j]
  for a in h.family:choose(h,a,940.)
 var before=Time.get_ticks_usec()
 for frame in 300:
  g.mins=940.+.008*frame
  for j in 15:
   var h=population[j]
   for a in h.family:Needs.choose(g,h,a,a.needs.scheduled)
 print("15 nearby families: average choice time for all, in us ",(Time.get_ticks_usec()-before)/300.)

func _initialize():
 interruption()
 preferences()
 survey()
 print("Family needs failures ",problems)
 quit(int(problems>0))
