#!/usr/bin/env python3
"""Read two Git snapshots, suggest relevant Stitch skills and isolate changed signals."""
import argparse
import re
import subprocess

# Paths in this table are trusted. Never interpolate filenames or source text into CI markup.
ROUTES = {
    "product-excellence": r"/(scenes|ui)/|godot/shift/after_hours|project\.godot|field_trial",
    "accessibility": r"hud|ui/|\.tscn|project\.godot|player|godot/shift/after_hours|field_trial|foley|^godot/.*input",
    "competitor-parity": r"research/|benchmark|competitor",
    "ci": r"^\.github/|tests|checks|run_.*ps1|export_presets|project\.godot",
    "code-health": r"\.gd$|\.py$|\.ps1$",
    "khadabal": r"^godot/|^stitch/checks/|^run_tests|\.mp4$",
    "capture": r"capture|screen\.gd|field_route|recording|movie|\.(mp4|webm|avi)$",
    "character": r"/(?:[^/]*_)?hand[_.]|skin|imara|rig\.gd|character|groom|(?:^|[/_-])hair|facial|skeleton|blend_shape",
    "geometry": r"\.(glb|gltf|obj|fbx|blend)(\.import)?$|mesh|lod[_.0-9]|vault\.gd|construct\.gd|table\.gd|/hand\.res$",
    "materials": r"finishes|surface_fields|(?:metal|weave|skin|memory)\.gdshader|material|roughness|albedo|normal_map|(?:^|[/_-])orm\.",
    "lighting": r"(?:^|[/_-])light|environment|vault\.gd|(?:sky|fog)\.|exposure|grading|\.hdri?$|\.exr$",
    "animation": r"animat|\.anim$|motion|hand_(rig|pivots)|ambush|construct|skeleton|retarget|cloth|ragdoll",
    "effects": r"particles?|vfx|effects|(?:^|[/_-])(?:rain|blood|smoke|spark|water|dust|weather)[._/]",
    "environment": r"district|vault\.gd|terrain|landscape|biome|foliage|vegetation|spline|scatter|procedural",
    "streaming": r"streaming|world_partition|chunk_loader|cell_loader|world_cell|resource_loader|terrain_chunk",
    "ai": r"/ai/|perception|sentry|ambush|patrol|companion|behavior_tree|behaviour_tree|utility_ai|goap|navigation_agent",
    "rendering": r"\.gdshader|\.glb|\.res$|/art/|(?:^|[/_-])light|finishes|vault|environment|table\.gd",
    "world": r"vault|district|field_trial|player|dahl|controller|audio|foley|\.tscn|\.glb",
    "play": r"ambush|construct|wager|inspection|field_trial|prototypes/|case\.gd",
    "story": r"dialogue|case\.gd|narrative|research/|dahl|npc_rules",
    "integrity": r"ledger_core|autoload|npc_rules|dialogue|case\.gd|dahl|sentry|ambush",
    "production": r"^godot/.*(?:\.glb|\.gltf|\.gdshader|\.tscn|\.res|\.tres|project\.godot)$",
    "performance": r"\.glb|\.gdshader|\.res$|vault|table\.gd|project\.godot|field_trial",
}
PROBES = {
    "production": "Name the player action, constraints, least-cost alternative and rejection test.",
    "geometry": "Compare the grazing silhouette, pivot and collision proxy at gameplay scale.",
    "materials": "Track one scratch relative to a rivet as the prop and camera turn separately.",
    "lighting": "Hold exposure fixed. Compare the objective in shadow, backlight and motion.",
    "animation": "Measure prop drift and compare contact, game commit and release ticks.",
    "effects": "Turn away during a burst and check bounds, occlusion and cleanup on return.",
    "environment": "Reverse the route. Verify landmark visibility, seams and walkable clearance.",
    "streaming": "Reverse at a cell edge and check late callbacks, collision and persistent state.",
    "ai": "Keep range fixed. Compare perception and action before and after occlusion.",
    "khadabal": "Change one input on a winning route. Check the earliest different state.",
    "product-excellence": "Try a second input while the target or screen is changing.",
    "capture": "Trace the winning input back to player-visible information.",
    "world": "Keep distance fixed and compare exposed versus occluded interaction.",
    "integrity": "Compare the event count and the projected state after a refusal.",
    "play": "Try winning without reading the cue, then recover from a late input.",
    "character": "Track the thumb, four finger chains and prop contact across adjacent frames.",
    "rendering": "Compare a fixed detail during a camera orbit and while the prop rotates.",
    "accessibility": "Repeat the changed action with sound off and keyboard alone.",
    "performance": "Compare cold and warm frame times on identical input.",
    "story": "Skip an earlier clue and revisit the witness after a changed outcome.",
    "competitor-parity": "Verify the same player decision with local and external evidence.",
    "ci": "Verify exact tested SHA and ensure a missing result fails the job.",
    "code-health": "Trace a changed call through cancellation and scene reload.",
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


# Inspect changed source terms, even in a generically named file. This is a
# suggestion only. Comments and deleted code cannot prove a runtime failure.
TERMS = {
    "geometry": r"\b(?:BoxMesh|ArrayMesh|SurfaceTool|CylinderMesh|TorusMesh|MeshDataTool|SphereMesh)\b",
    "materials": r"\b(?:ROUGHNESS|METALLIC|NORMAL_MAP|ANISOTROPY|SPECULAR|ALBEDO|source_color)\b",
    "character": r"\b(?:Skeleton3D|Skin|set_blend_shape_value|set_bone_pose_rotation)\b",
    "animation": r"\b(?:AnimationTree|AnimationPlayer|SkeletonModifier3D|set_bone_pose_rotation|SkeletonIK3D|PhysicalBone3D)\b",
    "lighting": r"\b(?:DirectionalLight3D|OmniLight3D|SpotLight3D|WorldEnvironment|LightmapGI|ReflectionProbe|tonemap_mode|fog_enabled)\b",
    "effects": r"\b(?:GPUParticles3D|CPUParticles3D|ParticleProcessMaterial|GPUParticlesCollisionBox3D|decals?)\b",
    "environment": r"\b(?:FastNoiseLite|Path3D|Curve3D|GridMap)\b",
    "streaming": r"\b(?:load_threaded_request|load_threaded_get|load_threaded_get_status|unload_cell|stream_cell)\b",
    "ai": r"\b(?:NavigationAgent3D|NavigationServer3D|NavigationLink3D|perception|last_known_position)\b",
    "performance": r"\b(?:MultiMesh|MultiMeshInstance3D|visibility_range_end|OccluderInstance3D)\b",
}


def source_skills(base, head):
    if not base:
        return []
    diff = git("diff", "--no-ext-diff", "--no-textconv", "-U0", base, head, "--",
               "godot/*.gd", "godot/*.tscn", "godot/*.gdshader", "godot/*.tres")
    edits = [line[1:].strip() for line in diff.splitlines()
             if line.startswith(("+", "-")) and not line.startswith(("+++", "---"))]
    code = "\n".join(s for s in edits if not s.startswith(("#", "//", ";")))
    return [name for name, pattern in TERMS.items() if re.search(pattern, code)]


def route(files, source=()):
    # Keep skill names, tooling and retired handoff material out of gameplay routing.
    files = {f for f in files if not (f.startswith("stitch/") and f.endswith(".md"))}
    review = set(source)
    for name, pattern in ROUTES.items():
        for f in files:
            if f.startswith(("stitch/", ".github/")) and name not in ("ci", "code-health", "khadabal"):
                continue
            if f.startswith("LEDGER_handoff/"):
                continue
            if re.search(pattern, f, re.I):
                review.add(name)
                break
    if review.intersection(TERMS):
        review.add("production")
    return [name for name in ROUTES if name in review]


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
    source = source_skills(base, head)
    skills = route(changed, source)
    lines = ["## LEDGER review", "", f"Head `{head}`  ", f"Base `{base or 'initial inventory'}`  ",
             f"Entry points present — {modes or 'unknown'}. Verify the selected mode.",
             "", f"{len(changed)} paths in scope. Read-only routing and static signals only.",
             "No Godot run, Stitch sync or automatic task changes.", "",
             "### Relevant skills", ""]
    if "production" in skills:
        lines += ["Use the production brief to choose **one** primary check. "
                  "Add a second only to isolate a cross-system cause. Skip unrelated entries. "
                  "For each visual pass attach matched before and after frames and a regression view. "
                  "See `stitch/checks/vault_views.gd` for the Field Trial.", ""]
    if source:
        lines += ["Changed source terms point to " + ", ".join(source) + ".", ""]
    lines += [f"- `ledger-{s}.md` — {PROBES[s]}" for s in skills] or ["No matching paths."]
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
