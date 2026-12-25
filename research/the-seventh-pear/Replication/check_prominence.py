"""Descriptive sensitivity analysis on eight TV graphs.

Source and adapted tabulation under CC BY-NC-SA 4.0.
Credit Andrew Beveridge, https://github.com/mathbeveridge/gameofthrones
Source rights and methods at https://creativecommons.org/licenses/by-nc-sa/4.0/
Invoke with no arguments to read pinned public files, or supply a local data path.
"""
from collections import Counter
from csv import DictReader
from pathlib import Path
from sys import argv
from urllib.request import urlopen

BASE = "https://raw.githubusercontent.com/mathbeveridge/gameofthrones/068e0af18cc6b71e064472e34da1aa5c27c9de8d/data/"
graphs = []
totals = Counter()
for season in range(1, 9):
    filename = f"got-s{season}-edges.csv"
    data = ((Path(argv[1]) / filename).read_bytes() if len(argv) > 1
            else urlopen(BASE + filename, timeout=30).read())
    pairs = Counter()
    for row in DictReader(data.decode("utf-8-sig").splitlines()):
        key = tuple(sorted((row["Source"], row["Target"])))
        weight = int(row["Weight"])
        pairs[key] += weight
        for person in key:
            totals[person] += weight
    graphs.append(pairs)

print("removed,transitions_showing_pattern,recurring_pairs,all_pairs,recurring_weight,all_weight")
for n in (0, 1, 3, 5, 10, 20):
    remove = set(dict(totals.most_common(n)))
    same = total_pairs = total_weight = return_pairs = return_weight = 0
    for previous, current in zip(graphs, graphs[1:]):
        remain = {k:w for k,w in current.items() if not remove.intersection(k)}
        old = {k:w for k,w in remain.items() if k in previous}
        total_pairs += len(remain)
        total_weight += sum(remain.values())
        return_pairs += len(old)
        return_weight += sum(old.values())
        same += len(old) * sum(remain.values()) < sum(old.values()) * len(remain)
    print(n, same, return_pairs, total_pairs, return_weight, total_weight, sep=",")
