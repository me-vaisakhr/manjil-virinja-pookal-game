extends SceneTree
const Memory=preload("res://village_memory.gd")
const CHILD="school/2"
const AMMA="home/12/0"
const FRIEND="home/17/1"
const NEIGHBOUR="home/7/0"
var failures=0

func check(ok,label):
 if ok:return
 printerr("FAIL ",label)
 failures+=1

func round_trip(s):
 var restored=Memory.new()
 restored.restore(JSON.parse_string(JSON.stringify(s.snapshot())))
 return restored

func _initialize():
 var s=Memory.new()
 check(s.id_for_member({},{"pupil":2})==CHILD,"stable pupil ID")
 check(not s.contact(CHILD,CHILD,1,300,"school"),"meeting oneself")
 check(not s.contact(CHILD,"",1,300,"break"),"missing identity")
 check(s.contact(AMMA,CHILD,1,400,"meal"),"first breakfast")
 check(not s.contact(CHILD,AMMA,1,430,"chat"),"same pair, different order")
 check(s.affinity(CHILD,AMMA)==1 and s.affinity(AMMA,CHILD)==1,"symmetric bond")
 check(s.remember(CHILD,"tutored",1,582.5),"homework remembered")
 check(not s.contact(CHILD,AMMA,1,563,"company"),"news before it happened")
 check(s.contact(CHILD,AMMA,1,600,"company"),"new firsthand news")
 var first={"source":CHILD,"via":CHILD,"event":"tutored","stamp":2022}
 check(s.news(AMMA,1)==first and s.affinity(CHILD,AMMA)==1,"one bond increment")
 check(s.news(FRIEND,1).is_empty(),"no distant knowledge")
 check(s.trust(CHILD)==2 and s.trust(AMMA)==0 and s.when(AMMA,"tutored")==-1,"hearsay changed player standing")
 s=round_trip(s)
 check(s.news(AMMA,1)==first and not s.contact(AMMA,CHILD,1,601,"meal"),"duplicate after reload")
 s.contact(AMMA,FRIEND,1,601,"chat")
 check(s.news(FRIEND,1).is_empty(),"instant relay")
 s.contact(AMMA,FRIEND,1,650,"chat")
 check(s.news(FRIEND,1).is_empty(),"passing acquaintance relayed story")
 check(s.contact(FRIEND,AMMA,2,538,"break"),"friend met again")
 var report=s.news(FRIEND,2)
 check(report.get("source")==CHILD and report.get("via")==AMMA and report.get("stamp")==2022,"friend provenance")
 report.clear()
 s=round_trip(s)
 check(s.news(FRIEND,1).is_empty() and s.news(FRIEND,2).get("via")==AMMA,"news crosses save without leaking backwards")
 s.contact(FRIEND,NEIGHBOUR,2,670,"meal")
 check(s.news(NEIGHBOUR,2).is_empty(),"third relay")
 check(s.news(FRIEND,3).get("event")=="tutored" and s.news(FRIEND,4).is_empty(),"story expired by original date")
 check(s.remember(CHILD,"disrupted",2,680),"classroom incident")
 check(s.contact(AMMA,CHILD,2,697,"meal"),"second breakfast")
 check(s.contact(AMMA,FRIEND,2,721,"company"),"new story on same day")
 check(s.news(FRIEND,2).get("event")=="disrupted" and s.trust(FRIEND)==0,"classroom news is indirect")
 check(s.news(CHILD,2).is_empty(),"story echoed to originator")
 check(not s.contact(FRIEND,AMMA,1,800,"meal"),"rewound clock")
 var saved=s.snapshot()
 saved["@pairs"].clear()
 check(s.affinity(AMMA,CHILD)==2,"snapshot alias")

 s=Memory.new()
 check(not s.contact(CHILD,AMMA,1,200,"apology"),"forgiveness without disagreement")
 check(s.contact(CHILD,AMMA,1,300,"school"),"first greeting")
 check(s.contact(CHILD,AMMA,1,301,"disagreement"),"real disagreement")
 check(not s.contact(AMMA,CHILD,1,302,"disagreement") and s.affinity(AMMA,CHILD)==-1,"same conflict repeated")
 check(not s.contact(CHILD,AMMA,1,303,"company"),"no immediate recovery")
 s=round_trip(s)
 check(s.contact(AMMA,CHILD,1,304,"apology") and s.affinity(CHILD,AMMA)==0,"make amends")
 check(not s.contact(CHILD,AMMA,1,305,"apology"),"apology repeated")
 for day in range(2,6):s.contact(CHILD,AMMA,day,300,"disagreement")
 check(s.affinity(CHILD,AMMA)==-3,"minimum affinity")
 for day in range(6,19):s.contact(CHILD,AMMA,day,300,"company")
 check(s.affinity(CHILD,AMMA)==5,"gradual recovery and upper limit")
 for i in 40:s.contact(AMMA,"other/%d"%i,19,400,"chat")
 check(s.bonds[AMMA].size()==s.CIRCLE and s.affinity(CHILD,AMMA)==5,"bounded circle protects friends")
 check(s.contact(AMMA,FRIEND,20,401,"chat") and s.affinity(AMMA,"other/0")==0 and s.affinity("other/0",AMMA)==0,"weakest tie replaced symmetrically")
 s.restore({CHILD:{"trust":2,"tutored":2022.0}})
 check(s.bonds.is_empty() and s.trust(CHILD)==2 and s.when(CHILD,"tutored")==2022,"legacy save")
 s.restore({"@pairs":[null,[1,2,3],"invalid",[AMMA,CHILD,98,5,0]],"@stories":[[AMMA,CHILD,CHILD,"tutored",2,9]]})
 check(s.bonds.is_empty() and s.news(AMMA,0).is_empty(),"invalid entries and fabricated source")
 print("Relationship, provenance, persistence and limits failures ",failures)
 quit(int(failures>0))
