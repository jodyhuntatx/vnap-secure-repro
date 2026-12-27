# Installation

From a fresh Linux machine to a built station image and passing tests. The
[README](../README.md) has the short version.

## Requirements

| | Tested | Notes |
|---|---|---|
| OS | Ubuntu 24.04 LTS (x86-64) | Any Linux with a case-sensitive file system (see below) |
| CPU | 4 cores | Enough for 12 vehicles at about 60 % load; see [running](running.md#how-many-vehicles) |
| Memory | 8 GB | |
| Free disk | 25 GB | About 10 GB of Docker build cache for the station image, 2 GB of images, about 10 MB per 10-minute run (a full reproduction of all three stages is about 6 GB) |
| Docker | 29.1 (Ubuntu's `docker.io`) | Docker's own `docker-ce` packages work too |
| Python | 3.12 | 3.11 or later; the harness needs only the standard library |
| Other | `git`, `make`, `tar`, `xz-utils`, `curl` | |

**Why Linux:** Vanetza-NAP has file names that differ only by case (for example
`vanetza/asn1/its/r2/actionid.c` and `ActionID.c`), so it cannot be checked out or built on a
case-insensitive file system such as the default macOS one. On a Mac or Windows host, use a Linux
VM, with the repository and `~/vanetza-nap` on the VM's own disk.

## 1. Install the packages

```bash
sudo apt update
sudo apt install -y git make python3 python3-venv docker.io xz-utils curl
sudo usermod -aG docker $USER       # then log out and in again, so docker runs without sudo
```

`python3-venv` is needed only by `make figures`, which installs matplotlib into its own
virtual environment.

## 2. Get the sources

```bash
git clone --recurse-submodules https://github.com/jodyhuntatx/vnap-secure-repro.git
cd vnap-secure-repro
```

- **C-ITS-PKI** comes with it, as the submodule `external/C-ITS-PKI` at the tested commit
  (`7b70d8f`). In a clone made without `--recurse-submodules`, run `make submodule`.
- **Vanetza-NAP** is not cloned by hand: `make image` clones the upstream base into
  `~/vanetza-nap` (or `VANETZA_NAP_DIR`) the first time.

All commands in this documentation run from the repository's top directory.

## 3. Build the station image

```bash
make image          # about 20-60 minutes the first time, depending on the machine
```

This clones Vanetza-NAP at the pinned commit, lays the patch set over it and builds
`vnap:r2-p22`, the tag the study's plans name (also tagged `vnap:latest`). [Build](build.md)
describes the steps. The helper images (pseudonym control, mobility, eavesdropper, collector,
PKI) are built by `vnapctl` the first time a run needs them, in a minute or two.

Instead of building, you can load the exact images the study ran with from the release
assets; see [reference data](reference-data.md#docker-images).

**Check:**

```bash
docker run --rm --entrypoint /usr/local/bin/socktap vnap:r2-p22 --help | grep -E 'pseudonym-control|pki-refill'
```

prints the two options the patch set adds.

## 4. Run the tests

```bash
make test           # unit tests of the harness, the patch set's diffs, documentation links
```

These need no Docker and take about half a minute.

## 5. Check the published results, then try a run

```bash
make reanalyse      # recompute the published frontiers and compare every value (about 2 minutes)
make figures        # redraw the paper's figures and compare them byte for byte
make quick-run      # two 10-minute simulations: about 25 minutes
```

[Reproducing](reproducing.md) explains what each of these shows, and [running](running.md)
how to run your own simulations.
