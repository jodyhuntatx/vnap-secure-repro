# Reference data

The study's published results: in the repository the analyses and per-run summaries, in the
release assets the raw runs and the exact Docker images.

## In the repository: `reference-results/`

```
reference-results/
├── REFERENCE              marker: vnapctl never writes under this directory
├── LICENSE                CC-BY-4.0, for everything in reference-results/
├── stage-a/               stage A, policy screening (12 vehicles, spread speeds; seeds 501-512)
├── stage-b/               stage B, across densities (4, 8, 12 vehicles x equal, spread speeds; seeds 701-712)
├── stage-c/               stage C, short silences (12 vehicles, spread speeds; seeds 701-712)
└── figures/               the paper's figures as published
```

Each stage directory holds:

| File | Content |
|---|---|
| `plan.toml` | the plan the stage ran (also `sim/plans/<stage>.toml`) |
| `frontier.txt` | the analysis as a table: per condition and policy, tracking success (strongest attacker, and the guessing attacker's level), stale share, conflict exposure share, with 95 % intervals; the frontier; sensitivity; seeds needed |
| `frontier.json` | every value of the analysis (`make reanalyse` checks these) |
| `frontier-<condition>.svg` | a chart per condition |
| `sweep.txt`, `sweep.json` | per policy, the CPU, reception and cost measures over the seeds |
| `MANIFEST.tsv` | one line per run: directory, condition, policy, seed, station image, run ID, start time (UTC) |
| `runs.tar.xz` | per run: `overhead.json`, `sweep-run.json`, `run.json`, `scenario.toml`, `score.json`, `metrics.json` |

`make reanalyse` unpacks `runs.tar.xz` into `runs/reanalysis/<stage>/`; to look at a run's
summary by hand, `tar -xJf reference-results/stage-c/runs.tar.xz -C /some/dir`.

**Policy names** are `trigger-<trigger>_silence-<range>`:

| Trigger | Meaning |
|---|---|
| `periodic-10`, `periodic-30` | every vehicle changes every 10 or 30 s, at a phase drawn from the seed |
| `mixzone-min1`, `mixzone-min2` | a change on passing through the 40 m mix zone at the crossing, once 1 or 2 vehicles are in it |
| `dynamic` | a change when at least 2 vehicles (itself included) are within 50 m, at most every 30 s |

The silence range (`none`, `0.5-1`, `1-2`, `2-3`, `3-13`, `6-12`) is the silent period after a
change in seconds, drawn uniformly per change. `baseline` never changes pseudonym.

**Stage C contains 60 of stage B's runs.** Its baseline and its 4 policies with 3-13 s and
6-12 s silences are stage B's 12-vehicle spread runs (same settings and seeds), included so the
stage C analysis is complete on its own.

## Raw runs

The complete results directory of every run (about 6 GB in all) is in the release assets of
the `v1.0` release, one archive per stage:

| Asset | Content |
|---|---|
| `stage-a-raw.tar.xz` | `stage-a/`: `plan.toml` and 192 run directories |
| `stage-b-raw-equal.tar.xz`, `stage-b-raw-spread.tar.xz` | `stage-b/`: `plan.toml` and 432 run directories, split by speed |
| `stage-c-raw.tar.xz` | `stage-c/`: `plan.toml` and 144 run directories |
| `SHA256SUMS` | checksums of all assets |

```bash
scripts/reference/fetch-raw.sh                  # all stages, into runs/raw/<stage>/
scripts/reference/fetch-raw.sh stage-c          # one stage
```

The script downloads with `curl`, checks each archive against `SHA256SUMS` and unpacks it.
A run directory is what [`vnapctl collect`](vnapctl.md#saving-a-runs-results) writes: every
container's log, the eavesdropper's frames and tracks, the true positions 5 times a second, the
collector's receptions and CPU samples, the PKI's issue log, and the analyses. Stage A's
`overhead.json` files in the raw archive are those of the published analysis (see
[reproducing](reproducing.md#what-was-run-exactly)).

## Docker images

`docker-images.tar.xz` in the same release holds the exact images the study ran with
(`docker save`):

| Image | Image ID | Used by |
|---|---|---|
| `vnap:r2-p22` | `cb790576ab05` | stations (OBUs and RSU), all stages |
| `vnap-pseudo-ctl:06456b696e6a9cbd` | `0789bc19dae2` | control broker and pseudonym client, stages B and C |
| `vnap-pseudo-ctl:5f0b323ea71cce33` | `83fcc3dad108` | stage A's pseudonym client, rebuilt from its original sources (see below) |
| `vnap-mobility:a443c18dd1a8ad68` | `17e26b57865b` | mobility client |
| `vnap-eavesdropper:4cf6f23a1c66d5c8` | `2ad2793d310f` | eavesdropper |
| `vnap-collector:bd2ef80ca03f8675` | `97bdb6126559` | verification collector and warning probe |
| `vnap-pki:394971bdc7c68426` | `053e87be9bc1` | the run's PKI |
| `eclipse-mosquitto:2` | | MQTT clients for the readiness probes and `vnapctl events` |

```bash
scripts/reference/fetch-raw.sh images           # downloads, checks and loads them
```

With these loaded, `vnapctl` uses them instead of building (the tags match this repository's
sources), and `make image` is not needed. Stage A's pseudonym client image was not kept from
the time of the runs; the one here was rebuilt on 2026-12-27 from the same sources, which give
the same tag. Its base image (`eclipse-mosquitto:2`) may be a newer build than the one used in
November 2026.

## Licence

Everything in `reference-results/` and the raw run archives is licensed CC-BY-4.0
(`reference-results/LICENSE`). The Docker images contain software under their own licences:
the station image is built from Vanetza-NAP (LGPL-3.0) with this repository's patch set
(LGPL-3.0), and the helper images from this repository's sources (Apache-2.0) and C-ITS-PKI.
