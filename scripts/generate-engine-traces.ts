// Optional fixture regeneration: bun run scripts/generate-engine-traces.ts
// Not used by the app or build.
import { plan, type Snapshot, type Ask, type Duel, type Done } from '../reference/engine.ts';
import { writeFileSync } from 'node:fs';
const traces: { name: string; snapshot: Snapshot; steps: { ask: Ask; winnerId: string | null }[]; result: Done }[] = [];
const choose = (truth: string[]) => (a: string,b: string) => truth.indexOf(a)<truth.indexOf(b)?a:b;
const rank = (ids: string[], goal: Snapshot['goal'] = 'full'): Snapshot => ({goal,phase:'rank',seedOrder:ids,order:[],pending:[],above:null,duels:[]});
function trace(name: string, start: Snapshot, pick: (a: string,b: string)=>string|null) {
  let s = {...start,duels:[...start.duels]};
  const steps: {ask: Ask;winnerId:string|null}[] = [];
  for(;;) {
    const p=plan(s);
    if(p.done) { traces.push({name,snapshot:start,steps,result:p.result}); return; }
    const winnerId=pick(p.ask.aId,p.ask.bId);
    const d: Duel={id:'d'+s.duels.length,aId:p.ask.aId,bId:p.ask.bId,winnerId,decisionMs:100,createdAt:s.duels.length};
    steps.push({ask:p.ask,winnerId});
    s.duels.push(d);
  }
}
const seed=['A','B','C','D','E','F','G'];
const truth=['G','C','A','E','D','B','F'];
trace('full uneven',rank(seed),choose(truth));
trace('top1 uneven',rank(seed,'top1'),choose(truth));
trace('podium uneven',rank(seed,'podium'),choose(truth));
trace('ties',rank(seed),(a,b)=>a==='A'&&b==='B'?null:choose(truth)(a,b));
trace('insert multiple',{...rank(seed),phase:'insert',order:truth,pending:['X','Y']},choose(['G','X','C','A','E','D','B','Y','F']));
trace('rematch',{...rank(seed),phase:'insert',order:truth.filter(x=>x!=='F'),pending:['F'],above:'A',duels:[{id:'m',aId:'F',bId:'A',winnerId:'F',decisionMs:100,createdAt:0}]},choose(['G','C','F','A','E','D','B']));
const result=traces.map(t=>({...t,snapshot:{...t.snapshot,duels:t.snapshot.duels.map(d=>({...d,mode:'classic',kind:'insert',round:0,voided:false}))}}));
writeFileSync('AlphaRankTests/engine-traces.json',JSON.stringify(result,null,2)+'\n');
