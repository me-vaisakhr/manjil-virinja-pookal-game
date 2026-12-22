extends RefCounted
const Day=preload("res://family_day.gd")

static func reply(world,h,a):
 var family=h.family
 if a.child:
  if a.task=="Eating":
   var cook=family[Day.cook_slot(h,world.day,world.mins)]
   return cook.role+" made the curry. Have some!"
  if a.task=="Walking home" and a.pupil>=0 and Day.Hours.plays(world.day,a.pupil):
   return "We stayed for games today. Time to get home!"
 elif not a.elder:
  if a.task=="Walking home":return "I’m on my way back from "+a.trip.place+"."
  for kid in family:
   if not kid.child:continue
   if a.task=="Cooking" and kid.task=="At school":
    return kid.who+" is at school. I’m getting lunch ready."
   if a.task=="Resting" and kid.task=="Studying":
    return kid.who+" is finishing homework. Come in quietly."
 if a.task=="Resting":
  match a.get("pastime",""):
   "Reading the paper":return "Have you seen what’s in the paper today?"
   "Drinking tea":return "Sit down. There’s tea in the kitchen."
   "Reading a book":return "Let me finish this page."
   "Fanning":return "There’s hardly a breeze today."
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

# A report comes from a real encounter. It changes the conversation,
# without awarding trust for somebody else's experience.
static func _school_news(g,h,a):
 var story=g.social.news(a.id,g.day)
 if story.is_empty() or story.stamp<=a.get("last_story",-1):return ""
 if not story.source.begins_with("school/"):return ""
 var child=g.households.pupils.get(story.source.trim_prefix("school/").to_int())
 if not child or child.id!=story.source:return ""
 a.last_story=story.stamp
 if story.event=="disrupted":
  a.mood="worried"
  return child.who+" couldn’t hear Teacher. Please wait for the bell."
 # Direct thanks from this child's own family belong at the table.
 if child.family==h.serial:return ""
 a.mood="warm"
 return "I heard you helped "+child.who+" with those mango sums!"

static func _line(g,h,a,known):
 if a.has("commuting"):return g.households.commutes.reply(g,a.commuting)
 if a.has("errand"):return g.households.travel.reply(g,a.errand)
 if a.has("sand_role"):
  var answer=g.sand.line(a)
  if answer!="":return answer
 var trust=g.social.trust(a.id)
 if a.child and trust<0 and g.social.recalled(a.id,"disrupted",g.day):
  a.mood="wary"
  return "We couldn’t hear Teacher last time. Can we talk after lessons?"
 if a.child and g.social.recalled(a.id,"tutored",g.day,1):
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
 if g.get("post") and not a.walking and not a.child:
  var thanks=g.post.ledger.thanks(a.id)
  if thanks!="":
   a.mood="happy"
   return thanks
 if g.get("events") and not a.walking and not a.child and a.get("reminisced",-1)!=g.day:
  var memory=g.events.book.memory(a.id,g.day)
  if memory!="":
   a.reminisced=g.day
   a.mood="happy"
   return memory
 if not a.outdoors and not a.walking and a.task in ["Resting","Sorting vegetables","Eating"]:
  var b=g.households.budget.review(h,g.day,g.mins)
  if b.short or (a.task=="Resting" and (a.seed+int(g.mins/15))%3==0):
   return g.households.budget.goal(h,a)
 if known and a.task=="Resting":
  match a.trait:
   "reserved":return "I remember you. Come, sit in the shade."
   "practical":return "Back again? Give me a hand with the rice later."
   "lively":return "There you are! What’s the news at the junction?"
   _:return "Good to see you again. Have you had tea?"
 return reply(g,h,a)

static func _at_home(g,h,a):
 if a.child or a.outdoors or a.walking or a.task=="Sleeping" or not a.m or g.mode!="foot":return false
 if not h.inside or a.family!=h.serial or a.m.root.position.distance_to(g.pos)>=1.94:return false
 var ray=PhysicsRayQueryParameters3D.create(g.pos+Vector3.UP*1.15,a.m.root.position+Vector3.UP*.91,1)
 return g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

static func _give_rice(g,h,a,day):
 if g.day!=day or not _at_home(g,h,a) or not g.households.budget.give(g,h):
  g.message("Check your bag and speak to the family again.")
  return
 g.social.remember(a.id,"helped",g.day,g.mins)
 a.greet=4.
 a.mood="grateful"
 g.hand_anim=1.
 if g.trails.book.get("rice_home")==h.account_key:g.trails.book.erase("rice_home")
 # choose() saves both sides of the transfer and the new relationship.
 g.message(a.who+"   “Thank you. That’s enough rice for all of us.”",4.)

static func _rice_offer(g,h,a):
 var budget=g.households.budget
 var b=budget.review(h,g.day,g.mins)
 if not b.short or b.gift>=g.day or not _at_home(g,h,a):return false
 var offer=["Give one measure of rice",_give_rice.bind(g,h,a,g.day)]
 if not g.flags.get("rice",false):
  offer=["Mark the grocer   ·   Rice Rs %d"%budget.RICE,g.trails.grocer.bind(g,h)]
 a.mood="worried"
 g.menu(a.who+"\n“"+budget.goal(h,a)+"”",[offer,["Maybe later",g.stay]])
 g.speaking_id=a.m.root.get_instance_id()
 return true

static func speak(g,h,a):
 var known=g.social.recalled(a.id,"met",g.day,7)
 g.social.remember(a.id,"met",g.day,g.mins)
 a.greet=3.4
 a.mood="warm" if known or a.trait in ["friendly","lively"] else "thoughtful"
 if can_help(g,a):
  _homework(g,a)
  return
 var line=""
 if not a.child and not a.outdoors:
  line=_thanks(g,h,a)
  if line!="":a.mood="grateful"
  else:line=_school_news(g,h,a)
  if line=="" and _rice_offer(g,h,a):return
 if line=="":line=_line(g,h,a,known)
 g.message(a.who+"   “"+line+"”",4.1)
