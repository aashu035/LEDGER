"""Verify the player-evidence notes with Python 3.10+ and no dependencies.

From this directory run python verify.py > verified.tsv to refetch the pinned
public archives. Alternatively pass the two local files as positional arguments
in RDR2, GTAV order. No user IDs, names or review text are printed or saved.
The digest pins each entire archive, not the correctness of any interpretation.
"""
from pathlib import Path
import collections, hashlib, json, re, sys, urllib.request

SOURCES = (
    ("https://raw.githubusercontent.com/EllieLockhart/Metacritic---Rotten-Tomatoes-Controversial-Reviews-Dataset/03ad55f9625c28942854552fbfef10407ad6e91e/csv/red_read_redemption_2_reviews.csv",
     "f84c5887e21bea11cd5f84421b7f86018cab0f66bc974203afc936e25210536f"),
    ("https://raw.githubusercontent.com/mulhod/steam_reviews/c2153bf75b683fb86101398744d3ab83954ba6f3/data/Grand_Theft_Auto_V.jsonlines",
     "0673e61ea23de3d2779b38d48089bf1a20db2f354456a738f079b56d68ea5988"),
)

# Short locating terms only. Each note was also read and checked manually.
R = {79656:"wagon footprint mud", 77745:"shops remembered", 77470:"greet antagonize",
     76734:"greet shooting", 79678:"brushing realism", 78131:"brushing maintaining",
     79846:"horse brushing", 78521:"hours grateful", 77016:"masks recognizing",
     79992:"remember chore", 77295:"campfire stories songs", 79331:"ride conversations",
     79077:"brushing coffee", 79214:"heist brushing", 79965:"footprint mud"}
G = {774:"pedestrians phone", 315:"wetter lightning signage", 690:"tennis skydiving",
     852:"objectives friends", 2113:"passive golf", 322:"slurs stereotypes",
     2417:"satirization misogynist", 12323:"racism minority", 12800:"advertisements benches"}

def fetch(i):
    url, expected = SOURCES[i]
    if len(sys.argv)==3:
        b=Path(sys.argv[i+1]).read_bytes()
    elif len(sys.argv)==1:
        with urllib.request.urlopen(url,timeout=60) as src:
            b=src.read()
    else:
        raise SystemExit("Usage: python verify.py [RDR2.csv GTA.jsonlines]")
    if hashlib.sha256(b).hexdigest()!=expected:
        raise ValueError("Archive contents changed. Check source before using IDs.")
    return b.decode('utf-8-sig')

def red_dead(s):
    # A naive CSV reader drops legitimate IDs when a review contains a bare CR.
    # Anchor to the record signature and the final language tag. No text export.
    starts = list(re.finditer(r'(?m)^(\d+),RDR2,(\d{4}-\d\d-\d\d),(\d+),',s))
    out={}
    languages=collections.Counter()
    ids=set()
    for i,m in enumerate(starts):
        end=starts[i+1].start() if i+1<len(starts) else len(s)
        body,flag=s[m.end():end].rstrip().rsplit(',',1)
        idx,date,score=m.groups()
        if idx in ids or flag not in ['true','false'] or not 0<=int(score)<=10:
            raise ValueError('Unexpected structure')
        ids.add(idx)
        languages[flag]+=1
        if flag=='true':
            out[int(idx)] = (date,score,body.strip('"').replace('\\,',',').replace('\\"','"'))
    if len(starts)!=3722 or languages!={'true':2962,'false':760}:
        raise ValueError('Unexpected row counts')
    return out

def gta(s):
    out={}
    links=set()
    for line,row in enumerate(s.splitlines(),1):
        obj=json.loads(row)
        links.add(obj['review_url'])
        out[line]=(obj['date_posted'],obj['rating'],obj['review'])
    if (len(out),len(links))!=(13349,11271):
        raise ValueError('Unexpected GTA V counts')
    return out

def audit(tag,rows,ids,patterns):
    for i,keys in ids.items():
        date,score,body=rows[i]
        if not all(t in body.lower() for t in keys.split()):
            raise ValueError(f'Unexpected record {tag} {i}')
        print(tag, i, date, score, 'located',sep='\t')
    # Descriptive text counts, not counts of people, opinion or sentiment.
    unique={re.sub(r'\s+',' ',r[2]).strip().casefold() for r in rows.values()}
    unique.discard('')
    print(tag, 'records',len(rows),'distinct normalized texts',len(unique),sep='\t')
    for name,rx in patterns.items():
        hits=sum(bool(re.search(rx,s)) for s in unique)
        print(tag, 'keyword',name,hits,len(unique),sep='\t')

if __name__=='__main__':
    audit('RDR2',red_dead(fetch(0)),R,{
        'footprint(s)':r'\bfootprints?\b',
        'brush/brushing':r'\bbrush(?:ing)?\b',
        'campfire(s)':r'\bcampfires?\b',
        'greet/greeting/antagonize':r'\b(?:greet(?:ing)?|antagoni[sz]e)\b'})
    audit('GTA V',gta(fetch(1)),G,{
        'tennis/golf':r'\b(?:tennis|golf)\b',
        'satire/satirical':r'\b(?:satire|satirical)\b',
        'billboard(s)/radio':r'\b(?:billboards?|radio)\b',
        'pedestrian(s)':r'\bpedestrians?\b'})
