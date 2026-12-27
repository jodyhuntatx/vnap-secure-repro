#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Compare a recomputed frontier.json with the published one: every value (frontier members, means,
intervals, counts) must be the same. Prints the differences, if any; exit status 1 when there are.

  scripts/reference/verify_reference.py PUBLISHED RECOMPUTED"""

import json
import sys


def flat(x, path=""):
    """Every leaf value with its path, e.g. /conditions[0]/policies[3]/tracking_success/mean."""
    if isinstance(x, dict):
        for k, v in x.items():
            yield from flat(v, f"{path}/{k}")
    elif isinstance(x, list):
        for i, v in enumerate(x):
            yield from flat(v, f"{path}[{i}]")
    else:
        yield path, x


def main(published, recomputed):
    with open(published) as f:
        a = json.load(f)
    with open(recomputed) as f:
        b = json.load(f)
    fa, fb = dict(flat(a)), dict(flat(b))
    diff = [(k, fa.get(k), fb.get(k)) for k in sorted(set(fa) | set(fb)) if fa.get(k) != fb.get(k)]
    for ca, cb in zip(a["conditions"], b["conditions"]):
        for key in sorted(set(ca["frontier"]) | set(cb["frontier"])):
            if ca["frontier"].get(key) != cb["frontier"].get(key):
                print(f"frontier differs: {ca['condition']} {key}: {ca['frontier'].get(key)} -> {cb['frontier'].get(key)}")
    for k, x, y in diff[:20]:
        print(f"  {k}: {x} -> {y}")
    if len(diff) > 20:
        print(f"  ... {len(diff) - 20} more")
    print(f"{recomputed}: {len(fa)} values, " + ("all the same as published" if not diff else f"{len(diff)} differ"))
    return 1 if diff else 0


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    sys.exit(main(*sys.argv[1:]))
