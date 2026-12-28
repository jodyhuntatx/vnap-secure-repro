# Running simulations

How to run one simulation, a stage of the study, or a plan of your own, from the command line.
All commands run in the repository's top directory. [vnapctl](vnapctl.md) is the full
reference.

## Where results go

New results go under `runs/`, which git ignores. The published results are in
`reference-results/`, which holds a `REFERENCE` marker file: `vnapctl` refuses to write
anywhere under it (`collect`, `sweep`, `frontier`, `overhead --write`), so a mistyped directory
cannot overwrite them.

## One simulation

```bash
sim/vnapctl scenarios                       # what there is
sim/vnapctl up crossing-12                  # start: 12 vehicles, an RSU, the run's PKI, the eavesdropper
sim/vnapctl status                          # stations, certificates, the eavesdropper's tracks
sim/vnapctl collect runs/crossing-12-test   # save logs, frames, positions and the analyses
sim/vnapctl down                            # stop and remove everything
sim/vnapctl overhead runs/crossing-12-test  # privacy and cost of its pseudonym changes
```

`--set` changes any setting of the scenario without editing it, e.g.
`--set defaults.pseudonyms.silent_min_ms=1000 --set defaults.pseudonyms.silent_max_ms=2000`
for a 1-2 s silent period, or `--set control.mobility_seed=701` for the routes of seed 701.
See [vnapctl](vnapctl.md#up-and-down) and the [scenario format](reference/scenario-format.md).

## The study's plans

Each stage of the study is a plan in `sim/plans/`: the scenario, the settings held fixed, the
policies (change trigger × silent period) and the seeds. `sweep` runs every run of a plan
that is not yet done, so a stopped sweep resumes where it stopped.

| Plan | Stage | Condition(s) | Policies | Seeds | Runs | Time |
|---|---|---|---|---|---|---|
| `stage-a.toml` | A, policy screening | 12 vehicles, spread speeds | 15 + baseline | 501-512 | 192 | about 36 h |
| `stage-b.toml` | B, across densities | 4, 8, 12 vehicles × equal, spread speeds | 5 + baseline | 701-712 | 432 | about 81 h |
| `stage-c.toml` | C, short silences | 12 vehicles, spread speeds | 11 + baseline | 701-712 | 144 (84 new) | about 16 h |
| `stage-a-addendum.toml` | A, post-review | 12 vehicles, spread speeds | 18 + baseline | 501-512 | 228 (36 new) | about 7 h |
| `stage-b-addendum.toml` | B, post-review | 12 vehicles, spread speeds | 7 + baseline | 701-712 | 96 (24 new) | about 4.5 h |
| `stage-c-addendum.toml` | C, post-review | 12 vehicles, spread speeds | 23 + baseline | 701-712 | 288 (108 new) | about 20 h |
| `quick.toml` | smoke test | 12 vehicles, spread speeds | 1 + baseline | 701 | 2 | about 25 min |

Each run is 10 minutes of simulated driving plus start-up and collection, one run at a time.
The addendum plans' "new" runs are those left once the published runs are in the directory;
[post-review addendum](addendum.md) has the commands.

```bash
sim/vnapctl sweep runs/stage-a --plan sim/plans/stage-a.toml --dry-run   # the runs and the time
sim/vnapctl sweep runs/stage-a --plan sim/plans/stage-a.toml             # run (resumes if stopped)
sim/vnapctl frontier runs/stage-a                                        # the analysis
```

`frontier` writes `frontier.txt` (the table to read), `frontier.json` (every value) and a chart
per condition into the sweep directory. To draw the paper's figure from your run:

```bash
make figures-deps
scripts/figures/.venv/bin/python scripts/figures/stage-a-frontier.py runs/stage-a/frontier.json runs/figures/my-stage-a.png
```

**Stage C reuses stage B's runs.** Its baseline and 4 of its policies are the same cells, with
the same settings and seeds, as stage B's 12-vehicle spread condition. Run stage B first, then
hard-link those cells into the stage C directory so the sweep skips them:

```bash
mkdir -p runs/stage-c/v12-spread
for c in baseline trigger-periodic-30_silence-none trigger-periodic-30_silence-3-13 \
         trigger-mixzone-min2_silence-3-13 trigger-mixzone-min2_silence-6-12; do
  cp -al runs/stage-b/v12-spread/$c runs/stage-c/v12-spread/
done
sim/vnapctl sweep runs/stage-c --plan sim/plans/stage-c.toml
```

To run stage C alone, skip the hard links: the sweep then runs all 144.

## Keep the machine quiet

The measures include timing (how stale a vehicle's latest CAM is), so a host that is busy
with other work, or pauses, changes the results:

- **One sweep at a time.** `--instance N` can run several simulations in parallel, but on 4
  cores two 12-vehicle runs compete for CPU and their CAMs go out late.
- **Pauses are caught.** A run during which the host paused (a suspended VM, for example) is
  marked failed and repeated on the next start of the sweep; `sweep.txt` names any left out.
- **Disk stalls** show up as outages (`overhead.json` `outages`); a run with outages counts,
  but its changes during an outage are reported apart (`changes.during_outage`).

## How many vehicles

The stations' CPU load grows faster than the number of vehicles, because each signs its own
CAMs and verifies every other's. Measured in stage B's baselines (milliseconds of CPU per
second, so 4000 is all of 4 cores):

| Vehicles | Stations | RSU | Total, about |
|---|---|---|---|
| 4 | 535 | 114 | 750 |
| 8 | 1108 | 130 | 1360 |
| 12 | 2061 | 165 | 2380 (60 % of 4 cores) |

Extrapolated, 4 cores carry about 15 vehicles before the load passes 80 %, beyond which CAMs
start going out late and the stale share rises for reasons that have nothing to do with the
policy. For more vehicles, use more cores; check a new size with a baseline run: its stale
share must stay 0.

## Your own plans

Copy a plan from `sim/plans/` and change the groups, factors or seeds; the format is in
[vnapctl](vnapctl.md#sweeps). `--dry-run` lists the runs it would make and the time they take.
