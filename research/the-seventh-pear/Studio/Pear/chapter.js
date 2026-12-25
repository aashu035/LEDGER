(function () {
  'use strict';
  const $ = id => document.getElementById(id);
  const key = 'LEDGER.study.pear.v1';
  const book = $('book');
  const decisions = new Set(['sell','restore','refuse','defer','waive']);
  let history = [], state = Pear.first(), writable = true, invalid = false;
  try {
    const raw = sessionStorage.getItem(key);
    if (raw !== null) {
      const saved = JSON.parse(raw);
      state = Pear.replay(saved);
      history = saved;
    }
  } catch (err) {
    writable = false;
    invalid = err.name !== 'SecurityError';
  }
  function persist() {
    if (!writable) return;
    try { sessionStorage.setItem(key, JSON.stringify(history)); }
    catch { writable = false; }
  }

  // Environmental Foley only. Audio is opt-in and never needed for a clue.
  let ctx, rain, noise, sound = false;
  function toggleSound() {
    try {
      if (!ctx) {
        ctx = new AudioContext();
        noise = ctx.createBuffer(1, 4 * ctx.sampleRate, ctx.sampleRate);
        const samples = noise.getChannelData(0);
        for (let i=0; i<samples.length; i++) samples[i] = Math.random()*2-1;
        const src = ctx.createBufferSource(), filter = ctx.createBiquadFilter();
        src.buffer = noise; src.loop = true; filter.type = 'lowpass';
        filter.frequency.value = 2150;
        rain = ctx.createGain(); rain.gain.value = 0.075;
        src.connect(filter).connect(rain).connect(ctx.destination);
        src.start();
      }
      sound = !sound;
      if (sound) ctx.resume(); else ctx.suspend();
      $('sound').setAttribute('aria-pressed', String(sound));
      $('sound').querySelector('span').textContent = sound ? 'Sound on' : 'Sound off';
      $('slash').style.display = sound ? 'none' : '';
    } catch { $('sound').hidden=true; }
  }
  function foley(id) {
    if (!sound) return;
    const brass = ['empty','reload','swap','toggle'].includes(id);
    const stamp = ['sell','restore','sign','strike','accept','refuse','defer'].includes(id);
    const src=ctx.createBufferSource(), filter=ctx.createBiquadFilter(), env=ctx.createGain();
    const t=ctx.currentTime;
    src.buffer=noise;
    filter.type='bandpass';
    filter.frequency.value=brass ? 3150 : stamp ? 215 : 1050;
    filter.Q.value=brass?15:1;
    env.gain.setValueAtTime(brass?0.6:stamp?0.85:0.11,t);
    env.gain.exponentialRampToValueAtTime(.0001,t+(brass ? .38 : .19));
    src.connect(filter).connect(env).connect(ctx.destination);
    src.start(t); src.stop(t+.4);
  }
  $('sound').onclick=toggleSound;
  document.addEventListener('visibilitychange',()=>{
    if (sound) { if(document.hidden) ctx.suspend(); else ctx.resume(); }
  });

  function node(tag, text, cls) {
    const n=document.createElement(tag);
    n.textContent=text;
    if (cls) n.className=cls;
    return n;
  }
  function sheet(rows) {
    const dl=document.createElement('dl');
    for (const [label, value] of rows) {
      const row=document.createElement('div');
      row.append(node('dt',label),node('dd',value));
      dl.append(row);
    }
    return dl;
  }
  function ticket() {
    const a=Pear.accounts(state);
    return sheet([
      ['Till','18'],['Porter’s wages','−12'],
      ['Sale of grief',a.paid?'+36':'—'],['Debt','−30'],
      ['Fine',state.fine==='upheld'?'−8':a.held?'8 pending':'struck'],
      a.owed?['Deferred',a.owed]:['Balance',a.retained]
    ]);
  }
  const loadNames={bag:'Bag left · Standard right',reversed:'Standard left · Bag right',bare:'Empty pans'};
  function bench() {
    const d=Pear.reading(state), angle=d?7.7:0;
    const dx=176*Math.cos(angle*Math.PI/180), dy=176*Math.sin(angle*Math.PI/180);
    $('beam').setAttribute('transform','rotate('+angle+' 290 82)');
    $('lp').setAttribute('transform','translate('+(290-dx)+' '+(82-dy)+')');
    $('rp').setAttribute('transform','translate('+(290+dx)+' '+(82+dy)+')');
    const bagLeft=state.loads==='bag';
    for (const [part,tag,bag] of [['left','ll',bagLeft],['right','rr',!bagLeft]]) {
      $(part).setAttribute('href',bag?'#b':'#w');
      $(part).style.display=state.loads==='bare'?'none':'';
      $(tag).textContent=state.loads==='bare'?'EMPTY':bag?'BAG':'STANDARD';
    }
    $('fitting').style.display=state.sleeve?'':'none';
    $('level').textContent=d?'Right low · 40 g':'Level · 0 g';
    $('loadInfo').textContent=loadNames[state.loads]+' · Sleeve '+(state.sleeve?'on':'off');
  }
  function showBook() {
    const b=$('bookText');
    b.replaceChildren();
    const section = t=>b.append(node('h3',t));
    const note = t=>b.append(node('p',t));
    section('Ledger Row  /  Dahl');
    note('You are Imara, a licensed Assessor. A person in debt can sell a memory to the city. The owner loses more than the ability to tell the story.');
    if (state.watched) note('A girl counted eleven marks. Six pears cost twelve on Tuesday.');
    if (state.observations.length) {
      section('Scale record');
      b.append(sheet(state.observations.map(o=>[loadNames[o.loads]+(o.sleeve?'':' · No sleeve'),o.delta?'Right 40 g':'Level'])));
      if (state.trace) note('The beam registered a second impulse on the right hanger. No face.');
      if (state.at==='balance') note('Compare the same arrangement twice. Change one thing at a time. Leaving costs no move.');
      if (state.caught) note('Custody slip issued for the balance. The patrol recorded your licence.');
      if (state.access==='divert') note('The officer met Nessa at the posting board.');
    }
    if (state.fine!=='pending') {
      section('Charge  /  '+state.fine);
      if(state.sworn==='filed') note('Nessa signed the calibration under her own name. Her invoice is under review.');
      if(state.fine==='struck') note('Imara signed the objection. Eight marks removed.');
      if(state.fine==='suspended') note('Eight marks pending a retest. No finding about who loaded the scale.');
    }
    if(Pear.errand(state)) {
      section('Personal request');
      note('Fetch the grey shawl, folded on the bed at Dahl’s house. Watch the banister.');
    }
    if(state.decision) {
      section('Tuesday’s account');
      b.append(ticket());
      if(state.memories.length) {
        section('Vault entries');
        note('01   /   Grief at the death of his wife. Core memory extracted.');
        if(state.memories.length===2) note('02   /   Returned under patronage. Linked to entry 01. A year’s use of the corner pitch transferred.');
      } else note('Extension filed. The porter has been paid. Dahl gives up his pitch for one market.');
    }
    if(state.friday==='absent') note('Friday  /  On duty at the Hall. No first-hand account.');
    if(state.help==='cover') note('Friday  /  You put down one mark of your own.');
    if(state.at==='end') {
      section('Case closed');
      note(state.sponsor==='restore'?'Dahl remembers the loss and the time without it.':
        state.decision==='sell'?'The memory is still in the vault.':'No memory entered the vault.');
    }
    section('About this rehearsal');
    b.append(node('p','An illustrated story proposal. No connection to your game save. Save record exports only the choices, observations and projected outcome of this run.','muted'));
    b.append(node('p',writable?'This tab remembers your place across a reload. Closing it may discard the run.':'This run lives in memory only. A reload will lose progress.','muted'));
    $('check').hidden=true;
    book.showModal();
    book.scrollTop=0;
  }
  $('open').onclick=showBook;
  $('dismiss').onclick=()=>book.close();
  $('restart').onclick=()=>{$('check').hidden=false;$('keep').focus();};
  $('keep').onclick=()=>{$('check').hidden=true;$('restart').focus();};
  $('reset').onclick=()=>{
    history=[]; state=Pear.first(); invalid=false; writable=true; persist();
    book.close(); draw();
  };
  $('export').onclick=()=>{
    const record={version:1, actions:history, readings:state.observations,
      hearing:state.fine, extractedAndReturned:state.memories, merchant:Pear.merchant(state),
      custody:state.caught, friday:state.friday, accounts:state.decision?Pear.accounts(state):null};
    const url=URL.createObjectURL(new Blob([JSON.stringify(record,null,2)],{type:'application/json'}));
    const a=document.createElement('a'); a.href=url; a.download='ledger-pear-record.json'; a.click();
    setTimeout(()=>URL.revokeObjectURL(url),1000);
  };
  function choose(move, previous, click) {
    if (previous!==state || book.open || document.hidden) return;
    if (decisions.has(move.id) && click.detail>1) {
      $('spoken').textContent='Repeated input ignored. Select again to confirm.';
      return;
    }
    const next=Pear.act(state,move.id);
    history.push(move.id); state=next;
    persist(); draw(previous.at===state.at?move.id:null);
    foley(move.id);
  }
  function button(box, move, index, handler) {
    const btn=node('button','');
    btn.dataset.id=move.id;
    const marker=node('span',String(index+1).padStart(2,'0'),'marker');
    marker.setAttribute('aria-hidden','true');
    const label=node('span',move.title,'choice');
    if(move.detail) label.append(node('small',move.detail));
    const arrow=node('span','→','arrow');arrow.setAttribute('aria-hidden','true');
    btn.append(marker,label,arrow);
    // Ignore the second half of a fast double tap through an irreversible choice.
    if (decisions.has(move.id)) {
      btn.disabled=true;
      setTimeout(()=>{btn.disabled=false;},400);
    }
    btn.onclick=handler; box.append(btn);
  }
  function draw(same) {
    const snapshot=state;
    const page=scene(state,history.at(-1));
    document.body.dataset.at=state.at;
    for(const img of $('backdrop').children) img.classList.toggle('visible',img.id===page.art);
    $('place').textContent=page.where;
    $('time').textContent=page.when;
    $('label').textContent=page.label;
    $('title').textContent=page.title;
    if(state.at==='cover') $('title').replaceChildren('The Seventh ',node('i','Pear'));
    $('narrative').replaceChildren();
    for (const line of page.lines) {
      const p=document.createElement('p');
      if (Array.isArray(line)) p.append(node('span',line[0],'name'),node('span','“'+line[1]+'”','speech'));
      else p.textContent=line;
      $('narrative').append(p);
    }
    $('hint').textContent=page.caption;
    $('status').textContent=invalid?'Unreadable record preserved · Temporary run':
      !writable?'Temporary run · Reload loses progress':
      state.at==='cover'?'An interactive field study':state.at==='balance' && state.mode==='private'?'The patrol moves only when you do':'Saved in this tab';
    $('instrument').hidden=state.at!=='balance';
    $('ticket').hidden=state.at!=='receipt';
    if (state.at==='balance') bench();
    if (state.at==='receipt') $('ticket').replaceChildren(node('h3','Ledger Row  /  Marks'),ticket());
    const box=$('actions'); box.replaceChildren();
    Pear.moves(state).forEach((move,i)=>button(box,move,i,e=>choose(move,snapshot,e)));
    if(state.at==='end') {
      button(box,{id:'review',title:'Review the record'},0,showBook);
      button(box,{id:'new',title:'Try another route'},1,()=>{showBook();$('restart').click();});
    }
    if(same) {
      const next=box.querySelector('[data-id="'+same+'"]') || box.querySelector('button');
      next.focus({preventScroll:true});
      $('spoken').textContent=[page.lines.flat().join(' '),page.caption,state.at==='balance'?$('level').textContent+' '+$('loadInfo').textContent:''].join(' ');
    } else {
      $('title').focus({preventScroll:true}); window.scrollTo(0,0);
    }
  }
  document.addEventListener('keydown',e=>{
    if (e.repeat && (e.key==='Enter'||e.key===' ')) e.preventDefault();
  });
  draw();
})();
