# VNAP-Secure: pseudonym change policies, privacy against safety

The testbed, experiment plans and published results of the paper

> **TODO: title and authors**, *Vehicular Communications* (submitted).

The study measures how well pseudonym change policies protect connected vehicles against
tracking, and what they cost in safety. Vehicles running real V2X stations
([Vanetza-NAP](https://github.com/nap-it/vanetza-nap) with ETSI TS 103 097 security) drive
through a crossing, change pseudonyms by a policy (when to change, and how long to stay silent
afterwards), and are watched by a passive eavesdropper. For each policy the analysis weighs
tracking success against how stale the vehicles' information about each other was when they
were in conflict.

This repository lets you:
- **check the published numbers and figures** exactly, in minutes, with Python only;
- **rerun the experiments** on your own machine, and compare;
- **run your own policies, densities and scenarios** on the same testbed.

## Quick start

On Ubuntu 24.04 (or another Linux) with Docker; [installation](docs/installation.md) has the
details:

```bash
git clone --recurse-submodules https://github.com/jodyhuntatx/vnap-secure-repro.git
cd vnap-secure-repro
make test           # unit tests, about 30 seconds
make reanalyse      # recompute the published frontiers from the published runs: every value the same
make figures        # redraw the paper's figures: byte for byte the published ones
make image          # build the station image vnap:r2-p22 (20-60 minutes, once)
make quick-run      # a 25-minute simulation: one seed of one stage C policy and the baseline
```

## Reproducing the results

| Level | Command | Time | Result |
|---|---|---|---|
| Figures | `make figures` | 1 minute | the paper's figures, byte for byte |
| Statistics | `make reanalyse` | 2 minutes | every value of the published analysis, exactly |
| Experiments | `sim/vnapctl sweep runs/stage-a --plan sim/plans/stage-a.toml` | 16 to 81 hours per stage | within the published 95 % intervals |

A rerun does not give the same numbers, because the length of each silent period and the
timing of messages are not fixed by the seed. [Reproducing](docs/reproducing.md) explains
what each level shows and what exactly was run.

| Stage | Plan | Question | Runs |
|---|---|---|---|
| A, policy screening | `sim/plans/stage-a.toml` | 15 policies (5 change triggers × 3 silent periods) at 12 vehicles | 192 |
| B, across densities | `sim/plans/stage-b.toml` | 5 policies at 4, 8 and 12 vehicles, equal and spread speeds | 432 |
| C, short silences | `sim/plans/stage-c.toml` | silent periods of 0.5 to 3 s | 144 |

After review, the 3-vehicle mix zone was added to every stage and the dynamic mix zone to
stage C, at 12 vehicles with spread speeds: a [post-review addendum](docs/addendum.md) with its
own plans (`sim/plans/stage-*-addendum.toml`), beside the published results, which it leaves
unchanged.

The published results are in [`reference-results/`](docs/reference-data.md); the raw runs
(about 6 GB) and the exact Docker images are assets of the `v1.0` release.

## How it works

```
            vanetzalan0 (message network)                    vnapctl0 (control network)
 ┌─────┐  CAMs   ┌──────┐   ┌─────────────┐        ┌───────────────┐  ┌───────────────────┐
 │ RSU │◀───────▶│ OBUs │   │ eavesdropper│        │ control broker│◀─│ event client,     │
 └─────┘         └──┬───┘   │ (passive)   │        │ (MQTT)        │  │ mobility client   │
                    │       └─────────────┘        └──────┬────────┘  └───────────────────┘
                    └── pseudonym events, positions, ─────┘    ┌──────────────┐
                        certificate batches ◀──────────────────│ per-run PKI  │
                                                               └──────────────┘
                     vnapctl (sim/) starts, observes, collects and analyses each run
```

| Component | What it does | Documentation |
|---|---|---|
| Stations (`vnap:r2-p22`) | Vanetza-NAP's `socktap` with this repository's patch set: signed CAMs, full chain verification, pseudonym changes with ETSI ID change, silent periods, certificate refill | [patches](docs/patches/README.md), [pseudonym change](docs/functional/pseudonym-change.md) |
| Per-run PKI (`vnap-pki`) | the run's CA hierarchy, built on [C-ITS-PKI](https://github.com/jodyhuntatx/C-ITS-PKI); issues butterfly authorization tickets in batches | [certificate refill](docs/functional/certificate-refill.md) |
| Mobility client (`vnap-mobility`) | drives the vehicles through a four-way crossing with random turns; mix zones | [vehicle movement](docs/functional/vehicle-movement.md) |
| Eavesdropper (`vnap-eavesdropper`) | passive tracking attacker, scored against ground truth; a guessing attacker gives the chance level | [eavesdropper and scoring](docs/functional/eavesdropper-and-scoring.md) |
| Collector (`vnap-collector`) | records what every station received, its CPU time, and sends test warnings (DENMs) | [vnapctl](docs/vnapctl.md#saving-a-runs-results) |
| `vnapctl` / `vnapsim` | starts and stops runs, runs plans over seeds, analyses privacy against safety | [running](docs/running.md), [vnapctl](docs/vnapctl.md) |

This is not the Vanetza-NAP source tree: `make image` fetches it at a pinned commit and lays
the patch set over it. [Architecture](docs/architecture.md) has the whole picture.

## Repository layout

| Path | Content |
|---|---|
| `sim/` | `vnapctl` and the `vnapsim` package; `scenarios/`, the study's `plans/`, helper images in `images/`, tests |
| `patches/vanetza-nap/` | the patch set: `modified/` files, their `upstream/` originals, generated `diffs/`, the upstream `BASE` commit |
| `reference-results/` | the published results: per stage the plan, the analysis, per-run summaries and a manifest; the figures |
| `scripts/` | image build and patch diffs (`build/`), test certificates (`certs/`), the paper's figures (`figures/`), re-analysis and downloads (`reference/`) |
| `certs/` | committed **test** certificate sets (not used by the study's runs, which have their own PKI) |
| `external/C-ITS-PKI` | the C-ITS-PKI submodule, at the commit the study used |
| `docs/` | the documentation |
| `runs/` | where new runs, re-analyses and figures go (not in git) |

## Documentation

- **Getting started:** [installation](docs/installation.md), [running](docs/running.md),
  [reproducing](docs/reproducing.md), [reference data](docs/reference-data.md),
  [post-review addendum](docs/addendum.md).
- **How it works:** [architecture](docs/architecture.md), [build](docs/build.md),
  [vnapctl](docs/vnapctl.md), [troubleshooting](docs/troubleshooting.md),
  [certificates](docs/certificates.md).
- **Functions:** [pseudonym change](docs/functional/pseudonym-change.md),
  [vehicle movement](docs/functional/vehicle-movement.md),
  [eavesdropper and scoring](docs/functional/eavesdropper-and-scoring.md),
  [security and chain verification](docs/functional/security-and-chain-verification.md),
  [certificate refill](docs/functional/certificate-refill.md).
- **Reference:** [scenario format](docs/reference/scenario-format.md),
  [control channels](docs/reference/control-channels.md),
  [container environment](docs/reference/container-environment.md),
  [configuration](docs/reference/configuration.md), [patches](docs/patches/README.md).

## Licensing

| Part | Licence | File |
|---|---|---|
| The patch set (`patches/vanetza-nap/`), modified Vanetza-NAP files | LGPL-3.0, as Vanetza-NAP | [`patches/vanetza-nap/LICENSE.md`](patches/vanetza-nap/LICENSE.md) |
| Everything else in the repository that is code: `sim/`, `scripts/`, the Makefile, `certs/` | Apache-2.0 | [`LICENSE`](LICENSE) |
| The published results (`reference-results/`, the raw run archives) | CC-BY-4.0 | [`reference-results/LICENSE`](reference-results/LICENSE) |
| The documentation (`docs/`, this README) | CC-BY-4.0 | [`docs/LICENSE`](docs/LICENSE) |

C-ITS-PKI (`external/C-ITS-PKI`) and Vanetza-NAP come under their own licences. Source files
of our own code carry an SPDX header, except those in `sim/images/`, whose bytes the helper
images' tags are computed from.

## Citing

If you use this testbed or its results, please cite the paper above (see `CITATION.cff`).
