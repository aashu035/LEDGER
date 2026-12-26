#!/usr/bin/env python3
"""Read two Git snapshots, suggest relevant Stitch skills and isolate changed signals."""
import argparse
import re
import subprocess

# Paths in this table are trusted. Never interpolate filenames or source text into CI markup.
ROUTES = {
    "product-excellence": r"/(scenes|ui)/|after_hours|project\.godot|field_trial",
    "accessibility": r"hud|ui/|\.tscn|project\.godot|player|after_hours|field_trial|foley|input",
    "competitor-parity": r"research/|benchmark|competitor",
    "ci": r"^\.github/|tests|checks|run_.*ps1|export_presets|project\.godot",
    "code-health": r"\.gd$|\.py$|\.ps1$",
    "khadabal": r"^godot/|^run_tests|\.mp4$",
    "capture": r"capture|screen\.gd|field_route|recording|movie|\.(mp4|webm|avi)$",
    "character": r"hand|skin|imara|rig\.gd|/art/|character|\.glb$",
    "rendering": r"\.gdshader|\.glb|\.res$|/art/|light|finishes|vault|environment|table\.gd",
    "world": r"vault|district|field_trial|player|dahl|controller|audio|foley|\.tscn|\.glb",
    "play": r"ambush|construct|wager|inspection|field_trial|prototypes/|case\.gd",
    "story": r"dialogue|case\.gd|narrative|research/|dahl|npc_rules",
    "integrity": r"ledger_core|autoload|npc_rules|dialogue|case\.gd|dahl|sentry|ambush",
    "performance": r"\.glb|\.gdshader|\.res$|vault|table\.gd|project\.godot|field_trial",
}
# A disappearing pattern calls for a retest. It never resolves a finding automatically.
RULES = {
    "district/dahl/dialogue": ("scenes/dahl.gd", r"show_dialogue\(lines\[0\]\)",
        "Can a player reach the shawl request before the sale? Compare all authored lines."),
    "district/dahl/consent": ("scenes/dahl.gd", r"LedgerService\.extract\(",
        "Trace the E handler through preview, cancel and repeated input in a scratch build."),
    "after-hours/terms/resume": ("shift/after_hours.gd", r"^\s*guard\s*=\s*0\.22\s*$",
        "Compare 0.30 s acceptance with and without pause. Run after_hours_input.gd."),
    "after-hours/recording/answers": ("shift/checks/capture.gd",
        r"ui\.game\.(?:deal\.answer\(|leak\b|fight\.side\b)",
        "Label privileged input selection. Replay a loss and recovery without an answer key."),
    "after-hours/tests/guard": ("shift/checks/screen.gd", r"ui\.guard\s*=\s*0\b",
        "Retest natural input timing before claiming end-to-end coverage."),
}
MODES = {
    "district": "godot/scenes/district.tscn",
    "after-hours": "godot/shift/after_hours.tscn",
    "field-trial": "godot/shift/field_trial.tscn",
    "economy": "godot/prototypes/assessment_economy/project.godot",
    "fear": "godot/prototypes/ledger_fear/project.godot",
}


def git(*args):
    return subprocess.check_output(["git", *args]).decode("utf-8", "replace")


def resolve(ref):
    return git("rev-parse", "--verify", "--end-of-options", ref + "^{commit}").strip()


def paths(commit):
    return set(git("ls-tree", "-rz", "--name-only", commit).split("\0")) - {""}


def route(files):
    return [name for name, pattern in ROUTES.items()
            if any(re.search(pattern, f, re.I) for f in files)]


def signals(commit, tree):
    result = {}
    for key, (name, pattern, _) in RULES.items():
        path = "godot/" + name
        if path not in tree:
            continue
        source = git("show", commit + ":" + path)
        hits = [i for i, line in enumerate(source.splitlines(), 1)
                if not line.lstrip().startswith("#") and re.search(pattern, line)]
        if hits:
            result[key] = hits
    return result


def report(base, head):
    head = resolve(head)
    tree = paths(head)
    before = {}
    if base:
        base = resolve(base)
        before = signals(base, paths(base))
        changed = set(git("diff", "--name-only", "-z", "--no-renames", base, head, "--").split("\0")) - {""}
    else:
        changed = tree
    now = signals(head, tree)
    modes = ", ".join(name for name, f in MODES.items() if f in tree)
    skills = route(changed)
    lines = ["## LEDGER review", "", f"Head `{head}`  ", f"Base `{base or 'initial inventory'}`  ",
             f"Entry points present — {modes or 'unknown'}. Verify the selected mode.",
             "", f"{len(changed)} paths in scope. Read-only routing and static signals only.",
             "No Godot run, Stitch sync or automatic task changes.", "",
             "### Relevant skills", ""]
    lines += [f"- `ledger-{s}.md`" for s in skills] or ["No matching paths."]
    lines.extend(["", "### Review candidates", ""])
    count = 0
    for key, (path, _, hint) in RULES.items():
        if key not in now and key not in before:
            continue
        if now.get(key) and before.get(key) and len(now[key]) == len(before[key]):
            continue
        count += 1
        if key not in now:
            label = "Signal absent at head. Retest or check removal"
        elif key in before:
            label = "Occurrence count changed. Check existing task"
        else:
            label = "New signal" if base else "Baseline signal"
        refs = ", ".join(f"`godot/{path}:{n}`" for n in (now.get(key) or before[key]))
        revision = "head" if key in now else "base"
        lines.append(f"- **{label}** · `{key}` ({revision} {refs}). {hint}")
    if not count:
        lines.append("No signal changes. Inspect the routed diff for behavior outside these patterns.")
    lines.extend(["", "Match existing Tasks and Activity by mode, object and behavior. "
                  "Check unchanged signals in modified code manually. A pattern cannot prove a bug or a fix."])
    return "\n".join(lines)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--head", default="HEAD")
    parser.add_argument("--base", help="previous reviewed commit, omitted for an inventory")
    args = parser.parse_args()
    print(report(args.base, args.head))
