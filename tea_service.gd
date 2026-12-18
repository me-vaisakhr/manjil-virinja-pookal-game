extends RefCounted
# A counter order has a single customer from arrival until the final sip.
# Each customer reuses their own glass. A player's close-up can defer the
# current order without making two people receive the same glass.
var customer=null
var drinkers=[]
var was_pouring=false

func setup(g):
 for w in g.routines.regulars:
  if w.who not in ["Mary","Suma"]:continue
  var cup=g.chaya.vessel(1,w.m.profile.skin,w.m.root)
  cup.node.hide()
  var turn={"person":w,"cup":cup,"tea":0.}
  drinkers.append(turn)

func watch(g):
 if customer:
  customer.person.service="CHAYA"
  customer=null
 g.chaya.begin(g)

func tick(g,dt):
 for d in drinkers:
  var w=d.person
  var m=w.m
  if d.tea>0.:
   d.tea=maxf(0.,d.tea-dt)
   if not m.root.visible or w.get("service","")!="DRINK":d.tea=0.
   if d.tea<=0.:
    m.holding_cup=false
    m.hands[1].show()
    d.cup.node.hide()
    if w.get("service","")=="DRINK":w.service="DONE"
   else:
    g.staff_jobs._drink(g,m,d)
 if not g.chaya.busy and g.cast[1].root.visible and not customer and not g.cafe.owns_kettle() and g.waiter.state=="idle":
  for d in drinkers:
   var w=d.person
   if w.m.root.visible and w.get("service","")=="CHAYA" and g.chaya.begin(g,false):
    w.service="BREW"
    customer=d
    break
 var old=g.chaya.elapsed
 was_pouring=g.chaya.busy
 g.chaya.tick(g,dt)
 if was_pouring:
  # Synchronise one softly bubbling jet with each transfer and a single
  # glass-on-saucer contact. The normal spatial sound bus handles distance.
  for t in g.chaya.START:
   if old<t+g.chaya.FLIGHT and g.chaya.elapsed>=t+g.chaya.FLIGHT:
    g.contacts.emit(g,"tea",g.chaya.board.global_position+Vector3.UP,-7.)
  if old<7.12 and g.chaya.elapsed>=7.12:
   g.contacts.emit(g,"glass",g.chaya.tray.global_position,-12.)
 if customer:
  var w=customer.person
  if not w.m.root.visible or w.get("service","")!="BREW":
   customer=null
  elif not g.chaya.busy:
   if g.chaya.served>0.:
    g.chaya.served=0.
    g.chaya.board.hide()
    w.service="DRINK"
    w.m.holding_cup=true
    customer.tea=10.5
    g.staff_jobs._drink(g,w.m,customer)
   else:w.service="DONE"
   customer=null
