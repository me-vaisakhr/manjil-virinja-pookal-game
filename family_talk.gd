extends RefCounted
const Day=preload("res://family_day.gd")

static func reply(world,h,a):
 var family=h.family
 if a.child:
  if a.task=="Eating":
   var cook=family[0] if world.mins<1000. else family[(a.family+world.day)%2]
   return cook.role+" made the curry. Have some!"
  if a.task=="Walking home" and a.pupil>=0 and Day.Hours.plays(world.day,a.pupil):
   return "We stayed for games today. Time to get home!"
 elif not a.elder:
  var kid=family[2]
  if a.task=="Cooking" and kid.task=="At school":
   return kid.who+" is at school. I’m getting lunch ready."
  if a.task=="Walking home":return "I’m on my way back from "+a.trip.place+"."
  if a.task=="Resting" and kid.task=="Studying":
   return kid.who+" is finishing homework. Come in quietly."
 match a.task:
  "Cooking":return "The curry’s nearly ready. Have you eaten?"
  "Eating":return "Come, sit with us. There’s rice in the pot."
  "Studying":return "One more page and I’m done with my homework."
  "Working":return "I’m working at "+a.trip.place+". I’ll be home before supper."
  "Walking home":return "School’s over. I’m heading home." if a.child else "Finished for the day. I’m on my way home."
  "Walking to work":return "I’m expected at "+a.trip.place+". Walk with me?"
  "Walking to school","Walking to the bus","Waiting for the bus":return "I’m off to "+a.trip.place+"."
  "Playing":return "How many times can you bounce it without missing?"
  "Sweeping":return "These leaves come back as soon as I sweep."
  "Winnowing":return "I’m cleaning the rice for our next meal."
  "Sorting vegetables":return "These are from the morning market."
  _:return "Sit awhile. It’s cooler here by the window."

static func can_help(g,a):
 return a.child and not a.walking and a.task=="Studying" and not (g.social.recalled(a.id,"tried",g.day,0) or g.social.recalled(a.id,"tutored",g.day,0))

static func _answer(g,a,result,guess):
 var ok=guess==result
 g.social.remember(a.id,"tutored" if ok else "tried",g.day,g.mins)
 a.mood="grateful" if ok else "thoughtful"
 a.greet=3.8
 var line="That’s what I got too! I’ll show Teacher tomorrow." if ok else "I counted %d. Let me check with Teacher."%result
 g.message(a.who+"   “"+line+"”",4.)

static func _homework(g,a):
 var count=3+posmod(g.day+a.seed,5)
 var bunch=2+posmod(g.day*3+a.seed,4)
 var result=count*bunch
 var choices=[]
 var target=posmod(g.day+a.seed,3)
 for i in 3:
  var guess=result+(i-target)*2
  choices.append([str(guess),_answer.bind(g,a,result,guess)])
 choices.append(["Let me think about it",g.stay])
 g.menu(a.who+"   ·   Homework\n“If I put %d mangoes in each of %d baskets, how many mangoes do I have?”"%[count,bunch],choices)
 g.speaking_id=a.m.root.get_instance_id()

# News reaches relatives at the first shared meal after the lesson. Use
# the actual household timetable even when the home was streamed out.
static func _thanks(g,h,a):
 for kid in h.family:
  if not kid.child or not g.social.recalled(kid.id,"tutored",g.day,2):continue
  var stamp=g.social.when(kid.id,"tutored")
  if stamp<=g.social.when(a.id,"heard"):continue
  for i in kid.tasks.size():
   if kid.tasks[i]!="Eating" or kid.times[i]>g.mins:continue
   if int(g.day*1440+kid.times[i])<=stamp:continue
   if g.social.remember(a.id,"heard",g.day,g.mins):
    return kid.who+" told us at the table. Thanks for helping with those sums."
 return ""

static func _line(g,h,a,known):
 var trust=g.social.trust(a.id)
 if a.child and trust<0 and g.social.recalled(a.id,"disrupted",g.day):
  a.mood="wary"
  return "We couldn’t hear Teacher last time. Can we talk after lessons?"
 if not a.child:
  var thanks=_thanks(g,h,a)
  if thanks!="":
   a.mood="grateful"
   return thanks
 elif g.social.recalled(a.id,"tutored",g.day,1):
  a.mood="happy"
  return "I can do the mango sums on my own now!"
 match a.needs.get("reason",""):
  "Rain":
   a.mood="worried"
   return "I’ll fetch my ball when the rain stops." if a.child else "The veranda can wait until this shower passes."
  "Rest":
   a.mood="thoughtful"
   return "Let me catch my breath. I’ll get back to it in a minute."
  "Company":return "I came to keep "+a.needs.companion+" company."
  "Hunger":return "I’m hungry already. Let’s get the rice ready."
 if known and a.task=="Resting":
  match a.trait:
   "reserved":return "I remember you. Come, sit in the shade."
   "practical":return "Back again? Give me a hand with the rice later."
   "lively":return "There you are! What’s the news at the junction?"
   _:return "Good to see you again. Have you had tea?"
 return reply(g,h,a)

static func speak(g,h,a):
 var known=g.social.recalled(a.id,"met",g.day,7)
 g.social.remember(a.id,"met",g.day,g.mins)
 a.greet=3.4
 a.mood="warm" if known or a.trait in ["friendly","lively"] else "thoughtful"
 if can_help(g,a):
  _homework(g,a)
  return
 var line=_line(g,h,a,known)
 g.message(a.who+"   “"+line+"”",4.1)
