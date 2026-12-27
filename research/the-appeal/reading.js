// Offline writer's tool. These are proposed case beats, separate from the Godot save.
const scenes = [
  ['Who pulls the lever?', 'I pull it', 'The clerk does'],
  ['What reaches the baths?', 'Named impression', 'Rubbing only', 'Orra’s tracing'],
  ['How do you stop the sale?', 'Bid with my seal', 'Slip below', 'Raise every hand'],
  ['Who has the names?', 'Orra’s cashbox', 'Publish the roll', 'Keep only totals'],
  ['How does Tev get out?', 'Signal at the bar', 'Service lift', 'Take the summons', 'Leave him alone'],
  ['At the luncheon', 'Ask in private', 'Expose the clause', 'Copy the charter'],
  ['What leaves the foundry?', 'Save the worker', 'Lift both by cradle', 'Take the die first', 'Lose both'],
  ['Where does the directive go?', 'Sound the bell', 'File quietly'],
  ['Will Tev speak?', 'Take his testimony', 'Keep him out of it'],
  ['Do you use the clerk’s signature?', 'Ask him to sign', 'Protect him'],
  ['Where does the proof land?', 'Overprint the edition', 'Seal a packet', 'The Fence takes it']
];

function readCase(choices, extras) {
  const [lever, wax, bid, roll, rescue, lunch, fire, well, ask, sign, press] = choices;
  const [hat, shop, parcel, seat, meal, porter, repair, visit, caught] = extras.map(Boolean);
  const usedCradle = fire === 1 && porter;
  const hurt = fire === 2 || fire === 3;
  const die = usedCradle || fire === 2;
  const alert = lunch === 1;
  const recognised = bid === 0 || rescue === 2 || repair;
  const testimony = ask === 0 && (rescue < 2 || (rescue === 2 && visit) ||
      (rescue === 3 && (!hurt || shop || repair)));
  const warrant = !(rescue === 2 && visit);
  const signed = wax === 0 && sign === 0;
  // The dated repair bill or the live two-knock test accompanies the comparison.
  const evidence = signed || testimony || lunch === 0 || die;
  const copy = caught && !parcel && press === 0 ? 1 : press;
  const live = evidence && copy !== 2;
  const warned = well === 0;
  const outcome = warned ? (live && roll !== 2 ? 'A' : 'B') : (live ? 'C' : 'D');
  const restored = outcome === 'C' && roll === 0;
  const effects = [
    lever === 0 ? 'Imara stamped another false hearing by freeing the coat.' : 'The clerk’s print survives on the fresh slip.',
    hat ? 'The retired clerk shows you the dirty pane.' : 'Find the reflection unassisted.',
    roll === 1 ? 'Two families were evicted when the names appeared.' : roll === 0 ? 'Orra can put names to the numbers.' : 'Only totals survived.',
    die ? 'The die carries the serial stamp.' : 'The master die melted.',
    hurt ? 'The worker will not sign.' : 'The worker still has her ring.',
    seat ? 'The dressing makes it back to the baths.' : 'The dispensary seat stayed reserved.',
    warned ? 'Your seal identifies the theft. The ward gains an hour.' : 'The office accepted the order. The appeal hour is gone.',
    testimony ? 'Tev testified in person.' : 'Only the dated bill speaks for Tev.',
    !warrant ? 'You traded your warrant.' : warned ? 'The theft bars official inspection.' : 'The warrant permits an inspection.',
    alert ? 'Two guards wait at the press.' : 'The lunch stayed quiet.',
    recognised ? 'A guard knows your seal.' : 'The guard has no sample of your seal.',
    signed ? 'The clerk signed.' : 'No signature from the clerk.',
    evidence ? 'The old strike is authenticated.' : 'The bad date alone fails to identify its source.',
    caught && press === 0 ? (parcel ? 'The printer rescued the public edition.' : 'Caught. You salvaged a private packet.') : 'The print floor recorded your decision.',
    copy === 0 ? 'The Thursday stock is gone.' : 'Thursday’s certificates survived.',
    meal ? 'Nessa’s pencil saves a pen fee.' : 'The clerk adds the pen fee.',
    restored ? 'Orra buys back her skill. She still asks for a second pair of eyes.' : 'Orra holds the hook while someone else fixes it.'
  ];
  return {outcome, effects, evidence, testimony, copy, restored, hurt};
}

if (typeof module !== 'undefined') module.exports = {scenes, readCase};
