"""A local reading of the first brush or brushing in 33 distinct texts.
Use Python 3.10+ alongside verify.py. Supports the same local-file arguments.
This exports record IDs, local codes and matching windows, no text.
"""
import re,verify,collections
groups={
'burden':[77290,79846,79847,77685,77933,78131,78711,79161,79214,79360,79635,79879,79938,79956,79984,78716,79154,79162],
'interest':[79678,78352,79077,78710],
'mixed_or_context':[80007,78991,79180,79537,79831,78173],
'access':[79364],
'redesign':[80018],
'off_topic':[79998,78755,79974]}
codes={j:k for k,ids in groups.items() for j in ids}
assert len(codes)==sum(map(len,groups.values()))==33
seen=set()
hits={}
for i,(_,score,raw) in verify.red_dead(verify.fetch(0)).items():
 s=re.sub(r'\s+',' ',raw).strip().casefold()
 m=re.search(r'\bbrush(?:ing)?\b',s)
 if m and s not in seen:
  hits[i]=(s,m,score)
  seen.add(s)
assert hits.keys()==codes.keys()
print("record_id\tgame_score\tlocal_code\tfirst_same_window")
for width in [50,75,100]:
 windows={}
 for i,(s,m,score) in hits.items():
  key=s[max(0,m.start()-width):m.end()+width]
  owner=windows.setdefault(key,i)
  assert codes[owner]==codes[i]
  if width==75: print(i,score,codes[i],owner,sep='\t')
 print('# radius',width,'unique windows',len(windows),dict(collections.Counter(codes[i] for i in windows.values())))
