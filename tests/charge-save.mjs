import assert from 'node:assert/strict';
import {inspect,removeReports} from '../docs/charge-save.js';

const report=(id,fee)=>({kind:'Vehicle damage',day:1,id,fee,x:17.72,z:-8.1,surrendered:true,reported:true});
const c1=report(7,12), c2=report(8,12), c3=report(9,20);
const lookalike={cases:[c2],incidents:{cases:[c1]}};
const current={x:1,z:2,bike_x:3,bike_z:4,day:2,mins:1022,cash:23,
  extra:lookalike,jobs:[],flags:{text:'{"incidents":{"cases":[]}}',quote:'},\\"]\n'},
  incidents:{paid:12,next:13,cases:[c1,c2,c3],recovery:{hours:3},grace:4},
  inventory:{keys:2},seed:'bigint'};
for (const spacing of [0,2]) {
 const raw=JSON.stringify(current,null,spacing).replace('"bigint"','90071992547409991');
 const clean=removeReports(raw,[8]);
 const result=JSON.parse(clean);
 assert.deepEqual(inspect(clean).cases,[c1,c3]);
 assert.equal(result.incidents.next,13);
 assert.equal(result.incidents.paid,12);
 assert.equal(result.cash,23);
 assert.deepEqual(result.extra,lookalike);
 assert.ok(clean.includes('90071992547409991'));
 assert.deepEqual(inspect(removeReports(raw,[9,7])).cases,[c2]);
 assert.deepEqual(inspect(removeReports(raw,[9,8,7])).cases,[]);
 assert.throws(()=>removeReports(clean,[8]));
 for (const ids of [[7,7],[],[22],['7'],[7,8,55]]) assert.throws(()=>removeReports(raw,ids));
}
const malformed=structuredClone(current);
malformed.incidents.cases[1].id=7;
assert.throws(()=>removeReports(JSON.stringify(malformed),[7]));
assert.throws(()=>inspect('{"incidents":{"cases":[]}}'));
console.log('PASS targeted repairs, distinct incidents, large integers, malformed and stale selections');
