# Build

## Station image

```bash
make image                                     # = scripts/build/docker-build.sh -> vnap:r2-p22 and vnap:latest
IMAGE=vnap:mytag make image                    # another tag
VANETZA_NAP_DIR=~/vanetza-test make image      # another vanetza-nap tree
make origs                                     # the unpatched upstream sources -> vnap:origs, for comparison
```

`scripts/build/docker-build.sh`:

1. **Base.** `patches/vanetza-nap/BASE` names the upstream repository, branch and commit
   (`release2-main` @ `241438fd`). If `VANETZA_NAP_DIR` (default `~/vanetza-nap`) does not
   exist, the script clones that commit there.
   - An existing tree must contain the base commit, for example upstream at `BASE` or a branch
     built on it. Anything else is refused, not reset.
2. **Patch set.** It copies `patches/vanetza-nap/modified/` over the tree: each file is named
   after its path with `/` written as `__`, e.g. `tools__socktap__time_trigger.cpp`.
   `make origs` copies `upstream/` instead, restoring the original files. Files the patch
   set adds stay.
3. **Build.** `docker build --network=host` in the tree. The first build takes 20 to 60 minutes
   and needs about 10 GB of build cache; later builds reuse the cached dependency layers.
   `NO_BUILD=1` stops after preparing the sources.

The vanetza-nap tree must be on a case-sensitive file system (see [installation](installation.md)).

**A rebuilt image has the study's sources, not its bytes.** Docker builds are not bit for bit
reproducible: package versions in the base image and build timestamps differ. The exact image
the study ran with (`vnap:r2-p22`, image ID `cb790576ab05`) is in the release assets; see
[reference data](reference-data.md#docker-images).

## Helper images

`vnapctl` builds these from `sim/images/` when a run needs them. Each is tagged with the
digest of its sources (`<image>:<16 hex digits>`, plus `:latest`), so a source change rebuilds
on the next run and different versions never overwrite each other.

| Image | Sources | Used for |
|---|---|---|
| `vnap-pseudo-ctl` | `sim/images/pseudo-ctl/` | control broker and pseudonym event client |
| `vnap-mobility` | `sim/images/mobility/` | mobility client (routes, crossings, mix zones) |
| `vnap-eavesdropper` | `sim/images/eavesdropper/` | passive tracking attacker |
| `vnap-collector` | `sim/images/collector/` | verification collector and warning probe |
| `vnap-pki` | `sim/images/pki/` + C-ITS-PKI `src/` | the run's own PKI; the image label `vnap.cits_pki` records the C-ITS-PKI commit |

The sources in this repository give the same tags as the images the study ran with, so loading
those images from the release assets makes `vnapctl` use them instead of building.

- **`make pki-image`** builds `vnap-pki:latest` by hand (`sim/images/pki/build.sh`), with
  C-ITS-PKI found as `vnapctl` finds it: `CITS_PKI_DIR`, then the submodule.
- **`make msgcheck`** builds `vnap:msgcheck`, the offline message checker. It compiles
  `sim/images/msgcheck/vnap-msgcheck.cpp` against the same vanetza-nap tree, so build the
  station image first. See [troubleshooting](troubleshooting.md).

## Patch review and diffs

```bash
make diffs                     # regenerate patches/vanetza-nap/diffs/ (one unified diff per file)
make diffs-check               # part of make test: diffs/ matches modified/ and upstream/
scripts/build/src-diffs.sh     # side-by-side view in a terminal
```

`diffs/` is generated: edit `modified/`, then run `make diffs`. What each patch does and why
is in the [patch documentation](patches/README.md).

## Tests

```bash
make test           # all of the following
make test-sim       # vnapsim unit tests (no docker)
make diffs-check
make docs-check     # relative links and anchors in all Markdown files
```

Station behaviour is tested with live runs: a scenario, then `vnapctl check` with the
scenario's expectations, for example `sim/vnapctl up trust && sim/vnapctl check && sim/vnapctl down`.
