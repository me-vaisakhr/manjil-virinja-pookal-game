extends RefCounted

# Household time is in village minutes. A resident can step away from a
# chore, but the timetable still owns the next meal, shift or school trip.
const FLEX=["Playing","Studying","Resting","Winnowing","Sorting vegetables","Sweeping"]
const VERANDA=["Playing","Sweeping"]

# x hunger, y energy, z desire for company, w desire to play. Schoolchildren
# eat with their class and have their games at school even when the player
# stays in another village. Rebuild these levels on arrival or a time skip.
static func _advance(v:Vector4,a,task:String,start:float,end:float,together=false)->Vector4:
 var dt=end-start
 if dt<=0.:return v
 if task=="Sleeping":
  if end<400.:return Vector4(.44+end*.0008,minf(1.,.57+end*.0012),.23,.37 if a.child else 0.)
  return Vector4(minf(1.,v.x+.0008*dt),minf(1.,v.y+.0012*dt),v.z,v.w)
 var school=task=="At school"
 var lunch=maxf(0.,minf(end,795.)-maxf(start,750.)) if school else 0.
 var food=dt if task in ["Eating","Lunch break"] else lunch
 var exertion=1.
 if task.begins_with("Walking") or task=="Playing":exertion=1.9
 elif task in ["Sweeping","Winnowing","Working"]:exertion=1.35
 elif task=="Resting":exertion=-1.5
 elif task=="Studying":exertion=.73
 var energy=v.y-.00124*dt*exertion*(1.19 if a.elder else 1.)+.0038*food
 var hunger=v.x+dt*(.00225+.00018*maxf(0.,exertion))-.04*food
 var company=v.z+dt*(-.018 if together or task=="Eating" else .0025)
 var play=0.
 if a.child:
  var games=dt if task=="Playing" else 0.
  if school:games=maxf(0.,end-maxf(start,930.))
  play=clampf(v.w+.00125*dt-.018*games,0.,1.)
 return Vector4(clampf(hunger,0.,1.),clampf(energy,0.,1.),clampf(company,0.,1.),play)

static func _baseline(a):
 var v=Vector4.ZERO
 for i in a.period:
  v=_advance(v,a,a.tasks[i],a.times[i],a.times[i+1])
 return v

# Older siblings and the first parent lead. Look up the other person's
# schedule, not their rendered pose, so joining does not depend on visibility.
static func _join(h,a,n,at):
 var slot=2 if a.child else 0
 if slot>=a.slot:return ""
 var other=h.family[slot]
 if a.child and not other.child:return ""
 if other.plan_day!=a.plan_day:return ""
 var i=maxi(0,other.times.bsearch(at,false)-1)
 if i+1>=other.times.size():return ""
 n.shared_until=other.times[i+1]
 var task=other.tasks[i]
 # The leader may already have started an optional break. Don't call it
 # company if the sibling will have left before we can even join them.
 var lead=other.needs
 if not lead.is_empty() and lead.day==a.plan_day and lead.period==i:
  if at<lead.begin:n.shared_until=minf(n.shared_until,lead.begin)
  elif at<lead.end:
   task=lead.alternative
   n.shared_until=minf(n.shared_until,lead.end)
 if n.shared_until-at<12.:return ""
 if task in ["Playing","Studying"] and a.child:return task
 if task=="Resting":return task
 if not a.child:
  if task=="Cooking" or task=="Winnowing":return "Sorting vegetables"
  if task=="Sorting vegetables":return "Winnowing"
  if task=="Sweeping" and not a.elder:return task
 return ""

# Only plan one detour in a free interval. Let the person finish what they
# started afterwards. Never spend the last few minutes changing stations.
static func _plan(h,a,n,start,v):
 n.alternative=""
 n.partner=""
 n.motive=""
 n.begin=start
 n.end=start
 var task=n.scheduled
 if task not in FLEX or (task=="Studying" and (start<510. or start>=1050.)):return
 var span=a.times[a.period+1]-start
 if span<18.:return
 var style=a.get("trait","practical")
 var seed=posmod(a.seed*19+a.plan_day*11+a.period*7,113)
 var tired=.49 if a.elder else .38+.03*(seed%5)
 var factor=.43 if style=="friendly" else .87 if style=="reserved" else .67
 var join=_join(h,a,n,start) if v.z>=factor else ""
 if v.y<tired and task!="Resting":
  n.alternative="Resting"
  n.motive="Rest"
 elif v.x>.67 and not a.child and start<1150. and v.y>.25:
  n.alternative="Winnowing" if task=="Sorting vegetables" else "Sorting vegetables"
  n.motive="Hunger"
 elif join!="" and join!=task:
  n.alternative=join
  n.partner=h.family[2 if a.child else 0].who
  n.motive="Company"
 elif a.child:
  if task!="Playing" and v.w>(.40 if style=="lively" else .69) and v.y>tired and start<1060.:
   n.alternative="Playing"
   n.motive="Play"
  elif task!="Studying" and v.w<.57 and start>800.:
   n.alternative="Studying"
   n.motive="Study"
 elif task=="Resting" and v.y>.76 and start<1060. and not a.elder:
  n.alternative="Sorting vegetables" if style=="practical" else "Sweeping"
  n.motive="Chores"
 elif task in ["Winnowing","Sorting vegetables"] and style in ["friendly","lively"] and v.y>.6 and v.z>.27 and start<1060.:
  # Sociable residents prefer the veranda when the afternoon is quiet.
  n.alternative="Sweeping"
  n.motive="Chores"
 elif task!="Resting" and (a.elder or v.y<.73) and seed%3==0:
  n.alternative="Resting"
  n.motive="Rest"
 if n.alternative=="":return
 var delay=0. if n.motive in ["Rest","Company","Hunger"] or span<30. else 5.+seed%7
 n.begin=start+delay
 n.end=start+minf(span-5.,delay+16.+seed%17)
 if n.motive=="Company":n.end=minf(n.end,n.shared_until)

# Choose once per rest, using the same entry needs even on a mid-break
# reload. Don't swap objects as energy or hunger changes while sitting.
static func _pastime(a,n,wet):
 var start=a.times[a.period]
 var style=a.get("trait","practical")
 var pick=posmod(a.seed*17+a.plan_day*13+a.period*31,43)
 var hot=not wet and start>=660. and start<1080.
 if hot and (n.base.y<.36 or (a.elder and pick%3!=0) or pick%4==1):return "Fanning"
 if a.child:
  if n.base.y<.22 and pick%2==0:return ""
  return "Reading a book"
 var tea=start<510. or (start>=900. and start<1100.)
 if tea and (n.base.x>.55 or n.companion!="" or (style=="friendly" and pick%3!=0) or pick%4==0):
  return "Drinking tea"
 if style=="reserved" or (start<540. and pick%2==0):return "Reading the paper"
 if hot and (style=="lively" or pick%3==2):return "Fanning"
 if n.base.y<.29 or pick%3==0:return ""
 return "Reading the paper" if pick%2 else "Reading a book"

static func choose(g,h,a,scheduled:String)->String:
 var t=g.mins
 var n=a.needs
 var wet=g.get("raining")==true
 var fresh=n.is_empty() or n.day!=a.plan_day or t<n.time or t-n.time>5.
 if not fresh:
  if a.greet>0. and scheduled in FLEX and n.current in FLEX:return n.current
  if a.period==n.period and n.wet==wet and t<n.review:return n.current
 var start=a.times[a.period]
 var changed=fresh or n.period!=a.period
 if changed:
  n.day=a.plan_day
  n.period=a.period
  n.scheduled=scheduled
  if fresh:n.shelter=-1.
  n.indoor=""
  n.base=_baseline(a)
  _plan(h,a,n,start,n.base)
 var in_break=n.begin<=t and t<n.end
 var normal=n.alternative if in_break else scheduled
 var reason=n.motive if in_break else ""
 var v:Vector4
 if fresh:
  # A first visit may be halfway into the optional break.
  v=_advance(n.base,a,scheduled,start,minf(t,n.begin))
  v=_advance(v,a,n.alternative,n.begin,minf(t,n.end),n.motive=="Company")
  v=_advance(v,a,scheduled,n.end,t)
 else:
  v=_advance(n.levels,a,n.current,n.time,t,n.companion!="")
 n.levels=v
 n.hunger=v.x
 n.energy=v.y
 n.company=v.z
 n.play=v.w
 n.current=normal
 n.resume=scheduled if in_break else ""
 n.companion=n.partner if in_break else ""
 n.reason=reason
 if normal in VERANDA and (wet or t<n.shelter):
  # A dry spell has to last a little while before taking the ball or
  # broom back out. Repeated bursts cannot churn walking waypoints.
  if wet:n.shelter=t+3.+a.seed%4
  if n.indoor=="":
   n.indoor="Resting" if v.y<.41 else ("Studying" if a.child else "Sorting vegetables")
  n.current=n.indoor
  n.resume=normal
  n.companion=""
  n.reason="Rain"
 n.time=t
 n.wet=wet
 a.pastime=_pastime(a,n,wet) if n.current=="Resting" else ""
 # Reassess roughly once per game minute, staggered by resident. Schedule
 # boundaries, new showers and optional breaks do not wait for a poll.
 n.review=t+.78+.05*(a.seed%9)
 if n.begin>t:n.review=minf(n.review,n.begin)
 elif in_break:n.review=minf(n.review,n.end)
 if not wet and n.shelter>t:n.review=minf(n.review,n.shelter)
 return n.current
