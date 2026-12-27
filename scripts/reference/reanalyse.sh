#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
# Recompute the published frontiers from the published per-run summaries (make reanalyse) and check
# that every value is the same. The summaries are unpacked into runs/reanalysis/<stage>/, never
# into reference-results/.
#
#   scripts/reference/reanalyse.sh [stage-a stage-b stage-c]
set -euo pipefail
REPO=$(cd "$(dirname "$0")/../.." && pwd)
cd "$REPO"
stages=("$@")
[[ ${#stages[@]} -eq 0 ]] && stages=(stage-a stage-b stage-c)
status=0
for st in "${stages[@]}"; do
  ref=reference-results/$st
  out=runs/reanalysis/$st
  echo "== $st"
  rm -rf "$out" && mkdir -p "$out"
  tar -xJf "$ref/runs.tar.xz" -C "$out"
  cp "$ref/plan.toml" "$out/"
  sim/vnapctl -q frontier "$out" > /dev/null
  scripts/reference/verify_reference.py "$ref/frontier.json" "$out/frontier.json" || status=1
done
exit $status
