"""Read-only dimensions for LEDGER revision 35. Run with the .glb path as the sole argument. Does not launch the game."""
import sys,struct,json,pathlib,math
b=pathlib.Path(sys.argv[1]).read_bytes()
assert b[:4]==b'glTF'
g=json.loads(b[20:20+struct.unpack('<I',b[12:16])[0]])
names={n['name']:n for n in g['nodes']}
def bounds(key):
 n=names[key]
 assert g['nodes'].index(n) in g['scenes'][0]['nodes'] and not {'matrix','rotation'}.intersection(n)
 pts=[g['accessors'][p['attributes']['POSITION']] for p in g['meshes'][n['mesh']]['primitives']]
 return [[round(fn(a[edge][i]*n.get('scale',[1]*3)[i]+n.get('translation',[0]*3)[i] for a in pts),3) for i in range(3)] for fn,edge in [(min,'min'),(max,'max')]]
print('nodes',len(g['nodes']),'meshes',len(g['meshes']))
for k in ['DahlMarker','Dahl_StallCounter','Dahl_StallPillar_-58.0','Dahl_StallBase','AssessorHall_Forecourt','AssessmentChamber_Floor','PlayerStart','MemoryExchange_West','AssessmentChamber_ExtractionPlinth','VaultGate_Door','Block_0','Block_5','WestCorridor_SouthGuideR','Central_Plaza']:
 print(k,bounds(k))
for a,b in [('PlayerStart','AssessmentChamber_ExtractionPlinth'),('AssessmentChamber_ExtractionPlinth','DahlMarker'),('DahlMarker','MemoryExchange_West'),('DahlMarker','VaultGate_Door')]:
 print(a,b,'planar centre distance only',round(math.dist(names[a]['translation'][::2],names[b]['translation'][::2]),2))
