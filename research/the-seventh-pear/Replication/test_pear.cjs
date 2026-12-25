// Explore every legal transition up to equivalence of readings and decision facts.
// The extra replay tests check history multiplicity and order outside that quotient.
const assert = require('node:assert/strict');
const P = require('../Studio/Pear/case.js');
const run = path => P.replay(path.split(' '));
const key = s => JSON.stringify({...s,observations:[...new Set(s.observations.map(o=>JSON.stringify(o)))].sort()});
const seen = new Set(), scenes = new Set(), outcomes = new Set();
let transitions=0, endings=0, catches=0;
const queue=[{s:P.first(),ids:[]}];
for (let i=0;i<queue.length;i++) {
  const {s,ids}=queue[i];
  if (seen.has(key(s))) continue;
  seen.add(key(s));
  scenes.add(s.at);
  assert.deepEqual(P.replay(ids),s);
  const moves = P.moves(s);
  assert.equal(new Set(moves.map(m=>m.id)).size,moves.length);
  assert.equal(moves.length===0,s.at==='end');
  assert.equal(s.memories.length,Number(s.decision==='sell')+Number(s.sponsor==='restore'));
  assert.equal(P.errand(s),ids.includes('listen')&&!ids.includes('sell'));
  assert.equal(s.caught, s.at==='caught'||ids.includes('custody'));
  if(s.caught) {assert.equal(s.mode,'private');catches++;}
  if(s.mode==='public') assert.equal(s.sleeve,true);
  if(s.sworn==='filed') assert.equal(s.access,'divert');
  if (s.fine==='struck') {
    assert.equal(s.caught,false);
    assert.ok(s.observations.some(o=>o.loads==='bare'&&o.sleeve&&o.delta===40));
    assert.ok(s.observations.some(o=>o.loads==='bare'&&!o.sleeve&&o.delta===0));
  }
  if(s.memories.length) {
    assert.ok(ids.indexOf('listen')<ids.indexOf('terms')&&ids.indexOf('terms')<ids.indexOf('sell'));
    assert.equal(s.memories[0].action,'extracted');
  }
  if(s.memories.length===2) {
    assert.ok(ids.indexOf('patron')>ids.indexOf('sell'));
    assert.equal(s.memories[1].related_event_id,s.memories[0].id);
    assert.equal(P.merchant(s),'restored_but_changed');
  }
  if(s.decision) {
    const a=P.accounts(s);
    assert.equal(a.retained-a.owed,18-12+(s.decision==='sell'?36:0)-30-(s.fine==='upheld'?8:0));
    assert.equal(a.held,s.fine==='suspended'?8:0);
    if(s.decision!=='sell') assert.equal(s.sponsor,null);
  }
  if (s.friday==='absent') assert.equal(s.help,null);
  if (s.at==='end') {
    endings++;
    outcomes.add([s.fine,s.decision,s.friday,s.help,s.sponsor].join('/'));
  }
  for (const {id} of moves) {
    if(id==='sell') assert.equal(s.at,'confirm');
    if(id==='restore') assert.equal(s.at,'offer');
    if(id==='toggle') assert.equal(s.mode,'private');
    if(id==='sign') assert.equal(s.at,'witness');
    const before=JSON.stringify(s);
    const next=P.act(s,id);
    assert.equal(JSON.stringify(s),before);
    queue.push({s:next,ids:[...ids,id]});
    transitions++;
  }
}
for (const path of [
  'sell','begin work public toggle','begin work public file strike','begin work waive listen sell',
  'begin work waive listen terms sell sell','begin work waive listen refuse miss patron',
  'begin work waive listen terms sell restore','begin work private file testimony',
  'begin work private empty toggle swap','begin work private toggle file strike',
  'begin work private empty toggle touch custody strike',
  'begin work waive listen terms sell miss patron restore restore','begin work private empty toggle file strike listen refuse return cover'
]) assert.throws(()=>run(path));
const resumed=run('begin work public '+('swap swap '.repeat(100))+'empty file object listen refuse return share close');
assert.deepEqual(resumed.observations.map(o=>o.loads),['bag','reversed','bare']);
assert.equal(P.errand(resumed),true);
assert.deepEqual(scenes,new Set('cover gift queue notice terms balance caught hearing witness request choice confirm receipt friday aftermath offer later end'.split(' ')));
assert.equal(outcomes.size,39);
console.log({reachable:seen.size, transitions, scenes:scenes.size, endings, distinctOutcomes:outcomes.size, statesAfterDetection:catches});
