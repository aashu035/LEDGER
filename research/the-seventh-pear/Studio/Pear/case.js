/* Pure rehearsal model. The ordered actions are the only saved history.
   Untrusted records take the same guarded transitions as live input. */
(function (root) {
  'use strict';
  const first = () => ({
    at: 'cover', watched: false, mode: null, access: null, turns: 0,
    loads: 'bag', sleeve: true, observations: [], trace: false, caught: false,
    fine: 'pending', sworn: false, shawl: false, asked: false,
    decision: null, memories: [], friday: null, help: null, sponsor: null
  });
  function merchant(s) {
    if (!s.memories.length) return 'personal';
    return s.memories.length === 1 ? 'cold_efficient' : 'restored_but_changed';
  }
  function accounts(s) {
    const charged = s.fine === 'upheld' ? 8 : 0;
    const bill = 30 + charged;
    const paid = s.decision === 'sell' ? 36 : 0;
    const balance = 18 - 12 + paid - bill;
    return {bill, paid, retained: Math.max(balance, 0), owed: Math.max(-balance, 0),
      held: s.fine === 'suspended' ? 8 : 0};
  }
  function reading(s) {
    // Both loose loads weigh 600 g. The collar is attached to the right hanger.
    const bag = 600, standard = 600;
    const [left, right] = {bag:[bag,standard],reversed:[standard,bag],bare:[0,0]}[s.loads];
    return right + (s.sleeve ? 40 : 0) - left;
  }
  function evidence(s) {
    const has = (loads, fitted) => s.observations.some(o => o.loads === loads &&
      o.sleeve === fitted && o.delta === (fitted ? 40 : 0));
    if (has('bare', true) && has('bare', false)) return 'sleeve';
    if (has('bare', true) || has('reversed', true) || has('bag', false) ||
        has('reversed', false)) return 'bias';
    return 'unknown';
  }
  function moves(s) {
    const can = [];
    const offer = (id, title, detail = '') => can.push({id, title, detail});
    const proof = evidence(s);
    switch (s.at) {
      case 'cover': offer('begin', 'Enter Ledger Row'); break;
      case 'gift':
        offer('watch', 'Stay for the next customer');
        offer('work', 'Ask for the inspection notice');
        break;
      case 'queue': offer('work', 'Take the notice'); break;
      case 'notice':
        offer('public', 'Request a supervised weighing', 'Free access. The sleeve stays on.');
        offer('private', 'Slip behind the shutter', 'Two moves before the patrol returns.');
        offer('ask', 'Find Nessa, the scale mechanic');
        offer('waive', 'Let the charge stand', 'Dahl owes eight more marks.');
        break;
      case 'terms':
        offer('divert', 'Accept her diversion', 'Three moves. The officer will remember her.');
        offer('public', 'Keep it public');
        offer('private', 'Go in alone');
        break;
      case 'balance':
        if (s.loads !== 'bare') {
          offer('swap', 'Swap the loads');
          offer('empty', 'Empty both pans');
        } else offer('reload', 'Replace the loads');
        if (s.mode === 'private') offer('toggle', s.sleeve ? 'Lift the sleeve' : 'Refit the sleeve');
        if (!s.trace) offer('touch', 'Read the beam’s memory');
        offer('file', 'Leave for the hearing');
        break;
      case 'caught':
        offer('custody', 'Take the custody slip');
        break;
      case 'hearing':
        if (proof === 'sleeve' && !s.caught) offer('strike', 'Demonstrate the sleeve test', 'Strike the fine. Your name goes on the report.');
        if (proof !== 'unknown') offer('object', 'File a limited objection', 'Eight marks held for a retest. Leave the witness out.');
        if (s.trace && proof === 'unknown') offer('petition', 'Ask for a witnessed check', 'The beam remembers a second impact.');
        if (!s.sworn && s.access === 'divert') offer('testimony', 'Ask Nessa what she saw');
        offer('accept', 'Accept the eight-mark charge');
        break;
      case 'witness':
        offer('sign', 'Let her sign her own finding', 'Suspend the fine. Her name stays on the docket.');
        offer('protect', 'Leave her name off the page');
        break;
      case 'request':
        offer('listen', 'Let him finish');
        break;
      case 'choice':
        offer('terms', 'Read the terms aloud', 'Thirty-six marks for his grief.');
        offer('refuse', 'Refuse the sale', 'Ask for an extension. He loses his pitch for one market.');
        if (!s.asked) offer('why', '“Do you still want this?”');
        break;
      case 'confirm':
        offer('sell', 'Take the grief', 'Commit the sale. It cannot be undone here.');
        offer('defer', 'Put down the form', 'No sale. Request the extension instead.');
        break;
      case 'receipt':
        offer('return', 'Visit the market on Friday');
        offer('miss', 'Take the night shift instead', 'Miss the Friday queue.');
        break;
      case 'friday':
        if (s.friday === 'cold') {
          offer('cover', 'Give her your own mark', 'She can pay for a single pear.');
          offer('silent', 'Stay out of it');
        } else offer('share', 'Wait for the second bag');
        break;
      case 'aftermath':
        if (s.decision === 'sell') offer('patron', 'Meet the patron at the Exchange', 'Six weeks later');
        offer('close', 'Close the case');
        break;
      case 'offer':
        offer('restore', 'Accept the patron’s terms', 'Restore the grief. The patron takes Dahl’s best pitch for a year.');
        offer('reject', 'Decline the bargain');
        break;
      case 'later': offer('close', 'Close the case'); break;
      case 'end': break;
      default: throw new Error('Unknown scene');
    }
    return can;
  }
  function act(s, id) {
    if (!moves(s).some(m => m.id === id)) throw new Error('Action unavailable in this scene');
    const n = {...s};
    const observe = () => {
      const delta = reading(n);
      // Retain each distinct observation once. Repeated moves remain in the action history.
      if (!s.observations.some(o => o.loads===n.loads && o.sleeve===n.sleeve)) {
        n.observations = [...s.observations, {loads:n.loads, sleeve:n.sleeve, delta}];
      }
    };
    switch (id) {
      case 'begin': n.at='gift'; break;
      case 'watch': n.at='queue'; n.watched=true; break;
      case 'work': n.at='notice'; break;
      case 'ask': n.at='terms'; break;
      case 'public': case 'private': case 'divert':
        n.at='balance'; n.access=id; n.mode=id==='public'?'public':'private';
        n.turns = id==='public'?null:id==='divert'?3:2;
        observe(); break;
      case 'swap': case 'empty': case 'toggle': case 'reload': case 'touch':
        if (id==='swap') n.loads=s.loads==='bag'?'reversed':'bag';
        if (id==='empty') n.loads='bare';
        if (id==='reload') n.loads='bag';
        if (id==='toggle') n.sleeve=!s.sleeve;
        if (id==='touch') n.trace=true;
        else observe();
        if (s.mode==='private') {
          if (!s.turns) { n.caught=true; n.at='caught'; }
          else n.turns--;
        }
        break;
      case 'file': case 'custody': n.at='hearing'; break;
      case 'testimony': n.at='witness'; break;
      case 'protect': n.at='hearing'; n.sworn='declined'; break;
      case 'sign': case 'petition': case 'object': case 'strike': case 'accept': case 'waive':
        n.at='request';
        if (id==='sign') n.sworn='filed';
        n.fine = id==='strike'?'struck':['waive','accept'].includes(id)?'upheld':'suspended';
        break;
      case 'listen': n.at='choice'; n.shawl=true; break;
      case 'why': n.asked=true; break;
      case 'terms': n.at='confirm'; break;
      case 'refuse': case 'defer': case 'sell':
        n.at='receipt'; n.decision=id;
        if (id==='sell') n.memories=[{id:'m1',target_id:'npc.dahl_merchant',
          memory_tag:'grief.wife_death',weight_tier:'core',action:'extracted'}];
        break;
      case 'miss': n.friday='absent'; n.at='aftermath'; break;
      case 'return': n.at='friday'; n.friday=s.decision==='sell'?'cold':'warm'; break;
      case 'silent': case 'cover': case 'share': n.help=id; n.at='aftermath'; break;
      case 'patron': n.at='offer'; break;
      case 'restore': case 'reject':
        n.sponsor=id; n.at='later';
        if (id==='restore') n.memories=[...s.memories, {...s.memories[0],
          id:'m2',action:'bought_back',related_event_id:s.memories[0].id}];
        break;
      case 'close': n.at='end'; break;
    }
    return n;
  }
  function replay(ids) {
    if (!Array.isArray(ids)) throw new Error('Invalid rehearsal history');
    return ids.reduce(act, first());
  }
  const model = {first, moves, act, replay, accounts, reading, evidence, merchant,
    errand: s => s.shawl && !s.memories.length};
  if (typeof module !== 'undefined') module.exports = model;
  else root.Pear = model;
})(globalThis);
