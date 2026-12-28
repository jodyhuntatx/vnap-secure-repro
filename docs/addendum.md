# Post-review addendum

After review, three more policies were run. They are added beside the published study; they
do not change it. The published plans (`sim/plans/stage-{a,b,c}.toml`), results
(`reference-results/`) and the `v1.0` release stay as they are, and `make reanalyse` still
reproduces every published value. The addendum has its own plans,
`sim/plans/stage-{a,b,c}-addendum.toml`, and its frontiers are reported beside the published ones
as post-review additions, not as part of the pre-registered study.

## What was added

| Plan | New policies | New runs | Time |
|---|---|---|---|
| `stage-a-addendum.toml` | 3-vehicle mix zone × no silence, 3-13 s, 6-12 s | 36 | about 7 h |
| `stage-b-addendum.toml` | 3-vehicle mix zone × 3-13 s, 6-12 s | 24 | about 4.5 h |
| `stage-c-addendum.toml` | 3-vehicle mix zone × no silence, 0.5-1, 1-2, 2-3 s; dynamic mix zone × no silence, 0.5-1, 1-2, 2-3, 3-13 s | 108 | about 20 h |

All at 12 vehicles with spread speeds (30 to 50 km/h), 10 minutes per run, the stage's seeds.

- **3-vehicle mix zone** (`trigger-mixzone-min3`): a change on passing through the 40 m mix zone
  at the crossing once 3 vehicles are in it (`control.mix_zones.crossing.min_vehicles=3`), with
  the silent periods each stage gave the 2-vehicle mix zone.
- **Dynamic mix zone in stage C** (`trigger-dynamic`): as in stages A and B, a change when at
  least 2 vehicles (itself included) are within 50 m, at most every 30 s, now with stage C's
  short silent periods. With 6-12 s it is stage B's cell, reused.
- **Baselines** (no pseudonym changes) were already part of every stage, with the same seeds,
  and are in every addendum frontier.

## One traffic condition: 12 vehicles, spread speeds

Every addendum reports tracking success against the conflict exposure share under the same
traffic, the condition stages A and C ran. The stage B addendum therefore keeps only stage B's
12-vehicle spread condition (`v12-spread`) and leaves out:

- **4 and 8 vehicles:** too few encounters for the conflict exposure share (22 to 146 in the
  smallest cell, of the 200 needed), so their frontiers rest on the stale share only.
- **Equal speeds:** every vehicle at 36 km/h is not a realistic traffic condition. At 12
  vehicles it also fell short of the encounter minimum (168 in the smallest cell; spread speeds
  gave 350).

More policies cannot fix a short condition. Encounters come from where the vehicles really
drove, which the seed sets and the pseudonym policy does not touch: in stage B's 12-vehicle
equal condition, each seed gives almost the same count in every cell (168 to 173 in all).

## What stays the same

- **Every published run keeps its settings.** Each addendum plan contains its stage's published
  runs at that condition with identical settings, and the new cells. Run in a directory that
  holds the published raw runs, the sweep runs only the new cells (a run with `sweep-run.json` is
  not run again).
- **Published values do not move.** Each policy's means and intervals come from a bootstrap with
  a fixed random seed, so adding policies leaves every other policy's numbers as published.
  What can change is which policies are on a frontier: a new policy may dominate a published
  one. That is a finding of the addendum, reported as such.
- **Stage A's software.** Stage A ran with an earlier pseudonym client
  ([what was run](reproducing.md#what-was-run-exactly)). The stage A addendum pins it
  (`control.client.image="vnap-pseudo-ctl:5f0b323ea71cce33"`, loaded by
  `scripts/reference/fetch-raw.sh images`), so its new runs use the same broker and client as
  the published ones. Its counter fault affected periodic changes only; mix zone runs send none.
- **Stages B and C share their runs.** The stage C addendum reuses stage C's published runs and,
  from the stage B addendum, the 3-vehicle mix zone with 3-13 and 6-12 s and the dynamic mix zone
  with 6-12 s: same settings and seeds.

## Running it

Stage A on its own; stage B before stage C. Each plan's header has the same commands.

```bash
scripts/reference/fetch-raw.sh stage-a stage-b stage-c images

# stage A: 36 new runs
mkdir -p runs/stage-a-addendum && cp -al runs/raw/stage-a/v12-spread runs/stage-a-addendum/
sim/vnapctl sweep runs/stage-a-addendum --plan sim/plans/stage-a-addendum.toml
sim/vnapctl frontier runs/stage-a-addendum

# stage B: 24 new runs
mkdir -p runs/stage-b-addendum && cp -al runs/raw/stage-b/v12-spread runs/stage-b-addendum/
sim/vnapctl sweep runs/stage-b-addendum --plan sim/plans/stage-b-addendum.toml
sim/vnapctl frontier runs/stage-b-addendum

# stage C: 108 new runs, after stage B
mkdir -p runs/stage-c-addendum && cp -al runs/raw/stage-c/v12-spread runs/stage-c-addendum/
for c in trigger-mixzone-min3_silence-3-13 trigger-mixzone-min3_silence-6-12 trigger-dynamic_silence-6-12; do
  cp -al runs/stage-b-addendum/v12-spread/$c runs/stage-c-addendum/v12-spread/
done
sim/vnapctl sweep runs/stage-c-addendum --plan sim/plans/stage-c-addendum.toml
sim/vnapctl frontier runs/stage-c-addendum
```

Add `--dry-run` to a sweep to see the runs it would do: with the published runs in place,
36, 24 and 108. Without them it runs the whole plan (228, 96 and 288 runs).
