# Reproducing the results

The paper's results can be reproduced at three levels. The first two give exactly the published
numbers and figures in minutes. The third runs the experiments again and gives statistically
equivalent results, not the same numbers.

| Level | Command | Needs | Time | Result |
|---|---|---|---|---|
| 1. Figures | `make figures` | Python 3 with venv | 1 minute | the paper's figures, byte for byte |
| 2. Statistics | `make reanalyse` | Python 3 | 2 minutes | every value of the published `frontier.json`, exactly |
| 3. Experiments | `sim/vnapctl sweep …` | Docker, the station image | 16 to 81 hours per stage | within the published 95 % intervals |

## 1. Figures

```bash
make figures
```

Draws the five figures from the published `reference-results/<stage>/frontier.json` into
`runs/figures/`, then compares each with `reference-results/figures/`. It installs matplotlib
3.9.2 (`scripts/figures/requirements.txt`) into `scripts/figures/.venv`; with that version the
PNGs are byte for byte the published ones. Other matplotlib versions draw the same figures
with small differences in rendering.

## 2. Statistics

```bash
make reanalyse
```

For each stage, unpacks the published per-run summaries (`reference-results/<stage>/runs.tar.xz`)
into `runs/reanalysis/<stage>/`, runs `sim/vnapctl frontier` on them, and compares every value
of the result (frontier members, means, intervals, counts) with the published `frontier.json`:

```
== stage-a
runs/reanalysis/stage-a/frontier.json: 3530 values, all the same as published
== stage-b
runs/reanalysis/stage-b/frontier.json: 7346 values, all the same as published
== stage-c
runs/reanalysis/stage-c/frontier.json: 2621 values, all the same as published
```

This checks the analysis from the runs onward: the intervals, the dominance tests, the
frontier. The summaries are each run's `overhead.json` (the per-run analysis of its logs) and
`sweep-run.json`, `run.json`, `scenario.toml`, `score.json` and `metrics.json`. To check the
per-run analysis as well, download the raw runs ([reference data](reference-data.md#raw-runs))
and analyse them again:

```bash
scripts/reference/fetch-raw.sh stage-c                      # into runs/raw/stage-c/
for d in runs/raw/stage-c/*/*/seed-*; do sim/vnapctl -q collect $d --analyse; done   # overhead.json, metrics.json again
sim/vnapctl frontier runs/raw/stage-c
scripts/reference/verify_reference.py reference-results/stage-c/frontier.json runs/raw/stage-c/frontier.json
```

## 3. Experiments

Install and build as in [installation](installation.md), then run a stage's plan as in
[running](running.md#the-studys-plans):

```bash
sim/vnapctl sweep runs/stage-c --plan sim/plans/stage-c.toml
sim/vnapctl frontier runs/stage-c
```

Compare `runs/stage-c/frontier.txt` with `reference-results/stage-c/frontier.txt`. Expect the
means to fall within the published 95 % intervals, and the same policies on the frontier
except where two policies are within the noise of each other. `make quick-run` is a 25-minute
check of the same kind: one seed of one stage C policy and the baseline.

### Why a rerun gives different numbers

- **Not everything is seeded.** A run's seed fixes the vehicles' routes, their turns at the
  crossing, their start positions and the phase of periodic changes. Two draws in the station
  are not seeded: the length of each silent period (within the policy's range) and the CAM
  timer's new phase after a change both come from `std::random_device`
  (`tools/socktap/router_context.cpp` and `applications/cam_application.hpp` in the patch set).
  Seeding them would have changed the station image the study ran with.
- **Timing.** Twelve stations share the host's CPU and a Docker bridge; when each CAM goes out
  and is received varies from host to host and run to run by milliseconds, and the
  eavesdropper's timing links depend on it.
- **The intervals carry this.** Each policy's 95 % interval comes from the spread over 12
  seeds, which includes these sources of variation.

### What was run, exactly

- **Station image:** `vnap:r2-p22` for every run of every stage (image ID `cb790576ab05`). Its
  sources are this repository's patch set over Vanetza-NAP `release2-main` @ `241438fd`.
- **Helper images:** built from `sim/images/`; their tags are digests of those sources, and
  this repository's sources give the tags the study's runs used, with one exception:
- **Stage A's pseudonym client.** Stage A ran with an earlier version of the pseudonym event
  client (`vnap-pseudo-ctl:5f0b323ea71cce33`). In periodic mode it numbered the change events
  of all vehicles from one counter file without a lock. Numbers could repeat, and in two of
  stage A's 192 runs interleaved writes left the counter unreadable, so later changes failed
  and the vehicles stopped changing. Those two runs were repeated with the same seeds after the
  fix, a file lock (`vnap-pseudo-ctl:06456b696e6a9cbd`, used for stages B and C and in this
  repository); the frontier did not change. A rerun of stage A from this repository uses the
  fixed client. Stage A's client is in the release assets, rebuilt from its original sources
  (see [reference data](reference-data.md#docker-images)).
- **Analysis:** the published frontiers are the output of this repository's `vnapsim`
  (`make reanalyse` shows it). Stage A was first analysed with an earlier version of the
  per-run analysis; analysed again with this version its frontier, means and intervals are
  the same, and the published files are those of this version.
- **Post-review addendum:** the 3-vehicle mix zone and stage C's dynamic mix zone were run
  after review, with their own plans, beside the published results
  ([post-review addendum](addendum.md)).
- **New runs record their provenance:** `run.json` holds the repository commit and every
  container's image ID.
