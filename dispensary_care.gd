extends RefCounted
# Village minutes are shared by the cold and injury clocks. A cold can
# clear independently of an injury and treatment leaves accident reports alone.
static func _cold(g):
 return g.health.until>g.day*1440.+g.mins

static func _injury(g):
 var recovery=g.incidents.recovery
 var row=recovery.records.get(recovery.PLAYER)
 var now=g.day*1440.+g.mins
 return row if row and row.start<=now and now<row.end else null

static func label(g):
 var row=_injury(g)
 if row and not row.aided:return "Get first aid" if not _cold(g) else "Get first aid and cold medicine"
 if _cold(g):return "Get cold medicine"
 return "Check recovery" if row else "Hospital dispensary"

static func remaining(hours):
 return "1 hour left" if hours==1 else "%d hours left"%hours

static func open(g):
 var row=_injury(g)
 var cold=_cold(g)
 var needs_aid=row and not row.aided
 if not needs_aid and not cold:
  if row:g.message("First aid given. %s. Sleep at home to recover."%remaining(g.incidents.recovery.player(g).hours),5.)
  else:g.message("You're well. The dispensary is open all day.")
  return
 var detail=[]
 var action="Take cold medicine"
 if needs_aid:
  var state=g.incidents.recovery.player(g)
  detail.append("%s · %s"%[state.severity,remaining(state.hours)])
  detail.append("First aid halves your remaining recovery time. Rest at home to heal.")
  action="Get first aid and cold medicine" if cold else "Get first aid"
 if cold:detail.append("Cold medicine stops the sneezing.")
 g.menu("Kadavu Hospital   ·   Dispensary\n"+"\n".join(detail),[
  [action+"   ·   Free",_accept.bind(g,row if needs_aid else null,g.health.until if cold else 0.)],
  ["Leave",g.stay]])

static func _accept(g,patient,cold_end):
 if not g.health.prompt(g):return
 # A button from a previous visit must never treat a later accident.
 var row=_injury(g)
 var aid=row and is_same(row,patient) and not row.aided
 var medicine=_cold(g) and cold_end==g.health.until
 if medicine:g.health.treat(g)
 if not aid:return
 var now=g.day*1440.+g.mins
 row.end=now+(row.end-now)*.5
 # The recovery record and this flag already persist across save/load.
 row.aided=true
 var hours=g.incidents.recovery.player(g).hours
 var result="First aid given. Cold cleared." if medicine else "First aid given."
 g.message("%s %s. Rest at home."%[result,remaining(hours)],5.)
