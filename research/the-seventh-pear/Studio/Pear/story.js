/* A separate writing proposal for a first-person rehearsal. */
function scene(s, last) {
  const {accounts, evidence, merchant} = Pear;
  const q = accounts(s);
  const proof = evidence(s);
  const sold = s.decision === 'sell';
  const place = 'Ledger Row';
  const answer = {upheld:'Fine upheld', suspended:'Fine suspended', struck:'Fine struck'}[s.fine];
  const start = s.watched ? 'The girl from Tuesday' : 'A girl with eleven marks';
  const tally = q.retained ? q.retained+' left in the drawer' : q.owed+' marks carried forward';
  const plate = (art, where, when, label, title, lines, caption='') =>
    ({art,where,when,label,title,lines,caption});
  switch(s.at) {
    case 'cover': return plate('market',place,'City of Arrears','A case for Imara','The Seventh Pear',
      ['A man wants to sell you the worst day of his life. First, he’d like to know if you’re any good with a set of scales.']);
    case 'gift': return plate('market',place,'Tuesday • 08.10','At the fruit stall','For the walk home',
      ['You’re Imara. The city pays you to collect memories from people in debt.',
       'A woman counts out her last twelve marks for six pears. Dahl turns a bruise toward his palm and slips her a seventh.',
       ['Woman','You’ll go broke.'],['Dahl','I’ve been going broke since March. It’s a long way.']]);
    case 'queue': return plate('market',place,'Tuesday • 08.12','Second in line','Eleven marks',
      ['The next customer tips eleven marks into her palm. She counts them once, checks the board and counts them again.',
       ['Dahl','I can do you five loose, love.'],['Girl','There’s six of us.'],
       'She closes her fist. An inspector shoulders past her carrying a sealed bag.']);
    case 'notice': return plate('market',place,'Tuesday • 08.16','Public weights office','Forty grams short',
      [['Inspector','Six hundred on the label. Five sixty on the beam. Eight marks for selling short.'],
       'The inspector seals the balance behind a shutter. Dahl has eighteen in the till. Twelve belong to his porter.',
       ['Dahl','That’s my mark on the bag. It isn’t my scale.']]);
    case 'terms': return plate('hearing','Weights office','Tuesday • 08.20','Nessa  /  Scale mechanic','One extra move',
      [['Nessa','I can make that bastard count every serial number on the wall. Buys you one more turn at his bench.'],
       'She folds an unpaid invoice into quarters.',
       ['Nessa','He’ll remember my face. If I’m taking that risk I want a chance to put my own name on the repair.']]);
    case 'balance': {
      const edge = s.mode === 'private';
      const warning = !edge ? 'The clerk watches. No time limit. The sleeve is sealed.'
        : s.turns === 0 ? 'Leave now. One more move puts the scale in custody. You’ll only be able to request a retest.'
        : s.turns === 1 ? 'Keys scrape the rail. One safe move left.'
        : s.turns+' safe moves before the patrol sees you.';
      const message = {
        swap: 'Only the loose loads moved. Did the low side follow the bag?',
        empty: 'Both pans are empty. The hangers are still attached.',
        reload: 'Bag on the left. Certified weight on the right.',
        toggle: s.sleeve ? 'The brass sleeve is back on the hanger.' : 'The sleeve comes free. The loose loads stayed put.',
        touch: 'The beam remembers resting level. A second impulse reached the right hanger. It has no memory of a face.'
      }[last] || 'Sealed bag on the left. Certified 600 g weight on the right. A brass sleeve circles the right hanger.';
      return plate('bench','Inspection bay','Tuesday • 08.25',edge?'Inside the shutter':'Supervised retest',
        'The city measure',[message],warning);
    }
    case 'caught': return plate('hearing','Inspection bay','Tuesday • 08.28','Access incident','Caught at the beam',
      [['Officer','Keep your hand exactly where it is.'],
       (last==='touch'?'The beam remembers a second impact. ':s.sleeve?'The right pan settles low. ':'The beam settles level. ')+'The clerk takes custody. Your readings survive, but the instrument will be locked away during the hearing.',
       s.access==='divert'?'He adds that Nessa kept him at the posting board. He never saw her touch the scale.':'He can testify to your presence. He saw nobody else.']);
    case 'hearing': {
      const finding = s.caught ? 'The weight is in custody. You can ask for a retest, but you can’t demonstrate the fault here.'
        : proof==='sleeve' ? 'On empty pans the sleeve alone accounts for forty grams. The clerk can repeat your test.'
        : proof==='bias' ? 'The reading calls the instrument into question. The exact fault is still open.'
        : s.trace ? 'A second impact is reason to ask for a check. It gives you no name.'
        : 'A single reading can’t tell a bad scale from a light bag.';
      return plate('hearing','Weights office','Tuesday • 08.40','Hearing  /  No. 187','The wrong question',
        [s.sworn==='declined'?'Nessa pockets the invoice. You turn back to the instrument.':
          s.caught?'The inspector lines up your custody slip with the charge against Dahl.':'The inspector turns the page before the clerk can finish writing.',
        ['Inspector',s.mode==='private'?'Who let an Assessor behind the shutter?':'Who let a mechanic near a certified instrument?'],
        ['Nessa','There it goes. The fucking subject.'], finding]);
    }
    case 'witness': return plate('hearing','Weights office','Tuesday • 08.42','Contractor’s statement','In her own name',
      [['Nessa','I tested it empty this morning. It sat right down on that side. I saw no one fit anything. That’s all I’ll sign.'],
       'The clerk accepted a man’s stamp from the same licensing class five minutes ago. Now he wants a white guarantor.',
       ['Nessa','He can pay one if he likes. I’ve already done the work. Put it in the public book.']]);
    case 'request': return plate('market',place,'Tuesday • 09.05',answer,'A favour first',
      [s.sworn==='filed'?'Nessa signs the public register. The clerk sets aside her invoice for review.':s.fine==='struck'?'The clerk strikes out eight marks. He files the objection under your name.':s.fine==='suspended'?'The clerk sets eight marks aside for a second weighing.':'The city adds eight marks to tomorrow’s bill.',
       ['Dahl','My wife ran this stall before me. I still turn to ask her where the—'],
       'He reaches for another bag. There’s one already in his hand.']);
    case 'choice': return plate('market',place,'Tuesday • 09.06','Dahl  /  Private assessment','The grey shawl',
      [s.asked?['Dahl','I’ve been thinking about it for eleven months. You’ve been here twenty minutes.']:
        ['Dahl','Her grey shawl’s at the house. Folded on the bed. Could you fetch it? I can’t get past the door.'],
       s.asked ? ['Imara','And if I get the shawl?'] : 'With wages paid, he’s still '+q.owed+' marks short.'+(q.held?' Eight more await a retest.':''),
       ['Dahl',s.asked?'Wear it down the stairs. The banister catches.':'The clerk says grief lifts out clean. Like a splinter. Can you do that?']]);
    case 'confirm': return plate('imara','Private assessment','Tuesday • 09.08','Consent  /  Core memory','Thirty-six marks',
      [['Imara','You’ll be paid for the grief of losing her. I can’t promise what else you’ll stop doing. Buying it back costs more than you have.'],
       ['Dahl','I understand. Yes. Take it.'],
       'Your hand is still clear of his. The clerk waits.']);
    case 'receipt': return plate('bench',place,'Tuesday • 09.10','Disbursement  /  No. 187',sold?'Paid in full':'One more market',
      [sold?'Dahl folds his spare shirt and fills the newly empty shelf with paper bags.':'Dahl pays six toward the debt. To buy time he gives up his pitch for one market.',
       ['Dahl',sold?'Next, please.':s.decision==='refuse'?'You’re the first one in this place who wouldn’t buy something.':'I’ll be round the corner on Friday. Bring it there if you can.']],
       tally);
    case 'friday': return plate(sold?'night':'market',place,'Friday • 17.15','Three days later',sold?'One short':'Two bags of three',
      sold?[start+' walks off with six pears. Dahl has dropped the price to eleven. The woman behind her pays twelve and gets one mark back.',
        ['Woman','And one for the walk?'],['Dahl','It’s two for a single. You’re one short.'],
        'A bruised pear rests by his elbow.']:
        [start+' is studying the board. Six still costs twelve. The stall has moved round the corner.',
         ['Woman','Do me a favour. Bag mine up in threes.'], 'Dahl reaches for a second bag.']);
    case 'aftermath': {
      const line = {
        silent:'The bruised pear goes into the cooking tray. She puts the coin inside her glove. He serves the next person.',
        cover:'Your coin makes two. The woman waits for Dahl to turn the bruise away. He doesn’t. She does it herself.',
        share:'The woman gives one bag to the girl. Dahl slips her a seventh pear. Outside the awning she breaks it in half.'
      }[s.help];
      return plate(s.friday==='absent'?'imara':sold?'night':'market',s.friday==='absent'?'Assessor Hall':place,'Friday • 17.20',
        s.friday==='absent'?'Night duty':'At the kerb',s.friday==='absent'?'A shift elsewhere':'The walk home',
        [line || 'You spend the evening at the Hall. The daily sheet tells you the price of six pears. It says nothing about the people in the queue.',
         sold?'At the Exchange a wealthy client buys back a memory between appointments. The clerk offers to introduce you to him.':
         ['Dahl','If you go by the house, the key’s in the flour tin.']]);
    }
    case 'offer': return plate('imara','Memory Exchange','Six weeks later','Private patronage','A year of frontage',
      ['Dahl’s grief is priced well beyond his means. A patron will redeem it in exchange for a year’s use of the corner pitch for his nephew.',
       ['Dahl','I’ve seen the terms. A year I can do. I’d like to remember what I was paying you to forget.'],
       'The clerk opens a new line beneath the original sale.']);
    case 'later': {
      if (s.sponsor==='reject') return plate('night',place,'Seven weeks later','The offer lapses','Business as usual',
        ['The corner pitch is still his. He has put the loose fruit into paper sleeves, two marks printed on each.',
         ['Dahl','You’re standing like you expect something from me.']]);
      const witnessed = s.friday==='cold';
      return plate('market',place,'Seven weeks later','Redemption recorded','What comes back',
        [witnessed?'At the side stall the woman has thirteen marks ready. He reaches for the extra pear. She has paid for it before he can offer.':
         'At the side stall, Dahl slips the woman an extra pear. You weren’t there on Friday. You can’t tell how long she’s been waiting for him to do that.',
         ['Dahl',witnessed?'I used to give you that.':'I remember her again. The days in between are a different matter.'],
         witnessed?['Woman','You used to.']:'His folded shirt is back under the counter.']);
    }
    case 'end': return plate(merchant(s)==='cold_efficient'?'night':'market',place,'Case closed',
      'End of field study','What stayed with you?',
      ['Before opening the record, tell someone who gained, who paid and what you would do differently.'],
      'You can leave here. There is no reward for another run.');
    default: throw new Error('No scene');
  }
}
