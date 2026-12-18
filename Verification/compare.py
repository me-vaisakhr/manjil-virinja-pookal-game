import csv,sys,collections
files=sys.argv[1:]
for fn in files:
 groups=collections.defaultdict(set)
 for r in csv.DictReader(open(fn)):
  kind=r['vehicle']
  part=r['probe'].strip("LR")
  cat={'arms':'upper','fore':'distal','hands':'distal','knees':'shins'}.get(part,part)
  groups[kind,cat].add((r['out'],r['t']))
 print(fn)
 for kind in sorted(set(k for k,p in groups)):
  print(kind,*(k+'='+str(len(groups[(kind,k)])) for k in ['head','torso','upper','distal','legs','shins']))
