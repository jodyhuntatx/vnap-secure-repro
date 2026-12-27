#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""MANIFEST.tsv of a sweep directory: one line per run with its condition, policy, seed, station
image, run ID and start time (UTC), from each run's sweep-run.json and run.json.

  scripts/reference/make_manifest.py SWEEP_DIR > MANIFEST.tsv"""

import json
import os
import sys
from datetime import datetime, timezone


def main(root):
    rows = []
    for dirpath, _, files in os.walk(root):
        if "sweep-run.json" not in files:
            continue
        with open(os.path.join(dirpath, "sweep-run.json")) as f:
            s = json.load(f)
        with open(os.path.join(dirpath, "run.json")) as f:
            r = json.load(f)
        image = next((o.split("=", 1)[1] for o in s["sets"] if o.startswith("image=")), "")
        started = datetime.fromtimestamp(r["started_at"], timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ") if r.get("started_at") else ""
        rows.append((os.path.relpath(dirpath, root), s["group"], s["cell"], str(s["seed"]), image, r.get("run_id") or "", started))
    print("\t".join(("run", "condition", "policy", "seed", "image", "run_id", "started_utc")))
    for row in sorted(rows):
        print("\t".join(row))


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
