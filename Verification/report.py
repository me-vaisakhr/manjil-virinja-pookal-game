import csv,collections,sys
rows=collections.defaultdict(list)
for r in csv.DictReader(open(sys.argv[1])):
 if int(r['out'])!=int(sys.argv[2] if len(sys.argv)>2 else 0):continue
 label=(r['vehicle'],r['probe'])
 if len(sys.argv)>3:label+=(r['surface'],)
 rows[label].append(r)
for label,rr in sorted(rows.items()):
 a=max(rr,key=lambda r:int(r['count']))
 print(' '.join(label),len(set(x['t'] for x in rr)),'poses',min(float(r['t']) for r in rr),max(float(r['t']) for r in rr),'worst',a['surface'],a['x'],a['y'],a['z'],'@',float(a['t']),int(a['count']))
