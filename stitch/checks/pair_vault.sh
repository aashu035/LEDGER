#!/usr/bin/env bash
# Run in the repository root with a graphical display. Writes only to scratch.
set -euo pipefail
base=$(git rev-parse --verify "${1:?supply the baseline revision}^{commit}")
head=$(git rev-parse --verify HEAD)
fixture="$PWD/stitch/checks/vault_views.gd"
work=$(mktemp -d)
export HOME="$work" XDG_DATA_HOME="$work/data" XDG_CACHE_HOME="$work/cache" XDG_CONFIG_HOME="$work/config"
export LIBGL_ALWAYS_SOFTWARE=1
out="$work/pairs"
mkdir "$out"
printf 'Left %s\nRight %s\nStaged 960x540, attack side +1, gate raised in exit view.\n' "$base" "$head" | tee "$out/revisions.txt"
capture() {
  local dir="$work/$1"
  mkdir "$dir"
  git archive "$2" godot | tar -x -C "$dir"
  timeout 120 godot --headless --path "$dir/godot" --import > "$dir/import.log" 2>&1 || { tail -40 "$dir/import.log"; return 1; }
  timeout 150 godot --path "$dir/godot" --audio-driver Dummy --resolution 960x540 \
    --script "$fixture" -- --after-hours --ledger-test "--$1" 2>&1 | tee "$dir/render.log"
  if grep -q 'ERROR:' "$dir/render.log"; then return 1; fi
  grep 'visible draws' "$dir/render.log" >> "$out/revisions.txt"
}
capture before "$base"
capture after "$head"
for view in spawn oblique gate close flank entry exit; do
  frame="$XDG_DATA_HOME/godot/app_userdata/LEDGER/test_tmp/views/$view-pair.png"
  test -s "$frame"
  cp "$frame" "$out"
done
echo "Inspect paired frames in $out"
if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
  echo "pairs=$out" >> "$GITHUB_OUTPUT"
  printf '### Vault frames ready for visual review\n\nLeft `%s` · right `%s`. Download **vault-views** and inspect all seven pairs. Capture success only checks the evidence is present.\n' "$base" "$head" >> "$GITHUB_STEP_SUMMARY"
fi
