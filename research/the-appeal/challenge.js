// Run with node research/the-appeal/challenge.js
const assert = require('node:assert/strict');
const {readCase} = require('./reading');
const counts = {A:0, B:0, C:0, D:0};
for (let bits = 0; bits < 256; bits++) {
  let [well, named, ask, leak, shop, signed, saved, caught] = Array.from({length:8}, (_,i) => (bits >> i) & 1);
  for (const roll of [0,1,2]) for (const press of [0,1,2]) {
    const action = [1, named ? 0 : 2, 1, roll, 3, leak ? 0 : 1, saved ? 0 : 3, well, ask, signed ? 0 : 1, press];
    const extras = [false,shop,false,false,false,false,false,false,caught];
    const run = readCase(action, extras);
    counts[run.outcome]++;
    assert.equal(run.testimony, !ask && Boolean(shop || saved));
    if (run.outcome === 'A') assert.ok(!well && roll !== 2 && press !== 2 && run.evidence);
    if (press === 2) assert.equal(run.outcome, well ? 'D' : 'B');
    if (run.restored) assert.ok(roll === 0 && well && run.outcome === 'C');
    assert.equal(run.copy,caught && press === 0 ? 1 : press);
    const changed = [...extras];
    changed[0] = changed[3] = changed[4] = true;
    assert.equal(readCase(action,changed).outcome,run.outcome);
  }
}
assert.ok(Object.values(counts).every(n => n > 0));
const noProof = [0,2,1,0,2,2,0,0,0,1,1];
const flags = Array(9).fill(false);
assert.equal(readCase(noProof,flags).outcome,'B');
flags[7] = true;
assert.equal(readCase(noProof,flags).outcome,'A');
noProof[7] = 1;
assert.equal(readCase(noProof,flags).restored,true);
console.log('Draft combinations checked', counts);
