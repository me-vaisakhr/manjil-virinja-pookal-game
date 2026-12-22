extends RefCounted
# Absolute village minutes keep mail in sync with naps, clock changes and saves.
const CAPACITY=20
const LIMIT=160
const FEE=1
var letters=[]
var serial=0

static func clean(words):
 return str(words).replace("\r"," ").replace("\n"," ").replace("\t"," ").strip_edges().left(LIMIT)

func pending(id):
 for letter in letters:
  if letter.id==id and not letter.received:return true
 return false

func send(address,words,posted,due):
 var value=clean(words)
 if value.is_empty() or pending(address.id) or due<=posted:return {}
 if letters.size()>=CAPACITY:
  var last=letters.size()-1
  while last>=0 and not letters[last].received:last-=1
  if last<0:return {}
  letters.remove_at(last)
 serial+=1
 var letter={"id":address.id,"who":address.who,"text":value,"sent":posted,"due":due,"received":false,"number":serial,"thanks":false}
 letters.push_front(letter)
 return letter

func deliver(id,now):
 for item in letters:
  if item.id==id and not item.received and item.due<=now:
   item.received=true
   return item
 return {}

func thanks(id):
 for item in letters:
  if item.id==id and item.received and not item.thanks:
   item.thanks=true
   return "The postman brought your letter. I’m glad you wrote!"
 return ""

func snapshot():
 return {"letters":letters.duplicate(true),"serial":serial}

func restore(data):
 letters=[]
 serial=0
 if not data is Dictionary or not data.get("letters") is Array:return
 serial=maxi(0,int(data.get("serial",0)))
 var seen={}
 for d in data.letters.slice(0,CAPACITY):
  if not d is Dictionary or not d.has_all(["id","who","text","sent","due","number"]):continue
  var id=str(d.id)
  var n=int(d.number)
  var received=bool(d.get("received",false))
  if n<1 or seen.has(n) or id.is_empty() or (not received and pending(id)):continue
  if int(d.due)<=int(d.sent) or clean(d.text)=="":continue
  serial=maxi(n,serial)
  seen[n]=true
  letters.append({"id":id.left(90),"who":str(d.who).left(40),"text":clean(d.text),"sent":int(d.sent),"due":int(d.due),
   "received":received,"number":n,"thanks":received and bool(d.get("thanks",false))})
