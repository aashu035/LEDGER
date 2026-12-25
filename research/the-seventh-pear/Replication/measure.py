"""Read eight public graph snapshots and print aggregate diagnostics. Python 3.9+.

Run: python measure.py > results.csv
No installation required. Download immutable source CSVs to memory only.
Source (CC BY-NC-SA 4.0) Andrew Beveridge, Game of Thrones character interaction networks.
https://github.com/mathbeveridge/gameofthrones/tree/068e0af18cc6b71e064472e34da1aa5c27c9de8d
Aggregate transformations: unordered edge grouping, interaction and continuity counts.
"""
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
import csv
from itertools import combinations
import sys
from urllib.request import urlopen

ROOT = 'https://raw.githubusercontent.com/mathbeveridge/gameofthrones/068e0af18cc6b71e064472e34da1aa5c27c9de8d/data/'
def rows(name):
    data = urlopen(ROOT + name, timeout=30).read()
    return list(csv.DictReader(data.decode('utf-8-sig').splitlines()))

def load(s):
    nodes = {n['Id'] for n in rows(f'got-s{s}-nodes.csv')}
    raw = rows(f'got-s{s}-edges.csv')
    edges = Counter()
    for r in raw:
        a, b = sorted((r['Source'], r['Target']))
        assert a != b and r['Season']==str(s) and int(r['Weight'])>0
        edges[(a,b)] += int(r['Weight'])
    assert {a for ab in edges for a in ab} == nodes
    assert len(raw)-len(edges) == int(s in (5,6))
    return nodes,edges

def analyse(snapshots):
    prior = set()
    for i, ((old,before),(new,after)) in enumerate(zip(snapshots,snapshots[1:]),1):
        recurring = before.keys() & after.keys()
        candidates = set(combinations(sorted(old & new),2))
        eligible = before.keys() & candidates
        added = after.keys()-before.keys()
        low = {e for e in eligible if before[e]<=3}
        frequent = {e for e in eligible if before[e]>=10}
        count = dict(
            previous_pairs=len(before),previous_both_return=len(eligible),
            returning_pairs=len(recurring),current_pairs=len(after),
            nonprevious_pairs=len(added),rejoined_after_gap=len(added & prior),
            current_weight=sum(after.values()),
            recurring_weight=sum(after[e] for e in recurring),
            previous_2to3=len(low),low_returned=len(low & recurring),
            previous_10plus=len(frequent),tenplus_returned=len(frequent & recurring),
            new_links_both_previous=len(added & candidates))
        yield str(i)+'-'+str(i+1), count
        prior.update(before)

if __name__ == '__main__':
    with ThreadPoolExecutor(4) as workers:
        snapshots = list(workers.map(load, range(1,9)))
    results = list(analyse(snapshots))
    writer = csv.writer(sys.stdout,lineterminator='\n')
    writer.writerow(['transition', *results[0][1]])
    pooled = Counter()
    for name, counts in results:
        writer.writerow([name, *counts.values()])
        pooled.update(counts)
    writer.writerow(['pooled', *[pooled[key] for key in results[0][1]]])
