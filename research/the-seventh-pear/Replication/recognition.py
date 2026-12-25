"""Reproduce the RDR2 recognition screen. Run beside verify.py with its arguments.

The codes are a human reading of windows, not a classifier or a vote count.
Only IDs and aggregate information leave the parser.
"""
import re
from verify import fetch, red_dead

MEMORY = re.compile(r'\b(?:remember(?:s|ed|ing)?|recogni[zs](?:e[ds]?|ing)|forget(?:s|ting)?|forgot(?:ten)?|memor(?:y|ies))\b')
SOCIAL = re.compile(r'\b(?:npc[s]?|people|villagers?|citizens?|characters?|towns?(?:folk)?|strangers?|witness(?:es)?|shop(?:keepers?|s)?|sheriffs?|police|lawmen|lawman|vendor[s]?|locals?|pedestrians?|guy[s]?|gang|camp|merchant[s]?|store[s]?)\b')
CODES = {
    'action_recalled': [76326,77723,77745,77998,78521,79992],
    'identity_disputed': [77016,78990,79078,79724],
    'disguise_matters': [79761,78071],
}
LABELS = {i:code for code,ids in CODES.items() for i in ids}

def select(rows):
    seen = set()
    hits = {}
    for i,(_,_,text) in rows.items():
        text=re.sub(r'\s+', ' ',text).strip().casefold()
        if not text or text in seen:
            continue
        seen.add(text)
        windows=[]
        for match in MEMORY.finditer(text):
            fragment=text[max(0,match.start()-110):match.end()+110]
            if SOCIAL.search(fragment):
                windows.append(fragment)
        if windows:
            hits[i]=windows
    assert len(seen)==2924 and len(hits)==55
    assert sum(map(len,hits.values()))==67
    assert LABELS.keys() <= hits.keys()
    return hits

if __name__=='__main__':
    hits=select(red_dead(fetch(0)))
    print('record_id','windows','local_code',sep='\t')
    for i,windows in sorted(hits.items()):
        print(i,len(windows),LABELS.get(i,'out_of_scope'),sep='\t')
