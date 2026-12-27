extends RefCounted
# Numeric indices are part of the save format. Append new styles at the end.
const LIST={
 "build":["Regular","Lean","Broad","Full","Athletic"],
 "face":["Oval","Round","Long","Square","Heart","Diamond"],
 "eyes":["Almond","Wide","Hooded","Upturned","Soft"],
 "nose":["Straight","Broad","Narrow","Rounded","Aquiline"],
 "brow":["Natural","Fine","Full","Arched","Straight"],
 "mouth":["Classic","Full","Narrow","Wide","Bow"],
 "beard":["Clean shaven","Classic moustache","Pencil moustache","Handlebar","Stubble","Short beard","Full beard","Goatee"],
 "glasses":["None","Round wire","Tortoiseshell","Aviator"],
 "earring":["None","Studs","Drops"],
 "hair":["Side part","Wavy crop","Curls","Crew cut","Receding","Low bun","Long braid","Loose waves","Swept back","Bare scalp"],
 "top":["Open collar","Rolled sleeves","Work vest","Kurta","Sari blouse","Buttoned shirt","Kameez","Short top","Bare chest"],
 "bottom":["Mundu · tucked","Mundu","Checked lungi","Sari","Trousers","Plain lungi","Salwar","Churidar","Shorts","Skirt"],
 "pattern":["Plain cotton","Pinstripes","Handloom checks","Broad stripes","Microdots"],
 "border":["Double line","Fine edge","Wide band","Untrimmed"],
 "wrist":["None","Leather watch","Gold bangles","Thread","Navy watch","Rose watch"],
 "footwear":["Chappals","Leather sandals","Bare feet","Lace-up shoes"],
 "habit":["Varied","Nod","Listening tilt","Shoulder ease","Turn wrist","Open palm"],
 "intensity":["Subtle","Natural","Expressive"],
 "manner":["Calm","Lively","Reserved","Proud","Relaxed"],
 "expression":["Neutral","Warm","Thoughtful","Serious"]
}
const FLAGS=["female","chain","flower","towel","bindi","tuck","dupatta","home_bare"]
const SKIN=["603523","763d28","86492e","995636","a96139","b57149","c38458","d7976c","e4b58d"]
const HAIR=["191415","231918","2e211d","3c2823","503629","64534a","83766b","b7aba0","e0d8ca"]
const EYES=["201813","352319","4c3020","69422b","8e613a","a97e42","656137","5c7168","637b8c"]
const CLOTH=["fff5d7","e4bc69","c2753c","963c37","824054","574162","36536c","276b71","44604d","222934"]
const PALETTE={"skin":SKIN,"hair_color":HAIR,"eye_color":EYES,"shirt":CLOTH,"cloth":CLOTH,"trim":CLOTH,"towel_color":CLOTH}
# Age, stature, frame, build, face, hair, beard, skin, blouse, wrap, cut, drape, temperament.
const CAST=[
 [32,178,0,0,0,0,1,4,"276b71","fff3d6",0,1,0],
 [52,172,0,3,1,4,1,3,"d4ab82","476572",1,2,1],
 [41,163,1,4,5,5,0,2,"8d3e44","d69336",4,3,3],
 [46,176,0,4,3,2,5,1,"e9ddbc","583a62",2,5,4],
 [72,169,0,1,2,4,2,5,"e4e2ce","faeccd",3,1,2],
 [38,166,1,0,4,6,0,6,"2d5352","ae5d47",4,3,1],
 [29,161,1,1,0,5,0,4,"644354","eaca9b",6,6,0],
 [21,181,0,1,5,1,4,3,"a94737","343541",1,4,1],
 [57,158,1,3,1,5,0,5,"615784","e1cc99",4,3,2],
 [24,175,0,4,2,2,0,2,"bc8543","306065",5,5,3],
 [25,168,1,1,4,7,0,3,"385980","84a8a7",6,7,4],
 [55,186,0,2,3,9,6,2,"644e46","c29163",2,0,4],
 [48,165,1,3,3,5,0,1,"5a3655","679181",4,3,3],
 [10,137,0,1,1,3,0,5,"f4ead1","253957",5,8,1],
 [11,143,1,0,4,6,0,4,"fff2db","273959",7,9,0],
 [42,180,0,3,0,8,3,4,"4f7190","f5e5bd",1,1,2],
 [68,178,0,1,2,4,1,5,"bc753e","ede2c1",0,0,2],
 [36,178,1,0,1,5,0,3,"733c52","e7b751",4,3,0],
 [54,178,1,2,5,6,0,4,"6a3841","478782",4,3,4],
 [28,178,0,2,3,1,2,2,"517587","675646",5,4,1]
]
static func preset(index:int):
 var i=posmod(index,CAST.size())
 var a=CAST[i]
 var f=a[2]==1
 var p={"age":a[0],"height":a[1],"female":f,"build":a[3],"face":a[4],"hair":a[5],"beard":a[6],
  "skin":Color(SKIN[a[7]]),"hair_color":Color(HAIR[(i*3+1)%5]),"eye_color":Color(EYES[(i*2+1)%5]),
  "shirt":Color(a[8]),"cloth":Color(a[9]),"trim":Color("e1ae52" if i in [0,2,4,6,14,17] else CLOTH[(i+2)%10]),
  "towel_color":Color("f9ebc6" if i!=3 else "c27b60"),"top":a[10],"bottom":a[11],"manner":a[12],
  "habit":i%6,"intensity":[1,2,1,0,0,2,1][i%7],"seed":417+i*2741,"eyes":i%5,"brow":(i*2+i/5)%5,"nose":(i*3+i/4)%5,"mouth":(i*4+i/3)%5,
  "pattern":[0,1,0,0,0,4,1,2,0,3,4,0,2,1,0,2,0,0,4,1][i],"border":i%4,
  "glasses":1 if i in [4,16] else (2 if i in [6,8,15] else (3 if i==11 else 0)),
  "earring":(1+i%2 if f else 0),"bindi":f and i not in [5,8],"flower":i in [2,14,17],
  "chain":i in [1,2,5,9,12,15,18],"towel":i in [1,4],"tuck":i in [3,11,16],"dupatta":i in [6,10],"home_bare":false,"wrist":(2 if f else 1) if i in [0,2,4,6,7,8,12,14,15,17,19] else (3 if i in [1,3,9] else 0),
  "expression":[0,1,2,3,1,1,2,1,0,0,1,3,0,2,1,3,2,1,0,0][i],
  "footwear":3 if a[11]==4 else (2 if i in [1,2,3,11] else i%2)}
 if i in [13,14]:
  p.wrist=0
  p.pattern=0
  p.border=1 if i==14 else 3
  p.trim=Color("d2d9db")
  p.footwear=3
  p.earring=1 if f else 0
  p.flower=false
 return derive(p)

# Length is independent of a lungi's colour or woven checks. The first
# two saved indices continue to represent the two ways of tying a mundu.
static func can_tuck(p):
 return p.bottom in [0,1,2,5]

static func switch_fold(p):
 if p.bottom in [0,1]:p.bottom=1-p.bottom
 elif p.bottom in [2,5]:p.tuck=not p.tuck
 return derive(p)

static func limits(years:int):
 if years>=18:return [155,190]
 # Keep an adolescent near adult scale. Values are game art ranges in cm.
 var pivot=roundi(118.+4.65*(years-6))
 return [pivot-10,pivot+11]

static func schoolwear(p):
 p.beard=0
 p.home_bare=false
 p.towel=false
 p.dupatta=false
 p.tuck=false
 p.top=7 if p.female else 5
 p.bottom=9 if p.female else 8
 p.pattern=0
 p.shirt=Color("fff2db")
 p.cloth=Color("273959")
 p.trim=Color("d2d9db")
 p.border=1 if p.female else 3
 p.hair=6 if p.female else 3
 p.flower=false
 p.wrist=0
 p.chain=false
 p.earring=1 if p.female else 0
 p.footwear=3
 return derive(p)

static func set_age(p,years):
 var was_child=p.age<18
 var was=p.age
 p.age=clampi(years,6,78)
 var range0=limits(p.age)
 if p.age<18:
  p.height=roundi((range0[0]+range0[1])*.5) if not was_child else clampi(p.height+roundi((p.age-was)*4.65),range0[0],range0[1])
  if not was_child:schoolwear(p)
 elif was_child:
  p.height=166 if p.female else 178
  if p.bottom in [8,9]:
   p.top=4 if p.female else 0
   p.bottom=3 if p.female else 1
   p.cloth=Color("fff3d6")
   p.trim=Color("e1ae52")
   p.shirt=Color("8d3e44" if p.female else "276b71")
   p.border=0
   p.footwear=0
 return derive(p)

static func for_place(p,home):
 var out=p.duplicate(true)
 if home and p.home_bare and not p.female and not p.child:
  out.top=8
  out.towel=false
  out.dupatta=false
 return out

static func derive(p):
 p.child=p.age<18
 var range0=limits(p.age)
 p.height=clampi(p.height,range0[0],range0[1])
 p.folded=p.bottom==0 or (p.bottom in [2,5] and p.tuck)
 if p.child:p.beard=0
 if p.child or p.female:
  p.home_bare=false
  if p.top==8:p.top=7 if p.child else 0
 if p.bottom in [3,4,6,7,8,9]:p.towel=false
 if p.top!=6:p.dupatta=false
 if p.hair==9:p.flower=false
 p.width=.185 if p.female else .207
 p.sari=p.bottom==3
 return p

static func encode(p):
 if p==null:return null
 var data=p.duplicate(true)
 for k in PALETTE:data[k]=p[k].to_html(false)
 data.erase("width")
 data.erase("sari")
 data.erase("child")
 data.erase("folded")
 return data

static func decode(data):
 var p=preset(0)
 if not data is Dictionary:return p
 for k in p:
  var v=data.get(k)
  if k in PALETTE:
   if v is String and v.length()==6 and Color.html_is_valid(v):p[k]=Color(v)
   elif v is Color:p[k]=Color(v.r,v.g,v.b)
  elif k in FLAGS:
   if v is bool:p[k]=v
  elif (v is float or v is int) and is_finite(v):
   if k in LIST:p[k]=clampi(int(v),0,LIST[k].size()-1)
   if k=="age":p.age=clampi(int(v),6,78)
   if k=="height":p.height=clampi(int(v),108,190)
   if k=="seed":p.seed=clampi(int(v),1,999999)
 # Bare chest is a place-specific override, never a saved outdoor top.
 if p.top==8:p.top=0
 return derive(p)

static func shuffle_look(r,children=false):
 if children:
  var youth=preset(r.randi_range(13,14))
  set_age(youth,r.randi_range(6,17))
  youth.seed=r.randi_range(1,999999)
  youth.skin=Color(SKIN[r.randi_range(0,8)])
  youth.shirt=Color(CLOTH[r.randi_range(0,8)])
  youth.cloth=Color(CLOTH[r.randi_range(3,9)])
  for k in ["face","eyes","brow","nose","mouth","manner","habit","expression"]:
   youth[k]=r.randi_range(0,LIST[k].size()-1)
  return derive(youth)
 var p=preset([0,1,2,3,4,5,6,7,8,9,10,11,12,15,16,17,18,19][r.randi_range(0,17)])
 for k in ["habit","intensity","face","brow","eyes","nose","mouth","expression","manner","build","border"]:
  p[k]=r.randi_range(0,LIST[k].size()-1)
 p.age=r.randi_range(19,75)
 p.height=r.randi_range(156,189)
 p.hair=r.randi_range(5,8) if p.female else [0,1,2,3,4,8,9][r.randi_range(0,6)]
 p.beard=0 if p.female else r.randi_range(0,7)
 p.hair_color=Color(HAIR[r.randi_range(0,4)])
 p.skin=Color(SKIN[r.randi_range(0,8)])
 p.eye_color=Color(EYES[r.randi_range(0,5)])
 p.seed=r.randi_range(1,999999)
 return derive(p)
