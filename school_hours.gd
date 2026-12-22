extends RefCounted

# Office hours for the letter errand are separate from the teaching day.
# School days start with Monday on village day one.
const ASSEMBLY=550
const DISMISSAL=930
const LAST_GAME=1040
const GATE_CLOSE=1065
const DAYS=["Mon","Tue","Wed","Thu","Fri","Sat","Sun"]
const RING=[525,ASSEMBLY,565,610,655,670,710,750,795,840,880,890,DISMISSAL,LAST_GAME,GATE_CLOSE]
const SLOTS=["Arrival","Assembly",1,2,"Break",3,4,"Lunch",5,6,"Break",7,"Games","Home","Closed"]
const TIMETABLE=[
 ["Malayalam","Maths","English","Science","Social studies","Reading","Drawing"],
 ["Maths","English","Science","Malayalam","Reading","Drawing","Music"],
 ["English","Science","Malayalam","Maths","Drawing","Music","Social studies"],
 ["Reading","Malayalam","Maths","Nature study","English","Music","Drawing"],
 ["Drawing","Reading","Numbers","Malayalam","Music","Stories","Games"]]

static func weekday(day):
 return posmod(day-1,7)<5

# Everyone in the same match stays until the last bell, even when teams
# rotate between rounds. Commutes and the school use this same roster.
const PLAYERS=[0,7,14,21,28,35,2,9,16,23,30,37]
const ROLL=40

static func player(day,j):
 return posmod(PLAYERS[j]+day*3,ROLL)

static func plays(day,i):
 return posmod(i-day*3,ROLL) in PLAYERS

static func attends(day,i)->bool:
 return i>=0 and i<ROLL and (weekday(day) or plays(day,i))

# Times refer to the main gate, not the desk. Stagger the morning by
# pupil, and send the nearest desks out first after the dismissal bell.
static func arrival(day,i)->float:
 return (525. if weekday(day) else 900.)+posmod(i*13+day*7,ROLL)*.35

static func dismissal(day,i)->float:
 var j=PLAYERS.find(posmod(i-day*3,ROLL))
 if j>=0:return LAST_GAME+(620+j*40)*.01
 var row=i%8
 var order=4*(1-row/4)+2*(1-(row%4)/2)+row%2
 return DISMISSAL+[2,1,0,3,4][i/8]+(605+12*order)*.01

static func at(day,t):
 if not weekday(day):
  if t<900.:return "Closed"
  if t<DISMISSAL:return "Arrival"
 for i in range(RING.size()-1,-1,-1):
  if t>=RING[i]:return str(SLOTS[i])
 return "Closed"

static func subjects(day,period):
 var out=[]
 if period.is_valid_int():
  for row in TIMETABLE:out.append(row[(int(period)-1+posmod(day-1,5))%row.size()])
 return out
